# NET: owner-auth (driver); what lands in the hopper is server-auth
class_name FrontLoader
extends VehicleCore
## The front loader: drive the forks into a dumpster's pockets, throw it over the cab,
## shake it, slam it back down.

signal speared(dumpster: Dumpster)
## Forks fully home and the pins snapped shut. Strength 0..1 from how fast it went in.
signal locked(dumpster: Dumpster, strength: float)
signal unlocked
signal arm_hit_top(strength: float)
signal arm_hit_bottom(strength: float, dumpster: Dumpster)
signal set_down(dumpster: Dumpster)
signal piece_thrown(piece: TrashPiece)
signal piece_caught(piece: TrashPiece)
signal packed
## The hopper's load, in pounds, just became part of the body's cargo.
signal packing_started(pounds: float)
signal ejected(piece: TrashPiece)

## Fork/pocket line-up, refreshed every physics tick for the HUD and camera.
class Aim:
	extends RefCounted
	var dumpster: Dumpster
	var lateral := 0.0
	var yaw := 0.0
	## Metres still to drive before the dumpster is fully on the forks.
	var gap := 99.0
	var straight := false
	var ready := false

const TILT_POUR := 1.45
const PIN_OPEN := 1.5
const PIN_SHUT := 1.12

var input_lever := 0.0

var arm: LiftArm
var aim := Aim.new()
var held: Dumpster
var loose: Array[TrashPiece] = []
## Tuning shared with the stop data (fling, shake_jolt).
var pour: Dictionary = {}
var packing := false
## Trash in the body, in pounds.
var cargo := 0.0
## True while the driver holds the dump control. The game decides where that is allowed.
var input_dump := false
## Kinds and shares of trash that come out at the landfill.
var eject_mix: Dictionary = {}
var piece_data: Dictionary = {}
var door := 0.0

var _arm_node: Node3D
var _fork_node: Node3D
var _steer_node: Node3D
var _steer_rest: Basis
var _rams: Array[Array] = []
var _blade: MeshInstance3D
var _fork_shapes: Array[CollisionShape3D] = []
var _held_shape: CollisionShape3D
var _settle_from := Transform3D.IDENTITY
var _settle := 1.0
var _seat_before := Transform3D.IDENTITY
var _load_velocity_before := Vector3.ZERO
var _shake_wait := 0.0
var _rng := RandomNumberGenerator.new()
var _door_node := Node3D.new()
var _eject_debt := 0.0
var _pins: Array[Node3D] = []
var _lifted := false
var _backing := 0.0
## Just let go of this one: it does not lock again until the forks have come out.
var _released: Dumpster
## 0..1 while steel slides on steel, for the scraping sound.
var scrape := 0.0


func _init() -> void:
	_rng.seed = 27
	var data := GameData.read("res://data/front_loader.json")
	setup_vehicle(data)
	arm = LiftArm.new(data["arm"])
	collision_layer = 2
	collision_mask = 1 | 4 | 8 | 16
	_build_visual()
	_build_shapes()


func _build_visual() -> void:
	var visual := ArtKit.model("truck")
	add_child(visual)
	_arm_node = visual.find_child("Arm", true, false)
	_fork_node = visual.find_child("Fork", true, false)
	_steer_node = visual.find_child("Steer", true, false)
	_steer_rest = _steer_node.basis
	for i in wheels.size():
		wheels[i].node = visual.find_child(config["wheels"][i]["node"], true, false)
		wheels[i].node_rest = wheels[i].node.position
	for side: String in ["L", "R"]:
		_rams.append([visual.find_child("LiftBase" + side, true, false), visual.find_child("LiftRod" + side, true, false)])
	_blade = ArtKit.box(self, Vector3(1.8, 1.5, 0.12), Vector3(0, 2.65, -1.76), ArtKit.paint(Color(0.55, 0.42, 0.12), 0.5, 0.3, 0.9))
	_build_door()
	_build_pins()
	_add_driver()


## Tailgate: swings up on its top hinge while the packer blade pushes the load out.
func _build_door() -> void:
	_door_node.position = Vector3(0, 3.55, 5.12)
	add_child(_door_node)
	ArtKit.box(self, Vector3(1.9, 1.95, 0.04), Vector3(0, 2.5, 5.09), ArtKit.flat(Color(0.015, 0.015, 0.015), 0.9))
	ArtKit.box(_door_node, Vector3(2.1, 2.15, 0.1), Vector3(0, -1.05, 0.06), ArtKit.paint(Color(0.035, 0.23, 0.12), 0.28, 0.0, 0.55, 2.5))
	for x: float in [-0.7, 0.7]:
		ArtKit.box(_door_node, Vector3(0.1, 2.05, 0.08), Vector3(x, -1.05, 0.13), ArtKit.paint(Color(0.03, 0.19, 0.1), 0.35, 0.0, 0.6, 2.5))
	for line: Array in [["27", -0.75, 0.009], ["KEEP BACK 50 FT", -1.3, 0.0022]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font = load(ArtKit.ROOT + "fonts/LilitaOne-Regular.ttf")
		label.font_size = 64
		label.outline_size = 0
		label.pixel_size = line[2]
		label.modulate = Color(0.92, 0.91, 0.86)
		label.double_sided = false
		label.position = Vector3(0, line[1], 0.19)
		_door_node.add_child(label)


## Locking pins: chunky blocks that slam in from both sides when the forks are home.
func _build_pins() -> void:
	for side: float in [-1.0, 1.0]:
		var pin := Node3D.new()
		pin.position = Vector3(side * PIN_OPEN, 0.02, -0.62)
		_fork_node.add_child(pin)
		ArtKit.box(pin, Vector3(0.34, 0.3, 0.34), Vector3.ZERO, ArtKit.flat(Color(1.0, 0.75, 0.05), 0.4))
		ArtKit.box(pin, Vector3(0.12, 0.42, 0.42), Vector3(side * 0.2, 0, 0), ArtKit.flat(Color(0.08, 0.08, 0.09), 0.5))
		_pins.append(pin)


func _slide_pins(to: float, time: float) -> void:
	for i in 2:
		var move := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		move.tween_property(_pins[i], "position:x", to * (-1.0 if i == 0 else 1.0), time)


## Lou, the driver: a simple placeholder figure in the original blue kepi (docs/CHARACTERS.md).
func _add_driver() -> void:
	var lou := Node3D.new()
	lou.position = Vector3(-0.55, 1.75, -3.42)
	add_child(lou)
	if BlockKit.blocky():
		var figure := CrewKit.figure(CrewKit.Who.LOU, true)
		figure.scale = Vector3.ONE * 0.72
		lou.add_child(figure)
		return
	var vest := ArtKit.flat(Color(0.95, 0.42, 0.05), 0.8)
	var skin := ArtKit.flat(Color(0.72, 0.48, 0.36), 0.7)
	ArtKit.box(lou, Vector3(0.44, 0.58, 0.26), Vector3(0, 0.3, 0), vest)
	ArtKit.box(lou, Vector3(0.45, 0.06, 0.27), Vector3(0, 0.32, 0), ArtKit.flat(Color(0.9, 0.95, 0.6), 0.3, 0.0, 0.3))
	for side: float in [-1.0, 1.0]:
		var sleeve := ArtKit.box(lou, Vector3(0.11, 0.11, 0.5), Vector3(side * 0.25, 0.32, -0.28), ArtKit.flat(Color(0.1, 0.2, 0.4), 0.9))
		sleeve.rotation = Vector3(0.12, side * 0.12, 0)
	var head := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.125
	ball.height = 0.29
	head.mesh = ball
	head.material_override = skin
	head.position = Vector3(0, 0.76, -0.02)
	lou.add_child(head)
	ArtKit.box(lou, Vector3(0.19, 0.12, 0.1), Vector3(0, 0.68, -0.08), ArtKit.flat(Color(0.32, 0.12, 0.05), 0.95))
	var hat := ArtKit.model("kepi_blue")
	hat.position = Vector3(0, 0.82, -0.02)
	hat.rotation.y = PI
	hat.scale = Vector3.ONE * 1.1
	lou.add_child(hat)


func _add_box(size: Vector3, at: Vector3) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	add_child(shape)
	return shape


func _build_shapes() -> void:
	_add_box(Vector3(2.4, 0.7, 9.6), Vector3(0, 0.95, 0.1))
	_add_box(Vector3(2.4, 2.1, 2.7), Vector3(0, 2.15, -3.65))
	_add_box(Vector3(2.4, 2.5, 5.3), Vector3(0, 2.5, 2.45))
	# Hopper: open-topped box the trash really falls into.
	_add_box(Vector3(2.4, 0.6, 1.9), Vector3(0, 1.6, -1.0))
	_add_box(Vector3(0.27, 2.0, 1.9), Vector3(-1.07, 2.75, -1.0))
	_add_box(Vector3(0.27, 2.0, 1.9), Vector3(1.07, 2.75, -1.0))
	_add_box(Vector3(2.4, 2.1, 0.22), Vector3(0, 2.9, -1.95))
	# Low lip behind the opening knocks near misses back in.
	_add_box(Vector3(2.4, 0.5, 0.2), Vector3(0, 3.9, 0.0))
	# Fork carriage: the dumpster bumps up against this when fully speared.
	_add_box(Vector3(1.5, 0.35, 0.5), Vector3(0, 0.85, -5.3))
	for side: float in [-1.0, 1.0]:
		_fork_shapes.append(_add_box(Vector3(0.1, 0.12, 1.5), Vector3(side * 0.925, 0.78, -6.2)))
	_held_shape = _add_box(Vector3(1.95, 1.1, 1.36), Vector3.ZERO)
	_held_shape.disabled = true


func _physics_process(delta: float) -> void:
	hydraulic_demand = absf(input_lever)
	drive(delta)
	_update_aim()
	_guide_forks(delta)
	_step_arm(delta)
	_step_held(delta)
	_step_loose(delta)
	_step_dump(delta)
	_pose()


func _update_aim() -> void:
	aim = Aim.new()
	var latch: Dictionary = config["latch"]
	var seat := GameData.vec3(config["arm"]["seat"])
	var best := 14.0
	for node in get_tree().get_nodes_in_group("dumpsters"):
		var dumpster := node as Dumpster
		if dumpster == held:
			continue
		var local := global_transform.affine_inverse() * dumpster.global_transform
		var gap := seat.z - local.origin.z
		if gap < -2.0 or gap > best or absf(local.origin.x) > 5.0:
			continue
		best = gap
		aim.dumpster = dumpster
		aim.gap = gap
		aim.lateral = local.origin.x
		aim.yaw = wrapf(local.basis.get_euler().y, -PI, PI)
		aim.straight = absf(aim.lateral) < float(latch["lateral"]) and absf(aim.yaw) < float(latch["yaw"]) \
			and local.basis.y.y > 0.95 and absf(local.origin.y) < 0.3
		aim.ready = aim.straight and gap < float(latch["depth_short"]) and gap > -float(latch["depth_over"])
	# Lined-up forks slip into the pockets. Badly aimed forks are solid and shove the dumpster.
	var inside := aim.dumpster != null and aim.gap < 1.7 and absf(aim.lateral) < 1.9
	var slip := held != null or arm.angle > 0.12 or (aim.dumpster != null and (aim.straight or (inside and _fork_shapes[0].disabled)))
	for shape in _fork_shapes:
		shape.disabled = slip


## Funnel-shaped pockets: as the forks go in the truck is eased straight, then drawn the
## last bit home, and the pins snap shut by themselves.
func _guide_forks(delta: float) -> void:
	scrape = 0.0
	if _released and (aim.dumpster != _released or aim.gap > float(config["latch"]["rearm_gap"])):
		_released = null
	if held or aim.dumpster == null or arm.angle > 0.05:
		return
	var latch: Dictionary = config["latch"]
	var pushing := input_throttle > 0.05 or forward_speed > 0.15
	if not pushing or aim.dumpster == _released or aim.dumpster.pieces.is_empty():
		return
	var wide := absf(aim.lateral) > float(latch["guide_lateral"]) or absf(aim.yaw) > float(latch["guide_yaw"])
	if wide or aim.gap > float(latch["guide_gap"]) or aim.gap < -float(latch["depth_over"]):
		return
	var ease_in := clampf(float(latch["guide_rate"]) * clampf(forward_speed, 0.0, 1.5) * delta, 0.0, 0.2)
	var about := global_transform * Vector3(0, 0, GameData.vec3(config["arm"]["seat"]).z)
	var turn := Basis(Vector3.UP, aim.yaw * ease_in)
	global_transform = Transform3D(turn * global_basis, about + turn * (global_position - about) + global_basis.x * aim.lateral * ease_in)
	if aim.gap < 1.5:
		scrape = clampf(forward_speed / 2.5, 0.0, 1.0)
	if not aim.straight:
		return
	if aim.gap < float(latch["pull_gap"]) and not input_brake:
		var lacking := maxf(0.0, float(latch["pull_speed"]) - forward_speed)
		apply_central_force(-global_basis.z * mass * lacking * float(latch["pull_strength"]))
	if aim.gap < float(latch["lock_gap"]):
		_lock(aim.dumpster)


func _lock(dumpster: Dumpster) -> void:
	var latch: Dictionary = config["latch"]
	var strength := clampf(forward_speed / 4.0, 0.25, 1.0)
	_spear(dumpster)
	# The truck stops dead against the load and its nose dips.
	linear_velocity += global_basis.z * forward_speed * 0.85
	apply_impulse(Vector3.DOWN * float(latch["nose_dip"]) * strength, global_basis * Vector3(0, 0, -5.5))
	dumpster.swing_lids(1.0 / 120.0, 2.5 * strength)
	locked.emit(dumpster, strength)


func load_on_forks() -> float:
	return held.mass if held else 0.0


func _step_arm(delta: float) -> void:
	if input_lever > 0.0 and held == null and arm.angle < 0.05 and aim.ready:
		_spear(aim.dumpster)
	var hit := arm.step(delta, input_lever, engine_load, load_on_forks())
	match hit:
		LiftArm.Hit.TOP:
			arm_hit_top.emit(arm.impact)
		LiftArm.Hit.BOTTOM:
			arm_hit_bottom.emit(arm.impact, held)
	_lifted = _lifted or arm.angle > 0.08
	if held and not _lifted:
		# Changed your mind? Backing away pops the pins.
		_backing = _backing + delta if input_throttle < -0.1 and input_lever <= 0.0 else 0.0
		if _backing > float(config["latch"]["release_time"]):
			_let_go()
	elif held and arm.angle <= 0.0 and input_lever <= 0.0:
		if hit == LiftArm.Hit.BOTTOM:
			held.swing_lids(delta, arm.impact * 3.0)
		_let_go()
	_push_back_on_truck(delta)


## The load's weight and every start, stop and slam are felt by the truck's springs.
func _push_back_on_truck(delta: float) -> void:
	var arm_config: Dictionary = config["arm"]
	var seat := LiftArm.seat_transform(arm_config, arm.angle) if held else LiftArm.fork_transform(arm_config, arm.angle)
	var lever := seat.origin - GameData.vec3(arm_config["pivot"])
	var velocity := Vector3.RIGHT.cross(lever) * arm.speed
	var kg := load_on_forks() * smoothstep(0.0, 0.06, arm.angle)
	var push := Vector3.DOWN * kg * 9.8
	var change := (velocity - _load_velocity_before) / delta
	_load_velocity_before = velocity
	push += global_basis * (-change * (kg + float(arm_config["own_mass_kg"])) * float(arm_config["kick"]))
	apply_force(push, global_transform * seat.origin - global_position)


func _spear(dumpster: Dumpster) -> void:
	held = dumpster
	held.held = true
	held.freeze = true
	held.collision_layer = 0
	held.collision_mask = 0
	held.reparent(self, true)
	_settle_from = LiftArm.seat_transform(config["arm"], 0.0).affine_inverse() * held.transform
	_settle = 0.0
	_seat_before = held.transform
	_lifted = false
	_backing = 0.0
	_slide_pins(PIN_SHUT, config["latch"]["pin_time"])
	speared.emit(held)


func _let_go() -> void:
	var dumpster := held
	held = null
	_held_shape.disabled = true
	_released = dumpster
	_slide_pins(PIN_OPEN, 0.16)
	unlocked.emit()
	dumpster.reparent(get_parent(), true)
	dumpster.held = false
	dumpster.collision_layer = 4
	dumpster.collision_mask = 1 | 2 | 4 | 8
	dumpster.freeze = false
	dumpster.linear_velocity = point_velocity(dumpster.global_position)
	dumpster.angular_velocity = Vector3.ZERO
	set_down.emit(dumpster)


func _step_held(delta: float) -> void:
	for node in get_tree().get_nodes_in_group("dumpsters"):
		var dumpster := node as Dumpster
		if dumpster.global_position.distance_squared_to(global_position) < 900.0:
			dumpster.swing_lids(delta)
	if held == null:
		return
	_settle = minf(1.0, _settle + delta / float(config["latch"]["settle_time"]))
	var seat := LiftArm.seat_transform(config["arm"], arm.angle)
	held.transform = seat * _settle_from.interpolate_with(Transform3D.IDENTITY, ease(_settle, 0.35))
	# Low dumpsters bump into walls; once above the cab nothing is up there to hit.
	_held_shape.disabled = arm.angle > 1.0
	_held_shape.transform = seat * Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0.02))
	_pour(delta)
	_seat_before = held.transform


func _pour(delta: float) -> void:
	var tilt := LiftArm.tilt(config["arm"], arm.angle)
	_shake_wait -= delta
	if tilt < TILT_POUR:
		return
	var shaken := absf(arm.jolt) > float(pour["shake_jolt"]) and _shake_wait <= 0.0
	var freed := 0
	for piece: TrashPiece in held.pieces.duplicate():
		if tilt < piece.release_tilt:
			continue
		piece.pour_delay -= delta
		if piece.pour_delay > 0.0:
			continue
		if piece.stuck:
			if not shaken or freed >= 3:
				continue
			freed += 1
		_throw(piece, delta)
	if shaken:
		_shake_wait = 0.16


func _throw(piece: TrashPiece, delta: float) -> void:
	var before := _seat_before * piece.position
	var now := held.transform * piece.position
	var swing := ((now - before) / delta).limit_length(9.0) * float(pour["fling"])
	var mouth := held.global_basis.y * _rng.randf_range(0.2, 0.6)
	var velocity := point_velocity(piece.global_position) + global_basis * swing + mouth
	var spin := Vector3(_rng.randf_range(-3, 3), _rng.randf_range(-2, 2), _rng.randf_range(-3, 3))
	held.remove_piece(piece)
	piece.throw_into(get_parent(), velocity, spin)
	loose.append(piece)
	piece_thrown.emit(piece)


func _step_loose(delta: float) -> void:
	var hopper: Dictionary = config["hopper"]
	var low := GameData.vec3(hopper["min"])
	var box := AABB(low, GameData.vec3(hopper["max"]) - low)
	var inverse := global_transform.affine_inverse()
	for piece in loose:
		if piece.state == TrashPiece.State.FLYING:
			piece.air_time += delta
			if box.has_point(inverse * piece.global_position):
				piece.hopper_time += delta
				if piece.hopper_time > float(hopper["catch_time"]):
					piece.state = TrashPiece.State.IN_HOPPER
					piece_caught.emit(piece)
			elif piece.global_position.y < 0.7:
				piece.ground_time += delta
				if piece.ground_time > 0.6:
					piece.state = TrashPiece.State.LITTER
			elif piece.air_time > float(hopper["roof_time"]):
				piece.state = TrashPiece.State.LITTER  # stranded on the truck's roof
	var waiting := loose.any(func(p: TrashPiece) -> bool: return p.state == TrashPiece.State.IN_HOPPER)
	if waiting and not packing and arm.angle < 0.9:
		_pack()


## The packer blade sweeps the hopper back into the body and the load becomes truck weight.
func _pack() -> void:
	packing = true
	var time: float = config["hopper"]["pack_time"]
	var sweep := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	sweep.tween_property(_blade, "position:z", -0.35, time).set_trans(Tween.TRANS_SINE)
	var moved := 0.0
	for piece: TrashPiece in loose.duplicate():
		if piece.state != TrashPiece.State.IN_HOPPER:
			continue
		piece.state = TrashPiece.State.PACKED
		loose.erase(piece)
		add_cargo(piece.pounds)
		moved += piece.pounds
		piece.freeze = true
		piece.collision_layer = 0
		piece.reparent(self, true)
		var wait := clampf((piece.position.z + 1.76) / 1.41, 0.0, 1.0) * time * 0.75
		var squash := piece.create_tween()
		squash.tween_interval(wait)
		squash.tween_property(piece, "position:z", 0.1, maxf(0.15, time - wait))
		squash.parallel().tween_property(piece, "position:y", 2.2, maxf(0.15, time - wait))
		squash.tween_callback(piece.queue_free)
	packing_started.emit(moved)
	sweep.tween_callback(func() -> void: packed.emit())
	sweep.tween_property(_blade, "position:z", -1.76, time * 0.7).set_trans(Tween.TRANS_SINE)
	sweep.tween_callback(func() -> void: packing = false)


func add_cargo(pounds: float) -> void:
	cargo += pounds
	mass += pounds * TrashPiece.LB_TO_KG


## Door up, then a steady stream of trash out of the back. Creep forward to spread it.
func _step_dump(delta: float) -> void:
	var body: Dictionary = config["body"]
	var pushing := input_dump and cargo > 0.0
	door = move_toward(door, 1.0 if pushing else 0.0, delta / float(body["door_time"]))
	_door_node.rotation.x = -smoothstep(0.0, 1.0, door) * 1.9
	if not pushing or door < 0.9:
		return
	hydraulic_demand = 1.0
	_eject_debt += float(body["eject_lb_per_s"]) * delta
	var chunk := minf(float(body["piece_lb"]), cargo)
	if _eject_debt < chunk:
		return
	_eject_debt -= chunk
	cargo = maxf(0.0, cargo - chunk)
	mass -= chunk * TrashPiece.LB_TO_KG
	var kind := _pick_kind()
	var piece := TrashPiece.create(kind, piece_data[kind])
	get_parent().add_child(piece)
	piece.global_transform = global_transform * Transform3D(Basis.from_euler(Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * TAU), Vector3(_rng.randf_range(-0.65, 0.65), _rng.randf_range(1.9, 3.0), 5.75))
	piece.pounds = chunk
	var out := global_basis.z * float(body["push_speed"]) + Vector3(0, _rng.randf_range(-0.3, 0.6), 0)
	piece.throw_into(get_parent(), point_velocity(piece.global_position) + out, Vector3(_rng.randf_range(-3, 3), 0, _rng.randf_range(-2, 2)))
	ejected.emit(piece)


func _pick_kind() -> String:
	var total := 0.0
	for kind: String in eject_mix:
		total += float(eject_mix[kind])
	var roll := _rng.randf() * total
	for kind: String in eject_mix:
		roll -= float(eject_mix[kind])
		if roll <= 0.0:
			return kind
	return "bag"


func _pose() -> void:
	pose_wheels()
	var arm_config: Dictionary = config["arm"]
	_arm_node.rotation.x = arm.angle
	_fork_node.rotation.x = LiftArm.tilt(arm_config, arm.angle) - arm.angle
	_steer_node.basis = _steer_rest * Basis(Vector3.UP, steer_angle * 4.0)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var base := Vector3(1.2 * side, 1.32, -0.62)
		var tip := Vector3(1.2 * side, 1.95, -2.12) + Basis(Vector3.RIGHT, arm.angle) * Vector3(0, 0.30, -0.35)
		var along := Basis(Quaternion(Vector3.UP, (tip - base).normalized()))
		(_rams[i][0] as Node3D).transform = Transform3D(along, base)
		(_rams[i][1] as Node3D).transform = Transform3D(along, tip)

# NET: local-only for now. Solo play (docs/DECISIONS.md D-007, D-008); scoring moves to the
# server when the M0.5 netcode lands.
class_name RouteGame
extends Node3D
## One shift: twelve stops in the city, then the landfill.

const ACTIONS := {
	&"gas": [KEY_W], &"reverse": [KEY_S], &"steer_left": [KEY_A], &"steer_right": [KEY_D],
	&"arm_up": [KEY_UP, KEY_E], &"arm_down": [KEY_DOWN, KEY_Q], &"brake": [KEY_SPACE],
	&"camera": [KEY_C], &"restart": [KEY_R], &"horn": [KEY_H],
	&"dump": [KEY_F], &"unstick": [KEY_T], &"look": [KEY_L], &"crew": [KEY_K],
}
const LOOK_NAMES: Array[String] = ["", "big smooth blocks", "little cubes", "studded bricks"]
const CREW_NAMES: Array[String] = ["noodle-arm goofballs", "junk for heads", "city critters"]
const HEAVY_SOUND := ["tire", "barrel", "crate"]

var data: Dictionary
var truck: FrontLoader
var dumpsters: Array[Dumpster] = []
var roads: RoadMap
var landfill: Landfill
var traffic: Traffic
## Where the arrows lead. Null means the landfill.
var target: Dumpster
var route := PackedVector2Array()
## Weight paid for at the landfill so far.
var delivered := 0.0
var bonus := 0.0
var litter := 0
var clock := 0.0
var finished := false
var driven_by_bot := false

var _camera := ChaseCamera.new()
var _hud := SliceHud.new()
var _sound := SliceSound.new()
var _stage: Node3D
var _arrows := RouteArrows.new()
var _tipped: Array[TrashPiece] = []
var _route_wait := 0.0
var _restart_armed := -1.0
var _was_dumping := false
var _in_hopper := 0.0
var dents := 0
var _served: Dictionary = {}
var _landed: Array[TrashPiece] = []
var _best := 0.0
var _litter_before := 0
var _started := false
var _slow_time := 0.0
var _stuck_time := 0.0
var _detail := 2


func _ready() -> void:
	data = GameData.read("res://data/route.json")
	roads = RoadMap.new(GameData.read("res://data/city.json"))
	_bind_keys()
	add_child(SkyAndSun.new())
	var city := City.new()
	add_child(city)
	city.build(roads)
	landfill = Landfill.new()
	add_child(landfill)
	landfill.build(roads)
	add_child(_arrows)
	add_child(_camera)
	add_child(_hud)
	add_child(_sound)
	_street_crew()
	_hud.map.fit(roads)
	_hud.touch_input.connect(_on_touch)
	_hud.style_picked.connect(_button)
	restart()
	_camera.current = true
	if BlockKit.blocky():
		_hud.set_style("Look %d of 3: %s" % [BlockKit.look, LOOK_NAMES[BlockKit.look]], "Crew %d of 3: %s" % [CrewKit.style + 1, CREW_NAMES[CrewKit.style]])
	if "--bot" in OS.get_cmdline_user_args():
		add_bot()


func add_bot(with_traffic := true) -> RouteBot:
	if not with_traffic:
		traffic.queue_free()
		traffic = null
	var bot := RouteBot.new()
	bot.game = self
	driven_by_bot = true
	add_child(bot)
	return bot


## Trying out styles: the next look or crew, starting the shift over in it.
func _restyle(world: bool) -> void:
	_hud.pop("Changing...", SliceHud.AMBER, 60)
	await get_tree().process_frame
	await get_tree().process_frame
	if world:
		BlockKit.look = (BlockKit.look % 3 + 1) as BlockKit.Look
	else:
		CrewKit.style = ((CrewKit.style + 1) % 3) as CrewKit.Style
	get_tree().reload_current_scene()


## The crew sees you off from the sidewalk by the start.
func _street_crew() -> void:
	if not BlockKit.blocky():
		return
	var start := GameData.vec3(roads.config["start"]["at"])
	for i in 4:
		var member := CrewKit.figure(i as CrewKit.Who)
		member.position = Vector3(start.x + 5.0 + i * 2.3, 0.16, -float(roads.config["road_half"]) - 0.9)
		member.rotation.y = PI / 2 + 0.55
		add_child(member)
		var hop := create_tween().set_loops()
		hop.tween_interval(0.2 + i * 0.13)
		hop.tween_property(member, "position:y", 0.5, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		hop.parallel().tween_property(member, "rotation:z", 0.12 if i % 2 else -0.12, 0.16)
		hop.tween_property(member, "position:y", 0.16, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		hop.parallel().tween_property(member, "rotation:z", 0.0, 0.16)
		hop.tween_interval(0.45)


func _bind_keys() -> void:
	for action: StringName in ACTIONS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.15)
		for key: Key in ACTIONS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
	var pads := {
		&"arm_up": JOY_BUTTON_RIGHT_SHOULDER, &"arm_down": JOY_BUTTON_LEFT_SHOULDER, &"brake": JOY_BUTTON_X,
		&"camera": JOY_BUTTON_Y, &"restart": JOY_BUTTON_START, &"horn": JOY_BUTTON_LEFT_STICK,
		&"dump": JOY_BUTTON_B, &"unstick": JOY_BUTTON_BACK,
	}
	for action: StringName in pads:
		var event := InputEventJoypadButton.new()
		event.button_index = pads[action]
		InputMap.action_add_event(action, event)
	for entry: Array in [[&"gas", JOY_AXIS_TRIGGER_RIGHT, 1.0], [&"reverse", JOY_AXIS_TRIGGER_LEFT, 1.0],
			[&"steer_left", JOY_AXIS_LEFT_X, -1.0], [&"steer_right", JOY_AXIS_LEFT_X, 1.0],
			[&"arm_up", JOY_AXIS_RIGHT_Y, -1.0], [&"arm_down", JOY_AXIS_RIGHT_Y, 1.0]]:
		var event := InputEventJoypadMotion.new()
		event.axis = entry[1]
		event.axis_value = entry[2]
		InputMap.action_add_event(entry[0], event)


func restart() -> void:
	if _stage:
		_stage.queue_free()
		remove_child(_stage)
	_stage = Node3D.new()
	add_child(_stage)
	delivered = 0.0
	bonus = 0.0
	dents = 0
	_tipped.clear()
	_restart_armed = -1.0
	_was_dumping = false
	_in_hopper = 0.0
	litter = 0
	_litter_before = 0
	clock = 0.0
	finished = false
	_started = false
	_served.clear()
	_landed.clear()
	dumpsters.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in roads.spots.size():
		var stop: Dictionary = data["stops"][i].duplicate()
		stop["load"] = data["loads"][stop["load"]]
		var spot := roads.spots[i]
		var dumpster := Dumpster.new()
		dumpster.setup(stop, Transform3D(Basis(Vector3.UP, spot.yaw), Vector3(spot.at.x, 0, spot.at.y)), data["pieces"], rng)
		dumpster.set_meta("spot", spot)
		dumpster.transform = dumpster.home.translated(Vector3(0, 0.02, 0))
		dumpster.add_to_group("dumpsters")
		dumpster.lid_slapped.connect(func(strength: float) -> void: _sound.play("lid", clampf(-16.0 + strength * 3.0, -16.0, -3.0)))
		_stage.add_child(dumpster)
		dumpsters.append(dumpster)
	truck = FrontLoader.new()
	truck.pour = {"fling": data["fling"], "shake_jolt": data["shake_jolt"]}
	truck.piece_data = data["pieces"]
	truck.eject_mix = data["landfill_mix"]
	truck.position = GameData.vec3(roads.config["start"]["at"]) + Vector3(0, 0.02, 0)
	truck.rotation.y = deg_to_rad(roads.config["start"]["yaw"])
	_stage.add_child(truck)
	truck.locked.connect(_on_locked)
	truck.speared.connect(_on_speared)
	truck.unlocked.connect(func() -> void: _sound.play("lock", -9.0, 1.35))
	truck.arm_hit_top.connect(_on_top)
	truck.arm_hit_bottom.connect(_on_bottom)
	truck.set_down.connect(_on_set_down)
	truck.piece_thrown.connect(_on_thrown)
	truck.piece_caught.connect(_on_caught)
	truck.packed.connect(func() -> void: _camera.kick(0.12))
	truck.packing_started.connect(func(moved: float) -> void: _in_hopper = maxf(0.0, _in_hopper - moved))
	truck.ejected.connect(_on_ejected)
	if traffic:
		traffic.queue_free()
	traffic = Traffic.new()
	_stage.add_child(traffic)
	traffic.build(roads)
	traffic.truck = truck
	traffic.dented.connect(_on_dented)
	_camera.truck = truck
	_sound.truck = truck
	_camera.snap()
	_hud.hide_card()
	_hud.capacity = truck.config["body"]["capacity_lb"]
	target = null
	_choose_target()
	_find_route()


func money() -> float:
	return maxf(0.0, delivered * float(data["pay_per_lb"]) + bonus - litter * float(data["litter_fine"]) - dents * float(roads.config["traffic"]["dent_fine"]))


func _on_touch(action: StringName, down: bool) -> void:
	if down:
		Input.action_press(action)
		_button(action)
	else:
		Input.action_release(action)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask != 0:
		_camera.turn((event as InputEventMouseMotion).relative)
	elif event is InputEventScreenDrag:
		_camera.turn((event as InputEventScreenDrag).relative)
	elif event.is_pressed() and not event.is_echo():
		for action: StringName in [&"camera", &"restart", &"horn", &"unstick", &"look", &"crew"]:
			if event.is_action_pressed(action):
				_button(action)


func _button(action: StringName) -> void:
	match action:
		&"camera":
			_camera.on_nose = not _camera.on_nose
		&"restart":
			# Twice in a row, so nobody loses a shift by accident.
			if finished or _restart_armed > 0.0:
				restart()
			else:
				_restart_armed = 3.0
				_hud.pop("Again to start the shift over", SliceHud.AMBER, 40)
		&"unstick":
			unstick()
		&"horn":
			_sound.play("horn", -5.0)
		&"look":
			_restyle(true)
		&"crew":
			_restyle(false)


func _physics_process(delta: float) -> void:
	if not driven_by_bot:
		truck.input_throttle = Input.get_axis(&"reverse", &"gas")
		truck.input_steer = Input.get_axis(&"steer_right", &"steer_left")
		truck.input_lever = Input.get_axis(&"arm_down", &"arm_up")
		truck.input_brake = Input.is_action_pressed(&"brake")
		truck.input_dump = Input.is_action_pressed(&"dump")
	_check_dump()
	if absf(truck.input_throttle) > 0.1:
		_started = true
	if _started and not finished:
		clock += delta
	_check_pieces()


## Slow computer? Drop picture detail once or twice instead of running choppy.
func _watch_speed(delta: float) -> void:
	_slow_time = _slow_time + delta if Engine.get_frames_per_second() < 40.0 else 0.0
	if _slow_time < 4.0 or _detail == 0 or DisplayServer.get_name() == "headless":
		return
	_slow_time = 0.0
	_detail -= 1
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 0.75 if _detail == 1 else 0.55


func _process(delta: float) -> void:
	_watch_speed(delta)
	_watch_stuck(delta)
	_hud.pounds = truck.cargo + _in_hopper
	_hud.dollars = money()
	_hud.show_aim(truck.aim if truck.held == null else null)
	_guide()
	_restart_armed -= delta
	_route_wait -= delta
	if _route_wait <= 0.0:
		_route_wait = 0.2
		_find_route()


## Only say something is stuck once nothing else has fallen for a moment.
func _watch_stuck(delta: float) -> void:
	var stuck := truck.held != null and truck.arm.angle > 1.9 and not truck.held.pieces.is_empty() \
			and truck.held.pieces.all(func(p: TrashPiece) -> bool: return p.stuck)
	_stuck_time = _stuck_time + delta if stuck else 0.0


## Put the truck back on its wheels in the middle of the nearest street.
func unstick() -> void:
	if truck.held:
		return
	var here := Vector2(truck.global_position.x, truck.global_position.z)
	var street := roads.nearest_street(here)
	var a := roads.point_at(street.a)
	var b := roads.point_at(street.b)
	var way := (b - a).normalized()
	if not street.one_way and way.dot(Vector2(-truck.global_basis.z.x, -truck.global_basis.z.z)) < 0.0:
		way = -way
	var at := Geometry2D.get_closest_point_to_segment(here, a, b)
	truck.global_transform = Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y)), Vector3(at.x, 0.05, at.y))
	truck.linear_velocity = Vector3.ZERO
	truck.angular_velocity = Vector3.ZERO
	_camera.snap()
	_find_route()


func in_tip_zone() -> bool:
	var zone: Dictionary = roads.config["landfill"]
	var off := Vector2(truck.global_position.x, truck.global_position.z) - RoadMap.vec2(zone["tip_center"])
	return absf(off.x) < float(zone["tip_half"][0]) and absf(off.y) < float(zone["tip_half"][1])


## Dumping only works in the marked zone, going slowly, with the forks down.
func _check_dump() -> void:
	if truck.input_dump and not (in_tip_zone() and absf(truck.forward_speed) < float(truck.config["body"]["max_speed"]) and truck.held == null):
		truck.input_dump = false
	var dumping := truck.input_dump and truck.cargo > 0.0
	if dumping and not _was_dumping:
		_sound.play("clunk", -2.0, 0.8)
	_was_dumping = dumping


func _on_ejected(piece: TrashPiece) -> void:
	piece.state = TrashPiece.State.TIPPED
	delivered += piece.pounds
	_tipped.append(piece)
	_camera.kick(0.1)
	if _tipped.size() % 4 == 0:
		_sound.play(["bag", "junk", "crunch"][_tipped.size() / 4 % 3], -9.0, 0.85)
	if _tipped.size() % 9 == 0:
		_puff(piece.global_position, 8, 1.6)
	# Old trash settles for good, and the oldest makes room.
	if _tipped.size() > 45:
		_tipped[_tipped.size() - 46].freeze = true
	if _tipped.size() > 150:
		(_tipped.pop_front() as TrashPiece).queue_free()
	if truck.cargo <= 0.0:
		_sound.play("cash", -4.0)
		_hud.pop("LOAD DUMPED", SliceHud.GREEN, 60)
		_choose_target()
		if _served.size() == dumpsters.size():
			_finish()


func _on_dented(_car: RigidBody3D) -> void:
	dents += 1
	_sound.play("junk", -2.0, 0.7)
	_camera.kick(0.5)
	_hud.pop("Car dented!  -$%d" % roads.config["traffic"]["dent_fine"], SliceHud.RED, 44)


## Nearest stop by road, or the landfill once the truck is full or the stops are done.
func _choose_target() -> void:
	target = null
	if truck.cargo >= float(truck.config["body"]["capacity_lb"]):
		return
	var here := Vector2(truck.global_position.x, truck.global_position.z)
	var heading := Vector2(-truck.global_basis.z.x, -truck.global_basis.z.z).normalized()
	var best := INF
	for dumpster in dumpsters:
		if _served.has(dumpster):
			continue
		var far := RoadMap.length(roads.route_to_spot(here, heading, dumpster.get_meta("spot")))
		if far > 0.0 and far < best:
			best = far
			target = dumpster


func _find_route() -> void:
	var here := Vector2(truck.global_position.x, truck.global_position.z)
	var heading := Vector2(-truck.global_basis.z.x, -truck.global_basis.z.z).normalized()
	if target:
		route = roads.route_to_spot(here, heading, target.get_meta("spot"))
	elif finished or (in_tip_zone() and truck.cargo <= 0.0):
		route = PackedVector2Array()
	else:
		route = roads.route_to_tip(here, heading)
	_arrows.show_route(route if truck.held == null else PackedVector2Array())
	var map := _hud.map
	map.route = route
	map.truck_at = here
	map.truck_yaw = truck.global_rotation.y
	map.stops.clear()
	for dumpster in dumpsters:
		if not _served.has(dumpster):
			map.stops.append(Vector2(dumpster.home.origin.x, dumpster.home.origin.z))
		dumpster.show_load(dumpster.global_position.distance_to(truck.global_position) < 45.0)
	map.cars.clear()
	if traffic:
		for car in traffic.cars:
			map.cars.append(Vector2(car.body.global_position.x, car.body.global_position.z))
	map.queue_redraw()
	var scale_z: float = roads.config["landfill"]["scale_z"]
	if absf(here.y - scale_z) < 9.0:
		landfill.show_weight(truck.mass / TrashPiece.LB_TO_KG)


## One plain instruction at a time.
func _guide() -> void:
	var left := dumpsters.size() - _served.size()
	_hud.set_stop("Next: %s   (%d left)" % [target.stop_name, left] if target else ("Next: Landfill" if not finished else ""))
	if finished:
		_hud.set_tip("")
	elif truck.held:
		if truck.held.pieces.is_empty():
			_hud.set_tip("Empty! Bring it down  (hold DOWN)", SliceHud.GREEN)
		elif _stuck_time > 1.2:
			_hud.set_tip("Something's stuck. Shake it!  (tap DOWN and UP)", SliceHud.AMBER)
		else:
			_hud.set_tip("Locked on! Hold UP to throw it over the cab" if truck.arm.angle < 0.1 else "Hold UP to throw it over the cab", SliceHud.GREEN if truck.arm.angle < 0.1 else Color.WHITE)
	elif target == null and in_tip_zone() and truck.cargo > 0.0:
		if _was_dumping:
			_hud.set_tip("Dumping! Roll forward slowly", SliceHud.GREEN)
		elif absf(truck.forward_speed) > float(truck.config["body"]["max_speed"]):
			_hud.set_tip("Slow down to dump", SliceHud.AMBER)
		else:
			_hud.set_tip("Hold DUMP to push the load out" if DisplayServer.is_touchscreen_available() else "Hold F to push the load out", SliceHud.GREEN)
	elif truck.aim.dumpster and not _served.has(truck.aim.dumpster) and truck.aim.gap < 11.0:
		if truck.arm.angle > 0.05 and truck.aim.gap < 5.0:
			_hud.set_tip("Forks all the way down first  (hold DOWN)", SliceHud.AMBER)
		elif truck.aim.ready:
			_hud.set_tip("Speared! Now hold UP", SliceHud.GREEN)
		elif truck.aim.straight:
			_hud.set_tip("Lined up. Drive in slow", SliceHud.GREEN)
		elif truck.aim.gap < 2.0:
			_hud.set_tip("Crooked. Back up and line up the forks", SliceHud.RED)
		else:
			_hud.set_tip("Line your forks up with the pockets", SliceHud.AMBER)
	elif truck.aim.dumpster and _served.has(truck.aim.dumpster) and truck.aim.gap < 2.0:
		_hud.set_tip("Back up, then steer around it")
	elif target:
		_hud.set_tip("Follow the arrows to %s" % target.stop_name)
	else:
		_hud.set_tip("All stops done! Take the load to the landfill" if left == 0 else "Truck full! Take the load to the landfill", SliceHud.GREEN)


func _on_speared(dumpster: Dumpster) -> void:
	_sound.play("clunk", -3.0)
	_camera.kick(0.22)
	_puff(dumpster.global_position + Vector3(0, 0.2, 0), 10, 0.8)


func _on_locked(dumpster: Dumpster, strength: float) -> void:
	_sound.play("lock", -1.0 + strength * 2.0)
	_camera.kick(0.3 + strength * 0.35)
	_hud.pop("CLUNK!", SliceHud.AMBER, 60)
	for side: float in [-1.0, 1.0]:
		_sparks(dumpster.global_transform * Vector3(side * 1.05, 0.8, -0.3), side * truck.global_basis.x)
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, 0.4, 0.5 + strength * 0.5, 0.18)


func _sparks(at: Vector3, way: Vector3) -> void:
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = 14
	burst.lifetime = 0.45
	burst.direction = way + Vector3(0, 0.7, 0)
	burst.spread = 50.0
	burst.initial_velocity_min = 2.0
	burst.initial_velocity_max = 5.5
	burst.scale_amount_min = 0.5
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.07
	cube.material = ArtKit.flat(Color(1.0, 0.7, 0.15), 0.4, 0.0, 2.0)
	burst.mesh = cube
	burst.position = at
	add_child(burst)
	burst.emitting = true
	burst.finished.connect(burst.queue_free)


func _on_top(strength: float) -> void:
	_sound.play("clang", clampf(-14.0 + strength * 11.0, -14.0, 0.0), 1.0)
	_camera.kick(clampf(strength * 0.55, 0.1, 0.75))


func _on_bottom(strength: float, dumpster: Dumpster) -> void:
	var loud := clampf(-16.0 + strength * 10.0, -16.0, 1.0)
	_sound.play("slam" if dumpster else "clunk", loud)
	_camera.kick(clampf(strength * (0.6 if dumpster else 0.25), 0.05, 0.9))
	if dumpster and strength > 0.6:
		_puff(dumpster.global_position, int(20 * strength), 2.4 * strength)


func _on_thrown(piece: TrashPiece) -> void:
	_landed.append(piece)
	if piece.stuck:
		_sound.play("junk", -9.0, 1.2)


## Impact sounds for pieces still in the air.
func _check_pieces() -> void:
	for piece: TrashPiece in _landed.duplicate():
		if not is_instance_valid(piece):
			_landed.erase(piece)
		elif piece.get_contact_count() > 0:
			_landed.erase(piece)
			_sound.play("junk" if piece.kind in HEAVY_SOUND else "bag", -12.0 + piece.pounds / 25.0, 1.25 - piece.pounds / 260.0)
			if piece.pounds > 100.0:
				_camera.kick(0.3)
	for piece in truck.loose:
		if piece.state == TrashPiece.State.LITTER and not piece.has_meta("fined"):
			piece.set_meta("fined", true)
			litter += 1
			_hud.pop("Missed! -$%d" % data["litter_fine"], SliceHud.RED, 34)


func _on_caught(piece: TrashPiece) -> void:
	_in_hopper += piece.pounds
	if piece.pounds > 100.0:
		_hud.pop("%s!  +%d lb" % [piece.kind.to_upper(), roundi(piece.pounds)], SliceHud.AMBER, 48)


func _on_set_down(dumpster: Dumpster) -> void:
	if truck.loose.any(func(p: TrashPiece) -> bool: return p.state == TrashPiece.State.PACKED) or truck.packing:
		_sound.play("crunch", -7.0)
	if _served.has(dumpster) or not dumpster.pieces.is_empty():
		return
	_served[dumpster] = true
	_sound.play("cash", -6.0)
	var spilled := litter - _litter_before
	_litter_before = litter
	if spilled == 0:
		bonus += float(data["clean_bonus"])
		_hud.pop("CLEAN THROW  +$%d" % data["clean_bonus"], SliceHud.GREEN, 56)
	if dumpster.distance_from_home() < float(data["square_distance"]) and dumpster.yaw_from_home() < float(data["square_yaw"]):
		bonus += float(data["square_bonus"])
		_hud.pop("PUT BACK SQUARE  +$%d" % data["square_bonus"], SliceHud.AMBER, 44)
	_choose_target()


func _finish() -> void:
	finished = true
	var record := money() > _best
	_best = maxf(_best, money())
	await get_tree().create_timer(1.8).timeout
	if not finished:
		return
	_sound.play("fanfare", -4.0)
	var again := "tap AGAIN" if DisplayServer.is_touchscreen_available() else "press R"
	_hud.show_card("SHIFT DONE\n\n%s lb hauled in %d:%02d\n%d pieces on the ground, %d cars dented\nYou made $%d%s\n\nWant another shift? %s" % [
		SliceHud._commas(roundi(delivered)), int(clock) / 60, int(clock) % 60, litter, dents, roundi(money()),
		"  (best yet)" if record else "  (best $%d)" % roundi(_best), again])


func _puff(at: Vector3, amount: int, reach: float) -> void:
	var dust := CPUParticles3D.new()
	dust.one_shot = true
	dust.explosiveness = 0.95
	dust.amount = maxi(4, amount)
	dust.lifetime = 1.1
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(0.9, 0.05, 0.8)
	dust.direction = Vector3.UP
	dust.spread = 85.0
	dust.initial_velocity_min = reach * 0.5
	dust.initial_velocity_max = reach * 1.3
	dust.gravity = Vector3(0, 0.3, 0)
	dust.damping_min = 1.5
	dust.damping_max = 3.0
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.62, 0.57, 0.5, 0.4), Color(0.62, 0.57, 0.5, 0.0)])
	dust.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 0.9)
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _soft_dot()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = material
	dust.mesh = quad
	dust.position = at
	add_child(dust)
	dust.emitting = true
	dust.finished.connect(dust.queue_free)


static var _dot: GradientTexture2D

static func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(0.5, 0.0)
		_dot.width = 64
		_dot.height = 64
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		_dot.gradient = gradient
	return _dot

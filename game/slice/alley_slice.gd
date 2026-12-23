# NET: local-only for now. Solo feel test (docs/DECISIONS.md D-007); scoring moves to the
# server when the M0.5 netcode lands.
class_name AlleySlice
extends Node3D
## First playable: one front loader, one alley, three dumpsters.

const ACTIONS := {
	&"gas": [KEY_W], &"reverse": [KEY_S], &"steer_left": [KEY_A], &"steer_right": [KEY_D],
	&"arm_up": [KEY_UP, KEY_E], &"arm_down": [KEY_DOWN, KEY_Q], &"brake": [KEY_SPACE],
	&"camera": [KEY_C], &"restart": [KEY_R], &"horn": [KEY_H],
}
const HEAVY_SOUND := ["tire", "barrel", "crate"]

var data: Dictionary
var truck: FrontLoader
var dumpsters: Array[Dumpster] = []
var pounds := 0.0
var bonus := 0.0
var litter := 0
var clock := 0.0
var finished := false
var driven_by_bot := false

var _camera := ChaseCamera.new()
var _hud := SliceHud.new()
var _sound := SliceSound.new()
var _stage: Node3D
var _served: Dictionary = {}
var _landed: Array[TrashPiece] = []
var _best := 0.0
var _litter_before := 0
var _started := false
var _slow_time := 0.0
var _stuck_time := 0.0
var _detail := 2


func _ready() -> void:
	data = GameData.read("res://data/alley.json")
	_bind_keys()
	var alley := Alley.new()
	add_child(alley)
	alley.build(data["half_width"])
	add_child(_camera)
	add_child(_hud)
	add_child(_sound)
	_camera.room = data["half_width"]
	_hud.touch_input.connect(_on_touch)
	restart()
	_camera.current = true
	if "--bot" in OS.get_cmdline_user_args():
		add_bot()


func add_bot() -> AlleyBot:
	var bot := AlleyBot.new()
	bot.game = self
	driven_by_bot = true
	add_child(bot)
	return bot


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
	pounds = 0.0
	bonus = 0.0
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
	for stop: Dictionary in data["stops"]:
		var dumpster := Dumpster.new()
		dumpster.setup(stop, data["pieces"], rng)
		dumpster.transform = dumpster.home.translated(Vector3(0, 0.02, 0))
		dumpster.add_to_group("dumpsters")
		dumpster.lid_slapped.connect(func(strength: float) -> void: _sound.play("lid", clampf(-16.0 + strength * 3.0, -16.0, -3.0)))
		_stage.add_child(dumpster)
		dumpsters.append(dumpster)
	truck = FrontLoader.new()
	truck.pour = {"fling": data["fling"], "shake_jolt": data["shake_jolt"]}
	truck.position = GameData.vec3(data["start"]) + Vector3(0, 0.02, 0)
	_stage.add_child(truck)
	truck.speared.connect(_on_speared)
	truck.arm_hit_top.connect(_on_top)
	truck.arm_hit_bottom.connect(_on_bottom)
	truck.set_down.connect(_on_set_down)
	truck.piece_thrown.connect(_on_thrown)
	truck.piece_caught.connect(_on_caught)
	truck.packed.connect(func() -> void: _camera.kick(0.12))
	_camera.truck = truck
	_sound.truck = truck
	_camera.snap()
	_hud.hide_card()


func money() -> float:
	return maxf(0.0, pounds * float(data["pay_per_lb"]) + bonus - litter * float(data["litter_fine"]))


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
		for action: StringName in [&"camera", &"restart", &"horn"]:
			if event.is_action_pressed(action):
				_button(action)


func _button(action: StringName) -> void:
	match action:
		&"camera":
			_camera.on_nose = not _camera.on_nose
		&"restart":
			restart()
		&"horn":
			_sound.play("horn", -5.0)


func _physics_process(delta: float) -> void:
	if not driven_by_bot:
		truck.input_throttle = Input.get_axis(&"reverse", &"gas")
		truck.input_steer = Input.get_axis(&"steer_right", &"steer_left")
		truck.input_lever = Input.get_axis(&"arm_down", &"arm_up")
		truck.input_brake = Input.is_action_pressed(&"brake")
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
	_hud.pounds = pounds
	_hud.dollars = money()
	_hud.show_aim(truck.aim if truck.held == null else null)
	_guide()


## One plain instruction at a time.
## Only say something is stuck once nothing else has fallen for a moment.
func _watch_stuck(delta: float) -> void:
	var stuck := truck.held != null and truck.arm.angle > 1.9 and not truck.held.pieces.is_empty() \
			and truck.held.pieces.all(func(p: TrashPiece) -> bool: return p.stuck)
	_stuck_time = _stuck_time + delta if stuck else 0.0


func _guide() -> void:
	var next: Dumpster = null
	for dumpster in dumpsters:
		if not _served.has(dumpster):
			next = dumpster
			break
	_hud.set_stop("Next: %s" % next.stop_name if next else "Alley clear!")
	if finished:
		_hud.set_tip("")
	elif truck.held:
		if truck.held.pieces.is_empty():
			_hud.set_tip("Empty! Bring it down  (hold DOWN)", SliceHud.GREEN)
		elif _stuck_time > 1.2:
			_hud.set_tip("Something's stuck. Shake it!  (tap DOWN and UP)", SliceHud.AMBER)
		else:
			_hud.set_tip("Hold UP to throw it over the cab")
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
	else:
		_hud.set_tip("Drive up to %s" % next.stop_name if next else "")


func _on_speared(dumpster: Dumpster) -> void:
	_sound.play("clunk", -3.0)
	_camera.kick(0.22)
	_puff(dumpster.global_position + Vector3(0, 0.2, 0), 10, 0.8)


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
	pounds += piece.pounds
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
	if _served.size() == dumpsters.size():
		_finish()


func _finish() -> void:
	finished = true
	var record := money() > _best
	_best = maxf(_best, money())
	await get_tree().create_timer(1.8).timeout
	if not finished:
		return
	_sound.play("fanfare", -4.0)
	var again := "tap AGAIN" if DisplayServer.is_touchscreen_available() else "press R"
	_hud.show_card("ALLEY CLEAR\n\n%s lb of trash in %d:%02d\n%d pieces on the ground\nYou made $%d%s\n\nWant another go? %s" % [
		SliceHud._commas(roundi(pounds)), int(clock) / 60, int(clock) % 60, litter, roundi(money()),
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

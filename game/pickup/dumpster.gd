# NET: server-auth
class_name Dumpster
extends RigidBody3D
## A dumpster with fork pockets, two swinging lids and a load of trash pieces.

const GRAVITY := 9.8
const LID_LENGTH := 1.0
const EMPTY_KG := 280.0

var stop_name := ""
var home := Transform3D.IDENTITY
var pieces: Array[TrashPiece] = []
var held := false
var emptied := false
var lid_angle := 0.0
var lid_speed := 0.0
var _lids: Array[Node3D] = []
var _tilt_before := 0.0

signal lid_slapped(strength: float)


func setup(stop: Dictionary, place: Transform3D, piece_data: Dictionary, rng: RandomNumberGenerator) -> void:
	stop_name = stop["name"]
	var tint: Array = stop["color"]
	var visual := BlockKit.model("dumpster", {"dump": Color(tint[0], tint[1], tint[2])})
	add_child(visual)
	_lids = [visual.find_child("LidL", true, false), visual.find_child("LidR", true, false)]
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 8
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.45, 0)
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	_add_box(Vector3(1.66, 1.4, 1.36), Vector3(0, 0.7, 0.02))
	for side: float in [-1.0, 1.0]:
		_add_box(Vector3(0.18, 0.2, 1.2), Vector3(side * 0.93, 0.78, 0.02))
	var surface := PhysicsMaterial.new()
	surface.friction = 0.75
	physics_material_override = surface
	_fill(stop, piece_data, rng)
	mass = EMPTY_KG + load_kg()
	home = place


func _add_box(size: Vector3, at: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	add_child(shape)


func _fill(stop: Dictionary, piece_data: Dictionary, rng: RandomNumberGenerator) -> void:
	var kinds: Array[String] = []
	for kind: String in stop["load"]:
		for i in int(stop["load"][kind]):
			kinds.append(kind)
	# Big things first so they end up at the bottom.
	kinds.sort_custom(func(a: String, b: String) -> bool: return piece_data[a]["lb"] > piece_data[b]["lb"])
	var total := kinds.size()
	for i in total:
		var piece := TrashPiece.create(kinds[i], piece_data[kinds[i]])
		var height := float(i) / maxf(1.0, total - 1.0)
		add_child(piece)
		var big: bool = piece.pounds > 100.0
		if big:
			piece.position = Vector3(0, 0.55 + 0.25 * (i % 2), 0.0)
			piece.rotation = Vector3(0, PI if i % 2 else 0.0, 0)
		else:
			piece.position = Vector3(rng.randf_range(-0.52, 0.52), lerpf(0.35, 1.12, height), rng.randf_range(-0.36, 0.38))
			piece.rotation = Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
		piece.stuck = not big and rng.randf() < float(stop["stuck"])
		piece.release_tilt = lerpf(2.3, 1.75, height) + rng.randf_range(-0.08, 0.08)
		piece.pour_delay = lerpf(0.4, 0.0, height) + rng.randf_range(0.0, 0.15)
		pieces.append(piece)


func load_kg() -> float:
	var total := 0.0
	for piece in pieces:
		total += piece.mass
	return total


func load_pounds() -> float:
	return load_kg() / TrashPiece.LB_TO_KG


func remove_piece(piece: TrashPiece) -> void:
	pieces.erase(piece)
	mass = EMPTY_KG + load_kg()


## Trash under closed lids is only worth drawing up close.
func show_load(on: bool) -> void:
	for piece in pieces:
		piece.visible = on


## Lids are loose flaps: gravity swings them, and jolts throw them open.
func swing_lids(delta: float, kick := 0.0) -> void:
	var tilt := global_basis.get_euler().x
	if held:
		tilt = (global_basis.y).signed_angle_to(Vector3.UP, -global_basis.x)
	var tilt_speed := clampf(wrapf(tilt - _tilt_before, -PI, PI) / delta, -4.0, 4.0)
	_tilt_before = tilt
	lid_speed += (-GRAVITY / LID_LENGTH * 1.6 * cos(lid_angle - tilt) - lid_speed * 0.9 - tilt_speed * 0.6) * delta + kick
	lid_angle += lid_speed * delta
	if lid_angle <= 0.0:
		lid_angle = 0.0
		if lid_speed < -1.2:
			lid_slapped.emit(-lid_speed)
		lid_speed = -lid_speed * 0.32 if lid_speed < -0.6 else 0.0
	elif lid_angle > 2.7:
		lid_angle = 2.7
		lid_speed = -lid_speed * 0.3
	for i in _lids.size():
		_lids[i].rotation.x = -lid_angle * (1.0 if i == 0 else 0.94)


func distance_from_home() -> float:
	var offset := global_position - home.origin
	return Vector2(offset.x, offset.z).length()


func yaw_from_home() -> float:
	return absf(wrapf(global_rotation.y - home.basis.get_euler().y, -PI, PI))

# NET: local-only
class_name ChaseCamera
extends Camera3D
## Follows the truck, slides to the open side when you line up a dumpster, and swings
## wide during the lift so you can watch it go over the cab. C lines up from the truck's nose instead.

var truck: FrontLoader
## The wide lift view is kept this far from walls.
var margin := 0.7
var on_nose := false
var shake := 0.0
var _look := Vector3.ZERO
var _drag := Vector2.ZERO
var _drag_age := 9.0
var _noise := FastNoiseLite.new()
var _clock := 0.0
var _side := -1.0


func _ready() -> void:
	near = 0.08
	far = 520.0
	fov = 65.0
	_noise.frequency = 1.0


func snap() -> void:
	var wanted := _wanted()
	position = wanted[0]
	_look = wanted[1]


func kick(amount: float) -> void:
	shake = minf(1.0, shake + amount)


func turn(by: Vector2) -> void:
	_drag += by * 0.005
	_drag = Vector2(clampf(_drag.x, -2.6, 2.6), clampf(_drag.y, -0.5, 0.5))
	_drag_age = 0.0


func _wanted() -> Array:
	var frame := truck.global_transform
	var open_left := _room(-frame.basis.x)
	var open_right := _room(frame.basis.x)
	# Film from the side with more space, but don't swap sides in the middle of a lift.
	if absf(open_left - open_right) > 1.5 and truck.held == null:
		_side = -1.0 if open_left > open_right else 1.0
	var side := _side
	var lift := smoothstep(0.08, 0.7, truck.arm.angle) if truck.held else 0.0
	var near_dumpster := 0.0
	if truck.held:
		near_dumpster = 1.0
	elif truck.aim.dumpster and absf(truck.aim.lateral) < 2.5:
		near_dumpster = 1.0 - smoothstep(6.0, 11.0, truck.aim.gap)
	var follow := Vector3(0, 6.2, 13.5)
	if truck.door > 0.05:
		# Watch the load come out of the back.
		follow = Vector3(side * 8.5, 4.6, 12.5)
	var follow_look := Vector3(0, 1.6, -6.0) if truck.door <= 0.05 else Vector3(0, 1.4, 4.5)
	var line_up := Vector3(side * 4.4, 4.5, -2.4)
	var line_up_look := Vector3(side * 0.2, 0.6, -7.4)
	var wide := Vector3(side * 7.4, 4.4, -5.0)
	var wide_look := Vector3(0, 3.7, -2.4)
	var from := follow.lerp(line_up, near_dumpster).lerp(wide, lift)
	var to := follow_look.lerp(line_up_look, near_dumpster).lerp(wide_look, lift)
	if _drag != Vector2.ZERO:
		from = to + (from - to).rotated(Vector3.UP, -_drag.x)
		from.y = maxf(1.0, from.y + _drag.y * 8.0)
	var world_from := frame * from
	# Slide in from side walls first, so the view keeps its distance along the truck.
	var across := (world_from - truck.global_position).dot(frame.basis.x)
	var space := (open_right if across > 0.0 else open_left) - margin
	if absf(across) > space:
		world_from -= frame.basis.x * (across - signf(across) * maxf(0.5, space))
	var target := truck.global_position + Vector3(0, 3.4, 0)
	var hit := _ray(target, world_from)
	if not hit.is_empty():
		world_from = (hit["position"] as Vector3) + (target - world_from).normalized() * margin
	world_from.y = maxf(world_from.y, 0.8)
	return [world_from, frame * to]


## Free space beside the truck, up to 9 metres.
func _room(way: Vector3) -> float:
	var from := truck.global_transform * Vector3(0, 0, -4.0) + Vector3(0, 3.0, 0)
	var flat := Vector3(way.x, 0, way.z).normalized()
	var hit := _ray(from, from + flat * 9.0)
	return 9.0 if hit.is_empty() else from.distance_to(hit["position"])


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


func _process(delta: float) -> void:
	if truck == null:
		return
	_clock += delta
	_drag_age += delta
	if _drag_age > 1.5:
		_drag = _drag.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * delta))
		if _drag.length() < 0.01:
			_drag = Vector2.ZERO
	shake = maxf(0.0, shake - delta * 1.9)
	var rattle := shake * shake
	var jitter := Vector3(_noise.get_noise_2d(_clock * 28.0, 0.0), _noise.get_noise_2d(_clock * 28.0, 50.0), _noise.get_noise_2d(_clock * 28.0, 99.0))
	if on_nose and truck.arm.angle < 0.3:
		# Just ahead of the windshield, to line up the forks. The lift itself uses the wide view.
		var frame := truck.global_transform
		global_transform = frame * Transform3D(Basis(Vector3.UP, -_drag.x) * Basis(Vector3.RIGHT, -0.42 - _drag.y), Vector3(0.0, 2.75, -5.25))
		_look = frame * Vector3(0.0, 0.6, -10.0)
		fov = 85.0
	else:
		var wanted := _wanted()
		var ease := 1.0 - exp(-3.2 * delta)
		position = position.lerp(wanted[0], ease)
		_look = _look.lerp(wanted[1], 1.0 - exp(-5.0 * delta))
		if position.distance_to(_look) > 0.1:
			look_at(_look)
		fov = lerpf(fov, 65.0 + truck.engine_load * 4.0, ease)
	position += jitter * rattle * 0.5
	rotate_object_local(Vector3.FORWARD, jitter.x * rattle * 0.08)
	rotate_object_local(Vector3.RIGHT, jitter.y * rattle * 0.06)

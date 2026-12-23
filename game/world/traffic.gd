# NET: server-auth (clients only see the positions)
class_name Traffic
extends Node3D
## Cars that lap the blocks in the right-hand lane. They stop for the truck and for each
## other. Hit one and it becomes a loose body you can shove aside.

signal dented(car: RigidBody3D)

class Car:
	extends RefCounted
	var body: RigidBody3D
	var loop: Curve2D
	var at := 0.0
	var speed := 0.0
	var stuck := 0.0
	var hit_time := -1.0

const COLORS: Array[Color] = [Color(0.7, 0.7, 0.72), Color(0.45, 0.05, 0.05), Color(0.08, 0.16, 0.36), Color(0.06, 0.06, 0.07), Color(0.8, 0.62, 0.1), Color(0.14, 0.3, 0.2)]

var truck: FrontLoader
var cars: Array[Car] = []
var _config: Dictionary


func build(roads: RoadMap) -> void:
	_config = roads.config["traffic"]
	var loops: Array[Curve2D] = []
	var avenues: Array = roads.config["avenues"]
	var rows: Array = roads.config["streets"]
	var lane: float = roads.config["lane"]
	for i in avenues.size() - 1:
		for j in rows.size() - 1:
			loops.append(_loop(Rect2(float(avenues[i]) + lane, float(rows[j + 1]) + lane, float(avenues[i + 1]) - float(avenues[i]) - lane * 2, float(rows[j]) - float(rows[j + 1]) - lane * 2)))
	for i in int(_config["cars"]):
		var car := Car.new()
		car.loop = loops[i % loops.size()]
		car.at = fposmod(70.0 + i * 137.0, car.loop.get_baked_length())
		car.body = _body(["sedan", "suv", "pickup"][i % 3], COLORS[i % COLORS.size()])
		add_child(car.body)
		cars.append(car)
		_place(car)


## Clockwise seen from above, so the block stays on the driver's right.
func _loop(box: Rect2) -> Curve2D:
	var curve := Curve2D.new()
	curve.bake_interval = 1.0
	var r := 5.0
	var k := r * 0.55
	var a := box.position
	var b := box.end
	curve.add_point(Vector2(a.x + r, a.y), Vector2(-k, 0), Vector2.ZERO)
	curve.add_point(Vector2(b.x - r, a.y), Vector2.ZERO, Vector2(k, 0))
	curve.add_point(Vector2(b.x, a.y + r), Vector2(0, -k), Vector2.ZERO)
	curve.add_point(Vector2(b.x, b.y - r), Vector2.ZERO, Vector2(0, k))
	curve.add_point(Vector2(b.x - r, b.y), Vector2(k, 0), Vector2.ZERO)
	curve.add_point(Vector2(a.x + r, b.y), Vector2.ZERO, Vector2(-k, 0))
	curve.add_point(Vector2(a.x, b.y - r), Vector2(0, k), Vector2.ZERO)
	curve.add_point(Vector2(a.x, a.y + r), Vector2.ZERO, Vector2(0, -k))
	curve.add_point(Vector2(a.x + r, a.y), Vector2(-k, 0), Vector2.ZERO)
	return curve


func _body(kind: String, color: Color) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.mass = 1500.0
	body.collision_layer = 1 << 4
	body.collision_mask = 1 | 2
	body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	body.freeze = true
	var visual := ArtKit.model(kind, {"paint": color, "dirt": 0.15, "lamp": 0.8})
	for mesh in ArtKit.meshes(visual):
		mesh.visibility_range_end = 150.0
	body.add_child(visual)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.85, 1.2, 4.5)
	shape.shape = box
	shape.position.y = 0.85
	body.add_child(shape)
	return body


func _place(car: Car) -> void:
	var spot := car.loop.sample_baked(car.at)
	var ahead := car.loop.sample_baked(fposmod(car.at + 1.5, car.loop.get_baked_length()))
	var way := (ahead - spot).normalized()
	car.body.global_transform = Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y)), Vector3(spot.x, 0, spot.y))


func _physics_process(delta: float) -> void:
	if truck == null:
		return
	for car in cars:
		if car.hit_time >= 0.0:
			car.hit_time += delta
			# Once nobody is near, the driver sorts it out and carries on.
			if car.hit_time > 8.0 and car.body.global_position.distance_to(truck.global_position) > 60.0:
				car.hit_time = -1.0
				car.body.freeze = true
				_place(car)
			continue
		if _touching(car):
			car.hit_time = 0.0
			car.speed = 0.0
			car.body.freeze = false
			car.body.linear_velocity = truck.linear_velocity * 0.7
			dented.emit(car.body)
			continue
		var clear := _clear_ahead(car)
		car.stuck = 0.0 if clear else car.stuck + delta
		car.speed = move_toward(car.speed, float(_config["speed"]) if clear else 0.0, (3.0 if clear else 9.0) * delta)
		if car.speed > 0.01:
			car.at = fposmod(car.at + car.speed * delta, car.loop.get_baked_length())
			_place(car)


## True when the moving truck's box is about to meet the car.
func _touching(car: Car) -> bool:
	if truck.linear_velocity.length() < 0.6 or car.body.global_position.distance_to(truck.global_position) > 9.5:
		return false
	var inverse := truck.global_transform.affine_inverse() * car.body.global_transform
	for corner: Vector3 in [Vector3(0.95, 0, 2.3), Vector3(-0.95, 0, 2.3), Vector3(0.95, 0, -2.3), Vector3(-0.95, 0, -2.3), Vector3(0.95, 0, 0), Vector3(-0.95, 0, 0)]:
		var local := inverse * corner
		if absf(local.x) < 1.6 and local.z > -7.0 and local.z < 5.6:
			return true
	return false


func _clear_ahead(car: Car) -> bool:
	var frame := car.body.global_transform.affine_inverse()
	var gap: float = _config["gap"]
	for z: float in [-6.0, -3.0, 0.0, 2.5, 5.0]:
		var local := frame * (truck.global_transform * Vector3(0, 0, z))
		if local.z < 0.0 and local.z > -gap - 1.0 and absf(local.x) < 2.9:
			return false
	# After a long wait, squeeze past other cars so nothing locks up for good.
	if car.stuck > 5.0:
		return true
	for other in cars:
		if other == car or other.body.global_position.distance_squared_to(car.body.global_position) > gap * gap * 1.4:
			continue
		var local := frame * other.body.global_position
		if local.z < -1.0 and absf(local.x) < 2.2:
			return false
	return true

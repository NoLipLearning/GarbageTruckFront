# NET: owner-auth (driver)
class_name VehicleCore
extends RigidBody3D
## Shared truck physics: raycast springs, simple tyre grip, engine and brakes.
## All numbers come from a JSON file in data/ (see data/front_loader.json).

const WORLD_MASK := 1

## Driver inputs, -1..1. Whoever drives sets these; nothing here reads the keyboard.
var input_throttle := 0.0
var input_steer := 0.0
var input_brake := false

var config: Dictionary = {}
var wheels: Array[Wheel] = []
var throttle := 0.0
var steer_angle := 0.0
var forward_speed := 0.0
## 0 idle .. 1 flat out. Drives the engine sound and hydraulic speed.
var engine_load := 0.0
## Extra engine demand from hydraulics, 0..1.
var hydraulic_demand := 0.0


class Wheel:
	extends RefCounted
	var at: Vector3
	var steers: bool
	var drives: bool
	var node: Node3D
	var node_rest: Vector3
	var length := 0.0
	var spin := 0.0
	var grounded := false


func setup_vehicle(data: Dictionary) -> void:
	config = data
	mass = data["mass_kg"]
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = GameData.vec3(data["center_of_mass"])
	inertia = GameData.vec3(data["inertia"])
	can_sleep = false
	continuous_cd = false
	for entry: Dictionary in data["wheels"]:
		var wheel := Wheel.new()
		wheel.at = Vector3(entry["at"][0], data["suspension"]["attach_y"], entry["at"][1])
		wheel.steers = entry["steer"]
		wheel.drives = entry["drive"]
		wheels.append(wheel)


## Spring length with no load, chosen so an empty parked truck sits at wheel height.
func rest_length() -> float:
	var suspension: Dictionary = config["suspension"]
	return suspension["attach_y"] - config["wheel_radius"] + suspension["static_sag"]


func drive(delta: float) -> void:
	forward_speed = linear_velocity.dot(-global_basis.z)
	throttle = move_toward(throttle, input_throttle, config["throttle_rate"] * delta)
	if signf(throttle) != signf(input_throttle) and input_throttle != 0.0:
		throttle = 0.0
	var fast := clampf(absf(forward_speed) / float(config["max_forward"]), 0.0, 1.0)
	var lock := lerpf(config["steer_max"], config["steer_max_fast"], fast)
	steer_angle = move_toward(steer_angle, input_steer * lock, config["steer_rate"] * delta)
	var wanted := clampf(0.15 + absf(throttle) * 0.6 + fast * 0.35 + hydraulic_demand * 0.45, 0.0, 1.0)
	engine_load = lerpf(engine_load, wanted, 1.0 - exp(-5.0 * delta))

	var drive_total := 0.0
	var brake_total := 0.0
	var top: float = config["max_forward"] if throttle >= 0.0 else config["max_reverse"]
	if input_brake or (throttle * forward_speed < 0.0 and absf(forward_speed) > 0.4):
		brake_total = config["brake_force"]
	elif absf(throttle) > 0.02:
		drive_total = throttle * float(config["drive_force"]) * clampf(1.0 - absf(forward_speed) / top, -1.0, 1.0)
	else:
		brake_total = config["brake_force"] * 0.5 if absf(forward_speed) < 1.0 else float(config["coast_drag"])

	var driven := wheels.filter(func(w: Wheel) -> bool: return w.drives).size()
	var space := get_world_3d().direct_space_state
	var com := global_transform * center_of_mass
	for wheel in wheels:
		_step_wheel(wheel, space, com, drive_total / driven if wheel.drives else 0.0, brake_total / wheels.size(), delta)


func _step_wheel(wheel: Wheel, space: PhysicsDirectSpaceState3D, com: Vector3, push: float, brake: float, delta: float) -> void:
	var suspension: Dictionary = config["suspension"]
	var radius: float = config["wheel_radius"]
	var up := global_basis.y
	var top := global_transform * wheel.at
	var full := rest_length()
	var query := PhysicsRayQueryParameters3D.create(top, top - up * (full + radius), WORLD_MASK)
	var hit := space.intersect_ray(query)
	wheel.grounded = not hit.is_empty()
	if not wheel.grounded:
		wheel.length = full
		wheel.spin += forward_speed / radius * delta
		return
	var contact: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	wheel.length = clampf(top.distance_to(contact) - radius, 0.0, full)
	var velocity := linear_velocity + angular_velocity.cross(contact - com)
	var squash := full - wheel.length
	var spring := maxf(0.0, float(suspension["stiffness"]) * squash - float(suspension["damping"]) * velocity.dot(up))
	apply_force(up * spring, contact - global_position)

	var heading := -global_basis.z
	if wheel.steers:
		heading = heading.rotated(up, steer_angle)
	heading = (heading - normal * heading.dot(normal)).normalized()
	var side := heading.cross(normal)
	var along := velocity.dot(heading)
	var across := velocity.dot(side)
	var carried := spring / 9.8
	var side_force := -across * carried / delta * 0.3
	var long_force := push
	if brake > 0.0:
		long_force -= signf(along) * minf(brake, absf(along) * carried / delta * 0.3)
	var grip := Vector2(long_force, side_force).limit_length(float(config["tyre_grip"]) * spring)
	apply_force(heading * grip.x + side * grip.y, contact - global_position)
	wheel.spin += along / radius * delta


func pose_wheels() -> void:
	for wheel in wheels:
		if wheel.node == null:
			continue
		var y: float = wheel.at.y - wheel.length
		wheel.node.position = Vector3(wheel.node_rest.x, y, wheel.node_rest.z)
		wheel.node.rotation = Vector3(-wheel.spin, steer_angle if wheel.steers else 0.0, 0.0)


func point_velocity(world_point: Vector3) -> Vector3:
	return linear_velocity + angular_velocity.cross(world_point - global_transform * center_of_mass)

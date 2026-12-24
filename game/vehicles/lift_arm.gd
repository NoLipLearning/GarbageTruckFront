# NET: owner-auth (driver)
class_name LiftArm
extends RefCounted
## The front loader's hydraulic arm as plain maths (no nodes), so tests can run it.
## angle 0 = forks at pocket height, angle_max = dumpster upside down over the hopper.

enum Hit { NONE, TOP, BOTTOM }

var config: Dictionary
var angle := 0.0
var speed := 0.0
## Change of speed over the last step, rad/s^2. Big values are jolts.
var jolt := 0.0
## How fast the arm was going when it last hit a stop.
var impact := 0.0


func _init(data: Dictionary) -> void:
	config = data


## lever: 1 raise, -1 lower, 0 hold. engine: 0..1. load_kg: what hangs on the forks.
func step(delta: float, lever: float, engine: float, load_kg: float) -> Hit:
	var before := speed
	var heavy := clampf(load_kg / float(config["heavy_kg"]), 0.0, 1.5)
	var pump := lerpf(config["idle_factor"], 1.0, clampf(engine, 0.0, 1.0))
	var target := 0.0
	if lever > 0.0:
		target = lever * float(config["raise_speed"]) * pump * (1.0 - float(config["heavy_slowdown"]) * minf(heavy, 1.0))
	elif lever < 0.0:
		target = lever * float(config["lower_speed"]) * (1.0 + 0.15 * minf(heavy, 1.0))
	var rate: float = config["accel"]
	if absf(target) < absf(speed) or signf(target) != signf(speed):
		rate = config["brake_accel"]
	if lever > 0.0:
		rate /= 1.0 + 0.6 * heavy
	speed = move_toward(speed, target, rate * delta)
	angle += speed * delta

	var hit := Hit.NONE
	var bounce: float = config["stop_bounce"]
	if angle >= float(config["angle_max"]):
		hit = _stop_at(config["angle_max"], bounce, Hit.TOP)
	elif angle <= 0.0:
		hit = _stop_at(0.0, 0.0, Hit.BOTTOM)
	jolt = (speed - before) / delta
	return hit


func _stop_at(limit: float, bounce: float, kind: Hit) -> Hit:
	angle = limit
	impact = absf(speed)
	speed = -speed * bounce if impact > 0.25 else 0.0
	return kind if impact > 0.25 else Hit.NONE


## Nose-up tilt of the forks. They stay level until the dumpster is above the cab.
static func tilt(data: Dictionary, at_angle: float) -> float:
	return smoothstep(float(data["tip_start"]), 2.05, at_angle) * float(data["tip_total"])


static func fork_transform(data: Dictionary, at_angle: float) -> Transform3D:
	var pivot := Transform3D(Basis(Vector3.RIGHT, at_angle), GameData.vec3(data["pivot"]))
	var wrist := Transform3D(Basis(Vector3.RIGHT, tilt(data, at_angle) - at_angle), GameData.vec3(data["reach"]))
	return pivot * wrist


## Where a properly speared dumpster sits, in truck space.
static func seat_transform(data: Dictionary, at_angle: float) -> Transform3D:
	var seat := Transform3D(Basis.IDENTITY, GameData.vec3(data["seat"]))
	return fork_transform(data, at_angle) * fork_transform(data, 0.0).affine_inverse() * seat

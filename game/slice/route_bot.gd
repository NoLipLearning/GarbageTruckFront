# NET: local-only (test driver)
class_name RouteBot
extends Node
## Works a whole shift through the same inputs a person uses, following the same route
## arrows. Used by the tests and for recording clips: godot --path game -- --bot

enum Step { DRIVE, SPEAR, LIFT, SHAKE, LOWER, BACK_OFF, DUMP, DONE }

var game: RouteGame
var step := Step.DRIVE
var _wait := 0.0
var _stuck := 0.0
var _tries := 0
var _last_free := Vector3.ZERO
var _back_from := Vector3.ZERO


func _physics_process(delta: float) -> void:
	var truck := game.truck
	truck.input_lever = 0.0
	truck.input_throttle = 0.0
	truck.input_brake = false
	truck.input_steer = 0.0
	truck.input_dump = false
	if game.finished:
		step = Step.DONE
	match step:
		Step.DRIVE:
			if game.target == null and game.in_tip_zone():
				step = Step.DUMP
				return
			if game.target and _gap() < 9.0 and _gap() > 0.0 and absf(_local().x) < 1.2:
				step = Step.SPEAR
				return
			_follow(delta)
		Step.SPEAR:
			var ahead := game.target.home * Vector3(0, 0, maxf(-3.0, _gap() - 3.0))
			_steer_to(ahead)
			_hold_speed(clampf(_gap() * 0.7, 0.5, 5.0))
			if truck.held:
				_next(Step.LIFT)
			elif _gap() < 0.12:
				truck.input_throttle = 0.0
				truck.input_brake = true
				if absf(truck.forward_speed) < 0.1:
					step = Step.LIFT
		Step.LIFT:
			truck.input_lever = 1.0
			_wait += delta
			if truck.arm.angle > 2.0 and _wait > 3.5:
				_next(Step.SHAKE)
			elif _wait > 9.0:
				push_error("Bot could not lift %s (gap %.2f, lateral %.2f)" % [game.target.stop_name, truck.aim.gap, truck.aim.lateral])
				_next(Step.DONE)
		Step.SHAKE:
			_wait += delta
			truck.input_lever = -1.0 if fmod(_wait, 0.5) < 0.18 else 1.0
			if truck.held == null or truck.held.pieces.is_empty() or _wait > 5.0:
				_next(Step.LOWER)
		Step.LOWER:
			# Ease off near the ground, like a careful driver.
			truck.input_lever = -1.0 if truck.arm.angle > 0.35 else -0.35
			if truck.held == null:
				_back_from = truck.global_position
				_next(Step.BACK_OFF)
		Step.BACK_OFF:
			_wait += delta
			truck.input_throttle = -0.8
			if truck.global_position.distance_to(_back_from) > 10.0 or _wait > 9.0:
				_next(Step.DRIVE)
		Step.DUMP:
			truck.input_dump = true
			_follow(delta, 1.0)
			if truck.cargo <= 0.0:
				_next(Step.DRIVE)


func _next(to: Step) -> void:
	_wait = 0.0
	step = to


## The truck in the dumpster's own frame: +z is the way in.
func _local() -> Vector3:
	return game.target.home.affine_inverse() * game.truck.global_position


func _gap() -> float:
	return _local().z - 6.32


## Drive along the route, slowing for corners. Backs up for a moment if wedged,
## and presses Unstick like a person would if that keeps failing.
func _follow(delta: float, top := 13.0) -> void:
	var truck := game.truck
	if _back_from != Vector3.ZERO and _stuck < 0.0:
		_stuck += delta
		truck.input_throttle = -0.8
		return
	_stuck = _stuck + delta if absf(truck.forward_speed) < 0.3 and top > 2.0 else 0.0
	if truck.global_position.distance_to(_last_free) > 14.0:
		_last_free = truck.global_position
		_tries = 0
	if _stuck > 4.0:
		_tries += 1
		if _tries > 2:
			_tries = 0
			_stuck = 0.0
			game.unstick()
			return
		_stuck = -2.2
		_back_from = truck.global_position
	var route := game.route
	if route.size() < 2:
		return
	var here := Vector2(truck.global_position.x, truck.global_position.z)
	var look := 6.0 + absf(truck.forward_speed) * 0.5
	_steer_to(_along(route, here, look))
	var near := (_along(route, here, 9.0) - Vector3(here.x, 0, here.y)).normalized()
	var speed := top
	for ahead: float in [12.0, 20.0, 28.0]:
		var a := _along(route, here, ahead)
		var b := _along(route, here, ahead + 7.0)
		if a.distance_to(b) > 1.0 and near.dot((b - a).normalized()) < 0.9:
			speed = minf(speed, 3.6 + maxf(0.0, ahead - 14.0) * 0.4)
	if RoadMap.length(route) < 30.0:
		speed = minf(speed, 5.0)
	_hold_speed(speed)


## The point `far` metres along the route from the place on it closest to the truck.
func _along(route: PackedVector2Array, here: Vector2, far: float) -> Vector3:
	var best := 0
	var best_at := route[0]
	var best_far := INF
	for i in range(1, route.size()):
		var at := Geometry2D.get_closest_point_to_segment(here, route[i - 1], route[i])
		if at.distance_to(here) < best_far - 0.01:
			best_far = at.distance_to(here)
			best = i
			best_at = at
	var left := far
	var from := best_at
	for i in range(best, route.size()):
		var long := from.distance_to(route[i])
		if long >= left:
			var at := from.move_toward(route[i], left)
			return Vector3(at.x, 0, at.y)
		left -= long
		from = route[i]
	return Vector3(from.x, 0, from.y)


func _hold_speed(target: float) -> void:
	var truck := game.truck
	truck.input_throttle = clampf((target - truck.forward_speed) * 0.8, 0.0, 1.0)
	truck.input_brake = truck.forward_speed > target + 0.6


func _steer_to(point: Vector3) -> void:
	var local := game.truck.global_transform.affine_inverse() * point
	local.y = 0.0
	var turn := atan2(2.0 * 6.2 * -local.x, maxf(4.0, local.length_squared()))
	game.truck.input_steer = clampf(turn / float(game.truck.config["steer_max"]) * 1.4, -1.0, 1.0)

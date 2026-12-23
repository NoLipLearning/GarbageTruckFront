# NET: local-only (test driver)
class_name AlleyBot
extends Node
## Plays the alley through the same inputs a person uses. Used by the tests and for
## recording clips: godot --path game -- --bot

enum Step { APPROACH, LIFT, SHAKE, LOWER, BACK_OFF, DONE }

var game: AlleySlice
var step := Step.APPROACH
var stop := 0
var _wait := 0.0
var _back_to := 0.0


func _physics_process(delta: float) -> void:
	var truck := game.truck
	truck.input_lever = 0.0
	truck.input_throttle = 0.0
	truck.input_brake = false
	truck.input_steer = 0.0
	if stop >= game.dumpsters.size():
		step = Step.DONE
		return
	var dumpster := game.dumpsters[stop]
	match step:
		Step.APPROACH:
			_steer_to(Vector3(dumpster.global_position.x, 0, truck.global_position.z - 9.0))
			var gap := truck.global_position.z - dumpster.global_position.z - 6.32
			var target := clampf(gap * 0.7, 0.5, 6.0)
			truck.input_throttle = clampf((target - truck.forward_speed) * 0.8, 0.0, 1.0)
			truck.input_brake = truck.forward_speed > target + 0.6
			if gap < 0.12:
				truck.input_throttle = 0.0
				truck.input_brake = true
				if absf(truck.forward_speed) < 0.1:
					step = Step.LIFT
		Step.LIFT:
			truck.input_lever = 1.0
			_wait += delta
			if truck.arm.angle > 2.0 and _wait > 3.5:
				_wait = 0.0
				step = Step.SHAKE
			elif _wait > 9.0:
				push_error("Bot could not lift stop %d (gap %.2f, lateral %.2f)" % [stop, truck.aim.gap, truck.aim.lateral])
				step = Step.DONE
				stop = 99
		Step.SHAKE:
			_wait += delta
			truck.input_lever = -1.0 if fmod(_wait, 0.5) < 0.18 else 1.0
			if dumpster.pieces.is_empty() or _wait > 5.0:
				_wait = 0.0
				step = Step.LOWER
		Step.LOWER:
			# Ease off near the ground, like a careful driver.
			truck.input_lever = -1.0 if truck.arm.angle > 0.35 else -0.35
			if truck.held == null:
				_back_to = truck.global_position.z + 9.0
				step = Step.BACK_OFF
		Step.BACK_OFF:
			_wait += delta
			truck.input_throttle = -0.8
			if truck.global_position.z > _back_to or _wait > 8.0:
				_wait = 0.0
				stop += 1
				step = Step.APPROACH


func _steer_to(point: Vector3) -> void:
	var local := game.truck.global_transform.affine_inverse() * point
	var turn := atan2(2.0 * 6.2 * -local.x, local.length_squared())
	game.truck.input_steer = clampf(turn / float(game.truck.config["steer_max"]) * 1.4, -1.0, 1.0)

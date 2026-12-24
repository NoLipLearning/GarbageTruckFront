extends GutTest
## The lift must feel heavy and must end over the hopper (data/front_loader.json).

const STEP := 1.0 / 120.0

var _config: Dictionary


func before_all() -> void:
	_config = GameData.read("res://data/front_loader.json")


func _raise_time(load_kg: float) -> float:
	var arm := LiftArm.new(_config["arm"])
	var time := 0.0
	while time < 10.0:
		time += STEP
		if arm.step(STEP, 1.0, 1.0, load_kg) == LiftArm.Hit.TOP:
			break
	return time


func test_heavy_dumpster_lifts_slower() -> void:
	var light := _raise_time(280.0)
	var heavy := _raise_time(1200.0)
	assert_between(light, 1.2, 3.5, "a light lift should be quick")
	assert_gt(heavy, light * 1.25, "a heavy lift should be clearly slower")


func test_arm_never_leaves_its_stops() -> void:
	var arm := LiftArm.new(_config["arm"])
	for i in 2400:
		arm.step(STEP, 1.0 if (i / 90) % 2 == 0 else -1.0, 1.0, 600.0)
		assert_true(arm.angle >= 0.0 and arm.angle <= float(_config["arm"]["angle_max"]))
		if is_failing():
			return


func test_letting_go_holds_the_load() -> void:
	var arm := LiftArm.new(_config["arm"])
	for i in 60:
		arm.step(STEP, 1.0, 1.0, 600.0)
	for i in 60:
		arm.step(STEP, 0.0, 1.0, 600.0)
	var held_at := arm.angle
	for i in 240:
		arm.step(STEP, 0.0, 1.0, 600.0)
	assert_almost_eq(arm.angle, held_at, 0.001)


func test_dumpster_stays_level_until_above_the_cab() -> void:
	assert_almost_eq(LiftArm.tilt(_config["arm"], 1.0), 0.0, 0.001)
	assert_gt(LiftArm.seat_transform(_config["arm"], 1.15).origin.y, 3.2, "must clear the cab roof before tipping")


func test_mouth_ends_over_the_hopper() -> void:
	var top := LiftArm.seat_transform(_config["arm"], _config["arm"]["angle_max"])
	var mouth := top * Vector3(0, 1.3, 0)
	assert_between(mouth.z, float(_config["hopper"]["min"][2]) - 0.6, float(_config["hopper"]["max"][2]))
	assert_lt(top.basis.y.y, -0.5, "dumpster should be upside down")

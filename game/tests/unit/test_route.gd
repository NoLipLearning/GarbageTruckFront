extends GutTest
## Plays parts of a shift with a bot that uses the player's own inputs.


const FULL_QUEUE := "Jolt Physics job system exceeded the maximum number of jobs"


## Running flat out on a busy computer can fill Jolt's job queue. Jolt then waits and carries
## on, so that one engine message is not a failure. Every other error still is.
## Checked every frame, because GUT looks for errors before after_each runs.
func before_all() -> void:
	get_tree().physics_frame.connect(_accept_full_queue)


func after_all() -> void:
	get_tree().physics_frame.disconnect(_accept_full_queue)


func _accept_full_queue() -> void:
	for error: GutTrackedError in get_errors():
		if error.is_engine_error() and FULL_QUEUE in str(error.code, error.rationale):
			error.handled = true


func _game() -> RouteGame:
	var game := RouteGame.new()
	add_child_autofree(game)
	return game


func _serve_all_but(game: RouteGame, left: int) -> void:
	for dumpster: Dumpster in game.dumpsters.slice(left):
		game._served[dumpster] = true
	game._choose_target()
	game._find_route()


func test_bot_clears_the_first_alley() -> void:
	var game := _game()
	var first := game.target
	var bot := game.add_bot(false)
	for i in 120 * 80:
		await get_tree().physics_frame
		if game._served.size() == 2 and bot.step == RouteBot.Step.DRIVE:
			break
	assert_eq(game._served.size(), 2, "both stops in the first alley should be served")
	assert_true(game._served.has(first), "the arrows lead to the nearest stop first")
	var total := 0.0
	for dumpster: Dumpster in game._served:
		total += dumpster.load_pounds()
		assert_eq(dumpster.pieces.size(), 0, "%s should be empty" % dumpster.stop_name)
		assert_lt(dumpster.distance_from_home(), 0.2, "M6: replace a dumpster within 20 cm")
	assert_gt(game.truck.cargo, 1000.0, "most of the trash should land in the truck")
	assert_gt(game.truck.mass, 14000.0, "the load should make the truck heavier")
	assert_eq(game.delivered, 0.0, "weight is only paid for at the landfill")


func test_bot_works_a_whole_shift() -> void:
	var game := _game()
	var total := 0.0
	for dumpster in game.dumpsters:
		total += dumpster.load_pounds()
	game.add_bot(false)
	for i in 120 * 700:
		await get_tree().physics_frame
		if game.finished:
			break
	assert_true(game.finished, "twelve stops and one trip to the landfill")
	assert_eq(game._served.size(), 12)
	assert_gt(game.delivered, total * 0.85, "most of the trash should reach the landfill")
	assert_lte(game.delivered, total + 0.1, "no piece may be paid twice")


func test_bot_dumps_at_the_landfill_and_ends_the_shift() -> void:
	var game := _game()
	_serve_all_but(game, 0)
	game.truck.global_position = Vector3(113, 0.05, -255)
	game.truck.rotation.y = 0.0
	game.truck.add_cargo(9000.0)
	game._find_route()
	game.add_bot(false)
	for i in 120 * 70:
		await get_tree().physics_frame
		if game.finished:
			break
	assert_true(game.finished, "the shift ends once the last load is dumped")
	assert_almost_eq(game.delivered, 9000.0, 1.0)
	assert_eq(game.truck.cargo, 0.0)
	assert_almost_eq(game.money(), 9000.0 * float(game.data["pay_per_lb"]), 1.0)


func test_no_dumping_in_the_street() -> void:
	var game := _game()
	game.driven_by_bot = true
	game.truck.add_cargo(3000.0)
	for i in 120:
		game.truck.input_dump = true
		await get_tree().physics_frame
	assert_eq(game.truck.cargo, 3000.0)
	assert_eq(game.delivered, 0.0)


func test_a_full_truck_is_sent_to_the_landfill() -> void:
	var game := _game()
	assert_not_null(game.target)
	game.truck.add_cargo(float(game.truck.config["body"]["capacity_lb"]))
	game._choose_target()
	game._find_route()
	assert_null(game.target)
	assert_lt(game.route[-1].y, -350.0, "the arrows should end on the tipping bench")


func _creep_in(game: RouteGame, sideways: float) -> void:
	game.driven_by_bot = true
	var home := game.dumpsters[0].home
	game.truck.global_transform = Transform3D(home.basis, home * Vector3(sideways, 0.02, 9.0))
	for i in 120 * 6:
		game.truck.input_throttle = 0.35 if game.truck.forward_speed < 1.5 else 0.0
		await get_tree().physics_frame
		if game.truck.held:
			break
	game.truck.input_throttle = 0.0


func test_forks_lock_by_themselves_even_a_bit_off() -> void:
	var game := _game()
	await _creep_in(game, 0.5)
	assert_eq(game.truck.held, game.dumpsters[0], "the pins should snap shut without touching the arms")
	assert_lt(game.dumpsters[0].distance_from_home(), 0.2, "guiding the forks must not shove the dumpster")


func test_backing_away_lets_go() -> void:
	var game := _game()
	await _creep_in(game, 0.0)
	assert_not_null(game.truck.held)
	game.truck.input_throttle = -1.0
	await wait_physics_frames(120 * 3)
	assert_null(game.truck.held)
	assert_lt(game.dumpsters[0].distance_from_home(), 0.4, "the dumpster stays behind")


func test_crooked_forks_cannot_lift() -> void:
	var game := _game()
	game.driven_by_bot = true
	var home := game.dumpsters[0].home
	game.truck.global_transform = Transform3D(home.basis, home * Vector3(1.0, 0.02, 9.0))
	game.truck.input_lever = 1.0
	await wait_physics_frames(120)
	assert_null(game.truck.held)


func test_hitting_a_car_costs_money() -> void:
	var game := _game()
	game.driven_by_bot = true
	game.delivered = 9000.0
	var before := game.money()
	var car := game.traffic.cars[0].body
	var ahead := -car.global_basis.z
	game.truck.global_transform = Transform3D(Basis(Vector3.UP, car.global_rotation.y + PI), car.global_position + ahead * 14.0 + Vector3(0, 0.05, 0))
	game.truck.linear_velocity = -ahead * 8.0
	for i in 240:
		game.truck.input_throttle = 1.0
		await get_tree().physics_frame
	assert_gt(game.dents, 0)
	assert_lt(game.money(), before)


func test_restart_gives_a_fresh_shift() -> void:
	var game := _game()
	game.delivered = 500.0
	game.truck.add_cargo(500.0)
	_serve_all_but(game, 3)
	game.restart()
	await wait_physics_frames(5)
	assert_eq(game.delivered, 0.0)
	assert_eq(game.truck.cargo, 0.0)
	assert_eq(game._served.size(), 0)
	assert_eq(get_tree().get_nodes_in_group("dumpsters").size(), 12)


func test_unstick_puts_a_tipped_truck_on_its_wheels() -> void:
	var game := _game()
	game.driven_by_bot = true
	game.truck.global_transform = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(40, 2, 4))
	await wait_physics_frames(30)
	game.unstick()
	await wait_physics_frames(120)
	assert_gt(game.truck.global_basis.y.y, 0.99)
	assert_lt(absf(game.truck.global_position.z), 1.0, "back in the middle of the street")


func test_parked_truck_sits_still_on_its_springs() -> void:
	var game := _game()
	game.driven_by_bot = true
	await wait_physics_frames(240)
	var at := game.truck.global_position
	await wait_physics_frames(240)
	assert_lt(game.truck.global_position.distance_to(at), 0.02)
	assert_almost_eq(game.truck.global_position.y, 0.0, 0.06)
	for wheel in game.truck.wheels:
		assert_true(wheel.grounded)

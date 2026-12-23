extends GutTest
## Plays the whole first alley with a bot that uses the player's own inputs.


func _slice() -> AlleySlice:
	var game := AlleySlice.new()
	add_child_autofree(game)
	return game


func test_bot_clears_the_alley() -> void:
	var game := _slice()
	var total := 0.0
	for dumpster in game.dumpsters:
		for piece in dumpster.pieces:
			total += piece.pounds
	var bot := game.add_bot()
	for i in 120 * 100:
		await get_tree().physics_frame
		if bot.step == AlleyBot.Step.DONE:
			break
	assert_eq(bot.stop, 3, "bot should serve all three stops")
	assert_true(game.finished, "the alley should count as finished")
	assert_gt(game.pounds, total * 0.85, "most of the trash should land in the truck")
	assert_lte(game.pounds, total + 0.1, "no piece may be paid twice")
	for dumpster in game.dumpsters:
		assert_eq(dumpster.pieces.size(), 0, "%s should be empty" % dumpster.stop_name)
		assert_lt(dumpster.distance_from_home(), 0.2, "M6: replace a dumpster within 20 cm")
	assert_gt(game.truck.mass, 14500.0, "the load should make the truck heavier")


func test_crooked_forks_cannot_lift() -> void:
	var game := _slice()
	game.driven_by_bot = true
	var home := game.dumpsters[0].global_position
	game.truck.global_position = home + Vector3(1.0, 0.02, 9.0)
	game.truck.input_lever = 1.0
	await wait_physics_frames(120)
	assert_null(game.truck.held)


func test_restart_gives_a_fresh_alley() -> void:
	var game := _slice()
	game.pounds = 500.0
	game.restart()
	await wait_physics_frames(5)
	assert_eq(game.pounds, 0.0)
	assert_eq(game.dumpsters.size(), 3)
	assert_eq(get_tree().get_nodes_in_group("dumpsters").size(), 3)


func test_parked_truck_sits_still_on_its_springs() -> void:
	var game := _slice()
	game.driven_by_bot = true
	await wait_physics_frames(240)
	var at := game.truck.global_position
	await wait_physics_frames(240)
	assert_lt(game.truck.global_position.distance_to(at), 0.02)
	assert_almost_eq(game.truck.global_position.y, 0.0, 0.06)
	for wheel in game.truck.wheels:
		assert_true(wheel.grounded)

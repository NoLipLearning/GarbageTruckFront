extends GutTest
## Every stop and the landfill must be reachable, wherever the truck is.

var roads: RoadMap


func before_all() -> void:
	roads = RoadMap.new(GameData.read("res://data/city.json"))


func test_twelve_stops() -> void:
	assert_eq(roads.spots.size(), 12)
	assert_eq((GameData.read("res://data/route.json")["stops"] as Array).size(), 12)


func test_routes_from_every_corner_reach_every_stop() -> void:
	for x: float in roads.config["avenues"]:
		for z: float in roads.config["streets"]:
			for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				var from := Vector2(x, z) + way * 12.0
				for spot in roads.spots:
					var route := roads.route_to_spot(from, way, spot)
					assert_gt(route.size(), 1)
					assert_lt(route[-1].distance_to(spot.at), 20.0)
				assert_gt(roads.route_to_tip(from, way).size(), 1)


func test_dumpsters_stand_inside_their_alley() -> void:
	for spot in roads.spots:
		var nearest := INF
		for column in 3:
			nearest = minf(nearest, absf(spot.at.x - roads.alley_x(column)))
		assert_lt(nearest + 1.0, float(roads.config["alley_half"]))

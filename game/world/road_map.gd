# NET: local-only (pure data, identical on every peer)
class_name RoadMap
extends RefCounted
## Streets, alleys and the landfill road as a graph, with routes between places.
## Points are Vector2(x, z). Built from data/city.json.

## A place to collect from.
class Spot:
	extends RefCounted
	var at: Vector2
	## Truck yaw in radians when it spears this dumpster.
	var yaw: float
	var mouth: int
	var line_up: Vector2
	var alley: Vector2i

class Street:
	extends RefCounted
	var a: int
	var b: int
	var alley := false
	var one_way := false

const TURN_BACK_COST := 90.0

var config: Dictionary
var spots: Array[Spot] = []
var streets: Array[Street] = []
var tip: Vector2
var _graph := AStar2D.new()
var _corner: Dictionary = {}
var _alleys: Dictionary = {}
var _tip_id := -1


func _init(data: Dictionary) -> void:
	config = data
	var avenues: Array = data["avenues"]
	var rows: Array = data["streets"]
	for i in avenues.size():
		for j in rows.size():
			_corner[Vector2i(i, j)] = _point(Vector2(avenues[i], rows[j]))
	for i in avenues.size():
		for j in rows.size() - 1:
			_link(_corner[Vector2i(i, j)], _corner[Vector2i(i, j + 1)])
	# Each street piece is split where an alley opens onto it.
	for j in rows.size():
		for i in avenues.size() - 1:
			var mouth := _point(Vector2(alley_x(i), rows[j]))
			_corner[Vector2i(i, j) + Vector2i(1000, 0)] = mouth
			_link(_corner[Vector2i(i, j)], mouth)
			_link(mouth, _corner[Vector2i(i + 1, j)])
	for i in avenues.size() - 1:
		for j in rows.size() - 1:
			_add_alley(i, j)
	_add_landfill()


func alley_x(column: int) -> float:
	return (float(config["avenues"][column]) + float(config["avenues"][column + 1])) / 2.0


func _add_alley(i: int, j: int) -> void:
	var south: int = _corner[Vector2i(i + 1000, j)]
	var north: int = _corner[Vector2i(i + 1000, j + 1)]
	_link(south, north, true)
	_alleys[Vector2i(south, north)] = Vector2i(i, j)
	var north_bound: bool = config["alley_heading"][i][j] == "north"
	var x := alley_x(i)
	var side: float = config["stop_side"]
	for depth: float in config["stops_in"]:
		var spot := Spot.new()
		if north_bound:
			spot.at = Vector2(x + side, float(config["streets"][j]) - depth)
			spot.line_up = spot.at + Vector2(0, 16)
			spot.mouth = south
		else:
			spot.at = Vector2(x - side, float(config["streets"][j + 1]) + depth)
			spot.line_up = spot.at - Vector2(0, 16)
			spot.yaw = PI
			spot.mouth = north
		spot.alley = Vector2i(i, j)
		spots.append(spot)


func _add_landfill() -> void:
	var data: Dictionary = config["landfill"]
	var last: int = _corner[Vector2i(int(data["avenue"]), (config["streets"] as Array).size() - 1)]
	var loop: Array = data["loop_in"]
	var gate := _point(vec2(loop[0]))
	_link(last, gate)
	var before := gate
	for i in range(1, loop.size()):
		var id := _point(vec2(loop[i]))
		_link(before, id, false, true)
		before = id
	tip = vec2(data["tip_center"])
	_tip_id = before
	var out: Array = data["loop_out"]
	for i in out.size() - 1:
		var id := _point(vec2(out[i]))
		_link(before, id, false, true)
		before = id
	_link(before, gate, false, true)


static func vec2(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])


func _point(at: Vector2) -> int:
	var id := _graph.get_available_point_id()
	_graph.add_point(id, at)
	return id


func _link(a: int, b: int, alley := false, one_way := false) -> void:
	_graph.connect_points(a, b, not one_way)
	var street := Street.new()
	street.a = a
	street.b = b
	street.alley = alley
	street.one_way = one_way
	streets.append(street)


func point_at(id: int) -> Vector2:
	return _graph.get_point_position(id)


func nearest_street(at: Vector2) -> Street:
	var best: Street
	var best_far := INF
	for street in streets:
		var close := Geometry2D.get_closest_point_to_segment(at, point_at(street.a), point_at(street.b))
		var far := close.distance_squared_to(at)
		if far < best_far:
			best_far = far
			best = street
	return best


## Route as points to drive through, already in the right-hand lane. Empty when there is none.
func route_to_spot(from: Vector2, heading: Vector2, spot: Spot) -> PackedVector2Array:
	var way := Vector2(-sin(spot.yaw), -cos(spot.yaw))
	var ahead := (spot.at - from).dot(way)
	if absf(from.x - alley_x(spot.alley.x)) < float(config["alley_half"]) and ahead > 5.0 and heading.dot(way) > 0.3 \
			and ahead < (spot.at - point_at(spot.mouth)).dot(way) + 4.0:
		var out := PackedVector2Array([from])
		if ahead > 24.0:
			# Stay clear of any dumpster passed on the way in.
			out.append(Vector2(alley_x(spot.alley.x), spot.at.y) - way * (ahead - 9.0) + _right(way) * float(config["pass_side"]))
			if ahead > 42.0:
				out.append(Vector2(alley_x(spot.alley.x), spot.at.y) - way * 31.0 + _right(way) * float(config["pass_side"]))
		if ahead > 16.0:
			out.append(spot.line_up)
		out.append(spot.at)
		return out
	var ids := _path(from, heading, spot.mouth)
	if ids.is_empty():
		return PackedVector2Array()
	var out := _in_lane(from, ids, way)
	out.append(point_at(spot.mouth) + way * 13.0 + _right(way) * float(config["pass_side"]))
	if (spot.line_up - point_at(spot.mouth)).dot(way) > 24.0:
		out.append(Vector2(alley_x(spot.alley.x), spot.at.y) - way * 31.0 + _right(way) * float(config["pass_side"]))
	out.append(spot.line_up)
	out.append(spot.at)
	return out


func route_to_tip(from: Vector2, heading: Vector2) -> PackedVector2Array:
	var ids := _path(from, heading, _tip_id)
	return _in_lane(from, ids, Vector2.ZERO) if not ids.is_empty() else PackedVector2Array()


static func length(route: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, route.size()):
		total += route[i].distance_to(route[i - 1])
	return total


static func _right(way: Vector2) -> Vector2:
	return Vector2(-way.y, way.x)


## Cheapest way from the street the truck is on, counting turning around as expensive.
func _path(from: Vector2, heading: Vector2, goal: int) -> PackedInt64Array:
	var street := nearest_street(from)
	var best := PackedInt64Array()
	var best_cost := INF
	for id: int in ([street.b] if street.one_way else [street.a, street.b]):
		var ids := _graph.get_id_path(id, goal)
		if ids.is_empty():
			continue
		var there := point_at(id) - from
		var cost := there.length()
		if there.length() > 2.0 and there.normalized().dot(heading) < -0.2:
			cost += TURN_BACK_COST
		for i in range(1, ids.size()):
			cost += point_at(ids[i]).distance_to(point_at(ids[i - 1]))
		if cost < best_cost:
			best_cost = cost
			best = ids
	return best


func _offset(a: int, b: int) -> float:
	if _alleys.has(Vector2i(a, b)) or _alleys.has(Vector2i(b, a)):
		var cell: Vector2i = _alleys.get(Vector2i(a, b), _alleys.get(Vector2i(b, a), Vector2i.ZERO))
		var north_bound: bool = config["alley_heading"][cell.x][cell.y] == "north"
		var going_north := point_at(b).y < point_at(a).y
		return float(config["pass_side"]) * (1.0 if north_bound == going_north else -1.0)
	for street in streets:
		if street.one_way and street.a == a and street.b == b:
			return 0.0
	return config["lane"]


func _in_lane(from: Vector2, ids: PackedInt64Array, last_way: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array([from])
	for i in ids.size():
		var here := point_at(ids[i])
		var in_way := (here - (point_at(ids[i - 1]) if i > 0 else from)).normalized()
		if i == 0:
			var street := nearest_street(from)
			var along := (point_at(street.b) - point_at(street.a)).normalized()
			in_way = along if street.b == ids[0] else -along
			if ids.size() > 1 and here.distance_to(from) < 7.0:
				continue  # already at this corner
		var out_way := (point_at(ids[i + 1]) - here).normalized() if i + 1 < ids.size() else last_way
		var in_off := _offset(ids[i - 1], ids[i]) if i > 0 else (_offset_of(nearest_street(from), ids[0]))
		var out_off := _offset(ids[i], ids[i + 1]) if i + 1 < ids.size() else (float(config["pass_side"]) if last_way != Vector2.ZERO else in_off)
		if out_way == Vector2.ZERO or absf(in_way.dot(out_way)) > 0.5:
			out.append(here + _right(in_way) * (in_off + out_off) / 2.0)
		else:
			out.append(here + _right(in_way) * in_off + _right(out_way) * out_off)
	return out


func _offset_of(street: Street, toward: int) -> float:
	return _offset(street.a if street.b == toward else street.b, toward)

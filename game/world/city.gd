# NET: local-only (static scenery, identical on every peer)
class_name City
extends Scenery
## Port Ashby's first blocks: a grid of streets with a through-alley in every block, ringed
## by more buildings so no street ends in a void. Sizes come from data/city.json.

const SHOP_COLORS: Array[Color] = [Color(0.35, 0.08, 0.06), Color(0.06, 0.2, 0.3), Color(0.08, 0.24, 0.13), Color(0.36, 0.24, 0.05), Color(0.2, 0.2, 0.22), Color(0.25, 0.1, 0.24)]
const SHOP_NAMES: Array[String] = ["ASHBY DELI", "KING PIZZA", "PAWN & LOAN", "NAILS", "24 HOUR MARKET", "BAY HARDWARE", "DONUTS", "PHO 88", "BARBER", "TACOS", "BOOKS", "PHARMACY", "LAUNDRY", "COFFEE"]
const PLASTER: Array[Color] = [Color(0.86, 0.79, 0.68), Color(0.72, 0.74, 0.72), Color(0.82, 0.66, 0.56), Color(0.62, 0.68, 0.72)]
const RING_DEPTH := 10.0

var roads: RoadMap
var _road := 6.5
var _front := 10.0
var _alley := 6.5
var _shop_color := Color.WHITE
var _font: Font = load(ArtKit.ROOT + "fonts/LilitaOne-Regular.ttf")


func build(road_map: RoadMap) -> void:
	roads = road_map
	var data := roads.config
	_road = data["road_half"]
	_front = _road + float(data["walk"])
	_alley = data["alley_half"]
	_begin(11)
	_streets()
	for i in (data["avenues"] as Array).size() - 1:
		for j in (data["streets"] as Array).size() - 1:
			_block(i, j)
	_ring()
	_skyline()
	_parked_cars()
	_finish()


func _x(i: int) -> float:
	return roads.config["avenues"][i]


func _z(j: int) -> float:
	return roads.config["streets"][j]


func _streets() -> void:
	var columns: int = (roads.config["avenues"] as Array).size()
	var rows: int = (roads.config["streets"] as Array).size()
	var middle := Vector3((_x(0) + _x(columns - 1)) / 2.0, 0, (_z(0) + _z(rows - 1)) / 2.0)
	var wide := _x(columns - 1) - _x(0) + 60.0
	var long := _z(0) - _z(rows - 1) + 60.0
	_solid(Vector3(wide + 200, 2, long + 600), middle + Vector3(0, -1, -100))
	_box(Vector3(wide, 0.1, long), middle + Vector3(0, -0.05, 0), ArtKit.tiled("asphalt010", 0.2, Color(0.92, 0.9, 0.88)), false, 0.0, false)
	var yellow := ArtKit.flat(Color(0.75, 0.55, 0.1), 0.8)
	var white := ArtKit.flat(Color(0.72, 0.72, 0.7), 0.85)
	for i in columns:
		for j in rows - 1:
			var z := _z(j) - 14.0
			while z > _z(j + 1) + 14.0:
				_box(Vector3(0.14, 0.012, 3.0), Vector3(_x(i), 0.007, z), yellow, false, 0.0, false, 130.0)
				z -= 6.0
	for j in rows:
		for i in columns - 1:
			var x := _x(i) + 14.0
			while x < _x(i + 1) - 14.0:
				if absf(x - roads.alley_x(i)) > 7.0:
					_box(Vector3(3.0, 0.012, 0.14), Vector3(x, 0.007, _z(j)), yellow, false, 0.0, false, 130.0)
				x += 6.0
	for i in columns:
		for j in rows:
			for side: float in [-1.0, 1.0]:
				var ns := (side < 0 and j < rows - 1) or (side > 0 and j > 0) or (side < 0 and i == int(roads.config["landfill"]["avenue"]))
				var ew := (side < 0 and i > 0) or (side > 0 and i < columns - 1)
				for k in 7:
					var off := -5.4 + k * 1.8
					if ns:
						_box(Vector3(0.7, 0.012, 2.6), Vector3(_x(i) + off, 0.007, _z(j) + side * 9.0), white, false, 0.0, false, 90.0)
					if ew:
						_box(Vector3(2.6, 0.012, 0.7), Vector3(_x(i) + side * 9.0, 0.007, _z(j) + off), white, false, 0.0, false, 90.0)
	for i in columns - 1:
		for j in rows:
			_batch.add_model(_manhole(), Transform3D(Basis(Vector3.UP, i + j), Vector3(_x(i) + 30, 0.004, _z(j) + 2.0)), Color.WHITE, false, 70.0)


func _walk_strip(low: Vector2, high: Vector2) -> void:
	var size := Vector3(high.x - low.x, 0.16, high.y - low.y)
	var at := Vector3((low.x + high.x) / 2.0, 0.08, (low.y + high.y) / 2.0)
	_box(size, at, ArtKit.tiled("concrete033", 0.33, Color(0.86, 0.84, 0.8)), true, 0.0, false)


func _block(i: int, j: int) -> void:
	var west := _x(i) + _front
	var east := _x(i + 1) - _front
	var south := _z(j) - _front
	var north := _z(j + 1) + _front
	var walk := _front - _road
	var alley := roads.alley_x(i)
	_walk_strip(Vector2(west - walk, north - walk), Vector2(west, south + walk))
	_walk_strip(Vector2(east, north - walk), Vector2(east + walk, south + walk))
	for span: Array in [[west, alley - _alley], [alley + _alley, east]]:
		_walk_strip(Vector2(span[0], south), Vector2(span[1], south + walk))
		_walk_strip(Vector2(span[0], north - walk), Vector2(span[1], north))
	_half_block(west, alley - _alley, north, south, true)
	_half_block(alley + _alley, east, north, south, false)
	_alley_dressing(i, j, alley, north, south)
	_street_furniture(west, east, north, south, alley)


## Three buildings in a row between a street and the alley.
func _half_block(low_x: float, high_x: float, north: float, south: float, alley_on_east: bool) -> void:
	_solid(Vector3(high_x - low_x, 14, south - north), Vector3((low_x + high_x) / 2, 7, (south + north) / 2))
	var bays := int(roundf((south - north) / BAY)) / 3
	var across := int(roundf((high_x - low_x) / BAY))
	for part in 3:
		var z0 := north + part * bays * BAY
		var z1 := z0 + bays * BAY
		var kit := "fac" if _rng.randf() < 0.6 else "apt"
		var tint: Color = _pick_tint(kit, PLASTER)
		var floors := _rng.randi_range(4, 6)
		_mass(Vector2(low_x, z0), Vector2(high_x, z1), floors, kit, tint)
		var street_side := Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(low_x, 0, z1)) if alley_on_east else Transform3D(Basis(Vector3.UP, PI / 2), Vector3(high_x, 0, z0))
		var alley_side := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(high_x, 0, z0)) if alley_on_east else Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(low_x, 0, z1))
		_facade(street_side, bays, floors, kit, tint, _shop_front)
		_facade(alley_side, bays, floors, kit, tint, _back_door.bind(kit))
		_alley_wall(alley_side, bays, floors)
		if part == 0:
			_facade(Transform3D(Basis(Vector3.UP, PI), Vector3(low_x, 0, z0)), across, floors, kit, tint, _shop_front)
		if part == 2:
			_facade(Transform3D(Basis.IDENTITY, Vector3(high_x, 0, z1)), across, floors, kit, tint, _shop_front)


func _mass(low: Vector2, high: Vector2, floors: int, kit: String, tint: Color) -> void:
	var skin := ArtKit.tiled("factory", 0.34, tint * (Color.WHITE if BlockKit.blocky() else Color(0.9, 0.84, 0.81))) if kit == "fac" else ArtKit.tiled("plaster", 0.34, tint)
	var tall := floors * BAY + 0.4
	var middle := (low + high) / 2.0
	_box(Vector3(high.x - low.x - 0.6, tall, high.y - low.y - 0.6), Vector3(middle.x, tall / 2, middle.y), skin)
	_box(Vector3(high.x - low.x - 0.8, 0.2, high.y - low.y - 0.8), Vector3(middle.x, tall + 0.05, middle.y), ArtKit.tiled("concrete035", 0.2, Color(0.45, 0.45, 0.45)), false, 0.0, false)
	for k in 2:
		_box(Vector3(2.2, 1.6, 2.6), Vector3(middle.x - 5 + k * 9, tall + 0.9, middle.y - 4 + k * 7), ArtKit.flat(Color(0.5, 0.52, 0.53), 0.6, 0.3), false, 0.0, false, 220.0)


func _shop_tint() -> Color:
	var pick := SHOP_COLORS[_rng.randi() % SHOP_COLORS.size()]
	return Color.from_hsv(pick.h, pick.s * 0.9, 0.9) if BlockKit.blocky() else pick


## Glass shop front for one bay; colour and sign change every few bays.
func _shop_front(at: Transform3D, _tint: Color, bay: int) -> void:
	if bay % 3 == 0:
		_shop_color = _shop_tint()
	_batch.add(_unit_box, at * Transform3D(Basis.from_scale(Vector3(3.0, 3.0, 0.1)), Vector3(-1.5, 1.5, -0.22)), Color.WHITE, ArtKit.flat(Color(0.05, 0.06, 0.075), 0.08), false)
	_part_box(at, Vector3(-1.5, 2.78, 0.04), Vector3(3.0, 0.5, 0.3), _shop_color, 0.0)
	_part_box(at, Vector3(-1.5, 0.22, -0.04), Vector3(3.0, 0.44, 0.3), _shop_color, NEAR)
	_part_box(at, Vector3(-0.12, 1.5, -0.02), Vector3(0.24, 3.0, 0.32), _shop_color, NEAR)
	_part_box(at, Vector3(-1.9, 1.5, -0.14), Vector3(0.07, 2.2, 0.08), Color(0.12, 0.12, 0.12), NEAR)
	if bay % 3 != 1:
		return
	if _rng.randf() < 0.6:
		var awning := at * Transform3D(Basis(Vector3.RIGHT, 0.42) * Basis.from_scale(Vector3(5.4, 0.06, 1.5)), Vector3(-1.5, 2.72, 0.8))
		_batch.add(_unit_box, awning, _shop_tint().lightened(0.12), ArtKit.tinted(), true, 0.0, NEAR)
	else:
		_sign(at * Transform3D(Basis.IDENTITY, Vector3(-1.5, 2.8, 0.22)), SHOP_NAMES[_rng.randi() % SHOP_NAMES.size()], 0.0062, 80.0)


func _part_box(at: Transform3D, offset: Vector3, size: Vector3, color: Color, far: float) -> void:
	_batch.add(_unit_box, at * Transform3D(Basis.from_scale(size), offset), color, ArtKit.tinted(), false, 0.0, far)


func _sign(at: Transform3D, text: String, pixel: float, far: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = _font
	label.font_size = 64
	label.pixel_size = pixel
	label.outline_size = 0
	label.shaded = true
	label.double_sided = false
	label.modulate = Color(0.95, 0.92, 0.84)
	label.visibility_range_end = far
	label.transform = at
	add_child(label)
	return label


func _back_door(at: Transform3D, tint: Color, _bay: int, kit: String) -> void:
	var roll := _rng.randf()
	if BlockKit.blocky():
		if roll < 0.2:
			_slab(at, Vector3(-1.5, 1.2, -0.05), Vector3(1.5, 2.4, 0.5), Color(0.98, 0.96, 0.9), 150.0)
			_slab(at, Vector3(-1.5, 1.1, 0.0), Vector3(1.1, 2.1, 0.5), VIVID[_rng.randi() % VIVID.size()], 150.0)
		elif roll < 0.42:
			for k in 5:
				_slab(at, Vector3(-1.5, 0.27 + k * 0.52, -0.06), Vector3(2.4, 0.46, 0.5), Color(0.62, 0.68, 0.78), 150.0)
		elif roll < 0.56:
			_slab(at, Vector3(-1.4, 1.5, 0.15), Vector3(0.6, 0.8, 0.35), Color(0.7, 0.74, 0.78), 90.0)
		return
	if roll < 0.18:
		_batch.add(_part(kit, "wall_door_centered_large_01"), at, tint, null, false)
		_batch.add(_part(kit, "door_centered_large_01"), at, Color.WHITE, null, false)
		return
	_batch.add(_part(kit, "wall_standard_standard_01"), at, tint, null, false)
	if roll < 0.42:
		var shutter := "rollershutter_door_graffiti" if _rng.randf() < 0.5 else "rollershutter_door"
		for half: float in [-0.54, 0.54]:
			_batch.add(_part("rollershutter", shutter), at * Transform3D(Basis.IDENTITY, Vector3(-1.5 + half, 0, 0.01)), Color.WHITE, null, false, 0.0, NEAR)
	elif roll < 0.62:
		_part_box(at, Vector3(-2.6, 1.5, 0.09), Vector3(0.12, 3.0, 0.12), Color(0.34, 0.33, 0.31), NEAR)
		_part_box(at, Vector3(-1.2, 1.5, 0.1), Vector3(0.5, 0.7, 0.2), Color(0.45, 0.47, 0.46), NEAR)


func _alley_wall(face: Transform3D, bays: int, floors: int) -> void:
	_fire_escape(face * Transform3D(Basis.IDENTITY, Vector3(-BAY * (_rng.randi_range(1, bays - 2) + 0.5), 0, 0)), floors)
	for k in 4:
		var spot := Vector3(-BAY * _rng.randi_range(0, bays - 1) - 1.5, BAY * _rng.randi_range(1, floors - 1) + 0.45, 0.24)
		_batch.add_model(_aircon(), face * Transform3D(Basis.IDENTITY, spot), Color.WHITE, false, 70.0)


func _alley_dressing(i: int, j: int, x: float, north: float, south: float) -> void:
	var gutter := ArtKit.tiled("concrete034", 0.5, Color(0.6, 0.59, 0.56))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.7, 0.03, south - north), Vector3(x + side * (_alley - 0.35), 0.01, (south + north) / 2), gutter, false, 0.0, false)
	var taken: Array[Vector2] = []
	for spot in roads.spots:
		if spot.alley == Vector2i(i, j):
			taken.append(spot.at)
	var z := south - 5.0
	while z > north + 5.0:
		for side: float in [-1.0, 1.0]:
			var free := taken.all(func(p: Vector2) -> bool: return signf(p.x - x) != side or absf(p.y - z) > 4.0)
			if free and _rng.randf() < 0.5:
				_clutter(x + side * (_alley - 0.6), z, side)
		z -= 8.0
	var wire := ArtKit.flat(Color(0.03, 0.03, 0.03), 0.8)
	var pole_side := -1.0 if roads.config["alley_heading"][i][j] == "north" else 1.0
	var pole_x := x + pole_side * (_alley - 0.35)
	for k in 3:
		var pole_z := south - 14.0 - k * 30.0
		if BlockKit.blocky():
			_prop("power_pole", Vector3(pole_x, 0, pole_z))
			if k < 2:
				_box(Vector3(0.05, 0.05, 30.0), Vector3(pole_x, 8.7, pole_z - 15.0), wire, false, 0.0, false, 90.0)
			continue
		var at := Transform3D(Basis(Vector3.UP, PI / 2).scaled(Vector3.ONE * 1.3), Vector3(pole_x, 0, pole_z))
		_batch.add(_part("power_pole", "pole_large"), at)
		_batch.add(_part("power_pole", "support_large_01"), at * Transform3D(Basis.IDENTITY, Vector3(0, 6.3, 0)), Color.WHITE, null, true, 0.0, 120.0)
		_batch.add(_part("power_pole", "insulators_large"), at * Transform3D(Basis.IDENTITY, Vector3(0, 6.45, 0)), Color.WHITE, null, false, 0.0, 80.0)
		if k < 2:
			for w: float in [-0.4, 0.0, 0.4]:
				_box(Vector3(0.025, 0.025, 30.0), Vector3(pole_x + w * 1.3 + 0.1, 8.7, pole_z - 15.0), wire, false, 0.0, false, 90.0)


func _clutter(x: float, z: float, side: float) -> void:
	match _rng.randi() % 5:
		0:
			for k in 4:
				_prop("trashbag", Vector3(x - side * _rng.randf() * 0.3, 0.01, z + k * 0.55), _rng.randf() * TAU, _rng.randf_range(1.1, 1.5))
		1:
			_prop("metal_trash_can", Vector3(x, 0, z), _rng.randf() * TAU)
		2:
			for k in 3:
				_prop("wooden_crate_02", Vector3(x, 0.0, z + k * 1.1), _rng.randf_range(-0.2, 0.2))
		3:
			_prop("barrel_03", Vector3(x, 0, z), _rng.randf() * TAU)
			_prop("barrel_03", Vector3(x, 0, z + 0.75), _rng.randf() * TAU)
		4:
			_prop("old_tyre", Vector3(x + side * 0.35, 0.3, z), PI / 2 + 0.2)
			_prop("cardboard_box_01", Vector3(x, 0, z + 0.9), _rng.randf() * TAU, 1.3)
	_solid(Vector3(0.9, 1.0, 1.4), Vector3(x + side * 0.1, 0.5, z + 0.4))


func _street_furniture(west: float, east: float, north: float, south: float, alley: float) -> void:
	for k in 4:
		var z := lerpf(north + 8.0, south - 8.0, k / 3.0)
		_lamp(Vector3(west - 2.9, 0.16, z), PI / 2)
		_lamp(Vector3(east + 2.9, 0.16, z), PI / 2)
	for x: float in [west + 8, alley - 11, alley + 11, east - 8]:
		_lamp(Vector3(x, 0.16, south + 2.9), 0.0)
		_lamp(Vector3(x, 0.16, north - 2.9), 0.0)
	_prop("fire_hydrant", Vector3(west - 2.6, 0.16, south - 20), 0.0, 1.0, Color.WHITE, 60.0)
	_prop("fire_hydrant", Vector3(east - 14, 0.16, south + 2.6), 0.0, 1.0, Color.WHITE, 60.0)
	for k in 3:
		_prop("metal_trash_can", Vector3(_rng.randf_range(west + 4, alley - 12), 0.16, south + 2.5), _rng.randf() * TAU, 1.0, Color.WHITE, 60.0)


func _lamp(at: Vector3, yaw: float) -> void:
	_prop("street_lamp_01", at, yaw, 1.35, Color.WHITE, 120.0)
	_solid(Vector3(0.3, 5, 0.3), at + Vector3(0, 2.5, 0))


## Buildings on the far side of the outer streets.
func _ring() -> void:
	var data := roads.config
	var columns: int = (data["avenues"] as Array).size()
	var rows: int = (data["streets"] as Array).size()
	var west := _x(0) - _front
	var east := _x(columns - 1) + _front
	var south := _z(0) + _front
	var north := _z(rows - 1) - _front
	var gate := _x(int(data["landfill"]["avenue"]))
	var walk := _front - _road
	_ring_side(Vector3(west, 0, north), PI / 2, south - north)
	_ring_side(Vector3(east, 0, south), -PI / 2, south - north)
	_ring_side(Vector3(west, 0, south), PI, east - west)
	_ring_side(Vector3(gate - _front, 0, north), 0.0, gate - _front - west)
	_ring_side(Vector3(east, 0, north), 0.0, east - gate - _front)
	_walk_strip(Vector2(west, north), Vector2(west + walk, south))
	_walk_strip(Vector2(east - walk, north), Vector2(east, south))
	_walk_strip(Vector2(west + walk, south - walk), Vector2(east - walk, south))
	_walk_strip(Vector2(west + walk, north), Vector2(gate - _road, north + walk))
	_walk_strip(Vector2(gate + _road, north), Vector2(east - walk, north + walk))


func _ring_side(origin: Vector3, yaw: float, long: float) -> void:
	var face := Transform3D(Basis(Vector3.UP, yaw), origin)
	var bays := int(floorf(long / BAY + 0.01))
	var bay := 0
	while bay < bays:
		var count := mini(_rng.randi_range(7, 12), bays - bay)
		if bays - bay - count < 4:
			count = bays - bay
		var floors := _rng.randi_range(3, 6)
		var kit := "fac" if _rng.randf() < 0.55 else "apt"
		var tint: Color = _pick_tint(kit, PLASTER)
		var here := face * Transform3D(Basis.IDENTITY, Vector3(-BAY * bay, 0, 0))
		_facade(here, count, floors, kit, tint, _shop_front)
		var a := here * Vector3(0, 0, 0)
		var b := here * Vector3(-BAY * count, 0, -RING_DEPTH)
		_mass(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(maxf(a.x, b.x), maxf(a.z, b.z)), floors, kit, tint)
		bay += count
	var middle := face * Vector3(-long / 2, 7, -RING_DEPTH / 2)
	_solid(Vector3(long, 14, RING_DEPTH), middle, yaw)


func _skyline() -> void:
	var walls: Array[String] = ["facade018a", "facade020a", "facade006"]
	var middle := Vector3(166, 0, -110)
	for i in 34:
		var angle := TAU * i / 34.0
		var out := Vector3(sin(angle) * (235.0 + _rng.randf() * 70.0), 0, cos(angle) * (190.0 + _rng.randf() * 60.0))
		# Leave the north open: that is where the landfill hill is.
		if out.z < -120.0:
			continue
		var height := 34.0 + _rng.randf() * 85.0
		var wide := 24.0 + _rng.randf() * 14.0
		var at := middle + out + Vector3(0, height / 2, 0)
		_batch.add(_unit_box, Transform3D(Basis.from_scale(Vector3(wide, height, wide)), at), Color.WHITE, ArtKit.tiled(walls[i % 3], 0.06, Color(0.95, 0.95, 0.97), 0.8), false)


func _parked_cars() -> void:
	var data := roads.config
	var curb := _road - 1.1
	var kinds := ["sedan", "suv", "pickup"]
	var colors: Array[Color] = [Color(0.62, 0.63, 0.65), Color(0.33, 0.04, 0.04), Color(0.07, 0.12, 0.24), Color(0.05, 0.05, 0.055), Color(0.75, 0.74, 0.7), Color(0.1, 0.2, 0.16)]
	for street in roads.streets:
		if street.alley or street.one_way:
			continue
		var a := roads.point_at(street.a)
		var b := roads.point_at(street.b)
		if b.y < _z((data["streets"] as Array).size() - 1) - 1.0:
			continue
		var way := (b - a).normalized()
		var spot := 17.0
		while spot < a.distance_to(b) - 17.0:
			for side: float in [-1.0, 1.0]:
				if _rng.randf() > 0.3:
					continue
				var at := a + way * spot + Vector2(-way.y, way.x) * curb * side
				var car := ArtKit.model(kinds[_rng.randi() % 3], {"paint": colors[_rng.randi() % colors.size()], "dirt": 0.25, "lamp": 0.5})
				car.position = Vector3(at.x, 0, at.y)
				car.rotation.y = atan2(-way.x, -way.y) + (PI if side < 0 else 0.0)
				for mesh in ArtKit.meshes(car):
					mesh.visibility_range_end = 95.0
				add_child(car)
				_solid(Vector3(1.9, 1.5, 4.6), car.position + Vector3(0, 0.75, 0), car.rotation.y)
			spot += 6.5

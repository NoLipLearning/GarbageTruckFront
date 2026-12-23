# NET: local-only (static scenery; tipped trash belongs to the game, not to this)
class_name Landfill
extends Scenery
## The dump at the end of the north road: a truck scale, a flat tipping bench and a trash
## hill with machines working on it. Sizes come from data/city.json, "landfill".

const STEP := 4.0
const CITY_EDGE_Z := -240.0
const TRASH_TINTS: Array[Color] = [Color(0.75, 0.75, 0.73), Color(0.5, 0.5, 0.5), Color(0.13, 0.13, 0.14), Color(0.2, 0.3, 0.5), Color(0.5, 0.42, 0.3), Color(0.55, 0.2, 0.15), Color(0.25, 0.42, 0.28)]

var _road_x := 0.0
var _bench := Vector2.ZERO
var _half := Vector2.ZERO
var _noise := FastNoiseLite.new()
var _readout: Label3D
var _dozer: Node3D
var _clock := 0.0


func build(roads: RoadMap) -> void:
	var data: Dictionary = roads.config["landfill"]
	_road_x = roads.config["avenues"][int(data["avenue"])]
	_bench = RoadMap.vec2(data["bench"])
	_half = RoadMap.vec2(data["bench_half"])
	_noise.seed = 4
	_noise.frequency = 0.035
	_begin(7)
	_ground()
	_road_in(float(data["scale_z"]))
	_scale_house(float(data["scale_z"]))
	_tip_zone(RoadMap.vec2(data["tip_center"]), RoadMap.vec2(data["tip_half"]))
	_trash()
	_fences()
	_finish()
	_dozer = ArtKit.model("dozer")
	add_child(_dozer)
	var compactor := ArtKit.model("compactor")
	compactor.position = Vector3(_bench.x + 30, _height(_bench.x + 30, _bench.y - 36), _bench.y - 36)
	compactor.rotation = Vector3(0.2, 0.9, 0)
	add_child(compactor)


## Hill height. Flat on the bench and along the road, rising everywhere else.
func _height(x: float, z: float) -> float:
	var local := Vector2(x, z) - _bench
	var out := Vector2(maxf(0.0, absf(local.x) - _half.x), maxf(0.0, absf(local.y) - _half.y)).length()
	var tall := 17.0 if local.y < -_half.y * 0.5 else 6.0
	var rise := smoothstep(0.0, 34.0, out)
	var bumps := (_noise.get_noise_2d(x, z) * 3.0 + _noise.get_noise_2d(x * 4, z * 4) * 0.8) * smoothstep(0.0, 14.0, out)
	var height := rise * tall + bumps
	if local.y > 0.0:
		height *= smoothstep(9.0, 24.0, absf(x - _road_x))
	if BlockKit.blocky():
		return snappedf(maxf(0.0, height), 1.0) - 0.02
	return maxf(0.0, height) - 0.02


func _ground() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low := Vector2(_bench.x - 120, _bench.y - 90)
	var columns := int(240.0 / STEP)
	var rows := int((CITY_EDGE_Z - low.y) / STEP)
	if BlockKit.blocky():
		for j in rows:
			for i in columns:
				var x := low.x + (i + 0.5) * STEP
				var z := low.y + (j + 0.5) * STEP
				var top := _height(x, z)
				_batch.add(_unit_box, Transform3D(Basis.from_scale(Vector3(STEP, 8.0, STEP)), Vector3(x, top - 4.0, z)), Color(0.80, 0.60, 0.40).darkened(0.05 * ((i + j) % 2) + 0.03 * fposmod(top, 3.0)), BlockKit.material(Color.WHITE, true), false)
		return
	for j in rows + 1:
		for i in columns + 1:
			var x := low.x + i * STEP
			var z := low.y + j * STEP
			tool.set_uv(Vector2(x, z) * 0.16)
			tool.add_vertex(Vector3(x, _height(x, z), z))
	for j in rows:
		for i in columns:
			var a := j * (columns + 1) + i
			for index: int in [a, a + 1, a + columns + 1, a + 1, a + columns + 2, a + columns + 1]:
				tool.add_index(index)
	tool.generate_normals()
	tool.generate_tangents()
	var ground := MeshInstance3D.new()
	ground.mesh = tool.commit()
	var mud := StandardMaterial3D.new()
	mud.albedo_texture = ArtKit.texture("mud_diff")
	mud.albedo_color = Color(0.5, 0.43, 0.35)
	mud.normal_enabled = true
	mud.normal_texture = ArtKit.texture("mud_nor")
	mud.roughness = 0.95
	ground.material_override = mud
	add_child(ground)


func _road_in(scale_z: float) -> void:
	var from := CITY_EDGE_Z + 11.0
	var to := _bench.y + _half.y + 14.0
	_box(Vector3(9.0, 0.06, from - to), Vector3(_road_x, 0.0, (from + to) / 2), ArtKit.tiled("asphalt010", 0.2, Color(0.8, 0.77, 0.72)), false, 0.0, false)
	for side: float in [-1.0, 1.0]:
		var z := from - 2.0
		while z > to:
			if absf(z - scale_z) > 9.0:
				_prop("concrete_road_barrier", Vector3(_road_x + side * 7.4, 0, z), PI / 2, 1.2, Color.WHITE, 140.0)
			z -= 2.4
		_solid(Vector3(0.8, 6, from - to + 4), Vector3(_road_x + side * 7.6, 3, (from + to) / 2))


func _scale_house(z: float) -> void:
	_box(Vector3(3.6, 0.1, 14.0), Vector3(_road_x, 0.03, z), ArtKit.flat(Color(0.32, 0.33, 0.34), 0.5, 0.5), false, 0.0, false)
	var yellow := ArtKit.flat(Color(0.9, 0.62, 0.05), 0.6)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.18, 0.12, 14.0), Vector3(_road_x + side * 1.9, 0.06, z), yellow, false, 0.0, false)
	var wall := ArtKit.flat(Color(0.78, 0.76, 0.7), 0.8)
	_box(Vector3(3.2, 2.9, 6.0), Vector3(_road_x - 6.6, 1.45, z), wall)
	_box(Vector3(3.8, 0.25, 6.8), Vector3(_road_x - 6.6, 3.0, z), ArtKit.flat(Color(0.2, 0.32, 0.24), 0.7))
	_box(Vector3(0.1, 1.0, 3.0), Vector3(_road_x - 4.98, 1.7, z), ArtKit.flat(Color(0.05, 0.07, 0.08), 0.1), false, 0.0, false)
	_box(Vector3(0.2, 5.4, 0.2), Vector3(_road_x + 5.6, 2.7, z - 7), ArtKit.flat(Color(0.2, 0.2, 0.2), 0.6))
	_box(Vector3(5.6, 1.7, 0.2), Vector3(_road_x + 3.6, 5.6, z - 7), ArtKit.flat(Color(0.03, 0.035, 0.03), 0.5))
	_readout = _board("0 LB", Vector3(_road_x + 3.6, 5.35, z - 6.88), 0.011, Color(1.0, 0.35, 0.1))
	_board("PORT ASHBY LANDFILL", Vector3(_road_x + 3.6, 6.15, z - 6.88), 0.0055, Color(0.95, 0.92, 0.84))


func _board(text: String, at: Vector3, pixel: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = load(ArtKit.ROOT + "fonts/LilitaOne-Regular.ttf")
	label.font_size = 64
	label.pixel_size = pixel
	label.outline_size = 0
	label.modulate = color
	label.position = at
	add_child(label)
	return label


func show_weight(pounds: float) -> void:
	_readout.text = "%s LB" % SliceHud._commas(roundi(pounds))


func _tip_zone(middle: Vector2, half: Vector2) -> void:
	var paint := ArtKit.flat(Color(0.95, 0.5, 0.05), 0.8)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var at := Vector3(middle.x + sx * half.x, 0, middle.y + sz * half.y)
			_box(Vector3(0.12, 2.2, 0.12), at + Vector3(0, 1.1, 0), ArtKit.flat(Color(0.8, 0.8, 0.78), 0.7))
			_box(Vector3(0.9, 0.5, 0.04), at + Vector3(0.45, 1.95, 0), paint)
	_box(Vector3(0.2, 3.2, 0.2), Vector3(middle.x, 1.6, middle.y - half.y - 1.5), ArtKit.flat(Color(0.3, 0.28, 0.25), 0.8))
	_box(Vector3(4.6, 1.3, 0.12), Vector3(middle.x, 3.4, middle.y - half.y - 1.5), paint)
	_board("DUMP HERE", Vector3(middle.x, 3.4, middle.y - half.y - 1.42), 0.012, Color(0.08, 0.05, 0.02))


## Thousands of pieces on the hill, drawn as batches with nothing to collide with.
func _trash() -> void:
	for i in 5200:
		var x := _bench.x + _rng.randf_range(-62, 62)
		var z := _bench.y - _half.y + _rng.randf_range(-46.0, 3.0)
		var on_bench := z > _bench.y - _half.y
		if on_bench and _rng.randf() < 0.75:
			continue
		var at := Vector3(x, _height(x, z) + 0.12, z)
		var spin := _rng.randf() * TAU
		var tint := TRASH_TINTS[_rng.randi() % TRASH_TINTS.size()].darkened(_rng.randf_range(0.15, 0.6))
		var far := 170.0 if i % 3 == 0 else 110.0
		if _rng.randf() < 0.55:
			var flat_box := Basis.from_euler(Vector3(_rng.randf_range(-0.6, 0.6), spin, _rng.randf_range(-0.6, 0.6))) * Basis.from_scale(Vector3(_rng.randf_range(0.4, 1.5), _rng.randf_range(0.06, 0.5), _rng.randf_range(0.3, 1.1)))
			_batch.add(_unit_box, Transform3D(flat_box, at), tint, ArtKit.tinted(), false, 0.0, far)
		elif _rng.randf() < 0.75:
			_prop("trashbag", at, spin, _rng.randf_range(1.2, 2.4), Color.WHITE.darkened(_rng.randf() * 0.7), far)
		else:
			_prop(["cardboard_box_01", "old_tyre", "plastic_crate_01"][_rng.randi() % 3], at, spin, _rng.randf_range(1.0, 1.6), Color.WHITE, 90.0)


## Keep the truck off the steep ground.
func _fences() -> void:
	var out := _half + Vector2(3, 3)
	_solid(Vector3(out.x * 2, 8, 2), Vector3(_bench.x, 4, _bench.y - out.y - 1))
	for side: float in [-1.0, 1.0]:
		_solid(Vector3(2, 8, out.y * 2 + 4), Vector3(_bench.x + side * (out.x + 1), 4, _bench.y))
		var gap := 12.0
		var wide := out.x - gap
		_solid(Vector3(wide, 8, 2), Vector3(_bench.x + side * (gap + wide / 2), 4, _bench.y + out.y + 9))
		_solid(Vector3(8, 8, 2), Vector3(_road_x + side * 11.5, 4, _bench.y + out.y + 9))


## The dozer grinds back and forth along the foot of the hill.
func _process(delta: float) -> void:
	_clock += delta
	if _dozer == null:
		return
	var along := sin(_clock * 0.09) * 26.0
	var way := signf(cos(_clock * 0.09))
	var z := _bench.y - _half.y - 6.0
	var x := _bench.x + along
	var here := _height(x, z)
	_dozer.position = Vector3(x, here, z)
	_dozer.rotation = Vector3(atan2(_height(x + way * 2.0, z) - here, 2.0), -PI / 2 * way, 0)

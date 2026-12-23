# NET: local-only (static scenery, identical on every peer)
class_name Alley
extends Node3D
## Hand-placed back alley off a city street, built from the placeholder kit.
## Runs along -Z from the street (z = 10) to a dead end (z = END_Z).

const STREET_Z := 10.0
const END_Z := -92.0
const BAY := 3.0

var half_width := 6.5
var _batch := MeshBatch.new()
var _rng := RandomNumberGenerator.new()
var _unit_box := BoxMesh.new()
var _library: Dictionary = {}
var _sources: Array[Node3D] = []
var _body := StaticBody3D.new()


func build(width: float) -> void:
	half_width = width
	_rng.seed = 11
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)
	_sky_and_sun()
	_ground()
	for side: float in [-1.0, 1.0]:
		var z := END_Z
		while z < STREET_Z - 1.0:
			var bays := mini(_rng.randi_range(5, 8), int(roundf((STREET_Z - z) / BAY)))
			_building(side, z, bays, _rng.randi_range(4, 6))
			z += bays * BAY
	_dead_end()
	_street()
	_skyline()
	_clutter()
	_batch.flush(self)
	for source in _sources:
		source.free()


func _sky_and_sun() -> void:
	var environment := Environment.new()
	var sky := Sky.new()
	var panorama := PanoramaSkyMaterial.new()
	panorama.panorama = load("res://assets/slice/sky/day.exr")
	sky.sky_material = panorama
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 2.1
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_white = 6.0
	environment.ssao_enabled = true
	environment.ssao_intensity = 2.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	environment.glow_bloom = 0.02
	environment.glow_hdr_threshold = 1.2
	environment.fog_enabled = true
	environment.fog_density = 0.0022
	environment.fog_light_color = Color(0.66, 0.72, 0.80)
	environment.fog_sky_affect = 0.1
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.08
	environment.adjustment_contrast = 1.04
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-1.12, -0.5, 0)
	sun.light_energy = 1.9
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 75.0
	sun.directional_shadow_blend_splits = true
	add_child(sun)
	# Soft light bounced off the sunny wall, so the shaded side is not black.
	var bounce := DirectionalLight3D.new()
	bounce.rotation = Vector3(-0.5, 1.2, 0)
	bounce.light_energy = 0.45
	bounce.light_color = Color(1.0, 0.86, 0.74)
	bounce.light_specular = 0.0
	add_child(bounce)


func _box(size: Vector3, at: Vector3, material: Material, solid := false, yaw := 0.0) -> void:
	var where := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), at)
	_batch.add(_unit_box, where, Color.WHITE, material)
	if solid:
		_solid(size, at, yaw)


func _solid(size: Vector3, at: Vector3, yaw := 0.0) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	shape.rotation.y = yaw
	_body.add_child(shape)


func _source(file: String) -> Node3D:
	var root := (load(ArtKit.ROOT + "models/" + file + ".glb") as PackedScene).instantiate() as Node3D
	_sources.append(root)
	return root


## One named piece from a multi-part model such as fac.glb.
func _part(file: String, part: String) -> Mesh:
	if not _library.has(file):
		var found := {}
		for mesh_node in ArtKit.meshes(_source(file)):
			found[String(mesh_node.name)] = mesh_node.mesh
		_library[file] = found
	return (_library[file] as Dictionary).get(part)


func _prop(file: String, at: Vector3, yaw := 0.0, scale_by := 1.0, tint := Color.WHITE) -> void:
	var key := "prop:" + file
	if not _library.has(key):
		_library[key] = _source(file)
	_batch.add_model(_library[key], Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_by), at), tint)


func _ground() -> void:
	_solid(Vector3(200, 2, 260), Vector3(0, -1, -20))
	var asphalt := ArtKit.tiled("asphalt010", 0.2, Color(0.92, 0.9, 0.88))
	_box(Vector3(160, 0.1, 200), Vector3(0, -0.05, -20), asphalt)
	# Concrete gutter strip and drain grates down each wall.
	var gutter := ArtKit.tiled("concrete034", 0.5, Color(0.6, 0.59, 0.56))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.7, 0.03, STREET_Z - END_Z), Vector3(side * (half_width - 0.35), 0.01, (STREET_Z + END_Z) / 2), gutter)
	for z: float in [-4.0, -29.0, -60.0]:
		_batch.add_model(_manhole(), Transform3D(Basis(Vector3.UP, z), Vector3(0.6, 0.004, z)))
	var puddle := ArtKit.flat(Color(0.06, 0.06, 0.065, 0.3), 0.12)
	puddle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.004
	for i in 9:
		var spot := Vector3(_rng.randf_range(-4.5, 4.5), 0.004, -8.0 - i * 9.0)
		_batch.add(disc, Transform3D(Basis(Vector3.UP, _rng.randf() * 3.0) * Basis.from_scale(Vector3(_rng.randf_range(0.6, 1.7), 1, _rng.randf_range(0.4, 0.9))), spot), Color.WHITE, puddle, false)


func _manhole() -> Node3D:
	if not _library.has("prop:water_manhole_cover"):
		_library["prop:water_manhole_cover"] = _source("water_manhole_cover")
	return _library["prop:water_manhole_cover"]


const WINDOWS := [
	["wall_window_centered_large_01", "window_centered_large_01"],
	["wall_window_centered_medium_01", "window_centered_medium_01"],
	["wall_window_centered_double_01", "window_centered_double_01"],
	["wall_window_centered_small_01", "window_centered_small_01"],
]
const TINTS: Array[Color] = [Color(1, 1, 1), Color(0.92, 0.86, 0.80), Color(0.80, 0.74, 0.72), Color(1.0, 0.92, 0.82)]


## side -1 is the left wall, +1 the right; z0 is the far end.
func _building(side: float, z0: float, bays: int, floors: int) -> void:
	var long := bays * BAY
	var height := floors * BAY
	var face := Transform3D(Basis(Vector3.UP, PI / 2 if side < 0 else -PI / 2), Vector3(side * half_width, 0, z0 if side < 0 else z0 + long))
	_facade(face, bays, floors, true)
	var tint := Color(0.86, 0.80, 0.77)
	_box(Vector3(12, height + 0.5, long - 0.02), Vector3(side * (half_width + 6.3), height / 2 + 0.25, z0 + long / 2), ArtKit.tiled("factory", 0.34, tint))
	_solid(Vector3(4, 12, long), Vector3(side * (half_width + 1.98), 6, z0 + long / 2))


func _facade(face: Transform3D, bays: int, floors: int, alley_side: bool) -> void:
	var tint: Color = TINTS[_rng.randi() % TINTS.size()]
	var main: Array = WINDOWS[_rng.randi() % 3]
	var escape_bay := _rng.randi_range(1, bays - 2) if bays > 3 else -9
	for level in floors:
		for bay in bays:
			var at := face * Transform3D(Basis.IDENTITY, Vector3(-BAY * bay, BAY * level, 0))
			if level == 0 and alley_side:
				_ground_floor(at, tint, bay)
				continue
			_batch.add(_part("fac", main[0]), at, tint)
			_batch.add(_part("fac", main[1]), at)
			if alley_side and _rng.randf() < 0.13 and bay != escape_bay:
				_batch.add_model(_aircon(), at * Transform3D(Basis.IDENTITY, Vector3(-1.5, 0.45, 0.24)))
	for bay in bays:
		_batch.add(_part("fac", "crown_standard_standard_01"), face * Transform3D(Basis.IDENTITY, Vector3(-BAY * bay, BAY * floors, 0)), tint)
		_batch.add(_part("fac", "cornice01_standard_standard_01"), face * Transform3D(Basis.IDENTITY, Vector3(-BAY * bay, BAY, 0)), tint)
	if alley_side and escape_bay > 0:
		_fire_escape(face * Transform3D(Basis.IDENTITY, Vector3(-BAY * (escape_bay + 0.5), 0, 0)), floors)


func _ground_floor(at: Transform3D, tint: Color, bay: int) -> void:
	var roll := _rng.randf()
	if roll < 0.18:
		_batch.add(_part("fac", "wall_door_centered_large_01"), at, tint)
		_batch.add(_part("fac", "door_centered_large_01"), at)
		return
	_batch.add(_part("fac", "wall_standard_standard_01"), at, tint)
	if roll < 0.42:
		var shutter := "rollershutter_door_graffiti" if _rng.randf() < 0.5 else "rollershutter_door"
		for half: float in [-0.54, 0.54]:
			_batch.add(_part("rollershutter", shutter), at * Transform3D(Basis.IDENTITY, Vector3(-1.5 + half, 0, 0.01)))
	elif roll < 0.62:
		var pipe := ArtKit.flat(Color(0.34, 0.33, 0.31), 0.6, 0.4)
		_batch.add(_unit_box, at * Transform3D(Basis.from_scale(Vector3(0.12, 3.0, 0.12)), Vector3(-2.6, 1.5, 0.09)), Color.WHITE, pipe)
		_batch.add(_unit_box, at * Transform3D(Basis.from_scale(Vector3(0.5, 0.7, 0.2)), Vector3(-1.2, 1.5, 0.1)), Color.WHITE, ArtKit.flat(Color(0.45, 0.47, 0.46), 0.5, 0.5))


func _aircon() -> Node3D:
	if not _library.has("prop:aircon"):
		_library["prop:aircon"] = _source("aircon")
	return _library["prop:aircon"]


func _fire_escape(face: Transform3D, floors: int) -> void:
	for level in range(1, floors):
		var at := face * Transform3D(Basis.IDENTITY, Vector3(0, BAY * level + 0.35, 0.95))
		_batch.add(_part("fire_escape", "modular_fire_escape_platform_middle"), at)
		_batch.add(_part("fire_escape", "modular_fire_escape_railing_middle"), at * Transform3D(Basis.IDENTITY, Vector3(0.05, 0.66, 0.25)))


func _dead_end() -> void:
	var brick := ArtKit.tiled("factory", 0.34, Color(0.78, 0.70, 0.66))
	_box(Vector3(half_width * 2 + 1, 5.2, 0.5), Vector3(0, 2.6, END_Z), brick, true)
	_box(Vector3(half_width * 2 + 1, 0.2, 0.8), Vector3(0, 5.25, END_Z), ArtKit.tiled("concrete034", 0.5, Color(0.7, 0.68, 0.64)))
	var yellow := ArtKit.flat(Color(0.85, 0.62, 0.05), 0.6)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 4.6, 0, END_Z + 1.2)
		_box(Vector3(0.22, 1.1, 0.22), at + Vector3(0, 0.55, 0), yellow, true)


func _street() -> void:
	# The street the alley opens onto, so looking back shows a city and not a void.
	var walk := ArtKit.tiled("concrete034", 0.33, Color(0.84, 0.82, 0.78))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(40, 0.16, 3.6), Vector3(side * (half_width + 20.4), 0.08, STREET_Z + 2.2), walk, true)
	_box(Vector3(100, 0.16, 4), Vector3(0, 0.08, STREET_Z + 21), walk, true)
	var paint := ArtKit.flat(Color(0.75, 0.55, 0.1), 0.8)
	for i in 14:
		_box(Vector3(3.0, 0.012, 0.13), Vector3(-39 + i * 6.0, 0.006, STREET_Z + 11.5), paint)
	_facade(Transform3D(Basis(Vector3.UP, PI), Vector3(-36, 0, STREET_Z + 23)), 24, 5, false)
	_box(Vector3(80, 15.4, 8), Vector3(0, 7.7, STREET_Z + 27.3), ArtKit.tiled("factory", 0.34, Color(0.8, 0.75, 0.72)))
	for side: float in [-1.0, 1.0]:
		_facade(Transform3D(Basis.IDENTITY, Vector3(side * (half_width + 0.02) + (24.0 if side > 0 else 0.0), 0, STREET_Z + 0.4)), 8, 4, false)
		_box(Vector3(24, 12.4, 6), Vector3(side * (half_width + 12), 6.2, STREET_Z - 3.0), ArtKit.tiled("factory", 0.34, Color(0.86, 0.8, 0.77)))
		_solid(Vector3(2, 6, 30), Vector3(side * 34, 3, STREET_Z + 10))
	_solid(Vector3(80, 6, 2), Vector3(0, 3, STREET_Z + 24))
	for car: Array in [["sedan", -14.0, Color(0.62, 0.63, 0.65)], ["suv", 13.0, Color(0.33, 0.04, 0.04)], ["pickup", 21.0, Color(0.07, 0.12, 0.24)]]:
		var vehicle := ArtKit.model(car[0], {"paint": car[2], "dirt": 0.25, "lamp": 0.5})
		vehicle.position = Vector3(car[1], 0, STREET_Z + 17.6)
		vehicle.rotation.y = PI / 2
		add_child(vehicle)
		_solid(Vector3(4.6, 1.5, 1.9), vehicle.position + Vector3(0, 0.75, 0))


func _skyline() -> void:
	var walls: Array[String] = ["facade018a", "facade020a", "facade006"]
	for i in 26:
		var angle := TAU * i / 26.0
		var far := 105.0 + _rng.randf() * 70.0
		var height := 26.0 + _rng.randf() * 60.0
		var at := Vector3(sin(angle) * far * 0.8, height / 2, -35.0 + cos(angle) * far)
		var wide := 20.0 + _rng.randf() * 12.0
		_batch.add(_unit_box, Transform3D(Basis.from_scale(Vector3(wide, height, wide)), at), Color.WHITE, ArtKit.tiled(walls[i % 3], 0.06, Color(0.95, 0.95, 0.97), 0.8), false)


func _clutter() -> void:
	# Against the walls only: the driving line and the dumpster spots stay clear.
	var spots: Array[float] = [-2.0, -9.0, -21.0, -27.0, -34.0, -51.0, -58.0, -66.0, -84.0]
	for i in spots.size():
		for side: float in [-1.0, 1.0]:
			if _rng.randf() < 0.3:
				continue
			var x := side * (half_width - 0.6)
			match _rng.randi() % 5:
				0:
					for k in 4:
						_prop("trashbag", Vector3(x - side * _rng.randf() * 0.4, 0.01, spots[i] + k * 0.55), _rng.randf() * TAU, _rng.randf_range(1.1, 1.5))
				1:
					_prop("metal_trash_can", Vector3(x, 0, spots[i]), _rng.randf() * TAU)
				2:
					for k in 3:
						_prop("wooden_crate_02", Vector3(x, 0.0, spots[i] + k * 1.1), _rng.randf_range(-0.2, 0.2))
				3:
					_prop("barrel_03", Vector3(x, 0, spots[i]), _rng.randf() * TAU)
					_prop("barrel_03", Vector3(x - side * 0.1, 0, spots[i] + 0.75), _rng.randf() * TAU)
				4:
					_prop("old_tyre", Vector3(x + side * 0.35, 0.3, spots[i]), PI / 2 + 0.2)
					_prop("cardboard_box_01", Vector3(x, 0, spots[i] + 0.9), _rng.randf() * TAU, 1.3)
			_solid(Vector3(0.9, 1.0, 1.4), Vector3(x + side * 0.1, 0.5, spots[i] + 0.4))
	_prop("sofa_01", Vector3(half_width - 0.7, 0, -88.5), -PI / 2)
	_power_line()


func _power_line() -> void:
	var wire := ArtKit.flat(Color(0.03, 0.03, 0.03), 0.8)
	var x := -(half_width - 0.35)
	for z: float in [4.0, -26.0, -56.0, -86.0]:
		var at := Transform3D(Basis(Vector3.UP, PI / 2).scaled(Vector3.ONE * 1.3), Vector3(x, 0, z))
		_batch.add(_part("power_pole", "pole_large"), at)
		_batch.add(_part("power_pole", "support_large_01"), at * Transform3D(Basis.IDENTITY, Vector3(0, 6.3, 0)))
		_batch.add(_part("power_pole", "insulators_large"), at * Transform3D(Basis.IDENTITY, Vector3(0, 6.45, 0)))
		if z > -86.0:
			for k: float in [-0.4, 0.0, 0.4]:
				_box(Vector3(0.025, 0.025, 30.0), Vector3(x + k * 1.3 + 0.1, 8.7, z - 15.0), wire)

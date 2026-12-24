# NET: local-only (static scenery, identical on every peer)
class_name Scenery
extends Node3D
## Building kit shared by the city and the landfill: boxes, props, walls and fire escapes
## from the placeholder models, drawn in batches.

const BAY := 3.0

var _batch := MeshBatch.new()
var _rng := RandomNumberGenerator.new()
var _unit_box := BoxMesh.new()
var _library: Dictionary = {}
var _sources: Array[Node3D] = []
var _body := StaticBody3D.new()


func _begin(random_seed: int) -> void:
	_rng.seed = random_seed
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)


func _finish() -> void:
	_batch.flush(self)
	for source in _sources:
		source.free()
	_sources.clear()
	_library.clear()


func _box(size: Vector3, at: Vector3, material: Material, solid := false, yaw := 0.0, shadow := true, far := 0.0) -> void:
	var where := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), at)
	_batch.add(_unit_box, where, Color.WHITE, material, shadow, 0.0, far)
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
	var made := BlockKit.model(file)
	_sources.append(made)
	return made


func _prop(file: String, at: Vector3, yaw := 0.0, scale_by := 1.0, tint := Color.WHITE, far := 90.0) -> void:
	var key := "prop:" + file
	if not _library.has(key):
		_library[key] = _source(file)
	_batch.add_model(_library[key], Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_by), at), tint, true, far)


func _manhole() -> Node3D:
	if not _library.has("prop:water_manhole_cover"):
		_library["prop:water_manhole_cover"] = _source("water_manhole_cover")
	return _library["prop:water_manhole_cover"]


## Metres beyond which small wall parts are left out.
const NEAR := 105.0


func _aircon() -> Node3D:
	if not _library.has("prop:aircon"):
		_library["prop:aircon"] = _source("aircon")
	return _library["prop:aircon"]


const VIVID: Array[Color] = [Color(0.93, 0.42, 0.35), Color(0.98, 0.76, 0.33), Color(0.36, 0.72, 0.70), Color(0.45, 0.66, 0.92), Color(0.80, 0.47, 0.36), Color(0.62, 0.80, 0.48), Color(0.74, 0.58, 0.86), Color(0.95, 0.86, 0.70)]


func _pick_tint() -> Color:
	return VIVID[_rng.randi() % VIVID.size()]


func _slab(at: Transform3D, middle: Vector3, size: Vector3, color: Color, far := 0.0, shadow := false) -> void:
	_batch.add(_unit_box, at * Transform3D(Basis.from_scale(size), middle), color, ArtKit.tinted(), shadow, 0.0, far)


func _fire_escape(face: Transform3D, floors: int) -> void:
	for level in range(1, floors):
		var here := face * Transform3D(Basis.IDENTITY, Vector3(0, BAY * level + 0.2, 0))
		_slab(here, Vector3(0, 0, 0.6), Vector3(2.9, 0.16, 1.2), Color(0.3, 0.32, 0.4), 130.0, true)
		_slab(here, Vector3(0, 0.9, 1.14), Vector3(2.9, 0.14, 0.12), Color(0.3, 0.32, 0.4), 130.0)
		for x: float in [-1.38, -0.46, 0.46, 1.38]:
			_slab(here, Vector3(x, 0.45, 1.14), Vector3(0.12, 0.9, 0.12), Color(0.3, 0.32, 0.4), 90.0)


## Fat window frames, one row of blocks per floor and a chunky ledge on top.
func _facade(face: Transform3D, bays: int, floors: int, tint: Color, ground_floor: Callable) -> void:
	var trim := Color(0.98, 0.96, 0.9) if _rng.randf() < 0.6 else tint.darkened(0.35)
	var glass: Color = [Color(0.42, 0.70, 0.88), Color(0.35, 0.58, 0.80), Color(0.55, 0.80, 0.92)][_rng.randi() % 3]
	var tall := _rng.randf_range(1.5, 1.9)
	for level in floors:
		for bay in bays:
			var at := face * Transform3D(Basis.IDENTITY, Vector3(-BAY * bay, BAY * level, 0))
			if level == 0 and ground_floor.is_valid():
				ground_floor.call(at, tint, bay)
				continue
			_slab(at, Vector3(-1.5, 1.6, -0.15), Vector3(1.7, tall + 0.35, 0.5), trim, 190.0)
			var lit := _rng.randf() < 0.14
			_slab(at, Vector3(-1.5, 1.6, -0.1), Vector3(1.3, tall, 0.5), Color(1.0, 0.88, 0.5) if lit else glass)
			_slab(at, Vector3(-1.5, 1.6 - tall / 2 - 0.22, 0.08), Vector3(2.0, 0.2, 0.5), trim, 110.0)
	var long := BAY * bays
	_slab(face, Vector3(-long / 2, BAY * floors + 0.3, 0.05), Vector3(long, 0.7, 0.9), trim, 0.0, true)
	_slab(face, Vector3(-long / 2, BAY + 0.05, -0.05), Vector3(long, 0.3, 0.6), trim)

# NET: local-only
class_name BlockKit
extends RefCounted
## The little-cube look: loads baked cube models and paints everything else with cubes.

const ROOT := "res://assets/cubes/"
## Cube size of the city itself, metres.
const WORLD_CELL := 0.5
const PAINTS := {
	"paint": Color(0.16, 0.68, 0.30), "paint2": Color(0.97, 0.95, 0.88), "accent": Color(1.0, 0.56, 0.08),
	"yellow": Color(1.0, 0.76, 0.10), "dump": Color(0.20, 0.45, 0.85), "black": Color(0.17, 0.18, 0.22),
	"lid": Color(0.20, 0.21, 0.26), "rubber": Color(0.15, 0.15, 0.18), "steel": Color(0.66, 0.70, 0.76),
	"rim": Color(0.93, 0.93, 0.90), "chrome": Color(0.84, 0.88, 0.93), "seat": Color(0.25, 0.22, 0.24),
	"glass": Color(0.42, 0.72, 0.88), "glassd": Color(0.30, 0.55, 0.74), "lamp": Color(1.0, 0.97, 0.78),
	"red": Color(0.92, 0.22, 0.18), "tailred": Color(0.92, 0.18, 0.15), "tailamber": Color(1.0, 0.62, 0.12),
	"taillight": Color(0.96, 0.96, 0.94), "beacon": Color(1.0, 0.66, 0.10), "screen": Color(0.45, 0.88, 0.95),
	"hazard": Color(0.95, 0.30, 0.20), "reflect": Color(0.98, 0.45, 0.22), "wood": Color(0.78, 0.55, 0.32),
	"card": Color(0.86, 0.67, 0.42), "bag": Color(0.22, 0.23, 0.30), "sofa": Color(0.86, 0.36, 0.48),
	"white": Color(0.98, 0.98, 0.96), "dark": Color(0.12, 0.12, 0.15), "tie": Color(0.98, 0.35, 0.30),
	"stone": Color(0.80, 0.80, 0.78), "blue": Color(0.22, 0.42, 0.78), "gold": Color(1.0, 0.80, 0.25),
}
## Paints that a copy can change, marked by the alpha of the baked colour.
const TAGS := {"paint": 0.2, "paint2": 0.4, "accent": 0.6, "dump": 0.8}

static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}


## Cubes drawn on by the shader. They stick to the map for scenery and to the model otherwise.
static func material(tint := Color.WHITE, in_world := false, windows := false, cell := WORLD_CELL) -> ShaderMaterial:
	var key := [tint, in_world, windows, cell]
	if not _materials.has(key):
		var made := ShaderMaterial.new()
		made.shader = load("res://world/blocky.gdshader")
		made.set_shader_parameter("cell", cell)
		made.set_shader_parameter("in_world", in_world)
		made.set_shader_parameter("base", Vector4(tint.r, tint.g, tint.b, 1))
		made.set_shader_parameter("windows", windows)
		_materials[key] = made
	return _materials[key]


## A fresh copy of a baked model. `colors` repaints the parts named in TAGS.
static func model(file: String, colors: Dictionary = {}) -> Node3D:
	var baked: CubeModel = load(ROOT + file + ".res")
	var root := Node3D.new()
	root.name = file
	for i in baked.parts.size():
		var part := baked.parts[i]
		var node: Node3D
		if part.has("points"):
			node = MeshInstance3D.new()
			(node as MeshInstance3D).mesh = _mesh(file, i, baked, colors)
		else:
			node = Node3D.new()
		node.name = part["name"]
		node.transform = part["at"]
		root.get_node(NodePath(part["parent"])).add_child(node)
	return root


static func _mesh(file: String, index: int, baked: CubeModel, colors: Dictionary) -> ArrayMesh:
	var key := [file, index, colors]
	if _meshes.has(key):
		return _meshes[key]
	var part := baked.parts[index]
	var tints: PackedColorArray = part["tints"]
	for name: String in TAGS:
		if colors.get(name) is Color:
			tints = tints.duplicate()
			var fresh := _toy(colors[name])
			for i in tints.size():
				if absf(tints[i].a - float(TAGS[name])) < 0.05:
					tints[i] = Color(fresh, tints[i].a)
	_meshes[key] = _commit(part["points"], part["normals"], tints, part["order"], baked.cell)
	return _meshes[key]


## The old paints were dark and dirty; lift them into toy colours.
static func _toy(given: Color) -> Color:
	return Color.from_hsv(given.h, minf(1.0, given.s * 0.85), clampf(0.5 + given.v * 0.75, 0.3, 0.95))


static func _commit(points: PackedVector3Array, normals: PackedVector3Array, tints: PackedColorArray, order: PackedInt32Array, cell: float) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = tints
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material(Color.WHITE, false, false, cell))
	return mesh


## A box for something that moves, snapped so its cubes come out whole.
static func box(parent: Node, size: Vector3, at: Vector3, color: Color, cell := 0.125) -> MeshInstance3D:
	var count := (size / cell).round().max(Vector3.ONE)
	var mesh := BoxMesh.new()
	mesh.size = count * cell
	mesh.material = material(color, false, false, cell)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node

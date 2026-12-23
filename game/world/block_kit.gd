# NET: local-only
class_name BlockKit
extends RefCounted
## Builds the blocky art in code: big smooth blocks, little cubes, or studded bricks.
## Part names and pivots match the old models, so the truck still animates the same way.

enum Look { REAL, BLOCKS, CUBES, BRICKS }

static var look := Look.BLOCKS
static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}
static var _pictures: Dictionary = {}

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

## [node, size, middle, paint, turn]. Node "" is the root.
const TRUCK := [
	["", Vector3(1.5, 0.45, 9.6), Vector3(0, 0.85, 0.15), "black"],
	# Cab: open windows, so whoever is driving is easy to see.
	["", Vector3(2.5, 1.15, 0.3), Vector3(0, 1.62, -4.82), "paint"],
	["", Vector3(0.28, 1.15, 2.4), Vector3(-1.12, 1.62, -3.55), "paint"],
	["", Vector3(0.28, 1.15, 2.4), Vector3(1.12, 1.62, -3.55), "paint"],
	["", Vector3(2.5, 2.35, 0.26), Vector3(0, 2.2, -2.3), "paint"],
	["", Vector3(2.0, 0.2, 2.4), Vector3(0, 1.15, -3.55), "black"],
	["", Vector3(2.7, 0.36, 2.95), Vector3(0, 3.5, -3.55), "paint2"],
	["", Vector3(0.24, 1.2, 0.24), Vector3(-1.12, 2.78, -4.82), "paint2"],
	["", Vector3(0.24, 1.2, 0.24), Vector3(1.12, 2.78, -4.82), "paint2"],
	["", Vector3(1.5, 0.6, 0.14), Vector3(0, 1.5, -5.0), "black"],
	["", Vector3(1.3, 0.1, 0.1), Vector3(0, 1.38, -5.08), "chrome"], ["", Vector3(1.3, 0.1, 0.1), Vector3(0, 1.62, -5.08), "chrome"],
	["", Vector3(0.42, 0.42, 0.2), Vector3(-0.95, 1.5, -5.0), "lamp"], ["", Vector3(0.42, 0.42, 0.2), Vector3(0.95, 1.5, -5.0), "lamp"],
	["", Vector3(2.6, 0.4, 0.4), Vector3(0, 0.95, -4.95), "steel"],
	["", Vector3(0.4, 0.26, 0.4), Vector3(-0.7, 3.8, -3.2), "beacon"], ["", Vector3(0.4, 0.26, 0.4), Vector3(0.7, 3.8, -3.2), "beacon"],
	["", Vector3(0.6, 0.55, 0.6), Vector3(-0.55, 1.5, -3.1), "seat"], ["", Vector3(0.6, 0.55, 0.6), Vector3(0.55, 1.5, -3.1), "seat"],
	["", Vector3(0.24, 2.2, 0.24), Vector3(1.02, 3.3, -2.05), "chrome"],
	# Hopper: open on top.
	["", Vector3(0.24, 2.3, 2.0), Vector3(-1.12, 2.55, -1.0), "paint"], ["", Vector3(0.24, 2.3, 2.0), Vector3(1.12, 2.55, -1.0), "paint"],
	["", Vector3(2.4, 0.5, 2.0), Vector3(0, 1.45, -1.0), "black"],
	# Body and ribs.
	["", Vector3(2.45, 2.75, 5.0), Vector3(0, 2.4, 2.52), "paint"],
	["", Vector3(2.62, 2.9, 0.26), Vector3(0, 2.42, 0.35), "paint"], ["", Vector3(2.62, 2.9, 0.26), Vector3(0, 2.42, 4.72), "paint"],
	["", Vector3(2.58, 1.15, 2.9), Vector3(0, 2.75, 2.55), "paint2"], ["", Vector3(2.62, 0.22, 4.9), Vector3(0, 1.25, 2.52), "accent"],
	["", Vector3(0.4, 0.3, 0.16), Vector3(-0.98, 1.0, 5.08), "tailred"], ["", Vector3(0.4, 0.3, 0.16), Vector3(0.98, 1.0, 5.08), "tailred"],
	["", Vector3(0.5, 0.6, 1.1), Vector3(-1.05, 0.85, 0.3), "chrome"],
	["Arm", Vector3(0.3, 0.42, 1.7), Vector3(-1.45, 0.62, -0.55), "accent", Vector3(0.75, 0, 0)], ["Arm", Vector3(0.3, 0.42, 1.7), Vector3(1.45, 0.62, -0.55), "accent", Vector3(0.75, 0, 0)],
	["Arm", Vector3(0.3, 0.42, 2.3), Vector3(-1.45, 1.1, -2.1), "accent"], ["Arm", Vector3(0.3, 0.42, 2.3), Vector3(1.45, 1.1, -2.1), "accent"],
	["Arm", Vector3(0.3, 2.45, 0.42), Vector3(-1.45, 0.05, -3.3), "accent"], ["Arm", Vector3(0.3, 2.45, 0.42), Vector3(1.45, 0.05, -3.3), "accent"],
	["Arm", Vector3(0.42, 0.5, 0.5), Vector3(-1.4, 0, 0), "black"], ["Arm", Vector3(0.42, 0.5, 0.5), Vector3(1.4, 0, 0), "black"],
	["Fork", Vector3(3.0, 0.3, 0.32), Vector3(0, 0.08, 0), "black"],
	["Fork", Vector3(0.16, 0.16, 1.5), Vector3(-0.925, -0.05, -0.68), "steel"], ["Fork", Vector3(0.16, 0.16, 1.5), Vector3(0.925, -0.05, -0.68), "steel"],
	["Steer", Vector3(0.5, 0.08, 0.5), Vector3.ZERO, "dark"],
]
const TRUCK_NODES := {
	"Arm": Vector3(0, 1.95, -2.12), "Fork": Vector3(0, -1.12, -3.42), "Steer": Vector3(-0.55, 1.95, -4.2),
	"LiftBaseL": Vector3(-1.2, 1.32, -0.62), "LiftBaseR": Vector3(1.2, 1.32, -0.62), "LiftRodL": Vector3(-1.2, 1.32, -0.62), "LiftRodR": Vector3(1.2, 1.32, -0.62),
	"WheelFL": Vector3(-1.06, 0.53, -3.62), "WheelFR": Vector3(1.06, 0.53, -3.62), "WheelML": Vector3(-1.1, 0.53, 1.95), "WheelMR": Vector3(1.1, 0.53, 1.95), "WheelBL": Vector3(-1.1, 0.53, 3.25), "WheelBR": Vector3(1.1, 0.53, 3.25),
}
const DUMPSTER := [
	["", Vector3(1.7, 0.16, 1.4), Vector3(0, 0.2, 0.02), "dump"],
	["", Vector3(0.14, 1.2, 1.4), Vector3(-0.8, 0.8, 0.02), "dump"], ["", Vector3(0.14, 1.2, 1.4), Vector3(0.8, 0.8, 0.02), "dump"],
	["", Vector3(1.7, 1.05, 0.14), Vector3(0, 0.72, 0.68), "dump"], ["", Vector3(1.7, 1.25, 0.14), Vector3(0, 0.84, -0.64), "dump"],
	["", Vector3(1.9, 0.16, 0.2), Vector3(0, 1.25, 0.72), "dump"],
	["", Vector3(0.26, 0.36, 1.3), Vector3(-0.94, 0.8, 0.02), "accent"], ["", Vector3(0.26, 0.36, 1.3), Vector3(0.94, 0.8, 0.02), "accent"],
	["", Vector3(0.9, 0.4, 0.06), Vector3(0, 0.75, 0.77), "paint2"],
	["", Vector3(0.22, 0.2, 0.22), Vector3(-0.65, 0.1, -0.5), "rubber"], ["", Vector3(0.22, 0.2, 0.22), Vector3(0.65, 0.1, -0.5), "rubber"],
	["", Vector3(0.22, 0.2, 0.22), Vector3(-0.65, 0.1, 0.5), "rubber"], ["", Vector3(0.22, 0.2, 0.22), Vector3(0.65, 0.1, 0.5), "rubber"],
	["LidL", Vector3(0.82, 0.12, 1.46), Vector3(0, -0.12, 0.72), "lid", Vector3(0.17, 0, 0)], ["LidR", Vector3(0.82, 0.12, 1.46), Vector3(0, -0.12, 0.72), "lid", Vector3(0.17, 0, 0)],
]
const CAR := [
	["", Vector3(1.9, 0.62, 4.5), Vector3(0, 0.66, 0), "paint"], ["", Vector3(1.6, 0.6, 2.3), Vector3(0, 1.25, 0.25), "glassd"], ["", Vector3(1.7, 0.18, 2.1), Vector3(0, 1.58, 0.25), "paint"],
	["", Vector3(0.36, 0.26, 0.14), Vector3(-0.68, 0.76, -2.26), "lamp"], ["", Vector3(0.36, 0.26, 0.14), Vector3(0.68, 0.76, -2.26), "lamp"],
	["", Vector3(0.36, 0.22, 0.14), Vector3(-0.68, 0.76, 2.26), "tailred"], ["", Vector3(0.36, 0.22, 0.14), Vector3(0.68, 0.76, 2.26), "tailred"],
	["", Vector3(2.0, 0.2, 0.26), Vector3(0, 0.45, -2.24), "steel"], ["", Vector3(2.0, 0.2, 0.26), Vector3(0, 0.45, 2.24), "steel"],
	["", Vector3(0.3, 0.68, 0.68), Vector3(-0.86, 0.36, -1.4), "rubber"], ["", Vector3(0.3, 0.68, 0.68), Vector3(0.86, 0.36, -1.4), "rubber"], ["", Vector3(0.3, 0.68, 0.68), Vector3(-0.86, 0.36, 1.4), "rubber"], ["", Vector3(0.3, 0.68, 0.68), Vector3(0.86, 0.36, 1.4), "rubber"],
]
const PROPS := {
	"trashbag": [["", Vector3(0.5, 0.4, 0.46), Vector3(0, 0.2, 0), "bag"], ["", Vector3(0.16, 0.14, 0.16), Vector3(0, 0.46, 0), "bag"], ["", Vector3(0.22, 0.05, 0.22), Vector3(0, 0.41, 0), "tie"]],
	"metal_trash_can": [["", Vector3(0.52, 0.72, 0.52), Vector3(0, 0.36, 0), "steel"], ["", Vector3(0.62, 0.12, 0.62), Vector3(0, 0.78, 0), "chrome"], ["", Vector3(0.2, 0.1, 0.1), Vector3(0, 0.88, 0), "black"]],
	"barrel_03": [["", Vector3(0.58, 0.88, 0.58), Vector3(0, 0.45, 0), "blue"], ["", Vector3(0.64, 0.08, 0.64), Vector3(0, 0.3, 0), "blue"], ["", Vector3(0.64, 0.08, 0.64), Vector3(0, 0.62, 0), "blue"]],
	"cardboard_box_01": [["", Vector3(0.4, 0.32, 0.46), Vector3(0, 0.16, 0), "card"], ["", Vector3(0.1, 0.33, 0.47), Vector3(0, 0.165, 0), "paint2"]],
	"old_tyre": [["", Vector3(0.58, 0.2, 0.17), Vector3(0, 0.2, 0), "rubber"], ["", Vector3(0.58, 0.2, 0.17), Vector3(0, -0.2, 0), "rubber"], ["", Vector3(0.2, 0.58, 0.17), Vector3(0.2, 0, 0), "rubber"], ["", Vector3(0.2, 0.58, 0.17), Vector3(-0.2, 0, 0), "rubber"]],
	"plastic_crate_01": [["", Vector3(0.32, 0.26, 0.42), Vector3(0, 0.13, 0), "red"], ["", Vector3(0.34, 0.06, 0.44), Vector3(0, 0.22, 0), "red"]],
	"wooden_crate_02": [["", Vector3(0.52, 0.45, 1.14), Vector3(0, 0.225, 0), "wood"], ["", Vector3(0.56, 0.1, 1.18), Vector3(0, 0.1, 0), "card"], ["", Vector3(0.56, 0.1, 1.18), Vector3(0, 0.38, 0), "card"]],
	"sofa_01": [["", Vector3(1.56, 0.34, 0.66), Vector3(0, 0.24, 0), "sofa"], ["", Vector3(1.56, 0.5, 0.2), Vector3(0, 0.55, -0.24), "sofa"], ["", Vector3(0.22, 0.5, 0.66), Vector3(-0.68, 0.32, 0), "sofa"], ["", Vector3(0.22, 0.5, 0.66), Vector3(0.68, 0.32, 0), "sofa"]],
	"street_lamp_01": [["", Vector3(0.5, 0.3, 0.5), Vector3(0, 0.15, 0), "black"], ["", Vector3(0.18, 3.1, 0.18), Vector3(0, 1.7, 0), "black"], ["", Vector3(0.44, 0.5, 0.44), Vector3(0, 3.45, 0), "lamp"], ["", Vector3(0.58, 0.14, 0.58), Vector3(0, 3.78, 0), "black"]],
	"fire_hydrant": [["", Vector3(0.34, 0.6, 0.34), Vector3(0, 0.3, 0), "red"], ["", Vector3(0.44, 0.1, 0.44), Vector3(0, 0.62, 0), "red"], ["", Vector3(0.2, 0.16, 0.2), Vector3(0, 0.74, 0), "red"], ["", Vector3(0.72, 0.18, 0.18), Vector3(0, 0.42, 0), "gold"]],
	"concrete_road_barrier": [["", Vector3(1.5, 0.3, 0.6), Vector3(0, 0.15, 0), "stone"], ["", Vector3(1.5, 0.55, 0.3), Vector3(0, 0.55, 0), "stone"], ["", Vector3(0.4, 0.2, 0.34), Vector3(0, 0.6, 0), "accent"]],
	"aircon": [["", Vector3(0.8, 0.55, 0.42), Vector3(-0.5, 0.0, 0.1), "paint2"], ["", Vector3(0.42, 0.36, 0.06), Vector3(-0.6, 0.0, 0.33), "black"]],
	"water_manhole_cover": [["", Vector3(0.7, 0.03, 0.7), Vector3(0, 0.01, 0), "black"]],
	"power_pole": [["", Vector3(0.34, 9.4, 0.34), Vector3(0, 4.7, 0), "wood"], ["", Vector3(1.8, 0.2, 0.2), Vector3(0, 8.4, 0), "wood"], ["", Vector3(0.14, 0.24, 0.14), Vector3(-0.7, 8.6, 0), "screen"], ["", Vector3(0.14, 0.24, 0.14), Vector3(0.7, 8.6, 0), "screen"]],
	"dozer": [["", Vector3(1.6, 1.2, 3.2), Vector3(0, 1.4, 0.4), "yellow"], ["", Vector3(1.5, 1.3, 1.3), Vector3(0, 2.6, 0.9), "glassd"], ["", Vector3(1.8, 0.2, 1.6), Vector3(0, 3.3, 0.9), "yellow"], ["", Vector3(0.6, 1.1, 4.0), Vector3(-1.2, 0.6, 0.2), "rubber"], ["", Vector3(0.6, 1.1, 4.0), Vector3(1.2, 0.6, 0.2), "rubber"], ["", Vector3(3.7, 1.4, 0.35), Vector3(0, 0.9, -2.6), "steel"], ["", Vector3(0.24, 0.9, 0.24), Vector3(0.4, 2.4, -0.8), "black"]],
	"compactor": [["", Vector3(1.8, 1.3, 4.2), Vector3(0, 1.8, 0), "yellow"], ["", Vector3(1.7, 1.3, 1.5), Vector3(0, 3.0, 0.4), "glassd"], ["", Vector3(1.9, 0.2, 1.8), Vector3(0, 3.7, 0.4), "yellow"], ["", Vector3(1.0, 1.7, 1.7), Vector3(-1.5, 0.85, -1.8), "steel"], ["", Vector3(1.0, 1.7, 1.7), Vector3(1.5, 0.85, -1.8), "steel"], ["", Vector3(1.0, 1.7, 1.7), Vector3(-1.5, 0.85, 1.8), "steel"], ["", Vector3(1.0, 1.7, 1.7), Vector3(1.5, 0.85, 1.8), "steel"], ["", Vector3(4.2, 1.5, 0.3), Vector3(0, 1.0, -3.2), "yellow"]],
	"kepi_blue": [["", Vector3(0.3, 0.2, 0.3), Vector3(0, 0.1, 0), "blue"]],
}


static func blocky() -> bool:
	return look != Look.REAL


static func material(tint := Color.WHITE, in_world := false, windows := false, rough := 0.55) -> ShaderMaterial:
	var key := [look, tint, in_world, windows, rough]
	if not _materials.has(key):
		var made := ShaderMaterial.new()
		made.shader = load("res://world/blocky.gdshader")
		# Little-cube models are real cubes already; only the map needs the pattern drawn on.
		made.set_shader_parameter("pattern", {Look.BLOCKS: 0, Look.CUBES: 1, Look.BRICKS: 2}.get(look, 0) if in_world else 0)
		made.set_shader_parameter("cell", 0.5 if look == Look.CUBES else 0.4)
		made.set_shader_parameter("in_world", in_world)
		made.set_shader_parameter("base", Vector4(tint.r, tint.g, tint.b, 1))
		made.set_shader_parameter("windows", windows)
		made.set_shader_parameter("rough", 0.9 if look == Look.CUBES else (0.28 if look == Look.BRICKS else rough))
		_materials[key] = made
	return _materials[key]


## Same node names and pivots as assets/slice/models/<file>.glb.
static func model(file: String, colors: Dictionary = {}) -> Node3D:
	if look == Look.CUBES and ResourceLoader.exists(ArtKit.ROOT + "models/" + file + ".glb") and file != "power_pole":
		return _cube_model(file, colors)
	var root := Node3D.new()
	root.name = file
	var pivots := {"": root}
	var parts: Array = PROPS.get(file, CAR)
	if file == "truck":
		parts = TRUCK
		for part: String in TRUCK_NODES:
			var node := Node3D.new()
			node.name = part
			node.position = TRUCK_NODES[part]
			(pivots["Arm"] if part == "Fork" else root).add_child(node)
			pivots[part] = node
			if part.begins_with("Wheel"):
				_wheel(node, -1.0 if part.ends_with("L") else 1.0, not part.begins_with("WheelF"))
			elif part.begins_with("Lift"):
				var base := part.begins_with("LiftBase")
				_add(node, build([["", Vector3.ONE * Vector3(0.2, 1.1, 0.2) if base else Vector3(0.12, 1.2, 0.12), Vector3(0, 0.5 if base else -0.55, 0), "black" if base else "chrome"]], colors))
	elif file == "dumpster":
		parts = DUMPSTER
		for part: Array in [["LidL", -0.42], ["LidR", 0.42]]:
			var node := Node3D.new()
			node.name = part[0]
			node.position = Vector3(part[1], 1.54, -0.7)
			root.add_child(node)
			pivots[part[0]] = node
	elif file == "suv" or file == "pickup":
		parts = CAR.duplicate()
		parts[1] = ["", Vector3(1.7, 0.8, 3.2 if file == "suv" else 1.5), Vector3(0, 1.35, 0.5 if file == "suv" else -0.2), "glassd"]
		parts[2] = ["", Vector3(1.8, 0.18, 3.0 if file == "suv" else 1.4), Vector3(0, 1.8, 0.5 if file == "suv" else -0.2), "paint"]
	for pivot: String in pivots:
		var mine := parts.filter(func(p: Array) -> bool: return p[0] == pivot)
		if not mine.is_empty():
			_add(pivots[pivot], build(mine, colors, file + pivot))
	return root


static func _wheel(node: Node3D, side: float, double: bool) -> void:
	var wide := 0.62 if double else 0.36
	var x := -side * (0.14 if double else 0.0)
	_add(node, build([
		["", Vector3(wide, 1.06, 0.5), Vector3(x, 0, 0), "rubber"], ["", Vector3(wide, 0.5, 1.06), Vector3(x, 0, 0), "rubber"], ["", Vector3(wide - 0.04, 0.86, 0.86), Vector3(x, 0, 0), "rubber"],
		["", Vector3(0.1, 0.5, 0.5), Vector3(side * (wide / 2 + (0.0 if not double else -0.13)), 0, 0), "rim"],
	], {}))


static func _add(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	parent.add_child(node)
	return node


static func paint_of(part: String, colors: Dictionary) -> Color:
	if colors.has(part) and colors[part] is Color:
		var given: Color = colors[part]
		# The old paints were dark and dirty; lift them into toy colours.
		var vivid := Color.from_hsv(given.h, minf(1.0, given.s * 0.85), clampf(0.5 + given.v * 0.75, 0.3, 0.95))
		return vivid
	return PAINTS.get(part, Color(0.7, 0.7, 0.7))


## One mesh out of many boxes.
static func build(parts: Array, colors: Dictionary, key := "") -> ArrayMesh:
	var full := [look, key, colors]
	if key != "" and _meshes.has(full):
		return _meshes[full]
	var out := Shape.new()
	for part: Array in parts:
		var turn: Vector3 = part[4] if part.size() > 4 else Vector3.ZERO
		var tint: Color = part[3] if part[3] is Color else paint_of(part[3], colors)
		var at := Transform3D(Basis.from_euler(turn), part[2])
		match look:
			Look.CUBES: out.cubes(part[1], at, tint, 0.0625 if (part[1] as Vector3).length() < 1.6 else 0.125)
			Look.BRICKS: out.brick(part[1], at, tint)
			_: out.block(part[1], at, tint, clampf(minf(part[1].x, minf(part[1].y, part[1].z)) * 0.22, 0.008, 0.07))
	var mesh := out.commit(material())
	if key != "":
		_meshes[full] = mesh
	return mesh


## Old model turned into little cubes, one per grid cell its surface passes through.
static func _cube_model(file: String, colors: Dictionary) -> Node3D:
	var root: Node3D = (load(ArtKit.ROOT + "models/" + file + ".glb") as PackedScene).instantiate()
	var cell := 0.125 if file in ["truck", "sedan", "suv", "pickup"] else (0.2 if file in ["dozer", "compactor"] else (0.1 if file in ["dumpster", "street_lamp_01"] else 0.0625))
	for node in ArtKit.meshes(root):
		var key := [Look.CUBES, file, node.name, colors]
		if not _meshes.has(key):
			_meshes[key] = _cube_mesh(node.mesh, colors, cell)
		node.mesh = _meshes[key]
	return root


static func _picture(part: String) -> Image:
	if not _pictures.has(part):
		var texture := ArtKit.texture(String(ArtKit.ALIASES.get(part, part.to_lower())) + "_diff")
		var image: Image = texture.get_image() if texture else null
		if image and image.is_compressed():
			image.decompress()
		_pictures[part] = image
	return _pictures[part]


static func _cube_mesh(mesh: Mesh, colors: Dictionary, cell: float) -> ArrayMesh:
	var filled := {}
	for surface in mesh.get_surface_count():
		var source := mesh.surface_get_material(surface)
		var part := source.resource_name if source else ""
		if part == "glass":
			continue  # open windows, so the driver shows
		var plain := PAINTS.has(part) or colors.has(part)
		var tint := paint_of(part, colors)
		var image: Image = null if plain else _picture(part)
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for t in range(0, order.size(), 3):
			var a := points[order[t]] / cell
			var ab := points[order[t + 1]] / cell - a
			var ac := points[order[t + 2]] / cell - a
			var steps := maxi(1, ceili(maxf(ab.length(), maxf(ac.length(), (ac - ab).length())) * 1.6))
			for i in steps + 1:
				for j in steps + 1 - i:
					var u := float(i) / steps
					var v := float(j) / steps
					var id := Vector3i((a + ab * u + ac * v).floor())
					if filled.has(id):
						continue
					if image and not uvs.is_empty():
						var uv := uvs[order[t]] * (1.0 - u - v) + uvs[order[t + 1]] * u + uvs[order[t + 2]] * v
						var pixel := image.get_pixel(posmod(int(uv.x * image.get_width()), image.get_width()), posmod(int(uv.y * image.get_height()), image.get_height()))
						filled[id] = Color.from_hsv(pixel.h, minf(1.0, pixel.s * 1.3), minf(1.0, pixel.v * 1.25))
					else:
						filled[id] = tint
	var out := Shape.new()
	out.voxels(filled, cell)
	return out.commit(material())


class Shape:
	extends RefCounted
	const WAYS: Array[Vector3i] = [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.UP, Vector3i.DOWN, Vector3i.BACK, Vector3i.FORWARD]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tints := PackedColorArray()

	func commit(with: Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = tints
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, with)
		return mesh

	func corner(a: Vector3, b: Vector3, c: Vector3, out: Vector3, tint: Color) -> void:
		if (b - a).cross(c - a).dot(out) > 0.0:
			points.append_array([a, c, b])
		else:
			points.append_array([a, b, c])
		for i in 3:
			normals.append(out)
			tints.append(tint)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, tint: Color) -> void:
		corner(a, b, c, out, tint)
		corner(a, c, d, out, tint)

	## A box with its edges shaved off, so every edge catches the light.
	func block(size: Vector3, at: Transform3D, tint: Color, cut: float) -> void:
		var half := size / 2.0
		var spot := func(axis: int, signs: Vector3) -> Vector3:
			var p := (half - Vector3.ONE * cut) * signs
			p[axis] = half[axis] * signs[axis]
			return at * p
		for axis in 3:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			for s: float in [-1.0, 1.0]:
				var way := Vector3.ZERO
				way[axis] = s
				var ring: Array[Vector3] = []
				for pair: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var signs := Vector3.ZERO
					signs[axis] = s
					signs[u] = pair.x
					signs[v] = pair.y
					ring.append(spot.call(axis, signs))
				quad(ring[0], ring[1], ring[2], ring[3], at.basis * way, tint)
				for s2: float in [-1.0, 1.0]:
					var low := Vector3.ZERO
					low[axis] = s
					low[u] = s2
					low[v] = -1
					var high := low
					high[v] = 1
					var out := Vector3.ZERO
					out[axis] = s
					out[u] = s2
					quad(spot.call(axis, low), spot.call(axis, high), spot.call(u, high), spot.call(u, low), at.basis * out.normalized(), tint)
		for x: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					var signs := Vector3(x, y, z)
					corner(spot.call(0, signs), spot.call(1, signs), spot.call(2, signs), at.basis * signs.normalized(), tint)

	## A box with round studs on top.
	func brick(size: Vector3, at: Transform3D, tint: Color) -> void:
		block(size, at, tint, 0.012)
		var pitch := 0.4 if minf(size.x, size.z) >= 0.4 else 0.2
		var wide := int(size.x / pitch + 0.05)
		var long := int(size.z / pitch + 0.05)
		if wide * long > 200:
			return
		for i in wide:
			for j in long:
				var middle := Vector3((i - (wide - 1) / 2.0) * pitch, size.y / 2.0, (j - (long - 1) / 2.0) * pitch)
				var r := pitch * 0.31
				var tall := pitch * 0.2
				for k in 8:
					var a := Vector3(cos(TAU * k / 8), 0, sin(TAU * k / 8)) * r
					var b := Vector3(cos(TAU * (k + 1) / 8), 0, sin(TAU * (k + 1) / 8)) * r
					var up := Vector3(0, tall, 0)
					quad(at * (middle + a), at * (middle + b), at * (middle + b + up), at * (middle + a + up), at.basis * (a + b).normalized(), tint)
					corner(at * (middle + up), at * (middle + a + up), at * (middle + b + up), at.basis.y, tint)

	func cubes(size: Vector3, at: Transform3D, tint: Color, cell: float) -> void:
		var count := Vector3i(maxi(1, roundi(size.x / cell)), maxi(1, roundi(size.y / cell)), maxi(1, roundi(size.z / cell)))
		var step := size / Vector3(count)
		for axis in 3:
			var u := (axis + 1) % 3
			var v := (axis + 2) % 3
			for s: float in [-0.5, 0.5]:
				var way := Vector3.ZERO
				way[axis] = signf(s)
				for i in count[u]:
					for j in count[v]:
						var p := Vector3.ZERO
						p[axis] = size[axis] * s
						p[u] = -size[u] / 2 + i * step[u]
						p[v] = -size[v] / 2 + j * step[v]
						var du := Vector3.ZERO
						du[u] = step[u]
						var dv := Vector3.ZERO
						dv[v] = step[v]
						quad(at * p, at * (p + du), at * (p + du + dv), at * (p + dv), at.basis * way, _vary(tint, Vector3i(i + axis * 31, j, int(s * 4))))

	func _vary(tint: Color, id: Vector3i) -> Color:
		var shift := 0.86 + 0.24 * (absi(hash(id)) % 1000) / 1000.0
		return Color(minf(1, tint.r * shift), minf(1, tint.g * shift), minf(1, tint.b * shift))

	func voxels(filled: Dictionary, cell: float) -> void:
		for id: Vector3i in filled:
			var tint := _vary(filled[id], id)
			var middle := (Vector3(id) + Vector3.ONE * 0.5) * cell
			for way in WAYS:
				if filled.has(id + way):
					continue
				var out := Vector3(way) * 0.5 * cell
				var a := Vector3(out.y, out.z, out.x)
				var b := Vector3(out.z, out.x, out.y)
				quad(middle + out - a - b, middle + out + a - b, middle + out + a + b, middle + out - a + b, Vector3(way), tint)

# NET: local-only
class_name ArtKit
extends RefCounted
## Colours and materials for the city, all drawn as little cubes.

const ROOT := "res://assets/slice/"
## Ground and walls by name.
const SURFACES := {
	"asphalt": Color(0.42, 0.44, 0.50), "sidewalk": Color(0.86, 0.83, 0.77), "gutter": Color(0.72, 0.74, 0.78),
	"roof": Color(1.05, 1.05, 1.1), "tower_blue": Color(0.72, 0.84, 0.95), "tower_lilac": Color(0.86, 0.80, 0.94), "tower_sand": Color(0.95, 0.86, 0.76),
}

static var _materials: Dictionary = {}


## Material for big things that never move (ground, walls, towers).
static func surface(name: String, tint := Color.WHITE) -> Material:
	return BlockKit.material(SURFACES.get(name, Color.WHITE) * tint, true, name.begins_with("tower"))


## Plain colour for things that never move.
static func flat(color: Color) -> Material:
	return BlockKit.material(color, true)


## One material for boxes of any colour, so they can all be drawn together.
static func tinted() -> Material:
	return BlockKit.material(Color.WHITE, true)


## Smooth and lit from inside: clouds and markers.
static func glowing(color: Color, glow: float) -> StandardMaterial3D:
	var key := [color, glow]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = glow
	_materials[key] = material
	return material


static func meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		out.append_array(meshes(child))
	return out

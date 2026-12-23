# NET: local-only
class_name ArtKit
extends RefCounted
## Placeholder-art helper: loads slice models and gives each surface a material
## picked by the material name inside the .glb.

const ROOT := "res://assets/slice/"
## Materials that share another material's texture maps.
const ALIASES := {
	"modular_urban_apartments_facade_glass": "modular_urban_apartments_facade_objects",
	"modular_factory_facade_windows_glass": "modular_factory_facade_windows",
}

## Plain colours standing in for the photo textures in the blocky looks.
const BLOCK_TINTS := {
	"asphalt010": Color(0.42, 0.44, 0.50), "concrete033": Color(0.86, 0.83, 0.77), "concrete034": Color(0.72, 0.74, 0.78),
	"concrete035": Color(1.05, 1.05, 1.1), "facade006": Color(0.72, 0.84, 0.95), "facade018a": Color(0.86, 0.80, 0.94), "facade020a": Color(0.95, 0.86, 0.76),
}

static var _materials: Dictionary = {}


static func texture(file: String) -> Texture2D:
	var path := ROOT + "tex/" + file + ".jpg"
	return load(path) if ResourceLoader.exists(path) else null


## Material built from <name>_diff / _nor / _orm maps, using the mesh's own UVs.
static func textured(material_name: String) -> StandardMaterial3D:
	var key := "t:" + material_name
	if _materials.has(key):
		return _materials[key]
	var source: String = ALIASES.get(material_name, material_name.to_lower())
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture(source + "_diff")
	var normal := texture(source + "_nor")
	if normal:
		material.normal_enabled = true
		material.normal_texture = normal
	var orm := texture(source + "_orm")
	if orm:
		material.roughness_texture = orm
		material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		material.metallic_texture = orm
		material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		material.metallic = 1.0
	material.vertex_color_use_as_albedo = true
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if material_name.ends_with("_glass"):
		material = flat(Color(0.05, 0.065, 0.08), 0.1)
		material.metallic_specular = 0.9
	_materials[key] = material
	return material


## World-space tiled material for big boxes (ground, walls, towers).
static func tiled(file: String, scale: float, tint := Color.WHITE, rough := 1.0) -> Material:
	if BlockKit.blocky():
		return BlockKit.material(BLOCK_TINTS.get(file, Color.WHITE) * tint, true, file.begins_with("facade"))
	var key := "w:%s|%s|%s|%s" % [file, scale, tint, rough]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = texture(file + "_diff")
	var normal := texture(file + "_nor")
	if normal:
		material.normal_enabled = true
		material.normal_texture = normal
	material.roughness = rough
	material.roughness_texture = texture(file + "_rough")
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * scale
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_materials[key] = material
	return material


static func flat(color: Color, rough := 0.6, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var key := "f:%s|%s|%s|%s" % [color, rough, metal, glow]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rough
	material.metallic = metal
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	_materials[key] = material
	return material


## One plain material for boxes of any colour, so they can all be drawn together.
static func tinted(rough := 0.7) -> StandardMaterial3D:
	var material := flat(Color(1, 1, 1, 0.999), rough)
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = BlockKit.blocky()
	return material


## Dirty vehicle paint. y_offset is the mesh's height so mud collects low down.
static func paint(color: Color, rough := 0.35, metal := 0.0, dirt := 0.55, y_offset := 0.0) -> ShaderMaterial:
	if BlockKit.blocky():
		return BlockKit.material(Color.from_hsv(color.h, color.s * 0.85, clampf(0.5 + color.v * 0.75, 0.3, 0.95)))
	var key := "p:%s|%s|%s|%s|%s" % [color, rough, metal, dirt, y_offset]
	if _materials.has(key):
		return _materials[key]
	var material := ShaderMaterial.new()
	material.shader = load(ROOT + "paint.gdshader")
	material.set_shader_parameter("base", color)
	material.set_shader_parameter("rough", rough)
	material.set_shader_parameter("metal", metal)
	material.set_shader_parameter("dirt", dirt)
	material.set_shader_parameter("yoff", y_offset)
	material.set_shader_parameter("grime", texture("concrete035_diff"))
	_materials[key] = material
	return material


static func _hazard() -> StandardMaterial3D:
	if _materials.has("hazard"):
		return _materials["hazard"]
	var image := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			image.set_pixel(x, y, Color(0.75, 0.05, 0.03) if (x + y) % 64 < 32 else Color(0.92, 0.92, 0.9))
	image.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 4.0
	_materials["hazard"] = material
	return material


## Material for the untextured vehicle parts. `colors` overrides paint colours.
static func vehicle_material(part: String, colors: Dictionary, y: float) -> Material:
	var dirt: float = colors.get("dirt", 0.55)
	match part:
		"paint": return paint(colors.get("paint", Color(0.035, 0.23, 0.12)), 0.28, 0.0, dirt, y)
		"paint2": return paint(colors.get("paint2", Color(0.86, 0.85, 0.80)), 0.35, 0.0, dirt * 0.8, y)
		"yellow": return paint(Color(0.8, 0.5, 0.04), 0.4, 0.0, 0.8, y + 0.5)
		"accent": return paint(colors.get("accent", Color(0.93, 0.46, 0.05)), 0.33, 0.0, dirt, y)
		"dump": return paint(colors.get("dump", Color(0.06, 0.20, 0.34)), 0.45, 0.0, 0.8, y + 0.6)
		"black": return paint(Color(0.035, 0.035, 0.038), 0.5, 0.0, dirt, y)
		"lid": return paint(Color(0.045, 0.045, 0.05), 0.55, 0.0, 0.5, 1.5)
		"rubber": return paint(Color(0.035, 0.035, 0.036), 0.85, 0.0, dirt, 0.5)
		"steel": return paint(Color(0.42, 0.42, 0.43), 0.45, 0.8, dirt, y + 0.5)
		"rim": return paint(Color(0.75, 0.75, 0.73), 0.4, 0.2, dirt, 0.6)
		"chrome": return flat(Color(0.82, 0.83, 0.85), 0.12, 1.0)
		"seat": return flat(Color(0.075, 0.07, 0.068), 0.8)
		"glass":
			var glass := flat(Color(0.05, 0.07, 0.075, 0.32), 0.04)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			return glass
		"glassd": return flat(Color(0.02, 0.025, 0.03), 0.05)
		"lamp": return flat(Color(1.0, 0.96, 0.86), 0.1, 0.0, 1.2)
		"red", "tailred": return flat(Color(0.8, 0.03, 0.02), 0.2, 0.0, 0.35)
		"tailamber": return flat(Color(1.0, 0.42, 0.03), 0.2, 0.0, 0.5)
		"taillight": return flat(Color(0.9, 0.9, 0.88), 0.2, 0.0, 0.1)
		"beacon": return flat(Color(1.0, 0.45, 0.02), 0.15, 0.0, 2.5)
		"screen": return flat(Color(0.2, 0.6, 0.75), 0.2, 0.0, 0.8)
		"hazard": return _hazard()
		"reflect": return flat(Color(0.85, 0.25, 0.1), 0.3)
		"hblue": return flat(Color(0.05, 0.08, 0.2), 0.9)
		"hgold": return flat(Color(0.85, 0.62, 0.2), 0.35, 0.8)
		"hblack", "hvisor": return flat(Color(0.02, 0.02, 0.02), 0.4)
	return null


static func meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		out.append_array(meshes(child))
	return out


static func model(file: String, colors: Dictionary = {}) -> Node3D:
	if BlockKit.blocky():
		return BlockKit.model(file, colors)
	var scene: PackedScene = load(ROOT + "models/" + file + ".glb")
	var root: Node3D = scene.instantiate()
	for mesh_node in meshes(root):
		var y := 0.0
		var walker: Node = mesh_node
		while walker != root and walker is Node3D:
			y += (walker as Node3D).position.y
			walker = walker.get_parent()
		if "Wheel" in String(mesh_node.name):
			y = 0.0
		for surface in mesh_node.mesh.get_surface_count():
			var source := mesh_node.mesh.surface_get_material(surface)
			var part := source.resource_name if source else ""
			var material := vehicle_material(part, colors, y)
			mesh_node.set_surface_override_material(surface, material if material else textured(part))
	return root


static func box(parent: Node, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node

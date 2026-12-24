# NET: local-only (asset tool, never runs in the game)
extends SceneTree
## Turns every source model into little cubes and saves the result in assets/cubes/.
## Run after changing a source model, a paint colour or the crew:
##   godot --headless --path game -s bake/bake_cubes.gd

const FROM := "res://bake/models/"
const TO := "res://assets/cubes/"
## Metres per cube. Anything not listed uses 0.0625.
const CELLS := {
	"truck": 0.125, "sedan": 0.125, "suv": 0.125, "pickup": 0.125, "dozer": 0.2, "compactor": 0.2,
	"dumpster": 0.1, "street_lamp_01": 0.1, "concrete_road_barrier": 0.1,
}
## Photo textures too busy to turn into cubes; these get one paint instead.
const PLAIN := {"concrete_road_barrier": "stone", "metal_trash_can": "steel", "metal_trash_can_rust": "steel"}
## Rough copies for the thousands of pieces on the landfill hill.
const HEAP: Array[String] = ["trashbag", "cardboard_box_01", "old_tyre", "plastic_crate_01"]
const POLE := [["", Vector3(0.34, 9.4, 0.34), Vector3(0, 4.7, 0), "wood"], ["", Vector3(1.8, 0.2, 0.2), Vector3(0, 8.4, 0), "wood"], ["", Vector3(0.14, 0.24, 0.14), Vector3(-0.7, 8.6, 0), "screen"], ["", Vector3(0.14, 0.24, 0.14), Vector3(0.7, 8.6, 0), "screen"]]
const WAYS: Array[Vector3i] = [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.UP, Vector3i.DOWN, Vector3i.BACK, Vector3i.FORWARD]

var _pictures: Dictionary = {}


func _init() -> void:
	for file in DirAccess.get_files_at(FROM):
		if file.ends_with(".glb"):
			_bake_model(file.get_basename())
	for file in HEAP:
		_bake_model(file, "_heap", 0.15)
	_bake_boxes("power_pole", POLE, 0.1)
	for who: int in 4:
		var name := "crew_" + String(CrewDesign.Who.keys()[who]).to_lower()
		_bake_boxes(name, CrewDesign.parts(who as CrewDesign.Who), 0.0625)
		if who == CrewDesign.Who.LOU:
			_bake_boxes(name + "_driving", CrewDesign.parts(CrewDesign.Who.LOU, true), 0.0625)
	quit()


func _bake_model(file: String, suffix := "", cell := 0.0) -> void:
	var root := (load(FROM + file + ".glb") as PackedScene).instantiate() as Node3D
	var made := CubeModel.new()
	made.cell = cell if cell > 0.0 else float(CELLS.get(file, 0.0625))
	_walk(root, root, made)
	root.free()
	_save(file + suffix, made)


## Keeps every node, so the parts that move still hang off the same pivots.
func _walk(node: Node, root: Node, made: CubeModel) -> void:
	if node != root and node is Node3D:
		var part := {"name": String(node.name), "parent": String(root.get_path_to(node.get_parent())), "at": (node as Node3D).transform}
		if node is MeshInstance3D:
			_skin(part, _sample((node as MeshInstance3D).mesh, made.cell), made.cell)
		made.parts.append(part)
	elif node is MeshInstance3D:
		var part := {"name": "Body", "parent": ".", "at": (node as Node3D).transform}
		_skin(part, _sample((node as MeshInstance3D).mesh, made.cell), made.cell)
		made.parts.append(part)
	for child in node.get_children():
		_walk(child, root, made)


func _bake_boxes(file: String, boxes: Array, cell: float) -> void:
	var made := CubeModel.new()
	made.cell = cell
	var filled := {}
	for box: Array in boxes:
		var turn := Basis.from_euler(box[4] if box.size() > 4 else Vector3.ZERO)
		var middle: Vector3 = box[2]
		var half := ((box[1] as Vector3) / 2.0).max(Vector3.ONE * cell * 0.5)
		var reach := Vector3.ONE * half.length()
		var low := Vector3i(((middle - reach) / cell).floor())
		var high := Vector3i(((middle + reach) / cell).ceil())
		var tint: Color = box[3] if box[3] is Color else BlockKit.PAINTS[box[3]]
		for x in range(low.x, high.x):
			for y in range(low.y, high.y):
				for z in range(low.z, high.z):
					var local := ((Vector3(x, y, z) + Vector3.ONE * 0.5) * cell - middle) * turn
					if absf(local.x) <= half.x and absf(local.y) <= half.y and absf(local.z) <= half.z:
						filled[Vector3i(x, y, z)] = tint
	var part := {"name": "Body", "parent": ".", "at": Transform3D.IDENTITY}
	_skin(part, filled, cell)
	made.parts.append(part)
	_save(file, made)


func _save(file: String, made: CubeModel) -> void:
	var quads := 0
	for part: Dictionary in made.parts:
		quads += (part["points"] as PackedVector3Array).size() / 4 if part.has("points") else 0
	print("%s: %d faces" % [file, quads])
	var failed := ResourceSaver.save(made, TO + file + ".res", ResourceSaver.FLAG_COMPRESS)
	assert(failed == OK)


func _picture(part: String) -> Image:
	if not _pictures.has(part):
		var path := ProjectSettings.globalize_path("res://bake/tex/" + part.to_lower() + "_diff.jpg")
		_pictures[part] = Image.load_from_file(path) if FileAccess.file_exists(path) else null
	return _pictures[part]


## One cube per grid cell that the model's surface passes through.
func _sample(mesh: Mesh, cell: float) -> Dictionary:
	var filled := {}
	for surface in mesh.get_surface_count():
		var source := mesh.surface_get_material(surface)
		var part := source.resource_name if source else ""
		part = PLAIN.get(part, part)
		if part == "glass":
			continue  # open windows, so the driver shows
		var tint: Color = BlockKit.PAINTS.get(part, Color(0.7, 0.7, 0.7))
		tint.a = BlockKit.TAGS.get(part, 1.0)
		var image: Image = null if BlockKit.PAINTS.has(part) else _picture(part)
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
					filled[id] = tint
					if image and not uvs.is_empty():
						var uv := uvs[order[t]] * (1.0 - u - v) + uvs[order[t + 1]] * u + uvs[order[t + 2]] * v
						var pixel := image.get_pixel(posmod(int(uv.x * image.get_width()), image.get_width()), posmod(int(uv.y * image.get_height()), image.get_height()))
						var bright := Color.from_hsv(pixel.h, minf(1.0, pixel.s * 1.3), minf(1.0, pixel.v * 1.25))
						filled[id] = Color(snappedf(bright.r, 0.125), snappedf(bright.g, 0.125), snappedf(bright.b, 0.125))
	return filled


## Every cell that air can reach from outside. Faces nobody can see are left out.
func _air(filled: Dictionary) -> Dictionary:
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	for id: Vector3i in filled:
		low = low.min(id)
		high = high.max(id)
	low -= Vector3i.ONE
	high += Vector3i.ONE
	var seen := {low: true}
	var next: Array[Vector3i] = [low]
	while not next.is_empty():
		var here: Vector3i = next.pop_back()
		for way in WAYS:
			var there := here + way
			if seen.has(there) or filled.has(there) or there != there.clamp(low, high):
				continue
			seen[there] = true
			next.append(there)
	return seen


## Joins neighbouring faces of one colour into big ones. The shader draws the cubes on.
func _skin(part: Dictionary, filled: Dictionary, cell: float) -> void:
	if filled.is_empty():
		return
	var air := _air(filled)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tints := PackedColorArray()
	var order := PackedInt32Array()
	for way in WAYS:
		var axis := (Vector3(way).abs()).max_axis_index()
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var slices := {}
		for id: Vector3i in filled:
			if air.has(id + way):
				if not slices.has(id[axis]):
					slices[id[axis]] = {}
				slices[id[axis]][Vector2i(id[u], id[v])] = filled[id]
		for depth: int in slices:
			var faces: Dictionary = slices[depth]
			var spots := faces.keys()
			spots.sort()
			for spot: Vector2i in spots:
				if not faces.has(spot):
					continue
				var tint: Color = faces[spot]
				var tall := 1
				while faces.get(spot + Vector2i(0, tall)) == tint:
					tall += 1
				var wide := 1
				while range(tall).all(func(k: int) -> bool: return faces.get(spot + Vector2i(wide, k)) == tint):
					wide += 1
				for i in wide:
					for k in tall:
						faces.erase(spot + Vector2i(i, k))
				var first := points.size()
				for corner: Vector2i in [Vector2i.ZERO, Vector2i(wide, 0), Vector2i(wide, tall), Vector2i(0, tall)]:
					var p := Vector3.ZERO
					p[axis] = depth + (1 if way[axis] > 0 else 0)
					p[u] = spot.x + corner.x
					p[v] = spot.y + corner.y
					points.append(p * cell)
					normals.append(Vector3(way))
					tints.append(tint)
				order.append_array([first, first + 2, first + 1, first, first + 3, first + 2] if way[axis] > 0 else [first, first + 1, first + 2, first, first + 2, first + 3])
	part.merge({"points": points, "normals": normals, "tints": tints, "order": order})

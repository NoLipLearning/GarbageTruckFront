# NET: local-only
class_name MeshBatch
extends RefCounted
## Collects many copies of the same mesh and draws them together.

const CELL := 32.0

var _groups: Dictionary = {}


func add(mesh: Mesh, at: Transform3D, tint := Color.WHITE, material: Material = null, shadow := true) -> void:
	var key := [mesh, material, shadow, floori(at.origin.z / CELL)]
	if not _groups.has(key):
		_groups[key] = []
	(_groups[key] as Array).append([at, tint])


func add_model(root: Node3D, at: Transform3D, tint := Color.WHITE, shadow := true) -> void:
	for mesh_node in ArtKit.meshes(root):
		var local := mesh_node.transform
		var parent := mesh_node.get_parent()
		while parent != null and parent != root:
			local = (parent as Node3D).transform * local
			parent = parent.get_parent()
		add(mesh_node.mesh, at * local, tint, null, shadow)


func flush(parent: Node3D) -> void:
	for key: Array in _groups:
		var copies: Array = _groups[key]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.mesh = key[0]
		many.instance_count = copies.size()
		for i in copies.size():
			many.set_instance_transform(i, copies[i][0])
			many.set_instance_color(i, copies[i][1])
		var node := MultiMeshInstance3D.new()
		if key[1]:
			node.material_override = key[1]
		else:
			var dressed := (key[0] as Mesh).duplicate() as Mesh
			for i in dressed.get_surface_count():
				var source := dressed.surface_get_material(i)
				var part := source.resource_name if source else ""
				var paint := ArtKit.vehicle_material(part, {}, 0.0)
				dressed.surface_set_material(i, paint if paint else ArtKit.textured(part))
			many.mesh = dressed
		node.multimesh = many
		if not key[2]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)
	_groups.clear()

extends GutTest
## The baked cube models must keep the part names and places that the game animates.

const PARTS := {
	"truck": ["Arm", "Fork", "Steer", "LiftBaseL", "LiftRodR", "WheelFL", "WheelMR", "WheelBL"],
	"dumpster": ["LidL", "LidR"],
}


func test_parts_keep_their_names_and_places() -> void:
	for file: String in PARTS:
		var source := (load("res://bake/models/" + file + ".glb") as PackedScene).instantiate()
		var made := BlockKit.model(file)
		for part: String in PARTS[file]:
			var node := made.find_child(part, true, false) as Node3D
			assert_not_null(node, "%s in %s" % [part, file])
			if node:
				var old := source.find_child(part, true, false) as Node3D
				assert_true(node.transform.is_equal_approx(old.transform), part)
				assert_eq(String(node.get_parent().name) == file, old.get_parent() == source, part + " hangs off the same part")
		made.free()
		source.free()


func test_everyone_in_the_crew_is_baked() -> void:
	for file: String in RouteGame.CREW + ["crew_lou_driving"]:
		var member := BlockKit.model(file)
		assert_gt((member.get_child(0) as MeshInstance3D).mesh.get_aabb().size.y, 0.9, file)
		member.free()


func test_copies_can_have_their_own_paint() -> void:
	var red := ArtKit.meshes(_own(BlockKit.model("sedan", {"paint": Color.RED})))[0].mesh
	var blue := ArtKit.meshes(_own(BlockKit.model("sedan", {"paint": Color.BLUE})))[0].mesh
	assert_ne(red.surface_get_arrays(0)[Mesh.ARRAY_COLOR], blue.surface_get_arrays(0)[Mesh.ARRAY_COLOR])


func _own(node: Node3D) -> Node3D:
	autofree(node)
	return node

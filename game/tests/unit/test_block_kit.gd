extends GutTest
## Every look must keep the part names the truck and dumpster animate.

const PARTS := {
	"truck": ["Arm", "Fork", "Steer", "LiftBaseL", "LiftRodR", "WheelFL", "WheelMR", "WheelBL"],
	"dumpster": ["LidL", "LidR"],
}


func after_all() -> void:
	BlockKit.look = BlockKit.Look.BLOCKS
	CrewKit.style = CrewKit.Style.GOOFS


func test_parts_keep_their_names_and_places() -> void:
	for file: String in PARTS:
		BlockKit.look = BlockKit.Look.REAL
		var old := ArtKit.model(file)
		for look: int in [BlockKit.Look.BLOCKS, BlockKit.Look.CUBES, BlockKit.Look.BRICKS]:
			BlockKit.look = look as BlockKit.Look
			var made := ArtKit.model(file)
			for part: String in PARTS[file]:
				var node := made.find_child(part, true, false) as Node3D
				assert_not_null(node, "%s in look %d" % [part, look])
				if node and part != "Steer":
					assert_lt(node.position.distance_to((old.find_child(part, true, false) as Node3D).position), 0.02, part)
			made.free()
		old.free()


func test_every_crew_member_exists_in_every_style() -> void:
	BlockKit.look = BlockKit.Look.BLOCKS
	for style: int in 3:
		CrewKit.style = style as CrewKit.Style
		for who: int in 4:
			for seated: bool in [false, true]:
				var member := CrewKit.figure(who as CrewKit.Who, seated)
				assert_gt((member.get_child(0) as MeshInstance3D).mesh.get_aabb().size.y, 0.9)
				member.free()

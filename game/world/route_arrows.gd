# NET: local-only
class_name RouteArrows
extends MultiMeshInstance3D
## Arrows painted on the road ahead that lead to the next stop.

const SPACING := 7.0
const COUNT := 14


func _ready() -> void:
	var arrow := ImmediateMesh.new()
	arrow.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var points := [Vector3(0, 0, -0.75), Vector3(side * 0.85, 0, 0.1), Vector3(side * 0.85, 0, 0.6), Vector3(0, 0, -0.75), Vector3(side * 0.85, 0, 0.6), Vector3(0, 0, -0.25)]
		if side < 0:
			points.reverse()
		for point: Vector3 in points:
			arrow.surface_set_normal(Vector3.UP)
			arrow.surface_add_vertex(point)
	arrow.surface_end()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = arrow
	many.instance_count = COUNT
	many.visible_instance_count = 0
	multimesh = many
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(1.0, 0.72, 0.1, 0.8)
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = glow
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-500, -5, -800), Vector3(1500, 20, 1500))


func show_route(route: PackedVector2Array) -> void:
	var shown := 0
	var next := 11.0
	var walked := 0.0
	for i in range(1, route.size()):
		var piece := route[i] - route[i - 1]
		var long := piece.length()
		while next <= walked + long and shown < COUNT:
			var way := piece / long
			var at := route[i - 1] + way * (next - walked)
			multimesh.set_instance_transform(shown, Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y)), Vector3(at.x, 0.06, at.y)))
			shown += 1
			next += SPACING
		walked += long
	multimesh.visible_instance_count = shown

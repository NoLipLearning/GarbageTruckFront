extends GutTest
## Guards the engine settings the design depends on (see docs/DECISIONS.md).


func test_physics_tick_is_120_hz() -> void:
	assert_eq(ProjectSettings.get_setting("physics/common/physics_ticks_per_second"), 120,
		"Heavy trucks jitter at 60 Hz; D-004 requires 120 Hz.")


func test_physics_engine_is_jolt() -> void:
	assert_eq(ProjectSettings.get_setting("physics/3d/physics_engine"), "Jolt Physics")


func test_main_scene_loads() -> void:
	var scene: PackedScene = load("res://main.tscn")
	assert_not_null(scene)
	var inst: Node = scene.instantiate()
	add_child_autofree(inst)
	assert_true(inst is Node3D)

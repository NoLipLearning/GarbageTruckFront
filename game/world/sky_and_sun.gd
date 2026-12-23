# NET: local-only
class_name SkyAndSun
extends Node3D
## Afternoon sky, sun and haze for the whole map.


func _ready() -> void:
	var environment := Environment.new()
	var sky := Sky.new()
	if BlockKit.blocky():
		sky.sky_material = _toy_sky()
	else:
		var panorama := PanoramaSkyMaterial.new()
		panorama.panorama = load("res://assets/slice/sky/day.exr")
		sky.sky_material = panorama
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 2.1
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_white = 6.0
	environment.ssao_enabled = true
	environment.ssao_intensity = 2.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	environment.glow_bloom = 0.02
	environment.glow_hdr_threshold = 1.2
	environment.fog_enabled = true
	environment.fog_density = 0.0013
	environment.fog_light_color = Color(0.66, 0.72, 0.80)
	environment.fog_sky_affect = 0.1
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.08
	environment.adjustment_contrast = 1.04
	if BlockKit.blocky():
		environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color(0.86, 0.90, 1.0)
		environment.ambient_light_energy = 0.46
		environment.fog_light_color = Color(0.70, 0.86, 1.0)
		environment.adjustment_contrast = 1.0
		_clouds()
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-1.12, -0.5, 0)
	sun.light_energy = 0.78 if BlockKit.blocky() else 1.9
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 75.0
	sun.directional_shadow_blend_splits = true
	add_child(sun)
	# Soft light bounced off the sunny wall, so the shaded side is not black.
	var bounce := DirectionalLight3D.new()
	bounce.rotation = Vector3(-0.5, 1.2, 0)
	bounce.light_energy = 0.16 if BlockKit.blocky() else 0.45
	bounce.light_color = Color(1.0, 0.86, 0.74)
	bounce.light_specular = 0.0
	add_child(bounce)


func _toy_sky() -> ProceduralSkyMaterial:
	var plain := ProceduralSkyMaterial.new()
	plain.sky_top_color = Color(0.22, 0.56, 0.95)
	plain.sky_horizon_color = Color(0.74, 0.90, 1.0)
	plain.ground_horizon_color = Color(0.74, 0.90, 1.0)
	plain.ground_bottom_color = Color(0.5, 0.6, 0.7)
	plain.sky_curve = 0.2
	plain.sun_angle_max = 6.0
	return plain


## Fat square clouds.
func _clouds() -> void:
	var batch := MeshBatch.new()
	var cube := BoxMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var white := ArtKit.flat(Color(0.97, 0.98, 1.0), 1.0, 0.0, 0.25)
	for i in 26:
		var middle := Vector3(166 + rng.randf_range(-420, 420), rng.randf_range(110, 170), -150 + rng.randf_range(-420, 420))
		for k in 4:
			var size := Vector3(rng.randf_range(18, 40), rng.randf_range(7, 14), rng.randf_range(16, 30))
			batch.add(cube, Transform3D(Basis.from_scale(size), middle + Vector3(k * 14 - 20, rng.randf_range(-3, 4), rng.randf_range(-8, 8))), Color.WHITE, white, false)
	batch.flush(self)

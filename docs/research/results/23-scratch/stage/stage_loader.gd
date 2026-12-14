class_name StageLoader
extends RefCounted
## Builds any StageDef the same way. No per-stage code anywhere.

static func build(def: StageDef, root: Node3D, center: Vector3, world_env: WorldEnvironment,
		key: DirectionalLight3D, rim: DirectionalLight3D) -> void:
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	root.position = center
	for scene in [def.arena, def.backdrop, def.ambience]:
		if scene != null:
			root.add_child((scene as PackedScene).instantiate())
	if def.floor_material != null:
		var floor_node := root.find_child("Floor", true, false) as GeometryInstance3D
		if floor_node != null:
			floor_node.material_override = def.floor_material
	world_env.environment = environment(def)
	apply_lighting(def.lighting, world_env.environment, key, rim, def.floor_material)


static func environment(def: StageDef) -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = def.sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = def.lighting != null and (def.lighting.fog_density > 0.0 or def.lighting.fog_height_density > 0.0)
	env.adjustment_enabled = true
	return env


static func apply_lighting(p: LightingPreset, env: Environment, key: DirectionalLight3D,
		rim: DirectionalLight3D, floor_mat: Material) -> void:
	if p == null:
		return
	env.ambient_light_color = p.ambient_color
	env.ambient_light_energy = p.ambient_energy
	env.background_energy_multiplier = p.sky_energy
	env.tonemap_exposure = p.exposure
	env.tonemap_agx_contrast = p.agx_contrast
	env.glow_intensity = p.glow_intensity
	env.glow_hdr_threshold = p.glow_threshold
	env.adjustment_saturation = p.saturation
	env.fog_light_color = p.fog_color
	env.fog_density = p.fog_density
	env.fog_sky_affect = p.fog_sky_affect
	env.fog_height = p.fog_height
	env.fog_height_density = p.fog_height_density
	key.light_color = p.key_color
	key.light_energy = p.key_energy
	key.rotation_degrees = Vector3(p.key_angle.x, p.key_angle.y, 0)
	rim.light_color = p.rim_color
	rim.light_energy = p.rim_energy
	rim.light_specular = 0.0
	rim.rotation_degrees = Vector3(p.rim_angle.x, p.rim_angle.y, 0)
	if floor_mat is ShaderMaterial:
		(floor_mat as ShaderMaterial).set_shader_parameter("emission_scale", p.floor_emission)

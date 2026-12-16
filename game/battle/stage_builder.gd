class_name StageBuilder
extends RefCounted
## Turns a StageData into 3D nodes. Presentation only: no rules here.
## Fills `root` (a Node3D that holds the floor, props and particles) and
## sets the shared environment and sun. Everything look-related is in the data.

## Builds `data` under `root` (cleared first). `world_env` and `sun` are the scene's own nodes.
static func build(data: StageData, root: Node3D, world_env: WorldEnvironment, sun: DirectionalLight3D) -> void:
	clear(root)
	world_env.environment = _environment(data)
	sun.visible = true
	sun.light_color = data.sun_color
	sun.light_energy = data.sun_energy
	sun.rotation_degrees = Vector3(data.sun_angle_degrees.x, data.sun_angle_degrees.y, 0.0)
	if data.rim_energy > 0.0:
		var rim := DirectionalLight3D.new()
		rim.name = "RimLight"
		rim.light_color = data.rim_color
		rim.light_energy = data.rim_energy
		rim.light_specular = data.rim_specular
		rim.rotation_degrees = Vector3(data.rim_angle_degrees.x, data.rim_angle_degrees.y, 0.0)
		# Toon characters draw their own rim in the shader: this light skips their layer.
		rim.light_cull_mask = 0xFFFFFFFF ^ ToonLook.layer_mask()  # tune-ok
		root.add_child(rim)
	ToonLook.set_stage_globals(data)
	root.add_child(_floor(data))
	for prop in data.props:
		if prop != null:
			root.add_child(_prop(prop))
	if data.particle_amount > 0:
		root.add_child(_particles(data))


static func clear(root: Node3D) -> void:
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()


static func _environment(data: StageData) -> Environment:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = data.sky_top_color
	sky_material.sky_horizon_color = data.sky_horizon_color
	sky_material.ground_horizon_color = data.sky_horizon_color
	sky_material.ground_bottom_color = data.sky_top_color
	sky_material.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = data.ambient_color
	env.ambient_light_energy = data.ambient_energy
	env.tonemap_mode = data.tonemap_mode as Environment.ToneMapper
	env.tonemap_exposure = data.tonemap_exposure
	env.tonemap_agx_white = data.tonemap_agx_white
	env.tonemap_agx_contrast = data.tonemap_agx_contrast
	env.fog_enabled = data.fog_enabled
	env.fog_light_color = data.fog_color
	env.fog_density = data.fog_density
	if data.glow > 0.0:
		env.glow_enabled = true
		env.glow_intensity = data.glow
		env.glow_bloom = 0.1  # tune-ok
	return env


static func _floor(data: StageData) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(120, 120)  # tune-ok
	var material := StandardMaterial3D.new()
	material.albedo_color = data.floor_color
	if data.floor_pattern_color.a > 0.0:
		var image := Image.create(2, 2, false, Image.FORMAT_RGB8)  # tune-ok
		image.set_pixel(0, 0, data.floor_color)
		image.set_pixel(1, 1, data.floor_color)
		image.set_pixel(1, 0, data.floor_pattern_color)
		image.set_pixel(0, 1, data.floor_pattern_color)
		material.albedo_color = Color.WHITE  # tune-ok
		material.albedo_texture = ImageTexture.create_from_image(image)
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		var tiles := mesh.size.x / maxf(data.floor_pattern_size, 0.1) / 2.0  # tune-ok
		material.uv1_scale = Vector3(tiles, tiles, 1)
	mesh.material = material
	var node := MeshInstance3D.new()
	node.name = "Floor"
	node.mesh = mesh
	node.position.y = data.ground_height
	return node


static func _prop(prop: StageProp) -> MeshInstance3D:
	var mesh: Mesh
	match prop.shape:
		StageProp.Shape.BOX:
			var box := BoxMesh.new()
			box.size = prop.size
			mesh = box
		StageProp.Shape.SPHERE:
			var sphere := SphereMesh.new()
			sphere.radius = prop.size.x * 0.5  # tune-ok
			sphere.height = prop.size.y
			mesh = sphere
		_:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.0 if prop.shape == StageProp.Shape.CONE else prop.size.x * 0.5  # tune-ok
			cyl.bottom_radius = prop.size.x * 0.5  # tune-ok
			cyl.height = prop.size.y
			cyl.radial_segments = 16  # tune-ok
			mesh = cyl
	var material := StandardMaterial3D.new()
	material.albedo_color = prop.color
	if prop.emission_energy > 0.0:
		material.emission_enabled = true
		material.emission = prop.color
		material.emission_energy_multiplier = prop.emission_energy
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = prop.position
	node.rotation_degrees = prop.rotation_degrees
	return node


static func _particles(data: StageData) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Particles"
	p.amount = data.particle_amount
	p.lifetime = data.particle_lifetime
	p.preprocess = data.particle_lifetime
	p.position = data.particle_center
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = data.particle_area * 0.5  # tune-ok
	p.direction = Vector3.UP
	p.spread = 25.0  # tune-ok
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = absf(data.particle_speed) * 0.5  # tune-ok
	p.initial_velocity_max = absf(data.particle_speed)
	if data.particle_speed < 0.0:
		p.direction = Vector3.DOWN
	var mesh := SphereMesh.new()
	mesh.radius = data.particle_size
	mesh.height = data.particle_size * 2.0  # tune-ok
	mesh.radial_segments = 6  # tune-ok
	mesh.rings = 3  # tune-ok
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = data.particle_color
	mesh.material = material
	p.mesh = mesh
	return p

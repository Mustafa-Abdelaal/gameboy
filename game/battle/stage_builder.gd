class_name StageBuilder
extends RefCounted
## Turns a StageData into 3D nodes. Presentation only: no rules here.
## Fills `root` (a Node3D that holds the floor, props and particles) and
## makes the shared environment; LightingDirector sets every light number. Everything look-related is in the data.

## Builds `data` under `root` (cleared first). `world_env` and `sun` are the scene's own nodes.
static func build(data: StageData, root: Node3D, world_env: WorldEnvironment, sun: DirectionalLight3D) -> void:
	clear(root)
	world_env.environment = _environment(data)
	sun.visible = true
	# Colours, energies and angles of the lights come from the stage's LightingPreset, through LightingDirector.
	var rim := DirectionalLight3D.new()
	rim.name = "RimLight"
	# Toon characters draw their own rim in the shader: this light skips their layer.
	rim.light_cull_mask = 0xFFFFFFFF ^ ToonLook.layer_mask()  # tune-ok
	root.add_child(rim)
	root.add_child(_floor(data))
	for prop in data.props:
		if prop != null:
			root.add_child(_prop(prop))
	for ring in data.rings:
		if ring != null:
			for item in ring_items(ring):
				root.add_child(_ring_node(ring, item))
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
	if data.sky_material != null:
		sky.sky_material = data.sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = data.tonemap_mode as Environment.ToneMapper
	env.fog_enabled = data.fog_enabled
	env.fog_light_color = data.fog_color
	env.fog_density = data.fog_density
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
	mesh.material = data.floor_material if data.floor_material != null else material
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
		StageProp.Shape.TORUS:
			var torus := TorusMesh.new()
			torus.outer_radius = prop.size.x * 0.5  # tune-ok
			torus.inner_radius = prop.size.x * 0.5 - prop.size.y  # tune-ok
			torus.rings = 64  # tune-ok
			mesh = torus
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


## The shapes of one ring: each a Dictionary with `position`, `size`, `yaw` (degrees) and
## `reach`, the nearest it comes to the arena centre on the ground. Same seed, same result.
static func ring_items(ring: StageRing) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = ring.random_seed
	for i in ring.count:
		var angle := deg_to_rad(ring.start_angle_degrees) + TAU * float(i) / float(maxi(ring.count, 1))
		var dist := rng.randf_range(ring.radius_min, ring.radius_max)
		var t := rng.randf()
		var size := ring.size_min.lerp(ring.size_max, t)
		var pos := Vector3(cos(angle) * dist, ring.base_height, sin(angle) * dist)
		var reach := dist - maxf(size.x, size.z) * 0.5  # tune-ok
		if ring.shape == StageProp.Shape.TORUS:
			reach = size.x * 0.5 - size.y  # tune-ok
		else:
			pos.y += size.y * 0.5  # tune-ok
		items.append({"position": pos, "size": size, "yaw": rad_to_deg(-angle), "reach": reach})
	return items


static func _ring_node(ring: StageRing, item: Dictionary) -> MeshInstance3D:
	var prop := StageProp.new()
	prop.shape = ring.shape
	prop.position = item["position"]
	prop.size = item["size"]
	prop.rotation_degrees = Vector3(0, item["yaw"], 0)  # tune-ok
	prop.color = ring.color
	prop.emission_energy = ring.emission_energy
	return _prop(prop)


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

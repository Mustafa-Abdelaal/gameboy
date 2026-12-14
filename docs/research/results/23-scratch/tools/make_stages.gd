extends SceneTree
## Authoring helper for the scratch test: builds the three stages' scenes and .tres files,
## the way the owner would in the editor. Run once WITH a renderer (not --headless):
##   xvfb-run -a godot --path . --rendering-driver vulkan --script res://tools/make_stages.gd
## Under --headless the dummy renderer keeps no MultiMesh data, so the saved backdrops are empty.

var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.seed = 23
	var floor_shader := load("res://shaders/arena_floor.gdshader") as Shader
	var sky_shader := load("res://shaders/sky_void.gdshader") as Shader
	_obsidian(floor_shader, sky_shader)
	_ruins(floor_shader, sky_shader)
	_ember(floor_shader, sky_shader)
	print("made stages")
	quit()

# ---------- helpers ----------
func _own(n: Node, owner_node: Node) -> void:
	for c in n.get_children():
		c.owner = owner_node
		_own(c, owner_node)

func _save_scene(root: Node, path: String) -> PackedScene:
	_own(root, root)
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, path)
	root.free()
	return load(path)

func _mat(albedo: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = rough
	m.metallic = metal
	return m

func _glow_mat(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c * energy
	m.albedo_color.a = 1.0
	return m

func _mesh(parent: Node, name: String, mesh: Mesh, pos: Vector3, mat: Material = null, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	if mat != null:
		mi.material_override = mat
	parent.add_child(mi)
	return mi

func _cyl(r_top: float, r_bot: float, h: float, segs := 64) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_top; c.bottom_radius = r_bot; c.height = h; c.radial_segments = segs; c.rings = 1
	return c

## One draw call for many copies of one mesh, placed on a ring (the backdrop workhorse).
func _ring_multimesh(parent: Node, name: String, mesh: Mesh, mat: Material, count: int,
		r_min: float, r_max: float, h_min: float, h_max: float, width: Vector2, tilt: float,
		col_a: Color, col_b: Color, y := 0.0, arc_skip := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var a := TAU * (float(i) + rng.randf_range(-0.35, 0.35)) / count
		var r := rng.randf_range(r_min, r_max)
		var h := rng.randf_range(h_min, h_max)
		var w := rng.randf_range(width.x, width.y)
		var basis := Basis.from_euler(Vector3(deg_to_rad(rng.randf_range(-tilt, tilt)), rng.randf_range(0, TAU), deg_to_rad(rng.randf_range(-tilt, tilt))))
		basis = basis * Basis.from_scale(Vector3(w, h, w))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(cos(a) * r, y + h * 0.5 - 0.5, sin(a) * r)))
		mm.set_instance_color(i, col_a.lerp(col_b, rng.randf()))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = name
	mmi.multimesh = mm
	mmi.material_override = mat
	parent.add_child(mmi)
	return mmi

func _vc_mat(rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	m.metallic = metal
	return m

func _particles(parent: Node, name: String, amount: int, color: Color, energy: float, size: float,
		box: Vector3, center: Vector3, speed: float, life: float) -> void:
	var p := CPUParticles3D.new()
	p.name = name
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.position = center
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box * 0.5
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1)); gr.set_color(1, Color(1, 1, 1, 0))
	g.gradient = gr
	m.albedo_texture = g
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, 1.0)
	q.material = m
	p.mesh = q
	parent.add_child(p)

func _floor_mat(shader: Shader, values: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for k in values:
		m.set_shader_parameter(k, values[k])
	return m

func _sky_mat(shader: Shader, values: Dictionary) -> ShaderMaterial:
	return _floor_mat(shader, values)

func _save_def(id: String, name: String, arena: PackedScene, backdrop: PackedScene, ambience: PackedScene,
		sky: Material, floor_mat: Material, light: LightingPreset) -> void:
	var d := StageDef.new()
	d.id = StringName(id)
	d.display_name = name
	d.arena = arena; d.backdrop = backdrop; d.ambience = ambience
	d.sky_material = sky; d.floor_material = floor_mat; d.lighting = light
	ResourceSaver.save(d, "res://stages/%s.tres" % id)

## A round platform: thin floor disc (gets the stage's floor material) on a plinth, plus an edge ring.
func _platform(root: Node3D, floor_r: float, plinth_mat: Material, edge: Material, steps: int) -> void:
	_mesh(root, "Floor", _cyl(floor_r, floor_r, 0.04), Vector3(0, -0.02, 0))
	_mesh(root, "Plinth", _cyl(floor_r + 0.15, floor_r - 0.6, 1.6, 64), Vector3(0, -0.84, 0), plinth_mat)
	for s in steps:
		var r := floor_r + 1.4 + s * 1.6
		_mesh(root, "Step%d" % s, _cyl(r, r + 0.3, 0.5, 64), Vector3(0, -0.6 - 0.5 * (s + 1), 0), plinth_mat)
	if edge != null:
		var t := TorusMesh.new()
		t.inner_radius = floor_r + 0.02; t.outer_radius = floor_r + 0.14; t.rings = 96; t.ring_segments = 6
		_mesh(root, "EdgeGlow", t, Vector3(0, 0.0, 0), edge)

# ---------- stage 1: Obsidian Duel Arena ----------
func _obsidian(floor_shader: Shader, sky_shader: Shader) -> void:
	var arena := Node3D.new(); arena.name = "ObsidianArena"
	var obsidian := _mat(Color(0.02, 0.021, 0.028), 0.22)
	_platform(arena, 12.0, obsidian, _glow_mat(Color(0.7, 0.88, 1.0), 2.4), 2)
	# low pylons with gold caps, outside the battle circle
	var pylon_mesh := _cyl(0.45, 0.55, 1.4, 6)
	var cap_mesh := _cyl(0.32, 0.32, 0.12, 6)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var at := Vector3(cos(a), 0, sin(a)) * 13.9
		_mesh(arena, "Pylon%d" % i, pylon_mesh, at + Vector3(0, -0.1, 0), obsidian)
		_mesh(arena, "PylonCap%d" % i, cap_mesh, at + Vector3(0, 0.66, 0), _glow_mat(Color(1.0, 0.72, 0.32), 3.0))
	var arena_ps := _save_scene(arena, "res://stages/obsidian_arena.tscn")

	var back := Node3D.new(); back.name = "ObsidianBackdrop"
	var prism := PrismMesh.new(); prism.size = Vector3(1, 1, 1)
	_ring_multimesh(back, "Shards", prism, _vc_mat(0.12, 0.2), 56, 30.0, 52.0, 10.0, 34.0, Vector2(2.5, 7.0), 14.0,
		Color(0.02, 0.022, 0.03), Color(0.05, 0.055, 0.07), -6.0)
	var shard_far := BoxMesh.new()
	_ring_multimesh(back, "FarSpires", shard_far, _vc_mat(0.3), 40, 70.0, 95.0, 20.0, 55.0, Vector2(3.0, 6.0), 6.0,
		Color(0.015, 0.017, 0.025), Color(0.03, 0.035, 0.05), -10.0)
	for i in 3:
		var t := TorusMesh.new()
		t.inner_radius = 24.0 + i * 9.0; t.outer_radius = t.inner_radius + 0.25; t.rings = 128; t.ring_segments = 4
		var col := Color(0.6, 0.85, 1.0) if i != 1 else Color(1.0, 0.75, 0.35)
		_mesh(back, "HoloRing%d" % i, t, Vector3(0, 16.0 + i * 7.0, -4.0), _glow_mat(col, 1.6), Vector3(8.0 - i * 6.0, 0, 4.0 * i))
	var back_ps := _save_scene(back, "res://stages/obsidian_backdrop.tscn")

	var amb := Node3D.new(); amb.name = "ObsidianAmbience"
	_particles(amb, "Motes", 40, Color(0.7, 0.88, 1.0), 2.5, 0.08, Vector3(26, 6, 26), Vector3(0, 3, 0), 0.25, 8.0)
	var amb_ps := _save_scene(amb, "res://stages/obsidian_ambience.tscn")

	var fm := _floor_mat(floor_shader, {"pattern": 0, "cell_size": 1.6, "line_width": 0.02,
		"line_color": Color(0.25, 0.7, 1.0), "line_energy": 2.2, "line_fade_start": 5.0, "line_fade_end": 11.5,
		"ring_color": Color(1.0, 0.76, 0.38), "ring_energy": 3.0, "ring_radii": Vector4(3.2, 7.4, 11.4, 0.0),
		"base_color": Color(0.012, 0.013, 0.018), "base_color_2": Color(0.03, 0.032, 0.045),
		"roughness_base": 0.16, "roughness_var": 0.14})
	var sky := _sky_mat(sky_shader, {"top_color": Color(0.003, 0.004, 0.008), "horizon_color": Color(0.03, 0.045, 0.08),
		"band_color": Color(0.35, 0.55, 0.95), "band_energy": 0.5, "band_width": 0.04, "cloud_color": Color(0.05, 0.07, 0.14),
		"cloud_amount": 0.6, "star_amount": 0.7})
	var lp := LightingPreset.new()
	lp.ambient_color = Color(0.10, 0.11, 0.14); lp.ambient_energy = 0.9
	lp.key_color = Color(0.85, 0.88, 1.0); lp.key_energy = 1.2; lp.key_angle = Vector2(-55, -35)
	lp.rim_color = Color(0.65, 0.85, 1.0); lp.rim_energy = 2.0; lp.rim_angle = Vector2(-18, 150)
	lp.fog_color = Color(0.02, 0.03, 0.05); lp.fog_density = 0.004; lp.fog_sky_affect = 0.0
	lp.fog_height = -2.5; lp.fog_height_density = 0.35
	_save_def("obsidian_duel", "Obsidian Duel Arena", arena_ps, back_ps, amb_ps, sky, fm, lp)

# ---------- stage 2: Drowned Ruins (marsh, ruins, forest) ----------
func _ruins(floor_shader: Shader, sky_shader: Shader) -> void:
	var arena := Node3D.new(); arena.name = "RuinsArena"
	var stone := _mat(Color(0.16, 0.17, 0.16), 0.85)
	_platform(arena, 11.5, stone, null, 1)
	var water := PlaneMesh.new(); water.size = Vector2(400, 400)
	_mesh(arena, "Water", water, Vector3(0, -0.45, 0), _mat(Color(0.008, 0.015, 0.018), 0.03))
	var arena_ps := _save_scene(arena, "res://stages/ruins_arena.tscn")

	var back := Node3D.new(); back.name = "RuinsBackdrop"
	_ring_multimesh(back, "Columns", _cyl(0.7, 0.8, 1.0, 12), _vc_mat(0.8), 14, 15.0, 21.0, 2.0, 9.0, Vector2(1.0, 1.3), 5.0,
		Color(0.2, 0.21, 0.2), Color(0.3, 0.3, 0.28), -0.5)
	_ring_multimesh(back, "Rubble", BoxMesh.new(), _vc_mat(0.9), 24, 13.5, 22.0, 0.4, 1.2, Vector2(0.8, 2.0), 25.0,
		Color(0.18, 0.19, 0.18), Color(0.26, 0.27, 0.25), -0.5)
	_ring_multimesh(back, "Pines", _cyl(0.0, 1.0, 1.0, 7), _vc_mat(0.95), 140, 40.0, 85.0, 12.0, 30.0, Vector2(4.0, 7.0), 3.0,
		Color(0.01, 0.025, 0.022), Color(0.02, 0.045, 0.04), -0.5)
	var back_ps := _save_scene(back, "res://stages/ruins_backdrop.tscn")

	var amb := Node3D.new(); amb.name = "RuinsAmbience"
	_particles(amb, "Fireflies", 24, Color(0.75, 1.0, 0.45), 3.0, 0.1, Vector3(24, 3, 24), Vector3(0, 2.0, 0), 0.2, 7.0)
	var amb_ps := _save_scene(amb, "res://stages/ruins_ambience.tscn")

	var fm := _floor_mat(floor_shader, {"pattern": 1, "cell_size": 2.2, "line_width": 0.035,
		"line_color": Color(0.3, 0.85, 0.75), "line_energy": 0.0, "ring_radii": Vector4(11.2, 0, 0, 0),
		"ring_color": Color(0.4, 0.9, 0.8), "ring_energy": 1.2,
		"base_color": Color(0.11, 0.12, 0.115), "base_color_2": Color(0.07, 0.1, 0.08),
		"roughness_base": 0.7, "roughness_var": 0.3, "vein_scale": 0.5})
	var sky := _sky_mat(sky_shader, {"top_color": Color(0.004, 0.008, 0.014), "horizon_color": Color(0.05, 0.1, 0.1),
		"band_color": Color(0.3, 0.6, 0.55), "band_energy": 0.25, "band_width": 0.06, "cloud_color": Color(0.06, 0.09, 0.1),
		"cloud_amount": 0.9, "star_amount": 0.3, "moon_dir": Vector3(0.55, 0.35, -0.75), "moon_size": 0.035, "moon_energy": 3.0})
	var lp := LightingPreset.new()
	lp.ambient_color = Color(0.12, 0.15, 0.16); lp.ambient_energy = 0.9
	lp.key_color = Color(0.75, 0.85, 1.0); lp.key_energy = 1.0; lp.key_angle = Vector2(-35, -145)
	lp.rim_color = Color(0.5, 0.9, 0.85); lp.rim_energy = 1.4; lp.rim_angle = Vector2(-15, 160)
	lp.fog_color = Color(0.06, 0.1, 0.1); lp.fog_density = 0.012; lp.fog_sky_affect = 0.4
	lp.fog_height = 0.2; lp.fog_height_density = 0.5
	_save_def("drowned_ruins", "Drowned Ruins", arena_ps, back_ps, amb_ps, sky, fm, lp)

# ---------- stage 3: Ember Caldera (cave, ember wastes) ----------
func _ember(floor_shader: Shader, sky_shader: Shader) -> void:
	var arena := Node3D.new(); arena.name = "EmberArena"
	var basalt := _mat(Color(0.05, 0.045, 0.045), 0.7)
	_platform(arena, 12.0, basalt, null, 0)
	var lava := PlaneMesh.new(); lava.size = Vector2(400, 400)
	_mesh(arena, "Lava", lava, Vector3(0, -1.6, 0), _glow_mat(Color(1.0, 0.22, 0.04), 1.3))
	var arena_ps := _save_scene(arena, "res://stages/ember_arena.tscn")

	var back := Node3D.new(); back.name = "EmberBackdrop"
	_ring_multimesh(back, "BasaltWall", _cyl(1.0, 1.0, 1.0, 6), _vc_mat(0.75), 90, 22.0, 34.0, 6.0, 24.0, Vector2(1.5, 3.0), 4.0,
		Color(0.035, 0.03, 0.03), Color(0.08, 0.06, 0.055), -2.0)
	_ring_multimesh(back, "FarRidge", PrismMesh.new(), _vc_mat(0.9), 30, 60.0, 90.0, 18.0, 40.0, Vector2(18.0, 30.0), 2.0,
		Color(0.02, 0.012, 0.01), Color(0.04, 0.02, 0.015), -4.0)
	var back_ps := _save_scene(back, "res://stages/ember_backdrop.tscn")

	var amb := Node3D.new(); amb.name = "EmberAmbience"
	_particles(amb, "Embers", 60, Color(1.0, 0.45, 0.12), 4.0, 0.07, Vector3(28, 2, 28), Vector3(0, 0.5, 0), 0.8, 7.0)
	var amb_ps := _save_scene(amb, "res://stages/ember_ambience.tscn")

	var fm := _floor_mat(floor_shader, {"pattern": 2, "cell_size": 2.4, "line_width": 0.05,
		"line_color": Color(1.0, 0.28, 0.06), "line_energy": 4.0, "line_fade_start": 7.0, "line_fade_end": 12.5,
		"ring_radii": Vector4(0, 0, 0, 0),
		"base_color": Color(0.035, 0.03, 0.03), "base_color_2": Color(0.06, 0.05, 0.045),
		"roughness_base": 0.55, "roughness_var": 0.3, "vein_scale": 0.6})
	var sky := _sky_mat(sky_shader, {"top_color": Color(0.01, 0.004, 0.003), "horizon_color": Color(0.16, 0.04, 0.02),
		"band_color": Color(1.0, 0.3, 0.08), "band_energy": 0.35, "band_width": 0.05, "cloud_color": Color(0.12, 0.05, 0.03),
		"cloud_amount": 1.0, "star_amount": 0.0})
	var lp := LightingPreset.new()
	lp.ambient_color = Color(0.16, 0.09, 0.08); lp.ambient_energy = 0.8
	lp.key_color = Color(1.0, 0.75, 0.6); lp.key_energy = 1.1; lp.key_angle = Vector2(-50, -20)
	lp.rim_color = Color(1.0, 0.35, 0.15); lp.rim_energy = 1.8; lp.rim_angle = Vector2(-10, 165)
	lp.fog_color = Color(0.14, 0.04, 0.025); lp.fog_density = 0.018; lp.fog_sky_affect = 0.3
	_save_def("ember_caldera", "Ember Caldera", arena_ps, back_ps, amb_ps, sky, fm, lp)

extends GdUnitTestSuite
## The toon look wiring (B15): Welt's meshes get the toon shader and layer and no overlay, the hit
## flash goes through instance uniforms and fades back, a skin without a preset keeps the old path,
## and the stage's rim light leaves the toon layer out. No look tests: the owner judges those.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const STEP := 1.0 / 60.0
const WAIT_LIMIT_MS := 8000  # test limit, not a game number


func before_test() -> void:
	SaveStore.path_override = "user://test_toon_look.cfg"  # the owner may have flashes switched off


func after_test() -> void:
	SaveStore.path_override = ""


## skin_path: the skin to wear; left empty, the character's default skin.
func _make_view(character_path: String, skin_path := "") -> CombatantView:
	var data := load(character_path) as CharacterData
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	var unit := Combatant.from_character(data, 0)
	if skin_path != "":
		unit.skin = load(skin_path) as SkinData
	view.setup(unit, load(CONFIG_PATH) as BattlePresentationConfig)
	auto_free(view)
	assert_object(view._model).is_not_null()
	return view


func _mesh(view: CombatantView, mesh_name: String) -> MeshInstance3D:
	for m in view._model.find_children(mesh_name, "MeshInstance3D", true, false):
		return m as MeshInstance3D
	return null


## The mesh's hit_flash instance value; 0 when it has never been written.
func _flash_of(mesh: MeshInstance3D) -> float:
	var v: Variant = mesh.get_instance_shader_parameter("hit_flash")
	return 0.0 if v == null else float(v)


func test_welt_body_and_hair_wear_the_toon_shader_on_the_toon_layer() -> void:
	var view := _make_view("res://content/characters/welt.tres")
	for mesh_name in ["Body", "Hair", "Face", "Face_Mask"]:
		var mesh := _mesh(view, mesh_name)
		assert_object(mesh).is_not_null()
		assert_object(mesh.get_surface_override_material(0)).is_instanceof(ShaderMaterial)
		assert_object(mesh.material_overlay).is_null()
		assert_int(mesh.layers).is_equal(ToonLook.layer_mask())


func test_the_same_preset_shares_its_materials_between_views() -> void:
	var a := _make_view("res://content/characters/welt.tres")
	var b := _make_view("res://content/characters/welt.tres")
	assert_object(_mesh(a, "Body").get_surface_override_material(0)).is_same(_mesh(b, "Body").get_surface_override_material(0))


func test_flash_raises_the_hit_flash_and_it_returns_to_zero() -> void:
	var view := _make_view("res://content/characters/welt.tres")
	var body := _mesh(view, "Body")
	assert_float(_flash_of(body)).is_equal(0.0)
	view.flash({}, FeedbackLibrary.Tier.HEAVY)
	assert_float(_flash_of(body)).is_greater(0.0)
	var start := Time.get_ticks_msec()
	while _flash_of(body) > 0.0 and Time.get_ticks_msec() - start < WAIT_LIMIT_MS:
		await get_tree().process_frame
	assert_float(_flash_of(body)).is_equal(0.0)


func test_a_skin_without_a_preset_keeps_its_tint_and_overlay() -> void:
	var view := _make_view("res://content/characters/kiana.tres", "res://content/skins/kiana_default.tres")
	assert_object(view._skin.toon_preset).is_null()
	assert_array(view._toon_meshes).is_empty()
	for mesh in view._model.find_children("*", "MeshInstance3D", true, false):
		var m := mesh as MeshInstance3D
		assert_object(m.material_overlay).is_not_null()
		assert_int(m.layers).is_equal(1)


func test_the_rim_light_leaves_the_toon_layer_out() -> void:
	var root := Node3D.new()
	var env := WorldEnvironment.new()
	var sun := DirectionalLight3D.new()
	add_child(root)
	add_child(env)
	add_child(sun)
	auto_free(root)
	auto_free(env)
	auto_free(sun)
	var stage := load("res://content/stages/marsh.tres") as StageData
	StageBuilder.build(stage, root, env, sun)
	var rim := root.get_node("RimLight") as DirectionalLight3D
	assert_int(rim.light_cull_mask & ToonLook.layer_mask()).is_equal(0)
	assert_int(sun.light_cull_mask & ToonLook.layer_mask()).is_not_equal(0)


func test_head_vectors_turn_with_the_head_bone() -> void:
	var skeleton := Skeleton3D.new()
	skeleton.add_bone("Head")
	skeleton.set_bone_rest(0, Transform3D.IDENTITY)
	add_child(skeleton)
	auto_free(skeleton)
	var forward := Vector3(0, 0, 1)
	var right := Vector3(-1, 0, 0)
	var still := ToonLook.head_vectors(skeleton, 0, forward, right)
	assert_vector(still[0]).is_equal_approx(forward, Vector3.ONE * 0.001)
	assert_vector(still[1]).is_equal_approx(right, Vector3.ONE * 0.001)
	skeleton.set_bone_pose_rotation(0, Quaternion(Vector3.UP, deg_to_rad(90.0)))
	var turned := ToonLook.head_vectors(skeleton, 0, forward, right)
	assert_vector(turned[0]).is_equal_approx(Vector3(1, 0, 0), Vector3.ONE * 0.001)  # +Z turned 90 degrees about up is +X
	assert_vector(turned[1]).is_equal_approx(Vector3(0, 0, 1), Vector3.ONE * 0.001)
	# a scaled skeleton still gives unit vectors
	skeleton.scale = Vector3.ONE * 3.0
	assert_float((ToonLook.head_vectors(skeleton, 0, forward, right)[0] as Vector3).length()).is_equal_approx(1.0, 0.001)


func test_welt_face_meshes_wear_the_face_shader_and_get_head_vectors() -> void:
	var view := _make_view("res://content/characters/welt.tres")
	assert_int(view._head_bone).is_greater_equal(0)
	for mesh_name in ["Face", "Face_Mask"]:
		var mesh := _mesh(view, mesh_name)
		var mat := mesh.get_surface_override_material(0) as ShaderMaterial
		assert_object(mat.shader).is_same(ToonLook.FACE_SHADER)
		var f: Variant = mesh.get_instance_shader_parameter("head_forward")
		var r: Variant = mesh.get_instance_shader_parameter("head_right")
		assert_bool(f is Vector3 and (f as Vector3).is_equal_approx(Vector3(0, 0, 1))).is_false()
		assert_float((f as Vector3).length()).is_equal_approx(1.0, 0.001)
		assert_float((r as Vector3).length()).is_equal_approx(1.0, 0.001)
		assert_float(absf((f as Vector3).dot(r as Vector3))).is_less(0.2)
	assert_bool((_mesh(view, "Face_Mask").get_surface_override_material(0) as ShaderMaterial).get_shader_parameter("flip_u")).is_true()
	assert_object(_mesh(view, "Body").get_surface_override_material(0).shader).is_not_same(ToonLook.FACE_SHADER)


# --- Ink outline (B17) --------------------------------------------------------------------------

const WELT_PRESET := "res://content/presentation/toon/welt_toon.tres"


func _welt_body_mesh() -> Mesh:
	var scene := load("res://assets/characters/welt/welt.glb") as PackedScene
	var root: Node = scene.instantiate()
	auto_free(root)
	for m in root.find_children("Body", "MeshInstance3D", true, false):
		return (m as MeshInstance3D).mesh
	return null


func test_the_smoothed_copy_keeps_the_vertices_and_averages_normals_at_seams() -> void:
	var source := _welt_body_mesh()
	assert_object(source).is_not_null()
	var copy := ToonLook.smoothed_mesh(source)
	var a := source.surface_get_arrays(0)
	var b := copy.surface_get_arrays(0)
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	assert_int((b[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()).is_equal(verts.size())
	assert_bool(b[Mesh.ARRAY_BONES] != null and not (b[Mesh.ARRAY_BONES] as PackedInt32Array).is_empty()).is_true()
	var tangents: PackedFloat32Array = b[Mesh.ARRAY_TANGENT]
	assert_int(tangents.size()).is_equal(verts.size() * 4)
	# Find a seam: two vertices at one position whose normals differ.
	var first := {}
	var checked := 0
	for i in verts.size():
		var k := Vector3i(roundi(verts[i].x / ToonLook.WELD_STEP), roundi(verts[i].y / ToonLook.WELD_STEP), roundi(verts[i].z / ToonLook.WELD_STEP))
		if first.has(k):
			var j: int = first[k]
			if normals[i].dot(normals[j]) < 0.95:
				var ti := Vector3(tangents[i * 4], tangents[i * 4 + 1], tangents[i * 4 + 2])
				var tj := Vector3(tangents[j * 4], tangents[j * 4 + 1], tangents[j * 4 + 2])
				assert_float(ti.distance_to(tj)).is_less(0.001)
				assert_float(ti.length()).is_equal_approx(1.0, 0.001)
				assert_float(ti.dot(normals[i])).is_greater(0.0)  # it leans toward each normal that shares the point
				assert_float(ti.dot(normals[j])).is_greater(0.0)
				checked += 1
				if checked >= 5:
					break
		else:
			first[k] = i
	assert_int(checked).is_greater(0)
	assert_object(ToonLook.smoothed_mesh(source)).is_same(copy)


func test_the_outline_pass_is_there_when_enabled_and_gone_when_not() -> void:
	var preset := (load(WELT_PRESET) as ToonPreset).duplicate(true) as ToonPreset
	var body := preset.surface_for("Body")
	assert_object(ToonLook.material_for(preset, 0).next_pass).is_not_null()
	ToonLook.clear_cache()
	preset.outline_enabled = false
	assert_object(ToonLook.material_for(preset, 0).next_pass).is_null()
	ToonLook.clear_cache()
	preset.outline_enabled = true
	body.outline_width = 0.0
	assert_object(ToonLook.material_for(preset, 0).next_pass).is_null()
	ToonLook.clear_cache()


func test_clear_cache_drops_the_outline_materials_and_mesh_copies() -> void:
	var preset := load(WELT_PRESET) as ToonPreset
	var m := ToonLook.material_for(preset, 0)
	var copy := ToonLook.smoothed_mesh(_welt_body_mesh())
	ToonLook.clear_cache()
	assert_object(ToonLook.material_for(preset, 0)).is_not_same(m)
	assert_object(ToonLook.smoothed_mesh(_welt_body_mesh())).is_not_same(copy)
	ToonLook.clear_cache()


func test_an_outlined_toon_mesh_gets_the_smoothed_copy() -> void:
	var view := _make_view("res://content/characters/welt.tres")
	var body := _mesh(view, "Body")
	assert_int((body.mesh.surface_get_arrays(0)[Mesh.ARRAY_TANGENT] as PackedFloat32Array).size()).is_equal((body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 4)
	assert_object(body.get_surface_override_material(0).next_pass).is_not_null()


## Two triangles in two surfaces, with one face shape.
func _shaped_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_blend_shape(&"Smile")
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
	var shape := [arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL], arrays[Mesh.ARRAY_TANGENT]]
	var shapes: Array[Array] = [shape]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes)
	return mesh


func test_the_smoothed_copy_keeps_face_shapes() -> void:
	var copy := ToonLook.smoothed_mesh(_shaped_mesh())
	assert_int(copy.get_blend_shape_count()).is_equal(1)
	assert_str(String(copy.get_blend_shape_name(0))).is_equal("Smile")
	assert_int(copy.surface_get_blend_shape_arrays(1).size()).is_equal(1)
	ToonLook.clear_cache()


func test_every_surface_of_a_mesh_gets_the_toon_material() -> void:
	var preset := (load("res://content/characters/welt.tres") as CharacterData).default_skin.toon_preset
	var mesh: MeshInstance3D = auto_free(MeshInstance3D.new())
	mesh.name = "Body"
	mesh.mesh = _shaped_mesh()
	assert_array(ToonLook.apply([mesh], preset)).has_size(1)
	for si in 2:
		assert_object(mesh.get_surface_override_material(si)).is_instanceof(ShaderMaterial)
	ToonLook.clear_cache()


func test_each_material_of_a_mesh_can_have_its_own_entry() -> void:
	var preset := ((load("res://content/characters/welt.tres") as CharacterData).default_skin.toon_preset).duplicate(true) as ToonPreset
	var first := preset.surface_for("Body")
	var second := first.duplicate(true) as ToonSurface
	first.surface_index = 0
	second.surface_index = 1
	preset.surfaces.append(second)
	var mesh: MeshInstance3D = auto_free(MeshInstance3D.new())
	mesh.name = "Body"
	mesh.mesh = _shaped_mesh()
	assert_array(ToonLook.apply([mesh], preset)).has_size(1)
	assert_object(mesh.get_surface_override_material(0)).is_same(ToonLook.material_for(preset, preset.index_for("Body", 0)))
	assert_object(mesh.get_surface_override_material(1)).is_same(ToonLook.material_for(preset, preset.surfaces.size() - 1))
	ToonLook.clear_cache()


func test_a_material_with_no_entry_keeps_its_own_look() -> void:
	var preset := ((load("res://content/characters/welt.tres") as CharacterData).default_skin.toon_preset).duplicate(true) as ToonPreset
	preset.surface_for("Body").surface_index = 0
	var mesh: MeshInstance3D = auto_free(MeshInstance3D.new())
	mesh.name = "Body"
	mesh.mesh = _shaped_mesh()
	ToonLook.apply([mesh], preset)
	assert_object(mesh.get_surface_override_material(0)).is_instanceof(ShaderMaterial)
	assert_object(mesh.get_surface_override_material(1)).is_null()
	ToonLook.clear_cache()

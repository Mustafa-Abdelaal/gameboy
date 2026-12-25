extends GdUnitTestSuite
## ToonPreset and ToonSurface checks (B15): Welt's preset is valid, and broken ones are reported.

const WELT := "res://content/presentation/toon/welt_toon.tres"


func test_welts_preset_is_valid_and_covers_the_model_meshes() -> void:
	var preset := load(WELT) as ToonPreset
	assert_array(Array(preset.validate())).is_empty()
	for mesh_name in ["Body", "Hair", "Face", "Face_Mask", "Weapon"]:
		assert_object(preset.surface_for(mesh_name)).is_not_null()


func test_a_surface_missing_its_ramp_is_reported() -> void:
	var preset := (load(WELT) as ToonPreset).duplicate(true) as ToonPreset
	preset.surfaces[0].ramp_warm = null
	assert_bool(Array(preset.validate()).any(func(m: String) -> bool: return m.contains("ramp"))).is_true()


func test_a_wrong_sized_specular_table_is_reported() -> void:
	var preset := (load(WELT) as ToonPreset).duplicate(true) as ToonPreset
	preset.surfaces[0].spec_strength = PackedFloat32Array([0.1, 0.2])
	assert_bool(Array(preset.validate()).any(func(m: String) -> bool: return m.contains("spec_strength"))).is_true()


func test_an_out_of_range_ramp_window_is_reported() -> void:
	var preset := (load(WELT) as ToonPreset).duplicate(true) as ToonPreset
	preset.ramp_scale = 0.0
	assert_bool(Array(preset.validate()).is_empty()).is_false()


func test_a_face_surface_without_a_face_map_is_reported() -> void:
	var preset := (load(WELT) as ToonPreset).duplicate(true) as ToonPreset
	preset.surface_for("Face").face_map = null
	assert_bool(Array(preset.validate()).any(func(m: String) -> bool: return m.contains("face_map"))).is_true()


func test_a_face_but_no_head_bone_is_reported() -> void:
	var preset := (load(WELT) as ToonPreset).duplicate(true) as ToonPreset
	preset.head_bone = &""
	assert_bool(Array(preset.validate()).any(func(m: String) -> bool: return m.contains("head_bone"))).is_true()


func test_zero_or_parallel_head_axes_are_reported() -> void:
	var preset := (load(WELT) as ToonPreset).duplicate(true) as ToonPreset
	preset.head_right_axis = Vector3.ZERO
	assert_bool(Array(preset.validate()).any(func(m: String) -> bool: return m.contains("axis"))).is_true()
	preset.head_right_axis = preset.head_forward_axis * 2.0
	assert_bool(Array(preset.validate()).any(func(m: String) -> bool: return m.contains("parallel"))).is_true()


func test_welts_head_bone_is_set() -> void:
	var preset := load(WELT) as ToonPreset
	assert_str(String(preset.head_bone)).is_equal("Head")
	assert_bool(preset.has_face()).is_true()


func test_bad_outline_values_are_reported() -> void:
	var preset := (load(WELT) as ToonPreset).duplicate(true) as ToonPreset
	assert_array(Array(preset.validate())).is_empty()
	preset.surfaces[0].outline_width = -1.0
	assert_bool(Array(preset.validate()).any(func(m: String) -> bool: return m.contains("outline_width"))).is_true()
	preset.surfaces[0].outline_width = 1.0
	preset.outline_width_clamp = Vector2(2.0, 1.0)
	assert_bool(Array(preset.validate()).any(func(m: String) -> bool: return m.contains("outline_width_clamp"))).is_true()
	preset.outline_width_clamp = Vector2(0.5, 1.5)
	preset.outline_reference_height = 0.0
	assert_bool(Array(preset.validate()).any(func(m: String) -> bool: return m.contains("outline_reference_height"))).is_true()


## Two entries for one mesh, one per material (surface_index 0 and 1).
func _numbered_preset() -> ToonPreset:
	var preset := (load(WELT) as ToonPreset).duplicate(true) as ToonPreset
	var first := preset.surface_for("Body")
	var second := first.duplicate(true) as ToonSurface
	first.surface_index = 0
	second.surface_index = 1
	preset.surfaces.append(second)
	return preset


func test_one_mesh_may_have_an_entry_per_material() -> void:
	var preset := _numbered_preset()
	assert_array(Array(preset.validate())).is_empty()
	assert_object(preset.surfaces[preset.index_for("Body", 1)]).is_same(preset.surfaces[preset.surfaces.size() - 1])
	assert_int(preset.index_for("Body", 2)).is_equal(-1)
	assert_int(preset.index_for("Hair", 3)).is_greater_equal(0)  # an entry with no number covers every material


func test_the_same_material_twice_or_mixed_with_all_is_reported() -> void:
	var preset := _numbered_preset()
	preset.surfaces[preset.surfaces.size() - 1].surface_index = 0
	assert_bool(Array(preset.validate()).any(func(m: String) -> bool: return m.contains("two surfaces"))).is_true()
	preset.surfaces[preset.surfaces.size() - 1].surface_index = -1
	assert_bool(Array(preset.validate()).any(func(m: String) -> bool: return m.contains("entry for all materials"))).is_true()

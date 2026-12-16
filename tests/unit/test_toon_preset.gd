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

extends GdUnitTestSuite
## The F10 panel's Effects section (B24), without a scene: which fields a layer shows, and that an edit drops the
## cached material and never writes it to the file.

const TEMP_DIR := "user://effects_tuning_test"


func _names(fields: Array[Dictionary]) -> Array:
	return fields.map(func(f): return f["name"])


func _layer(shape: SceneFxLayer.Shape) -> SceneFxLayer:
	var layer := SceneFxLayer.new()
	layer.shape = shape
	layer.name = &"test"
	return layer


func _look() -> SceneFxLook:
	var look := SceneFxLook.new()
	look.id = &"test_look"
	look.layers = [_layer(SceneFxLayer.Shape.RING)]
	return look


func test_each_shape_lists_its_own_numbers() -> void:
	var ring := EffectsTuning.number_fields(_layer(SceneFxLayer.Shape.RING))
	assert_array(ring).contains(["ring_band_width", "brightness", "life"])
	assert_array(ring).not_contains(["arc_degrees", "spark_count"])
	var slash := EffectsTuning.number_fields(_layer(SceneFxLayer.Shape.SLASH))
	assert_array(slash).contains(["arc_degrees", "sweep_power"])
	assert_array(slash).not_contains(["ring_band_width"])
	var sparks := EffectsTuning.number_fields(_layer(SceneFxLayer.Shape.SPARKS))
	assert_array(sparks).contains(["spark_count", "life", "brightness"])
	assert_array(sparks).not_contains(["size_start", "ring_band_width"])


func test_every_listed_name_is_a_real_numeric_field() -> void:
	for shape in SceneFxLayer.Shape.values():
		var layer := _layer(shape)
		var real := _names(TuningFields.numeric_fields(layer))
		for field_name in EffectsTuning.number_fields(layer):
			assert_array(real).contains([field_name])
		for pair in EffectsTuning.color_fields(layer):
			assert_bool(layer.get(pair[0]) is Color).is_true()
			assert_bool(pair[1] in layer).is_true()
	var real_trail := _names(TuningFields.numeric_fields(WeaponTrailLook.new()))
	for field_name in EffectsTuning.TRAIL_NUMBERS:
		assert_array(real_trail).contains([field_name])
	for field_name in EffectsTuning.TRAIL_COLORS:
		assert_bool(WeaponTrailLook.new().get(field_name) is Color).is_true()


func test_ranges_exist_for_the_effect_fields() -> void:
	var ranges := Content.registry.find(&"TuningRanges", &"tuning_ranges") as TuningRanges
	var by_name := {}
	for f in TuningFields.numeric_fields(_layer(SceneFxLayer.Shape.RING), ranges):
		by_name[f["name"]] = f
	assert_float(by_name["brightness"]["max"]).is_equal(6.0)
	assert_float(by_name["size_end"]["max"]).is_equal(8.0)


func test_looks_of_reads_the_look_of_the_styles_hit_scene() -> void:
	var look := _look()
	var node := SceneFx.new()
	node.look = look
	var scene := PackedScene.new()
	scene.pack(node)
	node.free()
	var style := EffectStyle.new()
	assert_array(EffectsTuning.looks_of(style)).is_empty()  # no hit scene: no layers
	style.hit_scene = scene
	var found := EffectsTuning.looks_of(style)
	assert_int(found.size()).is_equal(1)
	assert_str(String(found[0].id)).is_equal("test_look")


func test_a_panel_edit_drops_the_cached_material_and_mesh() -> void:
	var look := _look()
	var layer := look.layers[0]
	layer.runtime_material = StandardMaterial3D.new()
	layer.runtime_mesh = QuadMesh.new()
	var panel := TuningPanel.new()
	auto_free(panel)
	panel._effect_roots = [look]
	panel.edit(look, layer, "brightness", 3.0)
	assert_float(layer.brightness).is_equal(3.0)
	assert_object(layer.runtime_material).is_null()
	assert_object(layer.runtime_mesh).is_null()
	assert_bool(panel.has_unsaved()).is_true()


func test_a_palette_edit_changes_the_colour_marks_the_palette_and_drops_the_cache() -> void:
	var look := _look()
	var palette := SceneFxPalette.new()
	palette.id = &"test_palette"
	palette.colors = {&"violet": Color(0.6, 0.25, 1)}
	look.palette = palette
	look.layers[0].runtime_material = StandardMaterial3D.new()
	var panel := TuningPanel.new()
	auto_free(panel)
	panel._effect_roots = [look, palette]
	panel.edit_palette(palette, &"violet", Color.RED)
	assert_object(palette.colors[&"violet"]).is_equal(Color.RED)
	assert_object(look.layers[0].runtime_material).is_null()
	assert_bool(panel._dirty.has(palette)).is_true()


func test_a_trail_edit_drops_its_material() -> void:
	var trail := WeaponTrailLook.new()
	trail.id = &"test_trail"
	trail.runtime_material = ShaderMaterial.new()
	var panel := TuningPanel.new()
	auto_free(panel)
	panel._effect_roots = [trail]
	panel.edit(trail, trail, "brightness", 2.5)
	assert_float(trail.brightness).is_equal(2.5)
	assert_object(trail.runtime_material).is_null()


func test_saving_a_look_never_writes_the_cached_objects() -> void:
	var look := _look()
	look.layers[0].runtime_material = StandardMaterial3D.new()
	look.layers[0].runtime_mesh = QuadMesh.new()
	var path := TEMP_DIR.path_join("look.tres")
	assert_str(TuningFields.save_to(look, path)).is_empty()
	var text := FileAccess.get_file_as_string(path)
	assert_bool(text.contains("runtime")).is_false()
	assert_bool(text.contains("StandardMaterial3D")).is_false()
	assert_bool(text.contains("QuadMesh")).is_false()
	var trail := WeaponTrailLook.new()
	trail.id = &"t"
	trail.runtime_material = ShaderMaterial.new()
	var trail_path := TEMP_DIR.path_join("trail.tres")
	assert_str(TuningFields.save_to(trail, trail_path)).is_empty()
	var trail_text := FileAccess.get_file_as_string(trail_path)
	assert_bool(trail_text.contains("runtime")).is_false()
	assert_bool(trail_text.contains("ShaderMaterial")).is_false()


func test_reset_from_disk_also_empties_the_cache() -> void:
	var look := load("res://tests/fixtures/pose_cover_wash.tres") as SceneFxLook
	look.layers[0].runtime_material = StandardMaterial3D.new()
	assert_bool(TuningFields.reload_into(look)).is_true()
	assert_object(look.layers[0].runtime_material).is_null()

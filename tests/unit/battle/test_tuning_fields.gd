extends GdUnitTestSuite
## The tuning panel's field walker and its save round trip (spec 07 job 5). No scene, no visuals.

const TEMP_DIR := "user://tuning_test"


func _names(fields: Array[Dictionary]) -> Array:
	return fields.map(func(f): return f["name"])


func test_walker_finds_the_numbers_of_a_cue() -> void:
	var names := _names(TuningFields.numeric_fields(TimelineCue.new()))
	assert_array(names).contains_exactly(["frame", "distance", "amount", "frames", "strength"])


func test_walker_finds_the_numbers_of_a_camera_shot_and_skips_the_ease() -> void:
	var names := _names(TuningFields.numeric_fields(CameraShot.new()))
	for wanted in ["push", "focus_share", "roll_degrees", "fov", "blend_time"]:
		assert_array(names).contains([wanted])
	assert_array(names).not_contains(["ease"])


func test_ranges_come_from_the_table_and_widen_to_the_value() -> void:
	var ranges := Content.registry.find(&"TuningRanges", &"tuning_ranges") as TuningRanges
	assert_object(ranges).is_not_null()
	var fb := FeedbackLibrary.new()
	fb.light_frames = 50
	for f in TuningFields.numeric_fields(fb, ranges):
		if f["name"] == "light_frames":
			assert_float(f["max"]).is_equal(50.0)
			assert_bool(f["is_int"]).is_true()
	var tl_names := _names(TuningFields.numeric_fields(MoveTimeline.new(), ranges))
	assert_array(tl_names).not_contains(["fps"])


func test_save_then_reload_keeps_the_edit_and_the_inline_cues() -> void:
	var shipped := load("res://content/presentation/timelines/basic_melee.tres") as MoveTimeline
	var copy := shipped.duplicate(true) as MoveTimeline
	copy.cues[0].frame = 9
	copy.contact_frame = 13
	var path := TEMP_DIR.path_join("copy.tres")
	assert_str(TuningFields.save_to(copy, path)).is_empty()
	var back := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MoveTimeline
	assert_int(back.cues[0].frame).is_equal(9)
	assert_int(back.contact_frame).is_equal(13)
	assert_int(back.cues.size()).is_equal(shipped.cues.size())
	assert_int(back.beats.size()).is_equal(shipped.beats.size())
	var text := FileAccess.get_file_as_string(path)
	assert_bool(text.contains("[sub_resource")).is_true()


func test_save_all_refuses_outside_developer_mode() -> void:
	var errors := TuningFields.save_all([FeedbackLibrary.new()], false)
	assert_int(errors.size()).is_equal(1)

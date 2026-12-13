extends GdUnitTestSuite
## TuningFields.save_all checks a copy first and never writes a file that fails the content
## validator; reload_into brings back inline sub-resources (a timeline's cues). Files go to user://.

const TIMELINE := "res://content/presentation/timelines/basic_melee.tres"
const DIR := "user://tuning_fields_test"


func _temp_timeline(name: String) -> MoveTimeline:
	var tl: MoveTimeline = (load(TIMELINE) as MoveTimeline).duplicate(true)
	var path := "%s/%s.tres" % [DIR, name]
	assert_str(TuningFields.save_to(tl, path)).is_empty()
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MoveTimeline


func after_test() -> void:
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute("%s/%s" % [DIR, f])


func test_an_invalid_value_is_not_written() -> void:
	var tl := _temp_timeline("bad_cue")
	var before := FileAccess.get_file_as_string(tl.resource_path)
	tl.cues[0].amount = -5.0
	var written := PackedStringArray()
	var errors := TuningFields.save_all([tl], true, written)
	assert_int(errors.size()).is_greater(0)
	assert_int(written.size()).is_equal(0)
	assert_str(FileAccess.get_file_as_string(tl.resource_path)).is_equal(before)


func test_a_valid_edit_is_written_and_a_bad_file_does_not_stop_a_good_one() -> void:
	var good := _temp_timeline("good")
	var bad := _temp_timeline("bad_fps")
	good.fallback_hit_gap_frames = 7
	bad.fps = 0
	var written := PackedStringArray()
	var errors := TuningFields.save_all([good, bad], true, written)
	assert_int(errors.size()).is_greater(0)
	assert_array(written).contains_exactly([good.resource_path])
	assert_bool(FileAccess.get_file_as_string(good.resource_path).contains("fallback_hit_gap_frames = 7")).is_true()
	assert_bool(FileAccess.get_file_as_string(bad.resource_path).contains("fps = 0")).is_false()


func test_reload_into_brings_back_a_cues_edited_frame() -> void:
	var tl := _temp_timeline("reset")
	var original := tl.cues[0].frame
	tl.cues[0].frame = original + 11
	tl.beats[0].end_frame += 3
	assert_bool(TuningFields.reload_into(tl)).is_true()
	assert_int(tl.cues[0].frame).is_equal(original)
	assert_int(tl.cues.size()).is_equal(_temp_timeline("reset_again").cues.size())

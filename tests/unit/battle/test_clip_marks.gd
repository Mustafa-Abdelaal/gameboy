extends GdUnitTestSuite
## ClipMarks.hit_times: which second each hit of a move lands on.


func test_equal_counts_map_one_to_one() -> void:
	var t := ClipMarks.hit_times(PackedFloat32Array([0.2, 0.5]), 2, 1.0, 0.1)
	assert_int(t.size()).is_equal(2)
	assert_float(t[0]).is_equal_approx(0.2, 0.001)
	assert_float(t[1]).is_equal_approx(0.5, 0.001)


func test_fewer_hits_than_marks_use_the_first_ones() -> void:
	var t := ClipMarks.hit_times(PackedFloat32Array([0.2, 0.5, 0.8]), 2, 1.0, 0.1)
	assert_int(t.size()).is_equal(2)
	assert_float(t[1]).is_equal_approx(0.5, 0.001)


func test_extra_hits_spread_between_last_mark_and_clip_end() -> void:
	var t := ClipMarks.hit_times(PackedFloat32Array([0.4]), 4, 1.0, 0.1)
	assert_int(t.size()).is_equal(4)
	assert_float(t[1]).is_equal_approx(0.55, 0.001)
	assert_float(t[3]).is_equal_approx(0.85, 0.001)


func test_extra_hits_use_the_gap_when_the_clip_length_is_unknown() -> void:
	var t := ClipMarks.hit_times(PackedFloat32Array([0.4]), 3, 0.0, 0.1)
	assert_float(t[2]).is_equal_approx(0.6, 0.001)


func test_no_marks_gives_nothing() -> void:
	assert_bool(ClipMarks.hit_times(PackedFloat32Array(), 3, 1.0, 0.1).is_empty()).is_true()

extends GdUnitTestSuite
## The workshop's notes file (pipeline/<character>/review.json): entries are written and read back, a clip marked
## good stays protected until a later note says otherwise, and the open "wrong" notes are found. Uses a scratch
## folder under user://, never pipeline/.

const Review := preload("res://tools/viewer/workshop_review.gd")
const SCRATCH := "user://test_workshop_review"


func after_test() -> void:
	DirAccess.remove_absolute(SCRATCH + "/mydei/review.json")
	DirAccess.remove_absolute(SCRATCH + "/mydei")


func test_a_good_verdict_protects_the_clip_for_that_moment_only() -> void:
	var list := Review.with_good([], &"heavy", "imported/Ani_Skill02", "mydei_default", "t1")
	assert_bool(Review.is_good(list, &"heavy", "imported/Ani_Skill02")).is_true()
	assert_bool(Review.is_good(list, &"heavy", "imported/Other")).is_false()
	assert_bool(Review.is_good(list, &"light", "imported/Ani_Skill02")).is_false()
	assert_str(list[0]["status"]).is_equal("done")


func test_marking_good_twice_adds_no_second_entry() -> void:
	var list := Review.with_good([], &"heavy", "c", "s", "t1")
	assert_int(Review.with_good(list, &"heavy", "c", "s", "t2").size()).is_equal(1)


func test_a_later_wrong_note_lifts_the_protection() -> void:
	var list := Review.with_good([], &"heavy", "c", "s", "t1")
	list = Review.with_wrong(list, &"heavy", "c", "  the hand sinks in  ", "s", "t2")
	assert_bool(Review.is_good(list, &"heavy", "c")).is_false()
	assert_str(list[1]["note"]).is_equal("the hand sinks in")
	assert_str(list[1]["status"]).is_equal("open")
	assert_array(Review.open_wrong(list)).has_size(1)


func test_done_notes_are_not_open() -> void:
	var list := Review.with_wrong([], &"idle", "c", "bad", "s", "t")
	list[0]["status"] = "done"
	assert_array(Review.open_wrong(list)).is_empty()


func test_entries_are_written_and_read_back() -> void:
	var path := SCRATCH + "/mydei/review.json"
	var list := Review.with_wrong([], &"heavy", "imported/Ani_Skill02", "slides on the floor", "mydei_default", "2026-12-18 10:00:00")
	assert_int(Review.save_entries(path, list)).is_equal(OK)
	var back := Review.load_entries(path)
	assert_int(back.size()).is_equal(1)
	for key in ["moment", "clip", "verdict", "note", "time", "status"]:
		assert_bool(back[0].has(key)).is_true()
	assert_str(back[0]["verdict"]).is_equal("wrong")
	assert_str(back[0]["moment"]).is_equal("heavy")


func test_a_missing_or_broken_file_reads_as_no_entries() -> void:
	assert_array(Review.load_entries(SCRATCH + "/nothing.json")).is_empty()


func test_good_moments_follow_the_clip_each_moment_plays_now() -> void:
	var list := Review.with_good([], &"heavy", "c1", "s", "t")
	var plays := func(m: StringName) -> String: return "c1" if m == &"heavy" else "c2"
	var good := Review.good_moments(list, [&"heavy", &"light"], plays)
	assert_bool(good.has(&"heavy")).is_true()
	assert_bool(good.has(&"light")).is_false()
	plays = func(m: StringName) -> String: return "other"
	assert_bool(Review.good_moments(list, [&"heavy"], plays).is_empty()).is_true()

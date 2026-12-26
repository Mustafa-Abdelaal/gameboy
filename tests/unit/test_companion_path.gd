extends GdUnitTestSuite
## The lines of a `companion` cue (CompanionPath): reading, the running line, the clip, and what is refused.


func _of(lines: Array[String]) -> CompanionPath:
	return CompanionPath.parse(PackedStringArray(lines))


func test_reads_a_whole_attack() -> void:
	var path := _of(["-24 rush front_of_target 0.9 clip Ani_Skill01 hit 32", "0 stay front_of_target", "14>30 go home"])
	assert_array(Array(path.problems)).is_empty()
	assert_int(path.line_at(-30.0)).is_equal(0)
	assert_int(path.line_at(5.0)).is_equal(1)
	assert_float(path.end_of(0)).is_equal(0.0)
	assert_float(path.end_of(2)).is_equal(30.0)
	assert_str(path.place_before(0)).is_equal("home")
	assert_float(path.metres[1]).is_equal_approx(0.9, 0.001)  # it stays where it stopped
	assert_float(path.metres[2]).is_less(0.0)
	assert_int(path.clip_line_at(20.0)).is_equal(0)


func test_a_clip_with_a_hit_waits_for_its_beginning() -> void:
	var path := _of(["-24 rush front_of_target clip Punch hit 10", "10>30 go home"])
	assert_int(path.clip_line_at(-20.0)).is_equal(-1)
	assert_int(path.clip_line_at(-9.0)).is_equal(0)


func test_says_what_is_wrong() -> void:
	for wrong: Array in [[["-24 rush front_of_target"], "home"], [["-24 rush front_of_target", "10 go home"], "home"],
			[["-24 run front_of_target", "10>30 go home"], "unknown verb"], [["-24 go moon", "10>30 go home"], "unknown place"],
			[["-24 stay front_of_target", "10>30 go home"], "not there yet"], [["-24 go home 2", "10>30 go home"], "metres"],
			[["-24 go front_of_target clip", "10>30 go home"], "clip"], [["10 go front_of_target", "5>30 go home"], "later"], [[], "nothing"]]:
		var lines: Array[String] = []
		lines.assign(wrong[0])
		assert_str("\n".join(_of(lines).problems)).contains(wrong[1])


func test_the_timeline_check_reads_the_lines() -> void:
	var cue := TimelineCue.new()
	cue.kind = &"companion"
	cue.frame = -24
	cue.scope = TimelineCue.Scope.LAST_HIT
	cue.path = PackedStringArray(["-20 go front_of_target", "10>30 go home"])
	var timeline := MoveTimeline.new()
	timeline.id = &"test"
	timeline.cues = [cue] as Array[TimelineCue]
	var said := "\n".join(timeline.validate())
	assert_str(said).contains("scope must be MOVE")
	assert_str(said).contains("starts at frame -20")

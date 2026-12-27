extends GdUnitTestSuite
## The timeline cues that act on a whole body (path, hide, show, react) or on the whole picture (speed, finisher):
## how a path line is read, and what the validator says about a wrong cue. Plain classes, no scene.

const LIMITS := "res://content/presentation/body_cues.tres"
const TIMELINES := "res://content/presentation/timelines/"
const CLOSE := 0.0001


func _cue(kind: StringName, frame := 0, scope := TimelineCue.Scope.EACH_HIT, cue_name := &"") -> TimelineCue:
	var cue := TimelineCue.new()
	cue.kind = kind
	cue.frame = frame
	cue.scope = scope
	cue.name = cue_name
	return cue


func _path(lines: Array, frame := 0) -> TimelineCue:
	var cue := _cue(&"path", frame)
	cue.path = PackedStringArray(lines)
	return cue


func _speed(amount: float, frames: int) -> TimelineCue:
	var cue := _cue(&"speed", 0, TimelineCue.Scope.LAST_HIT)
	cue.amount = amount
	cue.frames = frames
	return cue


## Everything the validator says about a timeline with these cues (and the number cue every timeline needs).
func _said(cues: Array, in_turn := false) -> String:
	var tl := MoveTimeline.new()
	tl.id = &"t"
	tl.fps = 30
	tl.contact_frame = 12
	tl.fallback_hit_gap_frames = 6
	tl.hits_in_turn = in_turn
	var beat := TimelineBeat.new()
	beat.name = &"contact"
	beat.end_frame = 12
	tl.beats.append(beat)
	tl.cues.append(_cue(&"number"))
	for cue: TimelineCue in cues:
		tl.cues.append(cue)
	return "\n".join(ContentValidator.validate([tl, load(LIMITS)]))


func test_a_path_goes_through_its_points_and_ends_at_home() -> void:
	var path := BodyPath.parse(PackedStringArray(["10 up 2 away 1 rise", "20 up 2 right 0.5", "30 home fall"]))
	assert_array(Array(path.problems)).is_empty()
	assert_int(path.last_frame()).is_equal(30)
	assert_vector(path.at(0.0, Vector3.ZERO)).is_equal(Vector3.ZERO)
	assert_vector(path.at(10.0, Vector3.ZERO)).is_equal_approx(Vector3(0, 2, -1), Vector3.ONE * CLOSE)
	assert_vector(path.at(20.0, Vector3.ZERO)).is_equal_approx(Vector3(0.5, 2, 0), Vector3.ONE * CLOSE)
	assert_vector(path.at(30.0, Vector3.ZERO)).is_equal(Vector3.ZERO)
	assert_vector(path.at(99.0, Vector3.ZERO)).is_equal(Vector3.ZERO)


func test_the_eases_differ_halfway() -> void:
	var half := func(ease_name: String) -> Vector3:
		return BodyPath.parse(PackedStringArray(["10 up 1 away 1 %s" % ease_name, "20 home"])).at(5.0, Vector3.ZERO)
	assert_vector(half.call("linear")).is_equal_approx(Vector3(0, 0.5, -0.5), Vector3.ONE * CLOSE)
	assert_vector(half.call("")).is_equal_approx(half.call("linear"), Vector3.ONE * CLOSE)
	assert_vector(half.call("in")).is_equal_approx(Vector3(0, 0.25, -0.25), Vector3.ONE * CLOSE)
	assert_vector(half.call("out")).is_equal_approx(Vector3(0, 0.75, -0.75), Vector3.ONE * CLOSE)
	assert_vector(half.call("in_out")).is_equal_approx(Vector3(0, 0.5, -0.5), Vector3.ONE * CLOSE)
	assert_vector(half.call("rise")).is_equal_approx(Vector3(0, 0.75, -0.5), Vector3.ONE * CLOSE)
	assert_vector(half.call("fall")).is_equal_approx(Vector3(0, 0.25, -0.5), Vector3.ONE * CLOSE)
	assert_vector(half.call("cut")).is_equal(Vector3.ZERO)


func test_a_path_starts_from_where_the_body_is() -> void:
	var path := BodyPath.parse(PackedStringArray(["4 home"]))
	assert_array(Array(path.problems)).is_empty()
	assert_vector(path.at(0.0, Vector3.UP)).is_equal(Vector3.UP)
	assert_vector(path.at(2.0, Vector3.UP)).is_equal_approx(Vector3.UP / 2.0, Vector3.ONE * CLOSE)


func test_only_a_cut_is_a_jump() -> void:
	var path := BodyPath.parse(PackedStringArray(["4 up 1", "8 up 2 cut", "12 home"]))
	assert_bool(path.jumps_between(0.0, 7.0)).is_false()
	assert_bool(path.jumps_between(7.0, 8.0)).is_true()
	assert_bool(path.jumps_between(8.0, 12.0)).is_false()


func test_a_thrown_body_tumbles_and_ends_upright() -> void:
	var path := BodyPath.parse(PackedStringArray(["10 up 4 away 2 spin 1 rise", "20 away 4 spin 1.75 fall", "30 away 5", "40 home"]))
	assert_array(Array(path.problems)).is_empty()
	assert_vector(path.at(10.0, Vector3.ZERO)).is_equal_approx(Vector3(0, 4, -2), Vector3.ONE * CLOSE)
	assert_float(path.spin_at(5.0)).is_equal_approx(0.5, CLOSE)
	assert_float(path.spin_at(20.0)).is_equal_approx(1.75, CLOSE)
	assert_float(path.spin_at(25.0)).is_equal_approx(1.75, CLOSE)  # no word: it keeps its turns
	assert_float(path.spin_at(40.0)).is_equal_approx(2.0, CLOSE)
	assert_str(_said([_path(["6 up 1 spin", "8 home"])])).contains("needs a number of turns")


func test_a_wrong_path_line_is_told_in_plain_words() -> void:
	var cases := {
		"no points": [],
		"does not end at home": ["6 up 1"],
		"must start with a whole frame number": ["up 1", "8 home"],
		"count upwards": ["6 up 1", "6 home"],
		"unknown word 'upp'": ["6 upp 1", "8 home"],
		"needs a number of metres": ["6 up", "8 home"],
		"0 or more": ["6 up -1", "8 home"],
		"says no place": ["6", "8 home"],
		"only an ease may follow": ["8 home up 1"],
	}
	for problem: String in cases:
		assert_str(_said([_path(cases[problem])])).contains(problem)


func test_a_path_is_fitted_to_the_real_distance() -> void:
	var path := BodyPath.parse(PackedStringArray(["for 11.5", "6 toward 5 left 1", "10 toward 10 up 0.5", "20 toward 13.5 cut", "40 home"]))
	assert_array(Array(path.problems)).is_empty()
	for gap: float in [9.4, 11.5, 15.7]:
		var fitted := path.fitted(gap)
		assert_bool(fitted.faces_other).is_true()
		assert_vector(fitted.at(10.0, Vector3.ZERO)).is_equal_approx(Vector3(0, 0.5, gap - 1.5), Vector3.ONE * CLOSE)  # in front of the enemy
		assert_vector(fitted.at(20.0, Vector3.ZERO)).is_equal_approx(Vector3(0, 0, gap + 2.0), Vector3.ONE * CLOSE)  # behind it
		assert_vector(fitted.at(6.0, Vector3.ZERO)).is_equal_approx(Vector3(-1, 0, (gap - 1.5) / 2.0), Vector3.ONE * CLOSE)
		assert_vector(fitted.at(40.0, Vector3.ZERO)).is_equal(Vector3.ZERO)
	assert_float(path.points[1].z).is_equal(10.0)  # the path itself stays as written


func test_a_deep_body_is_kept_further_off_on_both_sides() -> void:
	var path := BodyPath.parse(PackedStringArray(["for 11.5", "10 toward 10 up 0.5", "20 toward 13.5 cut", "40 home"]))
	var fitted := path.fitted(9.4, 0.8)
	assert_vector(fitted.at(10.0, Vector3.ZERO)).is_equal_approx(Vector3(0, 0.5, 9.4 - 1.5 - 0.8), Vector3.ONE * CLOSE)
	assert_vector(fitted.at(20.0, Vector3.ZERO)).is_equal_approx(Vector3(0, 0, 9.4 + 2.0 + 0.8), Vector3.ONE * CLOSE)
	assert_vector(fitted.at(40.0, Vector3.ZERO)).is_equal(Vector3.ZERO)


func test_a_heavy_body_path_is_lowered_and_does_not_tumble() -> void:
	var path := BodyPath.parse(PackedStringArray(["6 up 2 away 1 spin 1", "20 home"]))
	var low := path.lifted(0.1)
	assert_vector(low.at(6.0, Vector3.ZERO)).is_equal_approx(Vector3(0, 0.2, -1), Vector3.ONE * CLOSE)
	assert_float(low.spin_at(6.0)).is_equal(0.0)
	assert_float(path.points[0].y).is_equal(2.0)


func test_only_a_skin_deeper_than_a_human_has_extra_depth() -> void:
	var skin := SkinData.new()
	assert_float(skin.front_extra(0.3)).is_equal(0.0)
	skin.front_depth = 0.2
	assert_float(skin.front_extra(0.3)).is_equal(0.0)
	skin.front_depth = 1.0
	assert_float(skin.front_extra(0.3)).is_equal_approx(0.7, CLOSE)


func test_a_path_without_a_for_line_is_not_fitted() -> void:
	var path := BodyPath.parse(PackedStringArray(["10 toward 10", "40 home"]))
	assert_object(path.fitted(15.7)).is_same(path)
	assert_bool(path.faces_other).is_false()


func test_a_wrong_for_line_is_reported() -> void:
	for lines: Array in [["for", "8 home"], ["for 0", "8 home"], ["for far", "8 home"], ["for 9 10", "8 home"], ["6 up 1", "for 9", "8 home"], ["for 9", "for 9", "8 home"]]:
		assert_str(_said([_path(lines)])).contains("only the first line may be \"for <metres>\"")
	assert_str(_said([_path(["for 9"])])).contains("no points")
	assert_str(_said([_path(["for 9", "6 toward 1", "8 home"])])).contains("belongs to the attacker's own path")
	var own := _path(["for 9", "6 toward 1", "8 home"])
	own.who = TimelineCue.Who.ACTOR
	assert_str(_said([own])).is_empty()


func test_an_impact_drawing_may_come_with_the_first_or_the_last_hit() -> void:
	for scope: TimelineCue.Scope in [TimelineCue.Scope.FIRST_HIT, TimelineCue.Scope.LAST_HIT, TimelineCue.Scope.EACH_HIT, TimelineCue.Scope.MOVE]:
		var cue := _cue(&"impact", 0, scope)
		cue.frames = 4
		var said := _said([cue])
		if scope in [TimelineCue.Scope.FIRST_HIT, TimelineCue.Scope.LAST_HIT]:
			assert_str(said).is_empty()
		else:
			assert_str(said).contains("impact")


func test_only_a_path_below_the_floor_lies_down() -> void:
	assert_bool(BodyPath.parse(PackedStringArray(["6 down 0.7 spin 0.25", "8 home"])).lies_down()).is_true()
	assert_bool(BodyPath.parse(PackedStringArray(["6 up 1 spin 1", "8 home"])).lies_down()).is_false()


func test_a_path_outside_the_limits_is_reported() -> void:
	assert_str(_said([_path(["6 up 50", "8 home"])])).contains("goes too far")
	assert_str(_said([_path(["6 away 50", "8 home"])])).contains("goes too far")
	assert_str(_said([_path(["6 down 1", "8 home"])])).contains("below the floor")
	assert_str(_said([_path(["6 down 0.7 spin 0.25", "8 home"])])).is_empty()  # tipped onto its back
	assert_str(_said([_path(["6 down 0.7 spin 0.05", "8 home"])])).contains("below the floor")
	assert_str(_said([_path(["6 up 1", "9000 home"])])).contains("more than the")


func test_a_speed_cue_out_of_range_is_reported() -> void:
	assert_str(_said([_speed(0.0, 6)])).contains("out of range")
	assert_str(_said([_speed(9.0, 6)])).contains("out of range")
	assert_str(_said([_speed(0.2, 0)])).contains("needs 'frames' above 0")
	assert_str(_said([_speed(0.2, 9000)])).contains("more than the")


func test_a_body_that_stays_hidden_or_down_is_reported() -> void:
	assert_str(_said([_cue(&"hide", 2)])).contains("never comes back")
	assert_str(_said([_cue(&"hide", 6), _cue(&"show", 2)])).contains("never comes back")
	var hero_back := _cue(&"show", 6)
	hero_back.who = TimelineCue.Who.ACTOR
	assert_str(_said([_cue(&"hide", 2), hero_back])).contains("never comes back")  # the wrong body
	assert_str(_said([_cue(&"show", 2)])).contains("nothing was hidden")
	assert_str(_said([_cue(&"react", 0, TimelineCue.Scope.LAST_HIT, &"launch")])).contains("must get up")
	assert_str(_said([_cue(&"react", 0, TimelineCue.Scope.LAST_HIT, &"knockdown")])).contains("must get up")


func test_wrong_names_and_misplaced_fields_are_reported() -> void:
	assert_str(_said([_cue(&"react", 0, TimelineCue.Scope.LAST_HIT, &"fly")])).contains("unknown reaction 'fly'")
	assert_str(_said([_cue(&"finisher", 0, TimelineCue.Scope.LAST_HIT, &"gold")], true)).contains("unknown finisher 'gold'")
	assert_str(_said([_cue(&"finisher", 0, TimelineCue.Scope.LAST_HIT, &"white_gold")])).contains("a finisher is the last hit")
	assert_str(_said([_cue(&"finisher", 0, TimelineCue.Scope.EACH_HIT, &"white_gold")], true)).contains("a finisher is the last hit")
	var twice := [_cue(&"finisher", 0, TimelineCue.Scope.LAST_HIT, &"white_gold"), _cue(&"finisher", 0, TimelineCue.Scope.LAST_HIT, &"impact")]
	assert_str(_said(twice, true)).contains("only one can play")
	var misplaced := _cue(&"sfx")
	misplaced.who = TimelineCue.Who.ACTOR
	misplaced.frames = 3
	misplaced.path = PackedStringArray(["4 home"])
	var said := _said([misplaced])
	assert_str(said).contains("'who' belongs to")
	assert_str(said).contains("'frames' belongs to")
	assert_str(said).contains("a path belongs to")


func test_a_right_timeline_has_nothing_to_report() -> void:
	var last := TimelineCue.Scope.LAST_HIT
	assert_str(_said([
		_path(["6 up 1.1 away 0.4 rise", "20 away 3 fall", "40 home in_out"]),
		_speed(0.2, 6), _cue(&"hide", 2), _cue(&"show", 6),
		_cue(&"react", 0, last, &"launch"), _cue(&"react", 20, last, &"get_up"),
	])).is_empty()
	assert_str(_said([_cue(&"finisher", 0, last, &"white_gold")], true)).is_empty()


func test_the_shipped_numbers_are_right_and_wrong_ones_are_reported() -> void:
	var limits: BodyCueConfig = load(LIMITS)
	assert_array(Array(limits.validate())).is_empty()
	var wrong: BodyCueConfig = limits.duplicate(true)
	wrong.hold_rate = 0.0
	wrong.reaction_moments = {&"light": PackedStringArray(["nonsense"])}
	wrong.speed_min = 0.0
	var said := "\n".join(wrong.validate())
	assert_str(said).contains("must keep drifting")
	assert_str(said).contains("unknown moment 'nonsense'")
	assert_str(said).contains("nothing for 'heavy'")
	assert_str(said).contains("speed_min")


func test_every_shipped_timeline_is_still_right() -> void:
	for file in ResourceLoader.list_directory(TIMELINES):
		var tl := load(TIMELINES + file) as MoveTimeline
		if tl != null:
			assert_array(Array(ContentValidator.validate([tl, load(LIMITS)]))).override_failure_message(file).is_empty()

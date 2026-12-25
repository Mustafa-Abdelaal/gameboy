extends GdUnitTestSuite
## The lines of a `prop` cue, their limits, and what the validator says about face and prop cues.

const SPARK: Array[String] = ["-11.5 appear R_hand 0.03 0.12", "-7 fly low_arc 0.15", "0 burst on_target 0.15 0"]
const FORM_LISTS := "res://.claude/skills/animate-moves/references/form-lists.md"


func _cue(kind: StringName, frame: int, cue_name: StringName, lines: Array[String] = []) -> TimelineCue:
	var cue := TimelineCue.new()
	cue.kind = kind
	cue.frame = frame
	cue.scope = TimelineCue.Scope.MOVE
	cue.name = cue_name
	cue.path = PackedStringArray(lines)
	return cue


func _timeline(cues: Array[TimelineCue]) -> MoveTimeline:
	var timeline: MoveTimeline = (load("res://content/presentation/timelines/heavy_melee.tres") as MoveTimeline).duplicate(true)
	timeline.cues.append_array(cues)
	return timeline


func _config() -> PropCueConfig:
	return load("res://content/presentation/prop_cues.tres")


func test_the_sparks_lines_are_read() -> void:
	var path := PropPath.parse(PackedStringArray(SPARK))
	assert_array(path.problems).is_empty()
	assert_array(Array(path.frames)).is_equal([-11.5, -7.0, 0.0])
	assert_array(path.verbs).is_equal([&"appear", &"fly", &"burst"])
	assert_float(path.sizes_to[0]).is_equal_approx(0.12, 0.0001)
	assert_float(path.sizes_to[1]).is_equal_approx(0.15, 0.0001)  # one size: it stays
	assert_int(path.line_at(-12.0)).is_equal(-1)
	assert_int(path.line_at(-7.0)).is_equal(1)
	assert_float(path.end_of(1, _config().last_frames)).is_equal(0.0)
	assert_float(path.end_of(2, _config().last_frames)).is_equal(4.0)


func test_a_last_flight_ends_on_the_blow_in_the_target() -> void:
	var path := PropPath.parse(PackedStringArray(SPARK.slice(0, 2)))
	assert_array(path.problems).is_empty()
	assert_float(path.end_of(1, _config().last_frames)).is_equal(0.0)
	assert_str(String(path.landing_of(1))).is_equal("on_target")


func test_the_last_line_may_say_when_it_ends() -> void:
	var path := PropPath.parse(PackedStringArray(["0 burst on_target 0.6 1.2", "8>30.5 fade on_target 0.6 0"]))
	assert_array(Array(path.problems)).is_empty()
	assert_array(Array(path.frames)).is_equal([0.0, 8.0])
	assert_float(path.end_of(0, _config().last_frames)).is_equal(8.0)
	assert_float(path.end_of(1, _config().last_frames)).is_equal(30.5)
	var long := _cue(&"prop", 0, &"sigil", ["0>9000 fade on_target 0.6 0"])
	assert_str("\n".join(_config().cue_problems(long))).contains("more than the")


## The lists of the move form and the game must not drift apart.
func test_every_verb_and_place_of_the_move_forms_is_known() -> void:
	var text := FileAccess.get_file_as_string(FORM_LISTS).replace("\n", " ")
	var verbs := _words(text, "Prop states")
	var places := _words(text, "Places and paths")
	assert_int(verbs.size()).is_equal(PropPath.VERBS.size())
	assert_int(places.size() + 2).is_equal(PropPath.PLACES.size() + PropPath.WAYS.size())  # + between_enemies and above_enemies: only ultimates use them
	for verb in verbs:
		assert_bool(StringName(verb) in PropPath.VERBS).override_failure_message("verb %s" % verb).is_true()
	for place in places:
		assert_bool(StringName(place) in PropPath.PLACES + PropPath.WAYS).override_failure_message("place %s" % place).is_true()


func _words(text: String, list: String) -> PackedStringArray:
	var out := PackedStringArray()
	for word in RegEx.create_from_string("\\*\\*%s\\*\\*: ([^.]+)\\." % list).search(text).get_string(1).split(",", false):
		out.append(word.strip_edges())
	return out


func test_wrong_lines_are_named_in_plain_words() -> void:
	for case: Array in [
			["-3 appear R_hand", "must be: frame, verb, where, size"],
			["soon appear R_hand 0.1", "must start with a frame number"],
			["8> fade R_hand 0.1", "must start with a frame number"],
			["8>8 fade R_hand 0.1", "must end later than it starts"],
			["-3 throw R_hand 0.1", "unknown verb 'throw'"],
			["-3 appear pocket 0.1", "unknown place 'pocket'"],
			["-3 appear R_hand big", "'big' is not a size"],
			["-3 fly low_arc 0.1", "before a flight there must be a line"],
			["-3 appear low_arc 0.1", "unknown place 'low_arc'"]]:
		assert_str("\n".join(PropPath.parse(PackedStringArray([case[0]])).problems)).contains(case[1])
	assert_str(PropPath.parse(PackedStringArray(["-3 appear R_hand 0.1", "-3 held R_hand 0.1"])).problems[0]).contains("must be later")
	assert_str(PropPath.parse(PackedStringArray(["-3 appear R_hand 0.1", "-2 fly on_target 0.1"])).problems[0]).contains("fly needs a way")
	assert_str(PropPath.parse(PackedStringArray(["-3>-1 appear R_hand 0.1", "2 held R_hand 0.1"])).problems[0]).contains("only the last line")
	assert_array(PropPath.parse(PackedStringArray()).problems).has_size(1)


func test_a_timeline_checks_its_face_and_prop_cues() -> void:
	assert_array(Array(_timeline([_cue(&"face", -11, &"grin"), _cue(&"prop", -11, &"spark", SPARK)]).validate())).is_empty()
	assert_str("\n".join(_timeline([_cue(&"face", -11, &"")]).validate())).contains("which expression?")
	assert_str("\n".join(_timeline([_cue(&"prop", -11, &"", SPARK)]).validate())).contains("which thing?")
	assert_str("\n".join(_timeline([_cue(&"prop", -11, &"spark")]).validate())).contains("the thing does nothing")
	assert_str("\n".join(_timeline([_cue(&"prop", -5, &"spark", SPARK)]).validate())).contains("first line starts at frame -11.5")
	assert_str("\n".join(_timeline([_cue(&"vfx", 0, &"", SPARK)]).validate())).contains("a path belongs to")


func test_the_limits_come_from_the_config() -> void:
	assert_array(Array(_config().validate())).is_empty()
	assert_array(Array(_config().cue_problems(_cue(&"prop", -11, &"spark", SPARK)))).is_empty()
	var huge := _cue(&"prop", -1, &"bomb", ["-1 appear R_hand 0.1 99", "9000 fade floor 1"])
	var text := "\n".join(_config().cue_problems(huge))
	assert_str(text).contains("too big")
	assert_str(text).contains("more than the")


func test_alice_has_her_own_spark_and_others_have_none() -> void:
	assert_str(PropCueConfig.scene_path(&"spark", &"alice")).ends_with("/alice_spark.tscn")
	assert_str(PropCueConfig.scene_path(&"spark", &"welt")).is_empty()
	assert_str(PropCueConfig.scene_path(&"alice_spark", &"welt")).ends_with("/alice_spark.tscn")  # a shared one: <prop>.tscn


## A face the character lacks is a problem that names the ones it has; a missing scene or face is only a note.
func test_a_skins_cues_are_checked_against_its_character() -> void:
	var checks := load("res://tools/validate_content.gd")
	var skin := SkinData.new()
	skin.id = &"welt_default"
	var timeline := _timeline([_cue(&"face", -11, &"made_up_face"), _cue(&"face", -5, &"grin"), _cue(&"prop", -11, &"spark", SPARK)])
	skin.timelines = {&"welt_heavy": timeline}
	var faces := [load("res://content/presentation/face_expressions.tres")]
	ContentValidator.warnings = PackedStringArray()
	var problems: Array = checks.skin_cue_problems([skin], faces, {&"welt_default": [&"welt"]})
	assert_array(problems).has_size(1)
	assert_str(problems[0]).contains("no expression 'made_up_face'").contains("focused").contains("shout")
	assert_array(Array(ContentValidator.warnings)).has_size(1)
	assert_str(ContentValidator.warnings[0]).contains("'spark' has no scene yet").contains("welt_spark.tscn")
	skin.id = &"faceless"
	ContentValidator.warnings = PackedStringArray()
	assert_array(checks.skin_cue_problems([skin], faces, {})).is_empty()
	assert_str("\n".join(ContentValidator.warnings)).contains("face cannot move")
	ContentValidator.warnings = PackedStringArray()

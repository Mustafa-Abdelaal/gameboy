extends GdUnitTestSuite
## Face expressions (content/presentation/face_expressions.tres): the data is valid, Welt has every
## moment the brief asks for, and the validator names broken data. Data only: no model is loaded.

const DATA_PATH := "res://content/presentation/face_expressions.tres"
const WELT_SKIN := &"welt_default"
const ALICE_SKIN := &"alice_default"


func _data() -> FaceExpressions:
	return load(DATA_PATH) as FaceExpressions


func _library(ids: Array[StringName]) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	for id in ids:
		lib.add_animation(id, Animation.new())
	return lib


func test_the_shipped_data_is_valid() -> void:
	assert_array(_data().validate()).is_empty()


func test_welt_has_a_face_with_the_five_expressions() -> void:
	var face := _data().set_for(WELT_SKIN)
	assert_object(face).is_not_null()
	for id in [&"blink", &"focused", &"shout", &"hurt", &"smile"]:
		assert_bool(face.library.has_animation(id)).is_true()


func test_alice_has_her_ten_expressions() -> void:
	var face := _data().set_for(ALICE_SKIN)
	assert_object(face).is_not_null()
	for id in [&"neutral", &"blink", &"half_smile", &"big_grin", &"delighted", &"smug", &"surprised", &"eyes_shut_happy", &"angry", &"hurt"]:
		assert_bool(face.library.has_animation(id)).override_failure_message("missing %s" % id).is_true()


## Every expression keys the same tracks, so nothing of the last one stays on her face.
## The blink is the exception: it runs on top of another expression and moves only the eyes.
func test_alice_expressions_reset_what_they_do_not_use() -> void:
	var library := _data().set_for(ALICE_SKIN).library
	var expected := _track_names(library.get_animation(&"neutral"))
	assert_int(expected.size()).is_greater(0)
	for id in library.get_animation_list():
		var tracks := _track_names(library.get_animation(id))
		if id == &"blink":
			assert_array(expected).contains(tracks)
			assert_int(tracks.size()).is_less(expected.size())
		else:
			assert_array(tracks).override_failure_message("%s keys other tracks than neutral" % id).is_equal(expected)


func _track_names(clip: Animation) -> Array[String]:
	var names: Array[String] = []
	for i in clip.get_track_count():
		names.append(String(clip.track_get_path(i)))
	names.sort()
	return names


func test_moments_pick_the_expressions_the_brief_names() -> void:
	var face := _data().set_for(WELT_SKIN)
	assert_str(face.idle).is_equal("focused")
	assert_str(face.moments[&"hit"]).is_equal("hurt")
	assert_str(face.moments[&"ultimate"]).is_equal("shout")
	assert_str(face.moments[&"victory"]).is_equal("smile")


func test_the_blink_wait_is_a_real_range() -> void:
	var face := _data().set_for(WELT_SKIN)
	assert_float(face.blink_min_seconds).is_greater(0.0)
	assert_float(face.blink_max_seconds).is_greater_equal(face.blink_min_seconds)


func test_a_skin_without_a_face_gets_none() -> void:
	assert_object(_data().set_for(&"no_such_skin")).is_null()


func test_the_validator_names_a_moment_that_plays_a_missing_expression() -> void:
	var face := FaceSet.new()
	face.skin_id = &"x"
	face.library = _library([&"neutral", &"blink"])
	face.moments = {&"hit": &"hurt", &"dance": &"neutral"}
	var problems := face.validate()
	assert_int(problems.size()).is_equal(2)
	assert_str(problems[0] + problems[1]).contains("hurt").contains("dance")


func test_the_validator_names_a_bad_blink_range_and_hold() -> void:
	var face := FaceSet.new()
	face.skin_id = &"x"
	face.library = _library([&"neutral", &"blink"])
	face.blink_min_seconds = 5.0
	face.blink_max_seconds = 2.0
	face.hold_seconds = {&"neutral": 0.0}
	var problems := face.validate()
	assert_int(problems.size()).is_equal(2)


func test_two_faces_for_one_skin_are_named() -> void:
	var a := FaceSet.new()
	a.skin_id = &"x"
	a.library = _library([&"neutral", &"blink"])
	var data := FaceExpressions.new()
	data.id = &"t"
	data.sets = [a, a]
	assert_str("".join(data.validate())).contains("two faces")


# --- Words of the move forms ----------------------------------------------------

const FORM_LISTS := "res://.claude/skills/animate-moves/references/form-lists.md"


func test_alice_understands_every_face_word_of_the_move_forms() -> void:
	var line := RegEx.create_from_string("\\*\\*Face\\*\\*: ([^.]+)\\.").search(FileAccess.get_file_as_string(FORM_LISTS))
	assert_object(line).is_not_null()
	var face := _data().set_for(ALICE_SKIN)
	for word in line.get_string(1).replace("\n", " ").split(",", false):
		assert_str(String(face.expression_for(StringName(word.strip_edges())))).override_failure_message("Alice has nothing for '%s'" % word).is_not_empty()


## The Star Rail heroes that got mouths: every expression is theirs, so any move form works for them.
const STAR_RAIL_HEROES := [&"welt_default", &"saber_default", &"phainon_default", &"mydei_default", &"archer_default", &"gilgamesh_default"]


func test_every_star_rail_hero_has_every_expression_and_word() -> void:
	var line := RegEx.create_from_string("\\*\\*Face\\*\\*: ([^.]+)\\.").search(FileAccess.get_file_as_string(FORM_LISTS))
	var words := line.get_string(1).replace("\n", " ").split(",", false)
	for skin: StringName in STAR_RAIL_HEROES:
		var face := _data().set_for(skin)
		assert_object(face).override_failure_message("no face for %s" % skin).is_not_null()
		for id in [&"neutral", &"focused", &"half_smile", &"smile", &"angry", &"shout", &"hurt", &"hurt_heavy", &"surprised", &"determined", &"blink"]:
			assert_bool(face.library.has_animation(id)).override_failure_message("%s: no %s" % [skin, id]).is_true()
		for word in words:
			assert_str(String(face.expression_for(StringName(word.strip_edges())))).override_failure_message("%s has nothing for '%s'" % [skin, word]).is_not_empty()


func test_an_own_expression_wins_over_a_word() -> void:
	var face := FaceSet.new()
	face.library = _library([&"neutral", &"angry", &"blink"])
	face.words = {&"angry": &"neutral", &"cold": &"angry"}
	assert_str(String(face.expression_for(&"angry"))).is_equal("angry")
	assert_str(String(face.expression_for(&"cold"))).is_equal("angry")
	assert_str(String(face.expression_for(&"grin"))).is_empty()
	assert_str(String(face.expression_for(&"blink"))).is_empty()  # the blink is not an expression


func test_words_and_shut_eyes_must_name_real_expressions() -> void:
	var face := FaceSet.new()
	face.skin_id = &"someone"
	face.library = _library([&"neutral", &"blink"])
	assert_array(face.validate()).is_empty()
	face.words = {&"grin": &"big_grin"}
	face.eyes_shut = [&"asleep"]
	assert_array(face.validate()).contains_exactly([
		"face set someone: the word 'grin' shows 'big_grin', which is not in the library",
		"face set someone: eyes_shut names 'asleep', which is not in the library"])

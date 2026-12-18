extends GdUnitTestSuite
## Face expressions (content/presentation/face_expressions.tres): the data is valid, Welt has every
## moment the brief asks for, and the validator names broken data. Data only: no model is loaded.

const DATA_PATH := "res://content/presentation/face_expressions.tres"
const WELT_SKIN := &"welt_default"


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

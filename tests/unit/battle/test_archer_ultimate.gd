extends GdUnitTestSuite
## Archer's ultimate (Sightline): the data holds together, and his skin points at his own moves.

const TIMELINE := "res://content/presentation/timelines/archer_ultimate.tres"
const Validator := preload("res://tools/validate_content.gd")


func _timeline() -> MoveTimeline:
	return load(TIMELINE) as MoveTimeline


func test_the_timeline_is_valid_and_lands_each_round_together() -> void:
	var timeline := _timeline()
	assert_array(timeline.validate()).is_empty()
	assert_array(timeline.warnings()).is_empty()
	assert_bool(timeline.hits_in_turn and timeline.hits_in_rounds).is_true()
	assert_float(CuePlayer.seconds(timeline.fallback_hit_gap_frames, timeline.fps)).is_equal_approx(1.066667, 0.001)  # from the first single blades to the huge last one: two bigger waves and a silence fit between


func test_every_named_effect_and_sound_of_his_timelines_exists() -> void:
	var audio := AudioMap.load_all()
	var keys := {}
	for entry in audio.sounds:
		keys[entry.key] = true
	for entry in audio.sounds:
		for layer in entry.layers:
			assert_bool(keys.has(layer)).override_failure_message("missing layer %s" % layer).is_true()
	var skin := load("res://content/skins/archer_default.tres") as SkinData
	var configs := [load("res://content/presentation/vfx.tres")]
	assert_array(Validator.cue_name_problems(skin.timelines.values(), configs, keys)).is_empty()
	assert_array(Validator.cue_name_problems([_timeline()], [], {})).is_not_empty()
	for key in skin.move_hit_sounds.values():
		assert_bool(keys.has(key)).override_failure_message("missing sound %s" % key).is_true()


func test_his_skin_names_a_style_and_a_timeline_for_each_move() -> void:
	var skin := load("res://content/skins/archer_default.tres") as SkinData
	for move in [&"archer_light", &"archer_heavy", &"archer_ultimate"]:
		assert_object(skin.style_for(move)).is_not_null()
		assert_object(skin.timeline_for(move)).is_not_null()
	assert_object(skin.timeline_for(&"archer_ultimate")).is_same(_timeline())

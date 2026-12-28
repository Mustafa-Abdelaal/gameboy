extends GdUnitTestSuite
## Welt's ultimate (Event Horizon Lattice): the data holds together, and the checks catch a broken cue or layer.

const TIMELINE := "res://content/presentation/timelines/welt_ultimate.tres"
const Validator := preload("res://tools/validate_content.gd")


func _timeline() -> MoveTimeline:
	return load(TIMELINE) as MoveTimeline


func test_the_timeline_is_valid_and_lands_each_round_together() -> void:
	var timeline := _timeline()
	assert_array(timeline.validate()).is_empty()
	assert_array(timeline.warnings()).is_empty()
	assert_bool(timeline.hits_in_turn and timeline.hits_in_rounds).is_true()
	assert_float(CuePlayer.seconds(timeline.fallback_hit_gap_frames, timeline.fps)).is_equal_approx(5.55, 0.001)  # the hole closes at 3.6 s, the snapped cane blows the line up at 9.15 s


func test_every_named_effect_and_sound_of_the_timeline_exists() -> void:
	var audio := AudioMap.load_all()
	var keys := {}
	for entry in audio.sounds:
		keys[entry.key] = true
	for entry in audio.sounds:
		for layer in entry.layers:
			assert_bool(keys.has(layer)).override_failure_message("missing layer %s" % layer).is_true()
	var configs := [load("res://content/presentation/vfx.tres")]
	assert_array(Validator.cue_name_problems([_timeline()], configs, keys)).is_empty()
	assert_array(Validator.cue_name_problems([_timeline()], [], {})).is_not_empty()


func test_a_place_needs_a_named_effect_and_rounds_need_a_gap() -> void:
	var timeline := _timeline().duplicate(true) as MoveTimeline
	var cue := TimelineCue.new()
	cue.kind = &"sfx"
	cue.scope = TimelineCue.Scope.MOVE
	cue.place = TimelineCue.Place.ENEMY_CENTRE
	timeline.cues.append(cue)
	timeline.fallback_hit_gap_frames = 0
	var problems := "\n".join(timeline.validate())
	assert_str(problems).contains("cue sfx: a place belongs to light cues and vfx cues with a named effect")
	assert_str(problems).contains("hits_in_rounds needs")


func test_a_clip_may_start_between_the_hits_of_an_ultimate_only() -> void:
	var timeline := _timeline().duplicate(true) as MoveTimeline
	var clip := TimelineCue.new()
	clip.kind = &"clip"
	clip.scope = TimelineCue.Scope.FIRST_HIT
	clip.frame = 60
	clip.name = &"imported/Ani_Skill03_End"
	timeline.cues.append(clip)
	assert_array(timeline.validate()).is_empty()
	clip.scope = TimelineCue.Scope.EACH_HIT
	assert_str("\n".join(timeline.validate())).contains("cue clip is part of an opening")
	clip.scope = TimelineCue.Scope.FIRST_HIT
	timeline.hits_in_turn = false
	assert_str("\n".join(timeline.validate())).contains("cue clip is part of an opening")


func test_the_new_layer_numbers_are_checked() -> void:
	var layer := SceneFxLayer.new()
	layer.shape = SceneFxLayer.Shape.RING
	layer.ring_sides = 2
	assert_array(layer.validate()).is_not_empty()
	layer.ring_sides = 6
	assert_array(layer.validate()).is_empty()
	layer.shape = SceneFxLayer.Shape.COLUMN
	layer.column_height = 0.0
	assert_array(layer.validate()).is_not_empty()
	layer.shape = SceneFxLayer.Shape.SHARDS
	layer.shard_length = 0.0
	assert_array(layer.validate()).is_not_empty()

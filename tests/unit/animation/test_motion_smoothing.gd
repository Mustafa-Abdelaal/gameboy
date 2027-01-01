extends GdUnitTestSuite
## The motion smoothing data and the shipped interactions (pair idle + kill callback) are valid.

const DANCE := &"imported/Dance_SenteMais_1"


func test_shipped_smoothing_is_valid() -> void:
	var s := load("res://content/animation_map/motion_smoothing.tres") as MotionSmoothing
	assert_that(s).is_not_null()
	assert_that(s.validate().size()).is_equal(0)
	assert_that(s.blend_for(&"hit")).is_equal(s.blend_to_hit)
	assert_that(s.blend_for(&"nothing")).is_equal(s.blend_default)


func test_smoothing_upgrades_track_interpolation() -> void:
	var s := MotionSmoothing.new()
	s.track_interpolation = 2
	var anim := Animation.new()
	var t := anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_interpolation_type(t, Animation.INTERPOLATION_NEAREST)
	s.smooth_animation(anim)
	assert_that(anim.track_get_interpolation_type(t)).is_equal(Animation.INTERPOLATION_CUBIC)


func test_shipped_interactions_are_valid_and_clips_exist() -> void:
	var inter := load("res://content/animation_map/interactions.tres") as AnimationInteractions
	assert_that(inter.validate().size()).is_equal(0)
	var model: Node = (load("res://assets/characters/kiana_model.tscn") as PackedScene).instantiate()
	var anim := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	assert_that(anim.has_animation(DANCE)).is_true()
	for pair in inter.pair_idles:
		if pair.character_a == &"kiana":
			assert_that(anim.has_animation(pair.clip_a)).is_true()
	assert_that(anim.has_animation(inter.kill_callbacks[0].clip)).is_true()
	model.free()
	var pair := PairIdle.new()  # no pair is shipped today
	pair.character_a = &"kiana"
	pair.character_b = &"raiden_mei"
	pair.clip_a = DANCE
	var with_pair := inter.duplicate() as AnimationInteractions
	with_pair.pair_idles = [pair] as Array[PairIdle]
	assert_that(AnimationResolver.pair_idle_clip(with_pair, &"kiana", [&"kiana", &"raiden_mei"])).is_equal(DANCE)
	assert_that(AnimationResolver.kill_callback_clip(inter, &"kiana", &"x", &"kiana_heavy")).is_equal(&"stock/Stock_Taunt")

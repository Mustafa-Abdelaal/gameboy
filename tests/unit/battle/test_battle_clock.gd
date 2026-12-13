extends GdUnitTestSuite
## BattleClock maths (plain static functions) and the feedback tier mapping. No scene needed.


func test_factors_multiply() -> void:
	assert_float(BattleClock.combine(0.25, 2.0, false)).is_equal_approx(0.5, 0.0001)
	assert_float(BattleClock.combine(1.0, 1.0, false)).is_equal_approx(1.0, 0.0001)


func test_pause_gives_zero() -> void:
	assert_float(BattleClock.combine(0.25, 8.0, true)).is_equal(0.0)


func test_a_step_is_one_thirtieth_of_a_second() -> void:
	assert_float(BattleClock.STEP_SECONDS).is_equal_approx(1.0 / 30.0, 0.00001)  # tune-ok


func test_step_scale_never_overshoots_what_is_left() -> void:
	# a frame of 1/60 real seconds, a full step of 1/30 left: the scale may be 2 but the factor caps it at 1
	assert_float(BattleClock.step_scale(1.0, 1.0 / 30.0, 1.0 / 60.0)).is_equal_approx(1.0, 0.0001)  # tune-ok
	# only a quarter frame left: scale is cut so the frame passes exactly that much game time
	assert_float(BattleClock.step_scale(1.0, 1.0 / 240.0, 1.0 / 60.0)).is_equal_approx(0.25, 0.0001)  # tune-ok
	assert_float(BattleClock.step_scale(1.0, 0.0, 1.0 / 60.0)).is_equal(0.0)  # tune-ok


func test_slow_motion_cycles_and_wraps() -> void:
	assert_int(BattleClock.next_index(0, 3)).is_equal(1)
	assert_int(BattleClock.next_index(2, 3)).is_equal(0)


func test_label_is_hidden_at_normal_speed() -> void:
	assert_str(BattleClock.label_text(1.0, 1.0, false)).is_empty()
	assert_str(BattleClock.label_text(0.25, 1.0, false)).is_equal("0.25x")
	assert_str(BattleClock.label_text(0.1, 1.0, false)).is_equal("0.1x")
	assert_str(BattleClock.label_text(0.1, 1.0, true)).is_equal("PAUSED")


func test_clock_writes_engine_and_audio_and_reset_gives_one() -> void:
	var clock := BattleClock.new()
	add_child(clock)
	clock.configure(PackedFloat32Array([1.0, 0.25, 0.1]))
	clock.cycle_slow()
	assert_float(Engine.time_scale).is_equal_approx(0.25, 0.0001)
	assert_float(AudioServer.playback_speed_scale).is_equal_approx(0.25, 0.0001)
	clock.set_speed(2.0)
	assert_float(Engine.time_scale).is_equal_approx(0.5, 0.0001)
	clock.set_paused(true)
	assert_float(Engine.time_scale).is_equal(0.0)
	clock.reset()
	assert_float(Engine.time_scale).is_equal(1.0)
	assert_float(AudioServer.playback_speed_scale).is_equal(1.0)
	clock.queue_free()


func test_feedback_tiers_follow_the_documented_order() -> void:
	var lib := load("res://content/presentation/feedback.tres") as FeedbackLibrary
	assert_int(lib.tier_for(true, true, true, true, 4)).is_equal(FeedbackLibrary.Tier.KILL)
	assert_int(lib.tier_for(false, true, true, true, 4)).is_equal(FeedbackLibrary.Tier.ULTIMATE)
	assert_int(lib.tier_for(false, false, true, true, 4)).is_equal(FeedbackLibrary.Tier.CRIT)
	assert_int(lib.tier_for(false, false, false, true, 0)).is_equal(FeedbackLibrary.Tier.HEAVY)
	assert_int(lib.tier_for(false, false, false, false, lib.heavy_min_hit_tier)).is_equal(FeedbackLibrary.Tier.HEAVY)
	assert_int(lib.tier_for(false, false, false, false, 0)).is_equal(FeedbackLibrary.Tier.LIGHT)
	assert_float(lib.hitstop_seconds(FeedbackLibrary.Tier.HEAVY)).is_equal_approx(6.0 / 30.0, 0.0001)  # tune-ok

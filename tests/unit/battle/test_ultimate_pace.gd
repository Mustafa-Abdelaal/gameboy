extends GdUnitTestSuite
## The repeat speed of a hero's ultimate, and the clock rate it sets.


func test_short_rate() -> void:
	assert_float(UltimatePace.short_rate(4.3, 2.0)).is_equal_approx(2.15, 0.001)
	assert_float(UltimatePace.short_rate(1.5, 2.0)).is_equal(1.0)
	assert_float(UltimatePace.short_rate(4.0, 0.0)).is_equal(1.0)


func test_cinematic_rate_speeds_the_game_not_the_sound() -> void:
	var clock: BattleClock = auto_free(BattleClock.new())
	clock.set_cinematic(3.0)
	assert_float(Engine.time_scale).is_equal_approx(3.0, 0.001)
	assert_float(AudioServer.playback_speed_scale).is_equal_approx(1.0, 0.001)
	clock.reset()
	assert_float(Engine.time_scale).is_equal_approx(1.0, 0.001)

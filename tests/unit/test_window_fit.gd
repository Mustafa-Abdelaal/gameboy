extends GdUnitTestSuite
## The 16:9 window fitting math (no real window needed).


func test_fits_when_room() -> void:
	assert_that(WindowFit.fit_size(1600, Vector2i(2560, 1400), Vector2i(16, 39))).is_equal(Vector2i(1600, 900))


func test_clamps_by_height_and_stays_16_9() -> void:
	# 1080 high screen, 39 px of title bar: inner height at most 1041 -> width 1850.
	var s := WindowFit.fit_size(1920, Vector2i(1920, 1080), Vector2i(16, 39))
	assert_that(s.y + 39 <= 1080).is_true()
	assert_that(s.x + 16 <= 1920).is_true()
	assert_that(s.y).is_equal(int(round(s.x * 9.0 / 16.0)))


func test_odd_request_becomes_16_9() -> void:
	assert_that(WindowFit.fit_size(1105, Vector2i(1920, 1080), Vector2i(16, 39))).is_equal(Vector2i(1105, 622))


func test_minimum_width() -> void:
	assert_that(WindowFit.fit_size(100, Vector2i(1920, 1080), Vector2i(16, 39)).x).is_equal(WindowFit.MIN_WIDTH)

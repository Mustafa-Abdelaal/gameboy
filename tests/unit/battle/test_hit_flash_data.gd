extends GdUnitTestSuite
## The hit-flash numbers per feedback tier (B07): content/presentation/feedback.tres.

const FEEDBACK := "res://content/presentation/feedback.tres"


func test_every_tier_has_a_valid_flash() -> void:
	var fb := load(FEEDBACK) as FeedbackLibrary
	assert_array(Array(fb.validate())).is_empty()
	for tier in FeedbackLibrary.Tier.values():
		assert_float(fb.flash_alpha(tier)).is_between(0.0, 1.0)
		assert_int(fb.flash_hold_frames(tier)).is_greater_equal(0)
		assert_int(fb.flash_fade_frames(tier)).is_greater(0)


func test_heavy_hits_and_up_flash_fully_white_and_longer_than_light() -> void:
	var fb := load(FEEDBACK) as FeedbackLibrary
	assert_float(fb.flash_alpha(FeedbackLibrary.Tier.LIGHT)).is_less(1.0)
	for tier in [FeedbackLibrary.Tier.HEAVY, FeedbackLibrary.Tier.CRIT, FeedbackLibrary.Tier.KILL, FeedbackLibrary.Tier.ULTIMATE]:
		assert_float(fb.flash_alpha(tier)).is_equal(1.0)
		assert_int(fb.flash_hold_frames(tier)).is_greater(fb.flash_hold_frames(FeedbackLibrary.Tier.LIGHT))


func test_frames_become_seconds_at_thirty_per_second() -> void:
	var fb := FeedbackLibrary.new()
	fb.crit_flash_hold_frames = 3
	fb.crit_flash_fade_frames = 6
	assert_float(fb.flash_hold_seconds(FeedbackLibrary.Tier.CRIT)).is_equal_approx(0.1, 0.0001)  # tune-ok
	assert_float(fb.flash_fade_seconds(FeedbackLibrary.Tier.CRIT)).is_equal_approx(0.2, 0.0001)  # tune-ok


func test_out_of_range_flash_is_reported() -> void:
	var fb := FeedbackLibrary.new()
	fb.heavy_min_hit_tier = 1
	fb.light_shake_frequency = 1.0
	fb.heavy_shake_frequency = 1.0
	fb.crit_shake_frequency = 1.0
	fb.kill_shake_frequency = 1.0
	fb.ultimate_shake_frequency = 1.0
	fb.light_flash_alpha = 1.5
	assert_bool(Array(fb.validate()).any(func(m: String) -> bool: return m.contains("flash alpha"))).is_true()

extends GdUnitTestSuite
## The colour split and white-out of a ScreenFxLook (their curves and rules), the texture scroll of a
## SceneFxLayer (when it counts as scrolling, which settings are refused), and the shipped dive look.

const DIVE_SCREEN := "res://content/presentation/welt_ult_dive_screen.tres"
const WHITEOUT := "res://content/presentation/welt_ult_whiteout_look.tres"


func _split_look() -> ScreenFxLook:
	var look := ScreenFxLook.new()
	look.id = &"test"
	look.split_life = 1.0
	look.split_start = 0.0
	look.split_end = 0.04
	return look


func test_split_is_zero_outside_its_life_and_ramps_inside() -> void:
	var look := _split_look()
	assert_float(look.split_at(-0.1)).is_equal(0.0)
	assert_float(look.split_at(1.0)).is_equal(0.0)
	assert_float(look.split_at(0.5)).is_equal_approx(0.02, 0.0001)
	assert_float(look.split_at(0.9)).is_greater(look.split_at(0.3))


func test_white_out_goes_up_holds_then_down() -> void:
	var look := ScreenFxLook.new()
	look.id = &"test"
	look.white_delay = 1.0
	look.white_in = 0.2
	look.white_hold = 0.1
	look.white_out = 0.1
	assert_float(look.white_at(0.5)).is_equal(0.0)
	assert_float(look.white_at(1.1)).is_equal_approx(0.5, 0.0001)
	assert_float(look.white_at(1.25)).is_equal(1.0)
	assert_float(look.white_at(1.35)).is_equal_approx(0.5, 0.0001)
	assert_float(look.white_at(1.5)).is_equal(0.0)
	assert_float(look.total_time()).is_equal_approx(1.4, 0.0001)


func test_validate_refuses_an_empty_look_and_a_huge_split() -> void:
	var empty := ScreenFxLook.new()
	empty.id = &"empty"
	assert_int(empty.validate().size()).is_greater(0)
	var big := _split_look()
	big.split_end = 0.5
	assert_int(big.validate().size()).is_greater(0)
	assert_array(_split_look().validate()).is_empty()


func test_the_shipped_dive_screen_look_is_valid_and_splits_the_colours() -> void:
	var look := load(DIVE_SCREEN) as ScreenFxLook
	assert_object(look).is_not_null()
	assert_array(look.validate()).is_empty()
	assert_bool(look.has_split()).is_true()


## Welt's white-out is one big flash, so it must ask the flash limiter. A second white from the dive screen would
## ask at the same moment, be refused and lay a grey sheet over it.
func test_the_shipped_whiteout_asks_the_flash_limiter_and_is_the_only_white() -> void:
	var white := load(WHITEOUT) as SceneFxLook
	assert_bool(white.flash_gated).is_true()
	assert_float(white.flash_min_gap).is_greater_equal(FlashLimiter.SAFE_GAP)
	assert_float(white.flash_off_strength).is_less_equal(FlashLimiter.SAFE_SOFT)
	assert_bool((load(DIVE_SCREEN) as ScreenFxLook).has_white()).is_false()


func test_a_layer_scrolls_only_when_a_scroll_setting_is_changed() -> void:
	var layer := SceneFxLayer.new()
	assert_bool(layer.uses_scroll()).is_false()
	layer.scroll = Vector2(0.0, 2.0)
	assert_bool(layer.uses_scroll()).is_true()
	layer.scroll = Vector2.ZERO
	layer.scroll_tiles = Vector2(2.0, 1.0)
	assert_bool(layer.uses_scroll()).is_true()
	layer.scroll_tiles = Vector2.ONE
	layer.scroll_from = Vector2(0.0, 0.25)
	assert_bool(layer.uses_scroll()).is_true()


func test_scroll_needs_a_texture_channel_and_positive_tiles() -> void:
	var layer := SceneFxLayer.new()
	layer.name = &"mover"
	layer.scroll = Vector2(0.0, 1.0)
	layer.texture_channel = -1
	assert_int(layer.validate().size()).is_greater(0)
	layer.texture_channel = 0
	var without_scroll_problem := layer.validate().filter(func(m: String) -> bool: return m.contains("scroll"))
	assert_array(without_scroll_problem).is_empty()
	layer.scroll_tiles = Vector2(0.0, 1.0)
	var tiles_problem := layer.validate().filter(func(m: String) -> bool: return m.contains("scroll_tiles"))
	assert_int(tiles_problem.size()).is_greater(0)

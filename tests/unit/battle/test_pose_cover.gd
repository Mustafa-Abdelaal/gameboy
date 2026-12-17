extends GdUnitTestSuite
## The maths of the "effects cover the pose" check (B24) on made-up pictures: no renderer needed. The real
## run, with a renderer, is tools/check_pose_cover.sh (docs/testing.md).

const SIZE := 10


func _cfg() -> PoseCoverConfig:
	return load("res://content/presentation/pose_cover.tres") as PoseCoverConfig


## A flat grey picture.
func _flat(grey: float) -> Image:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	img.fill(Color(grey, grey, grey))
	return img


func _patch(img: Image, rect: Rect2i, grey: float) -> void:
	img.fill_rect(rect, Color(grey, grey, grey))


## Fighter at the 6x6 square from (2,2); the mask is white there, black elsewhere.
func _mask() -> Image:
	var img := _flat(0.0)
	_patch(img, Rect2i(2, 2, 6, 6), 1.0)
	return img


func test_shipped_numbers_are_the_research_starting_points() -> void:
	var cfg := _cfg()
	assert_array(cfg.validate()).is_empty()
	assert_float(cfg.max_washed_share).is_equal(0.3)
	assert_float(cfg.washed_threshold).is_equal(0.35)


func test_washed_share_counts_only_fighter_pixels_that_changed_a_lot() -> void:
	var base := _flat(0.4)
	var all := _flat(0.4)
	_patch(all, Rect2i(2, 2, 4, 4), 1.0)  # 16 of the 36 fighter pixels go white
	var m := PoseCover.measure(all, base, _mask(), _cfg())
	assert_int(m["body_pixels"]).is_equal(36)
	assert_int(m["washed_pixels"]).is_equal(16)
	assert_float(m["share"]).is_equal_approx(16.0 / 36.0, 0.001)
	assert_int(m["off_body_pixels"]).is_equal(0)


func test_a_small_brightness_change_is_not_washed_out_but_is_seen() -> void:
	var base := _flat(0.4)
	var all := _flat(0.4)
	_patch(all, Rect2i(2, 2, 6, 6), 0.6)  # +0.2: under the 0.35 limit, over the 0.1 "visible" limit
	var m := PoseCover.measure(all, base, _mask(), _cfg())
	assert_int(m["washed_pixels"]).is_equal(0)
	assert_int(m["effect_pixels"]).is_equal(36)


func test_effect_pixels_off_the_fighters_are_counted_apart() -> void:
	var base := _flat(0.4)
	var all := _flat(0.4)
	_patch(all, Rect2i(0, 0, 2, 2), 1.0)  # a spark in the corner, off the fighter
	var m := PoseCover.measure(all, base, _mask(), _cfg())
	assert_int(m["washed_pixels"]).is_equal(0)
	assert_int(m["effect_pixels"]).is_equal(4)
	assert_int(m["off_body_pixels"]).is_equal(4)


func test_no_fighter_on_screen_gives_zero_share() -> void:
	var m := PoseCover.measure(_flat(1.0), _flat(0.0), _flat(0.0), _cfg())
	assert_int(m["body_pixels"]).is_equal(0)
	assert_float(m["share"]).is_equal(0.0)


func test_pictures_of_different_sizes_are_reported() -> void:
	var small := Image.create(4, 4, false, Image.FORMAT_RGB8)
	assert_bool(PoseCover.measure(small, _flat(0.0), _flat(0.0), _cfg()).has("error")).is_true()


func _samples(shares: Array, effect_pixels := 500) -> Array:
	var out: Array = []
	for i in shares.size():
		out.append({"time": i * 0.1, "share": shares[i], "effect_pixels": effect_pixels})
	return out


func test_a_good_hit_passes() -> void:
	var v := PoseCover.evaluate(_samples([0.0, 0.05, 0.247, 0.1, 0.02]), 0.1, _cfg())
	assert_bool(v["ok"]).is_true()
	assert_float(v["worst_share"]).is_equal(0.247)
	assert_float(v["worst_time"]).is_equal_approx(0.2, 0.0001)


func test_a_washed_out_effect_fails() -> void:
	var v := PoseCover.evaluate(_samples([0.0, 0.999, 0.999, 0.999, 0.5]), 0.1, _cfg())
	assert_bool(v["ok"]).is_false()
	assert_float(v["worst_share"]).is_equal(0.999)
	assert_int(v["problems"].size()).is_equal(1)


func test_one_short_flash_over_the_limit_is_let_through_but_a_longer_one_is_not() -> void:
	assert_bool(PoseCover.evaluate(_samples([0.1, 0.9, 0.1]), 0.1, _cfg())["ok"]).is_true()  # 0.1 s = the grace
	assert_bool(PoseCover.evaluate(_samples([0.1, 0.9, 0.9, 0.1]), 0.1, _cfg())["ok"]).is_false()  # 0.2 s
	assert_bool(PoseCover.evaluate(_samples([0.9, 0.1, 0.9]), 0.1, _cfg())["ok"]).is_true()  # two separate flashes


func test_a_run_where_no_effect_showed_cannot_pass() -> void:
	var v := PoseCover.evaluate(_samples([0.0, 0.0], 10), 0.1, _cfg())
	assert_bool(v["ok"]).is_false()
	assert_str(v["problems"][0]).contains("no effect showed")


func test_the_limit_comes_from_the_data() -> void:
	var cfg := _cfg().duplicate() as PoseCoverConfig
	cfg.max_washed_share = 0.1
	assert_bool(PoseCover.evaluate(_samples([0.2, 0.2]), 0.1, cfg)["ok"]).is_false()
	assert_bool(PoseCover.evaluate(_samples([0.2, 0.2]), 0.1, _cfg())["ok"]).is_true()

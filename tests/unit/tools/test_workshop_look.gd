extends GdUnitTestSuite
## The workshop's look data (content/presentation/workshop_look.tres): the shipped file is valid, the moments
## come in fight order, every mark has a colour, and the validator names broken data. Data only, no scene.

const LOOK_PATH := "res://content/presentation/workshop_look.tres"


func _look() -> WorkshopLook:
	return load(LOOK_PATH) as WorkshopLook


## A copy a test may break. Deep, because a plain duplicate() shares the lists with the loaded file, and
## every later test file in the same run would see the broken data.
func _copy() -> WorkshopLook:
	return _look().duplicate(true) as WorkshopLook


func test_the_shipped_data_is_valid() -> void:
	assert_array(_look().validate()).is_empty()


func test_moments_are_in_fight_order() -> void:
	var ids := _look().moment_ids
	assert_int(ids.find(&"entrance")).is_less(ids.find(&"ready"))
	assert_int(ids.find(&"ready")).is_less(ids.find(&"idle"))
	assert_int(ids.find(&"idle")).is_less(ids.find(&"basic"))
	assert_int(ids.find(&"ultimate")).is_less(ids.find(&"light_hit"))
	assert_int(ids.find(&"light_hit")).is_less(ids.find(&"heavy_hit"))
	assert_int(ids.find(&"stagger_start")).is_less(ids.find(&"stagger_loop"))
	assert_int(ids.find(&"stagger_loop")).is_less(ids.find(&"stagger_recover"))
	assert_int(ids.find(&"defeat")).is_less(ids.find(&"victory"))


func test_every_status_has_its_own_visible_colour() -> void:
	var look := _look()
	var seen := {}
	for status in WorkshopLook.STATUSES:
		var c := look.mark_color(status)
		assert_float(c.a).is_greater(0.0)
		seen[c] = true
		assert_str(look.mark_label(status)).is_not_empty()
	assert_int(seen.size()).is_equal(WorkshopLook.STATUSES.size())


func test_source_parts_are_split_at_the_colon() -> void:
	var look := _look()
	var i := look.moment_ids.find(&"heavy_hit")
	assert_str(look.source_kind(i)).is_equal("board")
	assert_str(look.source_name(i)).is_equal("hit_heavy")
	assert_bool(look.is_optional(look.moment_ids.find(&"signature"))).is_true()
	assert_bool(look.is_optional(i)).is_false()


func test_unequal_lists_are_reported() -> void:
	var look := _copy()
	look.moment_labels = PackedStringArray(["only one"])
	assert_bool(look.validate().any(func(m: String) -> bool: return m.contains("same length"))).is_true()


func test_a_bad_source_and_a_duplicate_moment_are_named() -> void:
	var look := _copy()
	look.moment_sources[0] = "skin:not_a_moment"
	look.moment_sources[1] = "board:nothing"
	look.moment_sources[2] = "elsewhere:idle"
	look.moment_ids[3] = look.moment_ids[4]
	var problems := look.validate()
	assert_bool(problems.any(func(m: String) -> bool: return m.contains("skin:not_a_moment"))).is_true()
	assert_bool(problems.any(func(m: String) -> bool: return m.contains("board:nothing"))).is_true()
	assert_bool(problems.any(func(m: String) -> bool: return m.contains("elsewhere:idle"))).is_true()
	assert_bool(problems.any(func(m: String) -> bool: return m.contains("listed twice"))).is_true()


func test_a_missing_mark_and_an_invisible_colour_are_named() -> void:
	var look := _copy()
	look.mark_ids.assign([&"own", &"borrowed", &"same", &"missing"])
	look.mark_labels = PackedStringArray(["a", "b", "c", "d"])
	look.mark_hints = PackedStringArray(["a", "b", "c", "d"])
	look.mark_colors = PackedColorArray([Color(1, 0, 0, 1), Color(1, 0, 0, 1), Color(1, 0, 0, 1), Color(1, 0, 0, 0)])
	var problems := look.validate()
	assert_bool(problems.any(func(m: String) -> bool: return m.contains("no mark for status 'unknown'"))).is_true()
	assert_bool(problems.any(func(m: String) -> bool: return m.contains("invisible colour"))).is_true()


func test_speed_range_mistakes_are_named() -> void:
	var look := _copy()
	look.speed_start = look.speed_max + 1.0
	assert_bool(look.validate().any(func(m: String) -> bool: return m.contains("speed_start"))).is_true()

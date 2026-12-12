extends GdUnitTestSuite
## Pair idles (spec 06 part C piece 3): resolver, validation, validator, registry.


func _pair(a: StringName, b: StringName, ca: StringName, cb: StringName) -> PairIdle:
	var p := PairIdle.new()
	p.character_a = a
	p.character_b = b
	p.clip_a = ca
	p.clip_b = cb
	return p


func _inter(pairs: Array) -> AnimationInteractions:
	var i := AnimationInteractions.new()
	i.pair_idles.assign(pairs)
	return i


func test_partner_present_gives_own_clip_either_order() -> void:
	var i := _inter([_pair(&"a", &"b", &"x/A", &"x/B")])
	assert_that(AnimationResolver.pair_idle_clip(i, &"a", [&"a", &"b"])).is_equal(&"x/A")
	assert_that(AnimationResolver.pair_idle_clip(i, &"b", [&"a", &"b"])).is_equal(&"x/B")


func test_partner_absent_or_no_interactions_gives_empty() -> void:
	var i := _inter([_pair(&"a", &"b", &"x/A", &"x/B")])
	assert_that(AnimationResolver.pair_idle_clip(i, &"a", [&"a", &"c"])).is_equal(&"")
	assert_that(AnimationResolver.pair_idle_clip(i, &"c", [&"a", &"b"])).is_equal(&"")
	assert_that(AnimationResolver.pair_idle_clip(null, &"a", [&"a", &"b"])).is_equal(&"")


func test_first_pair_with_present_partner_wins() -> void:
	var i := _inter([_pair(&"a", &"b", &"x/A1", &"x/B1"), _pair(&"a", &"c", &"x/A2", &"x/C2")])
	assert_that(AnimationResolver.pair_idle_clip(i, &"a", [&"a", &"b", &"c"])).is_equal(&"x/A1")
	assert_that(AnimationResolver.pair_idle_clip(i, &"a", [&"a", &"c"])).is_equal(&"x/A2")


func test_validate_finds_bad_entries() -> void:
	assert_that(_pair(&"a", &"b", &"x/A", &"x/B").validate().size()).is_equal(0)
	assert_that(_pair(&"", &"b", &"x/A", &"x/B").validate().size()).is_greater(0)
	assert_that(_pair(&"a", &"a", &"x/A", &"x/B").validate().size()).is_greater(0)
	assert_that(_pair(&"a", &"b", &"", &"x/B").validate().size()).is_greater(0)
	var dup := _inter([_pair(&"a", &"b", &"x/A", &"x/B"), _pair(&"b", &"a", &"x/B", &"x/A")])
	assert_that(dup.validate().size()).is_equal(1)


func test_content_validator_catches_bad_entry() -> void:
	var i := _inter([_pair(&"a", &"a", &"x/A", &"x/B")])
	var problems := ContentValidator.validate([i])
	assert_that(problems.size()).is_greater(0)


func test_registry_loads_the_interactions_file() -> void:
	var reg := ContentRegistry.new()
	reg.load_all()
	assert_that(reg.animation_interactions()).is_not_null()
	assert_that(reg.animation_interactions().validate().size()).is_equal(0)

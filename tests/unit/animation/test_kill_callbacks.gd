extends GdUnitTestSuite
## Kill callbacks (spec 06 part C piece 4): resolver, validation, validator, registry.


func _cb(killer: StringName, victim: StringName, move: StringName, clip: StringName) -> KillCallback:
	var c := KillCallback.new()
	c.killer = killer
	c.victim = victim
	c.move_id = move
	c.clip = clip
	return c


func _inter(cbs: Array) -> AnimationInteractions:
	var i := AnimationInteractions.new()
	i.kill_callbacks.assign(cbs)
	return i


func test_killer_match_and_no_match() -> void:
	var i := _inter([_cb(&"a", &"", &"", &"x/Win")])
	assert_that(AnimationResolver.kill_callback_clip(i, &"a", &"v", &"m")).is_equal(&"x/Win")
	assert_that(AnimationResolver.kill_callback_clip(i, &"b", &"v", &"m")).is_equal(&"")
	assert_that(AnimationResolver.kill_callback_clip(null, &"a", &"v", &"m")).is_equal(&"")


func test_victim_and_move_filters_first_match_wins() -> void:
	var i := _inter([_cb(&"a", &"boss", &"", &"x/Boss"), _cb(&"a", &"", &"finisher", &"x/Fin"), _cb(&"a", &"", &"", &"x/Any")])
	assert_that(AnimationResolver.kill_callback_clip(i, &"a", &"boss", &"m")).is_equal(&"x/Boss")
	assert_that(AnimationResolver.kill_callback_clip(i, &"a", &"imp", &"finisher")).is_equal(&"x/Fin")
	assert_that(AnimationResolver.kill_callback_clip(i, &"a", &"imp", &"m")).is_equal(&"x/Any")


func test_validate_finds_bad_entries() -> void:
	assert_that(_cb(&"a", &"", &"", &"x/Win").validate().size()).is_equal(0)
	assert_that(_cb(&"", &"", &"", &"x/Win").validate().size()).is_greater(0)
	assert_that(_cb(&"a", &"", &"", &"Win").validate().size()).is_greater(0)
	assert_that(_inter([_cb(&"", &"", &"", &"x/Win")]).validate().size()).is_greater(0)


func test_content_validator_catches_bad_entry() -> void:
	assert_that(ContentValidator.validate([_inter([_cb(&"nobody_here", &"", &"", &"x/Win")])]).size()).is_greater(0)


func test_registry_loads_a_file_with_a_callback() -> void:
	var i := _inter([_cb(&"a", &"", &"", &"x/Win")])
	var path := "user://test_interactions.tres"
	assert_that(ResourceSaver.save(i, path)).is_equal(OK)
	var loaded := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as AnimationInteractions
	assert_that(loaded.kill_callbacks.size()).is_equal(1)
	assert_that(loaded.kill_callbacks[0].clip).is_equal(&"x/Win")
	var reg := ContentRegistry.new()
	reg.load_all()
	assert_that(reg.animation_interactions().validate().size()).is_equal(0)

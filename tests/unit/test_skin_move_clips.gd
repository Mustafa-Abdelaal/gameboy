extends GdUnitTestSuite
## Which clip a skin plays for a move and hit (SkinData.move_clip).


func _skin() -> SkinData:
	var skin := SkinData.new()
	skin.move_anims = {
		&"m_one": [&"lib/Slash"],
		&"m_two": [&"lib/Heavy", &"lib/Headshot"],
	}
	return skin


func test_hit_index_picks_the_clip_and_the_last_one_repeats() -> void:
	var skin := _skin()
	assert_str(skin.move_clip(&"m_two", 0)).is_equal("lib/Heavy")
	assert_str(skin.move_clip(&"m_two", 1)).is_equal("lib/Headshot")
	assert_str(skin.move_clip(&"m_two", 5)).is_equal("lib/Headshot")
	assert_str(skin.move_clip(&"m_one", 3)).is_equal("lib/Slash")


func test_unknown_move_has_no_own_clip() -> void:
	assert_str(_skin().move_clip(&"other", 0)).is_empty()


func test_slash_in_clip_name_is_found_by_animation_player() -> void:
	var lib := AnimationLibrary.new()
	lib.add_animation(&"Slash", Animation.new())
	var player: AnimationPlayer = auto_free(AnimationPlayer.new())
	player.add_animation_library(&"custom", lib)
	assert_bool(player.has_animation(&"custom/Slash")).is_true()

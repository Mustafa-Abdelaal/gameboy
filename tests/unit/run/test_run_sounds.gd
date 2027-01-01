extends GdUnitTestSuite
## The run screens' moments each have a real sound: an entry in the audio map whose file exists.


func test_run_moments_have_sounds() -> void:
	var map := AudioMap.load_all()
	var cfg := Content.registry.hub_presentation()
	# The run has no rest stop yet, so run_rest has its entry and nothing plays it.
	var keys: Array[StringName] = [cfg.level_up_sound, cfg.reward_sound, cfg.arrive_sound, &"run_rest", cfg.over_won_sound, cfg.over_lost_sound]
	assert_array(keys).is_equal([&"level_up", &"run_reward", &"map_arrive", &"run_rest", &"run_won", &"run_lost"])
	for key in keys:
		var entry := map.entry(key)
		assert_object(entry).override_failure_message("missing %s" % key).is_not_null()
		assert_bool(FileAccess.file_exists(entry.path)).override_failure_message("%s: %s" % [key, entry.path]).is_true()

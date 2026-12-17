extends GdUnitTestSuite


func test_best_result_rule() -> void:
	assert_bool(SaveStore.is_better(1, 0, -1, 0)).is_true()
	assert_bool(SaveStore.is_better(3, 1, 2, 9)).is_true()
	assert_bool(SaveStore.is_better(2, 5, 2, 4)).is_true()
	assert_bool(SaveStore.is_better(2, 4, 2, 4)).is_false()
	assert_bool(SaveStore.is_better(1, 99, 2, 0)).is_false()


func test_record_uses_temp_file() -> void:
	SaveStore.path_override = "user://test_save_tmp.cfg"
	DirAccess.remove_absolute(SaveStore.path_override)
	assert_bool(SaveStore.record(2, 5)).is_true()
	assert_bool(SaveStore.record(2, 5)).is_false()
	SaveStore.save_squad(PackedStringArray(["a", "b"]))
	assert_int(SaveStore.load_best()["waves_cleared"]).is_equal(2)
	assert_int(SaveStore.load_squad().size()).is_equal(2)
	DirAccess.remove_absolute(SaveStore.path_override)
	SaveStore.path_override = ""


func test_flashes_are_on_until_switched_off_and_the_switch_survives_other_settings() -> void:
	SaveStore.path_override = "user://test_save_flashes.cfg"
	DirAccess.remove_absolute(SaveStore.path_override)
	SaveStore._flashes.clear()
	assert_bool(SaveStore.flashes_on()).is_true()
	SaveStore.save_flashes(false)
	SaveStore.save_settings(true, Vector2i(1280, 720))
	SaveStore._flashes.clear()  # as after a game restart
	assert_bool(SaveStore.flashes_on()).is_false()
	assert_bool(SaveStore.load_settings()["fullscreen"]).is_true()
	DirAccess.remove_absolute(SaveStore.path_override)
	SaveStore._flashes.clear()
	SaveStore.path_override = ""

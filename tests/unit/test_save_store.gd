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

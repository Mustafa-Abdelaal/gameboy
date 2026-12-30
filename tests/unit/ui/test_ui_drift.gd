extends GdUnitTestSuite
## The change between the screens of the menu place: the newest request wins, the mouse waits.

const FRAMES := 240  # tune-ok: more than any change takes


func after_test() -> void:
	UiDrift.cancel(get_tree())
	MenuPlace.rest_in(get_tree())


func _screen() -> Control:
	var screen: Control = auto_free(Control.new())
	add_child(screen)
	return screen


func test_two_fast_changes_run_only_the_newest_and_block_until_changed() -> void:
	var ran: Array[String] = []
	var old := _screen()
	var next: Node = auto_free(Node.new())
	get_tree().root.add_child(next)
	var before := get_tree().current_scene
	UiDrift.run(get_tree(), old, func() -> void: ran.append("first"))
	var drift := UiDrift.run(get_tree(), old, func() -> void: ran.append("second"))
	for i in FRAMES:
		if not ran.is_empty():
			break
		assert_bool(drift.is_blocking()).is_true()
		await get_tree().process_frame
	assert_array(ran).contains_exactly(["second"])
	get_tree().current_scene = next  # the scene is changed
	for i in FRAMES:
		if not drift.is_processing():
			break
		await get_tree().process_frame
	assert_bool(drift.is_blocking()).is_false()
	assert_float(old.modulate.a).is_equal(0.0)
	get_tree().current_scene = before


func test_cancel_gives_the_old_screen_back() -> void:
	var ran: Array[String] = []
	var old := _screen()
	var drift := UiDrift.run(get_tree(), old, func() -> void: ran.append("first"))
	await get_tree().process_frame
	UiDrift.cancel(get_tree())
	assert_bool(drift.is_blocking()).is_false()
	assert_float(old.modulate.a).is_equal(1.0)
	assert_array(ran).is_empty()

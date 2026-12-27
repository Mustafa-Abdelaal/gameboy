extends GdUnitTestSuite
## The shared menu pieces: the traveling highlight bar, the sweep between screens and the closer hero view.

const SCENE := "res://game/main/main_menu.tscn"
const SAVE := "user://test_menu_feel_tmp.cfg"
const FRAMES := 240  # tune-ok: more than any menu movement takes


func before_test() -> void:
	SaveStore.path_override = SAVE
	DirAccess.remove_absolute(SAVE)


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""


func _open() -> Control:
	var menu: Control = load(SCENE).instantiate()
	add_child(menu)
	auto_free(menu)
	return menu


func _wait_until(done: Callable) -> void:
	for i in FRAMES:
		if done.call():
			return
		await get_tree().process_frame


func test_the_bar_goes_to_the_focused_entry_and_colors_only_that_one() -> void:
	var menu := _open()
	var bar: UiHighlight = menu.get_node("%Highlight")
	var start: Button = menu.get_node("%StartButton")
	var options: Button = menu.get_node("%OptionsButton")
	assert_object(bar.chosen()).is_same(start)
	options.grab_focus()
	assert_object(bar.chosen()).is_same(options)
	assert_bool(options.has_theme_color_override("font_color")).is_true()
	assert_bool(start.has_theme_color_override("font_color")).is_false()
	await get_tree().process_frame
	await _wait_until(func() -> bool: return bar._travel >= 1.0)
	await get_tree().process_frame
	assert_float(bar._edges.x).is_equal_approx(options.get_global_rect().position.y, 1.0)
	assert_float(bar._edges.y).is_equal_approx(options.get_global_rect().end.y, 1.0)


func test_the_mouse_area_of_an_entry_does_not_move_with_its_lettering() -> void:
	var menu := _open()
	var start: Button = menu.get_node("%StartButton")
	assert_bool(start.offset_transform_visual_only).is_true()


func test_the_whole_screen_answers_the_highlight() -> void:
	var menu := _open()
	(menu.get_node("%GalleryButton") as Button).grab_focus()
	var ghost: GhostWord = menu.get_node("%GhostWord")
	await _wait_until(func() -> bool: return ghost.word == "COLLECTION")
	assert_str(ghost.word).is_equal("COLLECTION")


func test_two_fast_changes_of_screen_run_only_the_newest() -> void:
	var ran: Array[String] = []
	UiWipe.run(get_tree(), func() -> void: ran.append("first"))
	var wipe := UiWipe.run(get_tree(), func() -> void: ran.append("second"))
	assert_bool(wipe.is_blocking()).is_true()
	await _wait_until(func() -> bool: return not wipe.is_processing())
	assert_array(ran).contains_exactly(["second"])
	assert_bool(wipe.is_blocking()).is_false()


func test_a_new_change_may_start_while_the_sheet_leaves() -> void:
	var ran: Array[String] = []
	var wipe := UiWipe.run(get_tree(), func() -> void: ran.append("first"))
	await _wait_until(func() -> bool: return not ran.is_empty() and not wipe.is_blocking())
	UiWipe.run(get_tree(), func() -> void: ran.append("second"))
	await _wait_until(func() -> bool: return not wipe.is_processing())
	assert_array(ran).contains_exactly(["first", "second"])


func test_only_the_main_menu_asks_for_the_closer_hero() -> void:
	SaveStore.save_squad(PackedStringArray(["welt"]))
	var view: HeroView = _open().get_node("%LeaderSlot/Leader")
	assert_float(view.closeness).is_greater(1.0)
	assert_float((auto_free(HeroView.new()) as HeroView).closeness).is_equal(1.0)


func _pointer_enters(button: Button, relative: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.relative = relative
	button.mouse_entered.emit()
	button.gui_input.emit(motion)


func test_a_resting_pointer_does_not_steal_the_highlight() -> void:
	var menu := _open()
	var bar: UiHighlight = menu.get_node("%Highlight")
	var options: Button = menu.get_node("%OptionsButton")
	_pointer_enters(options, Vector2.ZERO)
	assert_object(bar.chosen()).is_same(menu.get_node("%StartButton"))
	_pointer_enters(options, Vector2.DOWN)
	assert_object(bar.chosen()).is_same(options)


func test_the_list_goes_round() -> void:
	var menu := _open()
	var start: Button = menu.get_node("%StartButton")
	var last := start.find_valid_focus_neighbor(SIDE_TOP) as Button
	assert_object(last).is_not_null()
	assert_object(last.get_parent()).is_same(start.get_parent())
	assert_object(last.find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(start)

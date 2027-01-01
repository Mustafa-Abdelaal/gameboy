extends GdUnitTestSuite
## Options has a tab per subject, opens with a setting chosen (not Close), and remembers the tab. The pause
## menu shows the squad, and pausing turns the music down.

const OPTIONS_SCENE := "res://game/main/options.tscn"
const SCRIPT := preload("res://game/main/options.gd")


func before_test() -> void:
	SCRIPT.last_tab = 0


func after_test() -> void:
	SCRIPT.last_tab = 0


func _open() -> Control:
	var options: Control = auto_free(load(OPTIONS_SCENE).instantiate())
	add_child(options)
	return options


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	get_viewport().push_input(event)


func _pad(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	get_viewport().push_input(event)


func _chosen() -> String:
	var focus := get_viewport().gui_get_focus_owner()
	return String(focus.name) if focus != null else ""


func test_the_first_setting_is_chosen_on_opening() -> void:
	_open()
	assert_str(_chosen()).is_equal("FullscreenCheck")


func test_keys_shoulder_buttons_and_clicks_change_the_tab() -> void:
	var options := _open()
	_key(KEY_E)
	assert_str(_chosen()).is_equal("MasterSlider")
	_pad(JOY_BUTTON_RIGHT_SHOULDER)
	assert_str(_chosen()).is_equal("SubtitlesCheck")
	_key(KEY_E)
	assert_str(_chosen()).is_equal("CloseButton")  # the list of controls has no setting
	_key(KEY_E)  # round to the first
	assert_str(_chosen()).is_equal("FullscreenCheck")
	_pad(JOY_BUTTON_LEFT_SHOULDER)
	_key(KEY_Q)
	assert_str(_chosen()).is_equal("SubtitlesCheck")
	(options.find_child("Tab1", true, false) as Button).pressed.emit()
	assert_str(_chosen()).is_equal("MasterSlider")
	await get_tree().create_timer(0.5).timeout
	var pages: Control = options.get_node("%Pages")
	for i in pages.get_child_count():
		assert_bool((pages.get_child(i) as Control).visible).is_equal(i == 1)


func test_it_opens_on_the_tab_used_last() -> void:
	var options := _open()
	_key(KEY_E)
	options.close()
	await get_tree().process_frame
	_open()
	assert_str(_chosen()).is_equal("MasterSlider")


func test_every_setting_has_its_line() -> void:
	var options := _open()
	var config := Content.registry.options()
	for list: Array in options._settings:
		for control: Control in list:
			assert_bool(config.explain.has(String(control.name))).override_failure_message(control.name).is_true()


## Opened over a screen that dresses its new buttons, as the pause menu does.
func test_every_row_has_the_same_edges_and_none_grows_when_chosen() -> void:
	var screen: Control = auto_free(Control.new())
	add_child(screen)
	UiTheme.apply(screen, false)
	var options: Control = load(OPTIONS_SCENE).instantiate()
	screen.add_child(options)
	var config := Content.registry.options()
	for tab in options._settings.size():
		options.show_tab(tab, 1)
		var bottom := -INF
		for control: Control in options._settings[tab]:
			control.grab_focus()
			await get_tree().create_timer(0.4).timeout
			var row: Rect2 = options._highlight._boxes[control].get_global_transform() * Rect2(Vector2.ZERO, options._highlight._boxes[control].size)
			assert_float(row.size.x).override_failure_message(control.name).is_equal_approx(config.row_width, 0.5)
			assert_float(row.get_center().x).is_equal_approx(options.size.x / 2.0, 1.0)
			assert_float(row.position.y).is_greater_equal(bottom + config.row_gap - 0.5)
			bottom = row.end.y
			if control is CheckBox:  # nothing but the name between the two margins: it starts where the others do
				var words: float = control.get_theme_font("font").get_string_size(control.text, HORIZONTAL_ALIGNMENT_LEFT, -1, config.name_size).x
				assert_float(control.get_minimum_size().x).is_equal_approx(words + config.row_inset * 2.0, 1.5)


func test_the_pause_squad_greys_the_fallen_and_names_the_wave() -> void:
	var heroes: Array = []
	for res in Content.registry.all_of(&"CharacterData").slice(0, 4):
		heroes.append(Combatant.from_character(res as CharacterData, heroes.size()))
	(heroes[1] as Combatant).hp = 0
	var squad: PauseSquad = auto_free(PauseSquad.new())
	add_child(squad)
	squad.show_squad(heroes, "Wave 1 of 2")
	assert_str(squad.wave_label.text).is_equal("Wave 1 of 2")
	assert_int(squad.columns.size()).is_equal(4)
	assert_object((squad.columns[1].get_node("Portrait") as CanvasItem).material).is_not_null()
	assert_object((squad.columns[0].get_node("Portrait") as CanvasItem).material).is_null()
	squad.show_squad(heroes, "")
	assert_object(squad.wave_label).is_null()


func test_pause_turns_the_music_down_and_resume_brings_it_back() -> void:
	var hub := AudioHub.get_hub(get_tree())
	await get_tree().create_timer(1.0).timeout
	var bus := AudioServer.get_bus_index(&"Music")
	var before := AudioServer.get_bus_volume_db(bus)
	hub.set_paused(true)
	await get_tree().create_timer(0.6).timeout
	assert_float(before - AudioServer.get_bus_volume_db(bus)).is_greater_equal(8.0)
	assert_bool(AudioServer.is_bus_effect_enabled(bus, AudioHub._wall_index(bus))).is_true()
	hub.set_paused(false)
	var since := Time.get_ticks_msec()  # the hub fades by the real clock, so the test waits by it too
	while AudioServer.is_bus_effect_enabled(bus, AudioHub._wall_index(bus)) and Time.get_ticks_msec() - since < 1500:
		await get_tree().process_frame
	assert_int(Time.get_ticks_msec() - since).is_less(900)
	assert_float(AudioServer.get_bus_volume_db(bus)).is_equal_approx(before, 0.1)
	assert_bool(AudioServer.is_bus_effect_enabled(bus, AudioHub._wall_index(bus))).is_false()


func test_the_greyed_window_size_says_why() -> void:
	SaveStore.path_override = "user://test_options_tabs_tmp.cfg"
	var options := _open()
	var full := options.find_child("FullscreenCheck", true, false) as CheckBox
	var sizes := options.get_node("%SizeOption") as OptionButton
	var explain := Content.registry.options().explain
	full.button_pressed = true
	sizes.grab_focus()
	assert_bool(sizes.disabled).is_true()
	assert_str(options._explain.text).is_equal("Turn off full screen to change the size.")
	full.grab_focus()
	sizes.mouse_entered.emit()  # the mouse gives a greyed row no highlight, so pointing at it has to do
	assert_str(options._explain.text).is_equal(explain["SizeOptionFullScreen"])
	full.button_pressed = false
	full.grab_focus()
	sizes.grab_focus()
	assert_str(options._explain.text).is_equal(explain["SizeOption"])
	DirAccess.remove_absolute(SaveStore.path_override)
	SaveStore.path_override = ""

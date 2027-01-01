extends GdUnitTestSuite
## Menus work with a gamepad alone: A confirms, B goes back, one press does one thing in a battle. The
## main menu's battle choice, pause's Give up and Restart questions, and the Options controls list.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const MENU_SCENE := "res://game/main/main_menu.tscn"
const OPTIONS_SCENE := "res://game/main/options.tscn"
const SAVE := "user://test_menu_controls_tmp.cfg"
const TIMEOUT_MS := 30000  # tune-ok


func before_test() -> void:
	SaveStore.path_override = SAVE


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	get_tree().root.scaling_3d_scale = 1.0
	RunSetup.fixed_encounter = &""
	RunSetup.picked_squad = false
	RunSetup.squad = [] as Array[CharacterData]
	RunSetup.back_row = [] as Array[CharacterData]
	RunSetup.support = [] as Array[CharacterData]
	RunSession.clear()
	get_tree().paused = false
	Engine.time_scale = 1.0


func _pad(node: Node, index: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = down
		node.get_viewport().push_input(event)


func _key_press(node: Node, code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		node.get_viewport().push_input(event)


func _pad_event(index: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = true
	return event


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _focus_text() -> String:
	return (_focus() as Button).text if _focus() is Button else ""


func _add(path: String) -> Node:
	var screen: Node = load(path).instantiate()
	add_child(screen)
	auto_free(screen)
	return screen


func _wait_for_choice(battle: Node3D) -> void:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while not battle._choosing and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	assert_bool(battle._choosing).override_failure_message("the player never got a turn").is_true()


func _battle() -> Node3D:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	await _wait_for_choice(battle)
	return battle


func test_confirm_and_back_have_gamepad_buttons_no_battle_move_shares() -> void:
	ControlsTable.sections()  # registers the battle's own actions
	assert_bool(InputMap.event_is_action(_pad_event(JOY_BUTTON_A), &"ui_accept")).is_true()
	assert_bool(InputMap.event_is_action(_pad_event(JOY_BUTTON_B), &"ui_cancel")).is_true()
	for action in InputMap.get_actions():
		if String(action).begins_with("battle_"):
			for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START]:
				assert_bool(InputMap.event_is_action(_pad_event(button), action)) \
						.override_failure_message("%s shares a menu button" % action).is_false()


func test_one_gamepad_press_does_one_thing_in_a_battle() -> void:
	var battle: Node3D = await _battle()
	var basic: MoveData = battle._selected_skill
	var turn: int = battle.sim.turn_number
	_pad(battle, JOY_BUTTON_Y)  # the second move
	assert_int(battle._selected_skill.kind).is_equal(MoveData.Kind.LIGHT)
	_pad(battle, JOY_BUTTON_B)  # takes it back, and nothing else
	assert_object(battle._selected_skill).is_same(basic)
	assert_bool(battle._pause_menu.visible).is_false()
	_pad(battle, JOY_BUTTON_B)
	assert_bool(battle._pause_menu.visible).is_true()
	_pad(battle, JOY_BUTTON_B)
	assert_bool(battle._pause_menu.visible).is_false()
	_pad(battle, JOY_BUTTON_START)
	assert_bool(battle._pause_menu.visible).is_true()
	_pad(battle, JOY_BUTTON_START)
	assert_bool(battle._pause_menu.visible).is_false()
	assert_int(battle.sim.turn_number).is_equal(turn)
	_pad(battle, JOY_BUTTON_A)  # uses the chosen move once
	assert_bool(battle._choosing).is_false()
	assert_int(battle.sim.turn_number).is_less_equal(turn + 1)


func test_give_up_and_restart_ask_first() -> void:
	var battle: Node3D = await _battle()
	var menu: Control = battle._pause_menu
	_pad(battle, JOY_BUTTON_START)
	assert_str(_focus_text()).is_equal("Resume")
	(menu.get_node("%GiveUpButton") as Button).pressed.emit()
	assert_str(_focus_text()).is_equal("No")
	_pad(battle, JOY_BUTTON_A)
	assert_bool(menu.visible).is_true()
	assert_str(_focus_text()).is_equal("Give up")
	assert_bool(battle.is_end_screen_visible()).is_false()
	(menu.get_node("%GiveUpButton") as Button).pressed.emit()
	_pad(battle, JOY_BUTTON_B)  # B is No as well
	assert_bool(menu.visible).is_true()

	var old_sim: BattleSim = battle.sim
	var restart: Button = menu.get_node("%PauseRestartButton")
	restart.grab_focus()
	_pad(battle, JOY_BUTTON_A)
	assert_str(_focus_text()).is_equal("No")
	assert_array(menu.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)) \
			.contains([menu.RESTART_QUESTION])
	_pad(battle, JOY_BUTTON_A)  # No
	assert_bool(menu.visible).is_true()
	assert_object(_focus()).is_same(restart)
	assert_object(battle.sim).is_same(old_sim)
	restart.pressed.emit()
	_pad(battle, JOY_BUTTON_B)  # B is No as well
	assert_bool(menu.visible).is_true()
	assert_object(_focus()).is_same(restart)
	assert_object(battle.sim).is_same(old_sim)
	restart.pressed.emit()
	_key_press(battle, KEY_ESCAPE)  # and Escape
	assert_bool(menu.visible).is_true()
	assert_object(_focus()).is_same(restart)
	assert_object(battle.sim).is_same(old_sim)
	restart.pressed.emit()
	_pad(battle, JOY_BUTTON_DPAD_DOWN)
	_pad(battle, JOY_BUTTON_A)  # Yes
	assert_bool(menu.visible).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_object(battle.sim).is_not_same(old_sim)

	await _wait_for_choice(battle)
	_pad(battle, JOY_BUTTON_START)
	(menu.get_node("%GiveUpButton") as Button).pressed.emit()
	_pad(battle, JOY_BUTTON_DPAD_DOWN)
	_pad(battle, JOY_BUTTON_A)
	assert_bool(menu.visible).is_false()
	assert_bool(battle.is_end_screen_visible()).is_true()


func test_battle_asks_which_one_and_remembers() -> void:
	var menu := _add(MENU_SCENE)
	var opened: Array = []
	menu._fade_to = func(path: String) -> void: opened.append(path)
	var battle_button: Button = menu.get_node("%StartButton")
	assert_str(battle_button.text).is_equal("Battle")

	battle_button.pressed.emit()
	assert_str(_focus_text()).contains("Golden")  # the first time
	_pad(menu, JOY_BUTTON_B)
	assert_object(_focus()).is_same(battle_button)
	assert_array(opened).is_empty()

	battle_button.pressed.emit()
	_pad(menu, JOY_BUTTON_DPAD_RIGHT)  # the two cards stand side by side
	_pad(menu, JOY_BUTTON_A)
	assert_str(String(RunSetup.fixed_encounter)).is_equal("")
	assert_bool(RunSetup.picked_squad).is_true()
	assert_array(opened).contains_exactly([menu.TEAM_SELECT_SCENE])

	battle_button.pressed.emit()
	assert_str(_focus_text()).contains("Endless")  # remembered
	_pad(menu, JOY_BUTTON_DPAD_LEFT)
	_pad(menu, JOY_BUTTON_A)
	assert_str(String(RunSetup.fixed_encounter)).is_equal("golden")
	assert_array(opened).contains_exactly([menu.TEAM_SELECT_SCENE, menu.TEAM_SELECT_SCENE])


func test_golden_battle_plays_the_picked_squad_and_retry_keeps_it() -> void:
	var golden: EncounterData = Content.registry.encounter(&"golden")
	var own: Array = golden.party.map(func(c: CharacterData) -> StringName: return c.id)
	var picked: Array[CharacterData] = []
	for id: StringName in Content.registry.ids_of(&"CharacterData"):
		if not id in own and picked.size() < own.size():
			picked.append(Content.registry.character(id))
	RunSetup.choose_battle(true)
	RunSetup.squad = picked
	var ids: Array = picked.map(func(c: CharacterData) -> StringName: return c.id)

	var battle: Node3D = await _battle()
	var heroes := func() -> Array:
		return battle.run.squad.map(func(u: Combatant) -> StringName: return u.data.id)
	assert_array(heroes.call()).contains_exactly(ids)
	assert_int(battle.run.encounter.wave_count()).is_equal(2)
	assert_bool(battle.run.is_boss_wave(2)).is_true()
	battle.restart()  # what Retry and Play again do
	await _wait_for_choice(battle)
	assert_array(heroes.call()).contains_exactly(ids)


func test_golden_flag_keeps_the_fixed_squad() -> void:
	var golden: EncounterData = Content.registry.encounter(&"golden")
	RunSetup.squad = [Content.registry.character(&"kiana")] as Array[CharacterData]
	RunSetup.fixed_encounter = &"golden"  # all that `--golden`, the capture tools and the benches set
	var run := EndlessRun.new(Content.registry.endless(), Content.registry.balance(), [], 1, golden)
	assert_array(run.squad.map(func(u: Combatant) -> String: return String(u.data.id))) \
			.contains_exactly(["alice", "archer", "welt", "madara"])


func test_quit_asks_and_developer_tools_stay_hidden() -> void:
	AnimationMapStore.set_developer_mode(false)  # on by default when running from the project
	var menu := _add(MENU_SCENE)
	for part: String in ["%AnimationsButton", "%DeveloperHeading"]:
		assert_bool((menu.get_node(part) as Control).is_visible_in_tree()).is_false()
	(menu.get_node("%QuitButton") as Button).grab_focus()  # as when a player presses it
	(menu.get_node("%QuitButton") as Button).pressed.emit()
	assert_str(_focus_text()).is_equal("Cancel")
	_pad(menu, JOY_BUTTON_A)
	assert_object(_focus()).is_same(menu.get_node("%QuitButton"))


func test_options_list_the_controls_show_numbers_and_reset() -> void:
	var options := _add(OPTIONS_SCENE)
	assert_object(_focus()).is_not_null()
	var texts: Array = options.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_array(texts).contains(["Basic attack", "Swap with the back row", "A", "B", "Menu"])
	assert_bool(texts.any(func(t: String) -> bool: return t.contains("F9"))).is_false()
	var defaults := Content.registry.options()
	var slider: HSlider = options._sliders[1]
	slider.value = 0.0
	assert_array(options.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)) \
			.contains(["0 %"])
	(options.get_node("%FlashesCheck") as CheckBox).button_pressed = false
	(options.get_node("%ResetButton") as Button).pressed.emit()
	assert_float(slider.value).is_equal_approx(defaults.default_music_volume, slider.step)
	assert_bool(SaveStore.flashes_on()).is_true()


func test_sharper_picture_switch_works_at_once_and_is_remembered() -> void:
	var sharp := Content.registry.options().sharp_picture_scale
	assert_float(sharp).is_greater(1.0)
	var options := _add(OPTIONS_SCENE)
	var box: CheckBox = options.get_node("%SharpCheck")
	assert_bool(box.button_pressed).is_true()
	box.button_pressed = false
	assert_float(get_tree().root.scaling_3d_scale).is_equal(1.0)
	box.button_pressed = true
	assert_float(get_tree().root.scaling_3d_scale).is_equal_approx(sharp, 0.001)
	box.button_pressed = false
	options.close()

	assert_bool((_add(OPTIONS_SCENE).get_node("%SharpCheck") as CheckBox).button_pressed).is_false()
	get_tree().root.scaling_3d_scale = sharp
	WindowFit.apply_sharp_at_start(get_tree().root, [])  # the next start of the game
	assert_float(get_tree().root.scaling_3d_scale).is_equal(1.0)


func test_an_older_save_file_gets_the_sharper_picture_and_films_do_not() -> void:
	var old := ConfigFile.new()
	old.set_value("settings", "flashes", false)
	old.save(SAVE)
	WindowFit.apply_sharp_at_start(get_tree().root, ["--capture"])
	assert_float(get_tree().root.scaling_3d_scale).is_equal(1.0)
	WindowFit.apply_sharp_at_start(get_tree().root, [])
	assert_float(get_tree().root.scaling_3d_scale) \
			.is_equal_approx(Content.registry.options().sharp_picture_scale, 0.001)

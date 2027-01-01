extends GdUnitTestSuite
## Every menu works with the keyboard alone and with the gamepad alone: the highlight is never lost or
## hidden while the direction keys wander, back always leads out, and a press moves what was pressed.

const MENU_SCENE := "res://game/main/main_menu.tscn"
const TEAM_SCENE := "res://game/main/team_select.tscn"
const GALLERY_SCENE := "res://game/gallery/gallery.tscn"
const BATTLE_SCENE := "res://game/battle/battle.tscn"
const SAVE := "user://test_focus_walk_tmp.cfg"
const TIMEOUT_MS := 30000  # tune-ok
## One round of the wander: far enough each way to hit every edge.
const WANDER := "DDDDDDRRRRRRUUUUUULLLLLLDRDRDRULULULDLDLURURDDLLUURR"
const KEYS := {"U": KEY_UP, "D": KEY_DOWN, "L": KEY_LEFT, "R": KEY_RIGHT, "A": KEY_ENTER, "B": KEY_ESCAPE}
const BUTTONS := {"U": JOY_BUTTON_DPAD_UP, "D": JOY_BUTTON_DPAD_DOWN, "L": JOY_BUTTON_DPAD_LEFT,
		"R": JOY_BUTTON_DPAD_RIGHT, "A": JOY_BUTTON_A, "B": JOY_BUTTON_B}

var _pad_only := false
var _went: Array = []


func before_test() -> void:
	SaveStore.path_override = SAVE
	_went.clear()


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
	RunSession.profile = null
	RunSession.pending_difficulty = &"short"
	get_tree().paused = false
	Engine.time_scale = 1.0


func _send(event: InputEvent) -> void:
	for down: bool in [true, false]:
		var sent := event.duplicate()
		sent.set("pressed", down)
		get_viewport().push_input(sent)


func _press(what: String) -> void:
	if _pad_only:
		_button(BUTTONS[what])
		return
	_key(KEYS[what])


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	_send(event)


func _button(index: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	_send(event)


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _frames(count := 2) -> void:
	for i in count:
		await get_tree().process_frame


func _add(path: String) -> Node:
	var screen: Node = load(path).instantiate()
	add_child(screen)
	auto_free(screen)
	return screen


## Wanders with the direction keys: after every press something in `scope` is highlighted and on screen.
func _wander(scope: Node, where: String) -> int:
	var seen := {}
	for step in WANDER.length():
		_press(WANDER[step])
		var focus := _focus()
		var fine := focus != null and focus.is_visible_in_tree() and (scope == focus or scope.is_ancestor_of(focus))
		assert_bool(fine).override_failure_message("%s: highlight lost at step %d (%s), now on %s" % [
				where, step, WANDER[step], focus.get_path() if focus != null else "nothing"]).is_true()
		if not fine:
			break
		seen[focus] = true
	return seen.size()


func _find(root: Node, type_name: String) -> Node:
	var found := root.find_children("*", type_name, true, false)
	return found[0] if not found.is_empty() else null


func _walk_main_menu() -> void:
	var menu := _add(MENU_SCENE)
	await _frames()
	assert_int(_wander(menu, "main menu")).is_greater(3)
	# the Battle question: back closes it and the highlight returns to Battle
	var start: Button = menu.get_node("%StartButton")
	start.grab_focus()
	_press("A")
	await _frames()
	var box := menu.get_node("ChoiceBox")
	_wander(box, "which battle")
	_press("B")
	await _frames()
	assert_bool(start.has_focus()).override_failure_message("back from the battle question").is_true()
	# Options from the menu
	var options_button: Button = menu.get_node("%OptionsButton")
	options_button.grab_focus()
	_press("A")
	await _frames()
	var options := menu.get_child(menu.get_child_count() - 1)
	assert_int(_wander(options, "options")).is_greater(3)
	_press("B")
	await _frames()
	assert_bool(options_button.has_focus()).override_failure_message("back from options").is_true()
	# a highlight that got lost comes back on the next press
	options_button.release_focus()
	_press("D")
	assert_object(_focus()).is_same(options_button)


func _walk_team_select() -> void:
	var screen := _add(TEAM_SCENE)
	screen._cut_to = func(path: String) -> void: _went.append(path)
	screen._fade_to = func(path: String) -> void: _went.append(path)
	await _frames()
	assert_int(_wander(screen, "team select")).is_greater(5)
	# a full squad opens the line-up: choosing a hero there leads to the pick view
	if screen._lined_up:
		screen._line_up.spots()[0].grab_focus()
		_press("A")
		await _frames()
		assert_bool(screen._lined_up).is_false()
		assert_int(_wander(screen, "team select pick view")).is_greater(5)
	# the details panel and back
	if _pad_only:
		_button(JOY_BUTTON_BACK)
	else:
		_key(KEY_TAB)
	await _frames()
	var details: Control = screen._info.details()
	assert_object(details).is_not_null()
	if details != null:
		_wander(details, "team select details")
		_press("B")
		await _frames()
		assert_object(screen._info.details()).is_null()
		assert_object(_focus()).is_not_null()
	_press("B")
	assert_array(_went).is_equal([screen.MENU_SCENE])
	screen.queue_free()
	_went.clear()


func _walk_gallery() -> void:
	var screen := _add(GALLERY_SCENE)
	screen._fade_to = func(path: String) -> void: _went.append(path)
	await _frames()
	assert_int(_wander(screen, "collection")).is_greater(5)
	screen._weapons_tab.grab_focus()
	_press("A")
	await _frames()
	_wander(screen, "collection weapons")
	screen._characters_tab.grab_focus()
	_press("A")
	await _frames()
	_wander(screen, "collection heroes again")
	_press("B")
	assert_int(_went.size()).is_equal(1)
	screen.queue_free()
	_went.clear()


func _walk_battle_overlays() -> void:
	var registry := Content.registry
	var heroes: Array[CharacterData] = []
	var ids := registry.ids_of(&"CharacterData")
	ids.sort()
	for id in ids:
		heroes.append(registry.character(id))
	RunSetup.choose_battle(false)  # endless waves: they offer rewards and have a back row
	RunSetup.picked_squad = true
	RunSetup.squad = heroes.slice(0, 4)
	RunSetup.back_row = heroes.slice(4, 6)
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while not battle._choosing and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	assert_bool(battle._choosing).is_true()

	# pause and what opens from it
	if _pad_only:
		_button(JOY_BUTTON_START)
	else:
		_press("B")
	await _frames()
	var pause: Control = battle.get_node("%PauseMenu")
	assert_bool(pause.visible).is_true()
	assert_int(_wander(pause, "pause")).is_greater(2)
	for entry: String in ["_controls", "_options"]:
		var button: Button = pause.get(entry)
		button.grab_focus()
		_press("A")
		await _frames()
		var over := pause.get_child(pause.get_child_count() - 1)
		_wander(over, "pause " + entry)
		_press("B")
		await _frames()
		assert_bool(button.has_focus()).override_failure_message("back from pause " + entry).is_true()
		assert_bool(pause.visible).is_true()
	_press("B")
	await _frames()
	assert_bool(pause.visible).is_false()

	# wave reward: pause over it and back, the highlight is still on a card
	battle._show_rewards()
	await _frames()
	var cards: Node = battle._cards_box
	assert_int(_wander(cards, "wave reward")).is_greater(1)
	var card := _focus()
	_press("B")
	await _frames()
	assert_bool(pause.visible).is_true()
	_press("B")
	await _frames()
	assert_object(_focus()).override_failure_message("pause lost the reward card").is_same(card)
	battle._reward_screen.visible = false

	# who steps in
	battle._show_replacement_prompt()
	await _frames()
	assert_int(_wander(battle._replace_prompt, "replacement pick")).is_greater(1)
	battle._hide_replacement_prompt()

	# the end screen: back puts the highlight on the way out
	battle._give_up()
	await _frames(10)
	_press("A")  # skips the counting up
	await _frames()
	var end: Control = battle._end_screen
	assert_int(_wander(end, "end screen")).is_greater(1)
	_press("B")
	assert_object(_focus()).is_same(battle._menu_button)


func test_menus_by_keyboard() -> void:
	_pad_only = false
	await _walk_main_menu()


func test_menus_by_gamepad() -> void:
	_pad_only = true
	await _walk_main_menu()


func test_team_select_by_keyboard_and_gamepad() -> void:
	for pad: bool in [false, true]:
		_pad_only = pad
		await _walk_team_select()


func test_collection_by_keyboard_and_gamepad() -> void:
	for pad: bool in [false, true]:
		_pad_only = pad
		await _walk_gallery()


func test_battle_overlays_by_keyboard() -> void:
	_pad_only = false
	await _walk_battle_overlays()


func test_battle_overlays_by_gamepad() -> void:
	_pad_only = true
	await _walk_battle_overlays()


func test_a_press_moves_the_button() -> void:
	var menu := _add(MENU_SCENE)
	await _frames()
	var start: Button = menu.get_node("%StartButton")
	_pad_only = true
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_A
	event.pressed = true
	get_viewport().push_input(event)
	await _frames(3)
	assert_float(start.offset_transform_scale.x).is_less(1.0)


## The button with the highlight, by name ("" when nothing has it).
func _on() -> String:
	return str(_focus().name) if _focus() != null else ""


## Waits until `path` is the screen on show and the sweeping sheet is gone.
func _arrived(path: String) -> Node:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while Time.get_ticks_msec() < deadline:
		var now := get_tree().current_scene
		var wipe := get_tree().root.get_node_or_null(UiWipe.NODE_NAME) as UiWipe
		if now != null and now.scene_file_path == path and (wipe == null or not wipe.is_blocking()):
			await _frames(5)
			return get_tree().current_scene
		await get_tree().process_frame
	fail("never reached " + path)
	return null


func _grab_and_press(control: Control) -> void:
	control.grab_focus()
	_press("A")
	await _frames(3)


## The real thing, with real changes of screen: menu, the run's screens, a fight, and back again.
func _walk_menu_run_battle() -> void:
	SaveStore.delete_run()
	RunSession.profile = null
	var runner := get_tree().current_scene
	var menu: Node = load(MENU_SCENE).instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	await _frames(3)
	await _walk_screens()
	var last := get_tree().current_scene
	if last != runner:
		get_tree().current_scene = runner
		last.queue_free()
	await _frames()


func _walk_screens() -> void:
	var menu := get_tree().current_scene
	# Battle, "Which battle?", team select and back
	await _grab_and_press(menu.get_node("%StartButton"))
	_press("A")
	var team := await _arrived(TEAM_SCENE)
	assert_object(_focus()).is_not_null()
	_press("B")
	menu = await _arrived(MENU_SCENE)
	assert_str(_on()).is_equal("StartButton")
	# the run by way of its two choosing screens, one Back each
	await _grab_and_press(menu.get_node("%RunButton"))
	_press("D")
	_press("A")
	await _arrived(RunSession.DIFFICULTY_SCENE)
	assert_str(_on()).is_equal("Pick_short")
	_press("A")
	await _arrived(RunSession.SQUAD_SCENE)
	assert_str(_on()).is_not_empty()
	_press("B")
	await _arrived(RunSession.DIFFICULTY_SCENE)
	assert_str(_on()).is_equal("Pick_short")
	_press("B")
	menu = await _arrived(MENU_SCENE)
	assert_str(_on()).is_equal("RunButton")
	# two presses: Run, start now
	_press("A")
	await _frames(3)
	_press("A")
	var hub := await _arrived(RunSession.MAP_SCENE)
	assert_str(_on()).is_not_empty()
	for window: Array in [["ShopButton", "ShopModal"], ["WeaponsButton", "WeaponModal"]]:
		var opener: Button = hub.find_child(window[0], true, false)
		await _grab_and_press(opener)
		var modal := _find(hub, window[1])
		assert_object(modal).is_not_null()
		assert_bool(modal.is_ancestor_of(_focus())).override_failure_message(window[1] + " opens without a highlight").is_true()
		_press("B")
		await _frames(5)
		assert_str(_on()).is_equal(window[0])
	await _quit_from_hub(hub)
	menu = await _arrived(MENU_SCENE)
	assert_str(_on()).is_equal("ContinueButton")
	# continue, fight, pause, back, give up
	_press("A")
	hub = await _arrived(RunSession.MAP_SCENE)
	var map: Node = _find(hub, "RunMapView")
	await _grab_and_press(map._focus)
	var battle := await _arrived(BATTLE_SCENE)
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while not battle._choosing and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	var pause: Control = battle.get_node("%PauseMenu")
	_press("B")
	await _frames()
	assert_bool(pause.visible).is_true()
	assert_str(_on()).is_not_empty()
	_press("B")
	await _frames()
	assert_bool(pause.visible).is_false()
	_press("B")
	await _frames()
	await _grab_and_press(pause._give_up)
	_press("D")
	_press("A")
	await _arrived(MENU_SCENE)
	assert_str(_on()).is_equal("ContinueButton")


## Back on the hub asks before it leaves: the highlight stands on "No" in the box, then "Yes" is chosen.
func _quit_from_hub(hub: Node) -> void:
	_press("B")
	await _frames(3)
	var box := hub.get_node_or_null("ChoiceBox") as ChoiceBox
	assert_object(box).override_failure_message("back on the hub does not ask before leaving").is_not_null()
	if box == null:
		return
	assert_bool(box.is_ancestor_of(_focus())).override_failure_message("the quit question opens without a highlight").is_true()
	assert_object(_focus()).is_same(box.buttons[0])
	_press("D")
	assert_object(_focus()).is_same(box.buttons[1])
	assert_str(box.buttons[1].text).is_equal("Yes")
	_press("A")
	await _frames(3)  # the screen changes one frame later


func test_walk_menu_run_battle_and_back_by_keyboard() -> void:
	_pad_only = false
	await _walk_menu_run_battle()


func test_walk_menu_run_battle_and_back_by_gamepad() -> void:
	_pad_only = true
	await _walk_menu_run_battle()


## A run screen on its own, its way out recorded instead of taken.
func _run_screen(path: String) -> RunScreen:
	_went.clear()
	var screen: RunScreen = load(path).instantiate()
	screen._fade_to = func(to: String) -> void: _went.append(to)
	add_child(screen)
	auto_free(screen)
	return screen


func _back_from(path: String, expected: String) -> void:
	_run_screen(path)
	await _frames(4)
	assert_str(_on()).override_failure_message(path + " opens without a highlight").is_not_empty()
	if path == RunSession.MAP_SCENE:
		var hub := get_child(get_child_count() - 1)
		await _quit_from_hub(hub)
		assert_array(_went).override_failure_message("back from " + path).is_equal([expected])
		hub.free()
		return
	_press("B")
	await _frames(3)
	assert_array(_went).override_failure_message("back from " + path).is_equal([expected])
	get_child(get_child_count() - 1).free()


func test_back_from_every_run_screen() -> void:
	for pad: bool in [false, true]:
		_pad_only = pad
		RunSession.clear()
		await _back_from(RunSession.DIFFICULTY_SCENE, RunSession.MENU_SCENE)
		await _back_from(RunSession.SQUAD_SCENE, RunSession.DIFFICULTY_SCENE)
		RunSession.start(&"short")
		await _back_from(RunSession.REWARD_SCENE, RunSession.MAP_SCENE)
		await _back_from(RunSession.MAP_SCENE, RunSession.MENU_SCENE)
		RunSession.start(&"short")
		RunSession.state.enter_item_shop()
		await _back_from(RunSession.ITEM_SHOP_SCENE, RunSession.REWARD_SCENE)
		# an item shop left behind is asked about: the first Back asks, the second stays
		_run_screen(RunSession.REWARD_SCENE)
		await _frames(4)
		_press("B")
		await _frames(3)
		assert_str(_on()).is_not_empty()
		_press("B")
		await _frames(3)
		assert_array(_went).is_empty()
		get_child(get_child_count() - 1).free()
		RunSession.start(&"short")
		await _back_from(RunSession.OVER_SCENE, RunSession.MENU_SCENE)


func test_back_from_developer_screens_and_hero_details() -> void:
	var assign := "res://game/animation_ui/assign_screen.tscn"
	var grid := "res://game/animation_ui/animation_grid.tscn"
	for pad: bool in [false, true]:
		_pad_only = pad
		for row: Array in [[grid, MENU_SCENE], [assign, grid]]:
			_went.clear()
			AssignScreen.pending_character = &"welt"
			var screen := _add(row[0])
			screen._fade_to = func(to: String) -> void: _went.append(to)
			await _frames(4)
			assert_str(_on()).is_not_empty()
			_press("B")
			assert_array(_went).is_equal([row[1]])
			screen.free()
	var team := _add(TEAM_SCENE)
	await _frames()
	team._info.open_details()
	await _frames()
	var details: Control = team._info.details()
	assert_object(details).is_not_null()
	(details.get_node("Back") as Button).pressed.emit()
	await _frames()
	assert_object(team._info.details()).is_null()

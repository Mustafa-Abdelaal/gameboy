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
	assert_int(_wander(options, "options")).is_greater(5)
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

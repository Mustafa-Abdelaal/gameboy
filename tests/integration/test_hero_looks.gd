extends GdUnitTestSuite
## The player's chosen look: it is remembered, falls back to the default when the save names a look the
## hero doesn't have, is picked on team select, and is the one that fights (single battle and run).

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const TEAM_SELECT := "res://game/main/team_select.tscn"
const COLLECTION := "res://game/gallery/gallery.tscn"
const SAVE := "user://test_hero_looks.cfg"
const SETTLE_SECONDS := 0.8  # tune-ok: panels slide in before the mouse can find them

var _mash: CharacterData


func before_test() -> void:
	SaveStore.path_override = SAVE
	DirAccess.remove_absolute(SAVE)
	_mash = Content.registry.character(&"mash")


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSetup.squad = []
	RunSetup.back_row = []
	RunSetup.support = []
	RunSetup.picked_squad = false  # team select sets it
	RunSetup.fixed_encounter = &""  # and this: left golden, a later battle would play its own heroes
	RunSession.clear()


func test_the_choice_is_remembered_and_an_unknown_one_means_default() -> void:
	assert_int(_mash.skins.size()).is_equal(4)
	assert_object(HeroLooks.chosen(_mash)).is_same(_mash.default_skin)
	assert_str(str(HeroLooks.step_look(_mash, -1).id)).is_equal("mash_ringmaster")
	assert_str(str(SaveStore.load_look(&"mash"))).is_equal("mash_ringmaster")
	SaveStore.save_look(&"mash", &"mash_removed")
	assert_object(HeroLooks.chosen(_mash)).is_same(_mash.default_skin)


func test_the_chosen_look_fights_in_a_single_battle() -> void:
	SaveStore.save_look(&"mash", &"mash_full_armour")
	RunSetup.squad = [_mash]
	var battle := _battle()
	_assert_wears(battle, "mash_full_armour")


func test_the_chosen_look_fights_in_a_run() -> void:
	SaveStore.save_look(&"mydei", &"mydei_midnight")  # Mash is not in the run's characters
	RunSession.start(&"normal", ["mydei"])
	RunSession.state.choose_node(RunSession.state.available_nodes()[0].id)
	var battle := _battle()
	_assert_wears(battle, "mydei_midnight", &"mydei")


func test_the_looks_panel_previews_without_saving_and_cancel_puts_the_old_one_back() -> void:
	var screen := _team_select()
	var button: Button = screen.get_node("%LooksButton")  # the highlight is on Mash
	assert_bool(button.visible).is_true()
	button.grab_focus()
	button.pressed.emit()
	var picker := _picker(screen)
	assert_array(picker.rows().map(func(r: LookPicker.Row) -> String: return r.title)).contains_exactly_in_any_order(
			["Default", "Full Armour", "Gauntlets", "Ringmaster"])
	assert_bool((screen.get_node("%Info") as Control).visible).is_false()
	var view: HeroView = screen.get_node("%View")
	for i in _mash.skins.size():
		picker.rows()[i].grab_focus()
		assert_object(view.shown_look()).is_same(_mash.skins[i])
		var frames := 0
		while not view.has_model() and frames < 600:  # tune-ok
			await get_tree().process_frame
			frames += 1
		assert_bool(view.has_model()).override_failure_message("no model for %s" % _mash.skins[i].id).is_true()
	assert_str(str(SaveStore.load_look(&"mash"))).is_equal("")  # only tried on
	_key(KEY_ESCAPE)
	assert_object(view.shown_look()).is_same(_mash.default_skin)
	assert_str(str(SaveStore.load_look(&"mash"))).is_equal("")
	assert_bool((screen.get_node("%Info") as Control).visible).is_true()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(button)


func test_wearing_a_look_saves_it_and_it_is_still_on_after_a_restart() -> void:
	var screen := _team_select()
	var tile: RosterGrid.Tile = (screen.get_node("%Roster") as RosterGrid).tile(&"mash")
	for skin in _mash.skins:
		tile.grab_focus()
		_key(KEY_F)
		var picker := _picker(screen)
		for i in _mash.skins.size():
			if picker.current_look() != skin:
				_key(KEY_DOWN)
		_key(KEY_SPACE)
		assert_str(str(SaveStore.load_look(&"mash"))).is_equal(str(skin.id))
		assert_object(get_viewport().gui_get_focus_owner()).is_same(tile)
		await get_tree().process_frame  # the closed panel goes
	screen.queue_free()
	await get_tree().process_frame
	var again := _team_select()
	assert_object((again.get_node("%View") as HeroView).shown_look()).is_same(_mash.skins.back())


func test_the_looks_panel_works_with_the_mouse_alone() -> void:
	for path: String in [TEAM_SELECT, COLLECTION]:
		SaveStore.save_look(&"mash", &"")
		var screen := _screen(path)
		var button: Button = screen.get_node("%LooksButton")
		await _settle()
		_click(button)
		var picker := _picker(screen)
		await _settle()
		var row: LookPicker.Row = picker.rows()[2]
		_mouse_to(row)
		assert_object(picker.current_look()).is_same(_mash.skins[2])
		var cancel: Button = picker.find_children("*", "Button", true, false).filter(
				func(b: Button) -> bool: return b.text == "Cancel")[0]
		_click(cancel)
		assert_bool(picker.is_queued_for_deletion()).override_failure_message(path).is_true()
		assert_str(str(SaveStore.load_look(&"mash"))).is_equal("")
		await _settle()
		_click(button)
		picker = _picker(screen)
		await _settle()
		_click(picker.rows()[2])
		assert_str(str(SaveStore.load_look(&"mash"))).override_failure_message(path).is_equal(str(_mash.skins[2].id))
		screen.free()


func test_the_looks_panel_works_with_a_gamepad_alone() -> void:
	for path: String in [TEAM_SELECT, COLLECTION]:
		SaveStore.save_look(&"mash", &"")
		var screen := _screen(path)
		var tile := get_viewport().gui_get_focus_owner()
		_pad(JOY_BUTTON_Y)
		var picker := _picker(screen)
		_pad(JOY_BUTTON_DPAD_DOWN)
		assert_object(picker.current_look()).override_failure_message(path).is_same(_mash.skins[1])
		_pad(JOY_BUTTON_B)
		assert_str(str(SaveStore.load_look(&"mash"))).is_equal("")
		assert_object(get_viewport().gui_get_focus_owner()).is_same(tile)
		await get_tree().process_frame  # the closed panel goes
		_pad(JOY_BUTTON_Y)
		_pad(JOY_BUTTON_DPAD_DOWN)
		_pad(JOY_BUTTON_A)
		assert_str(str(SaveStore.load_look(&"mash"))).override_failure_message(path).is_equal(str(_mash.skins[1].id))
		screen.free()


func test_the_looks_key_is_named_only_for_a_hero_with_a_choice() -> void:
	for path: String in [TEAM_SELECT, COLLECTION]:
		var screen := _screen(path)
		var grid: RosterGrid = screen.get_node("%Roster")
		var single: CharacterData = grid.heroes().filter(
				func(h: CharacterData) -> bool: return not HeroLooks.has_choice(h))[0]
		var hints: KeyHints = screen.get_node("%KeyHints")
		assert_str(hints.keyboard_text).contains("F  looks")
		assert_str(hints.gamepad_text).contains("Y  looks")
		grid.focus_hero(single.id)
		assert_str(hints.text).override_failure_message(path).not_contains("looks")
		assert_str(hints.keyboard_text).not_contains("looks")
		assert_str(hints.gamepad_text).not_contains("looks")
		grid.focus_hero(&"mash")
		assert_str(hints.text).override_failure_message(path).contains("looks")
		screen.free()


func _screen(path: String) -> Control:
	if path == TEAM_SELECT:
		return _team_select()
	var screen: Control = load(path).instantiate()
	add_child(screen)
	auto_free(screen)
	(screen.get_node("%Roster") as RosterGrid).focus_hero(&"mash")
	return screen


func _settle() -> void:
	await get_tree().create_timer(SETTLE_SECONDS).timeout


func _mouse_to(control: Control) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = control.get_global_rect().get_center()
	motion.global_position = motion.position
	get_viewport().push_input(motion, true)
	# Hover takes the focus on a real move over the control, not on it merely appearing under the pointer.
	var moved := motion.duplicate() as InputEventMouseMotion
	moved.relative = Vector2.RIGHT
	get_viewport().push_input(moved, true)


func _click(control: Control) -> void:
	_mouse_to(control)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.pressed = down
		event.position = control.get_global_rect().get_center()
		event.global_position = event.position
		get_viewport().push_input(event, true)


func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		get_viewport().push_input(event)


func _team_select() -> Control:
	RunSetup.squad = [_mash]
	var screen: Control = load(TEAM_SELECT).instantiate()
	add_child(screen)
	auto_free(screen)
	return screen


func _picker(screen: Control) -> LookPicker:
	var found := screen.get_children().filter(func(c: Node) -> bool:
		return c is LookPicker and not c.is_queued_for_deletion())
	return found[0]


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		get_viewport().push_input(event)


func _battle() -> Node3D:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = 0
	add_child(battle)
	auto_free(battle)
	return battle


func _assert_wears(battle: Node3D, skin_id: String, hero_id := &"mash") -> void:
	var units: Array = battle.sim.party.filter(func(u: Combatant) -> bool: return u.data.get("id") == hero_id)
	assert_int(units.size()).is_equal(1)
	var unit: Combatant = units[0]
	assert_str(str(unit.skin.id)).is_equal(skin_id)
	assert_object(battle.views[unit.key]._skin).is_same(unit.skin)
	assert_object(unit.skin.portrait).is_not_null()
	assert_object(battle.hud._cards[unit.key]._art._texture).is_same(unit.skin.portrait)

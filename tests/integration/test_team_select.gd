extends GdUnitTestSuite
## Team select: picking, removing, order, a full squad, a refused hero, keyboard only and gamepad only
## from open to Start, and both battles. No scene changes: the screen's two ways out are replaced.

const SCENE := "res://game/main/team_select.tscn"
const SAVE := "user://test_team_select_tmp.cfg"

var _screen: Control
var _went: Array = []


func before_test() -> void:
	SaveStore.path_override = SAVE
	DirAccess.remove_absolute(SAVE)
	SaveStore.save_squad(PackedStringArray())  # played before, squad emptied: the places start empty
	_reset_setup()


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	_reset_setup()


func _reset_setup() -> void:
	RunSetup.fixed_encounter = &""
	RunSetup.picked_squad = false
	RunSetup.squad = [] as Array[CharacterData]
	RunSetup.back_row = [] as Array[CharacterData]
	RunSetup.support = [] as Array[CharacterData]


func _open() -> Control:
	_went.clear()
	_screen = load(SCENE).instantiate()
	add_child(_screen)
	auto_free(_screen)
	var went := _went
	_screen._cut_to = func(path: String) -> void: went.append(path)
	_screen._fade_to = func(path: String) -> void: went.append(path)
	return _screen


func _ids() -> Array:
	return (_screen._roster as RosterGrid).heroes().map(func(h: CharacterData) -> String: return str(h.id))


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		_screen.get_viewport().push_input(event)


func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		_screen.get_viewport().push_input(event)


func _start() -> Button:
	return _screen.get_node("%StartButton")


func _place(at: int) -> SquadPlace:
	return _screen._places[at]


func _placed() -> Array:
	return _screen._slots.map(func(h: CharacterData) -> String: return "" if h == null else str(h.id))


func _tile(id: String) -> RosterGrid.Tile:
	return (_screen._roster as RosterGrid).tile(StringName(id))


func _squad_ids() -> Array:
	return RunSetup.squad.map(func(h: CharacterData) -> String: return str(h.id))


func test_first_start_opens_with_the_golden_team() -> void:
	DirAccess.remove_absolute(SAVE)  # no save file yet
	_open()
	assert_array(_placed().slice(0, 4)).contains_exactly(["alice", "archer", "welt", "madara"])
	assert_bool(_start().disabled).is_false()
	assert_bool(SaveStore.has_squad()).is_false()  # nothing is saved until the player changes or starts


func test_first_start_of_endless_opens_empty() -> void:
	SaveStore.save_golden_chosen(false)
	_open()
	assert_array(_placed().slice(0, 4)).contains_exactly(["", "", "", ""])


func test_from_nothing_with_the_keyboard_only() -> void:
	_open()
	var ids := _ids()
	assert_object(_focus()).is_same(_tile(ids[0]))
	assert_bool(_start().disabled).is_true()
	assert_str(_start().text).is_equal("Pick 4 more")
	assert_bool(_place(0).is_target).is_true()
	for i in 3:
		_key(KEY_SPACE)
		_key(KEY_D)
	assert_str(_start().text).is_equal("Pick 1 more")
	_key(KEY_SPACE)
	assert_object(_focus()).is_same(_start())
	assert_str(_start().text).is_equal("Start battle")
	_key(KEY_ENTER)
	assert_array(_went).contains_exactly([_screen.BATTLE_SCENE])
	assert_array(_squad_ids()).contains_exactly(ids.slice(0, 4))
	assert_array(RunSetup.back_row).is_empty()
	assert_array(RunSetup.support).is_empty()
	assert_array(Array(SaveStore.load_squad())).contains_exactly(ids.slice(0, 4))
	assert_bool(RunSetup.picked_squad).is_true()


func test_from_nothing_with_the_gamepad_only() -> void:
	_open()
	var ids := _ids()
	for i in 3:
		_pad(JOY_BUTTON_A)
		_pad(JOY_BUTTON_DPAD_RIGHT)
	_pad(JOY_BUTTON_START)  # three picked: not yet
	assert_array(_went).is_empty()
	_pad(JOY_BUTTON_A)
	assert_object(_focus()).is_same(_start())
	_pad(JOY_BUTTON_A)
	assert_array(_went).contains_exactly([_screen.BATTLE_SCENE])
	assert_array(_squad_ids()).contains_exactly(ids.slice(0, 4))


func test_menu_button_starts_from_anywhere_and_b_goes_back() -> void:
	SaveStore.save_squad(PackedStringArray(["mash", "mydei", "welt", "shirou"]))
	_open()
	assert_object(_focus()).is_same(_start())  # a full saved squad
	_pad(JOY_BUTTON_DPAD_LEFT)  # the line-up: left chooses a hero, A swaps them
	assert_bool(_focus() is SquadLineUp.Spot).is_true()
	_pad(JOY_BUTTON_A)
	assert_bool(_focus() is RosterGrid.Tile).is_true()
	_pad(JOY_BUTTON_B)
	assert_array(_went).contains_exactly([_screen.MENU_SCENE])
	_pad(JOY_BUTTON_START)
	assert_array(_went).contains_exactly([_screen.MENU_SCENE, _screen.BATTLE_SCENE])


func test_removing_keeps_the_order_of_the_places() -> void:
	_open()
	var ids := _ids()
	for i in 3:
		_tile(ids[i]).pressed.emit()
	_tile(ids[1]).pressed.emit()  # a picked hero comes out again
	assert_array(_placed().slice(0, 4)).contains_exactly([ids[0], "", ids[2], ""])
	assert_array(Array(SaveStore.load_squad())).contains_exactly([ids[0], ids[2]])  # saved at once
	assert_bool(_place(1).is_target).is_true()
	_tile(ids[3]).pressed.emit()
	assert_array(_placed().slice(0, 4)).contains_exactly([ids[0], ids[3], ids[2], ""])
	_key(KEY_BACKSPACE)  # the last one added
	assert_array(_placed().slice(0, 4)).contains_exactly([ids[0], "", ids[2], ""])
	_pad(JOY_BUTTON_X)
	assert_array(_placed().slice(0, 4)).contains_exactly([ids[0], "", "", ""])
	_tile(ids[1]).pressed.emit()
	_place(0).pressed.emit()  # a filled place empties and is the next one filled
	assert_array(_placed().slice(0, 4)).contains_exactly(["", ids[1], "", ""])
	assert_bool(_place(0).is_target).is_true()
	_place(3).pressed.emit()  # an empty place is selected
	_tile(ids[2]).pressed.emit()
	assert_array(_placed().slice(0, 4)).contains_exactly(["", ids[1], "", ids[2]])
	_tile(ids[2]).right_clicked.emit()
	_place(1).right_clicked.emit()
	assert_array(_placed().slice(0, 4)).contains_exactly(["", "", "", ""])


func test_a_full_squad_refuses_a_fifth_hero() -> void:
	_open()
	var ids := _ids()
	for i in 5:
		_tile(ids[i]).pressed.emit()
	assert_array(_placed().slice(0, 4)).contains_exactly(ids.slice(0, 4))
	assert_array(_placed().slice(4)).contains_exactly(["", "", ""])
	assert_str((_screen._view as HeroView)._note.text).is_equal(_screen.SQUAD_FULL)


func test_back_row_and_support_are_filled_by_selecting_them() -> void:
	_open()
	var roster: RosterGrid = _screen._roster
	var without: Array = roster.heroes().filter(func(h: CharacterData) -> bool: return not h.can_be_support())
	var with: Array = roster.heroes().filter(func(h: CharacterData) -> bool: return h.can_be_support())
	assert_array(without).is_not_empty()
	assert_array(with).is_not_empty()
	var helper := str((with[0] as CharacterData).id)
	var other := str((without[0] as CharacterData).id)
	_place(6).pressed.emit()
	assert_str(_tile(other).reason).is_equal(_screen.NO_SUPPORT)
	_tile(other).grab_focus()
	assert_str((_screen._view as HeroView)._note.text).is_equal(_screen.NO_SUPPORT)
	_key(KEY_SPACE)
	assert_array(_placed()).contains_exactly(["", "", "", "", "", "", ""])
	_tile(helper).pressed.emit()
	assert_str(_placed()[6]).is_equal(helper)
	assert_str(_tile(other).reason).is_equal("")
	_place(4).pressed.emit()
	_tile(other).pressed.emit()
	assert_str(_placed()[4]).is_equal(other)
	assert_str(_tile(other).badge).is_equal("B")
	assert_str(_tile(helper).badge).is_equal("S")
	assert_array(Array(SaveStore.load_back_row())).contains_exactly([other])
	assert_array(Array(SaveStore.load_support())).contains_exactly([helper])


func test_both_battles_and_the_switch() -> void:
	_open()  # never chosen: golden
	var button: Button = _screen.get_node("%BattleButton")
	assert_str(button.text).is_equal("Battle: Golden")
	assert_str(String(RunSetup.fixed_encounter)).is_equal("golden")
	button.pressed.emit()
	assert_str(button.text).is_equal("Battle: Endless")
	assert_str(String(RunSetup.fixed_encounter)).is_equal("")
	assert_bool(SaveStore.golden_chosen()).is_false()
	_reset_setup()
	_open()  # remembered
	assert_str((_screen.get_node("%BattleButton") as Button).text).is_equal("Battle: Endless")


func test_change_squad_keeps_the_battle_and_the_squad_of_the_last_fight() -> void:
	SaveStore.save_golden_chosen(false)
	RunSetup.choose_battle(true)  # as the results screen leaves it
	RunSetup.squad = [Content.registry.character(&"welt"), Content.registry.character(&"mash")] as Array[CharacterData]
	_open()
	assert_str(String(RunSetup.fixed_encounter)).is_equal("golden")
	assert_array(_placed().slice(0, 4)).contains_exactly(["welt", "mash", "", ""])


func test_details_keep_the_focus_and_give_it_back() -> void:
	_open()
	var ids := _ids()
	var info: HeroInfo = _screen._info
	_key(KEY_TAB)
	assert_object(info.details()).is_not_null()
	_tile(ids[2]).grab_focus()  # the mouse passing over a tile
	await get_tree().process_frame
	assert_object(_focus()).is_same(info.details())
	_key(KEY_ESCAPE)
	assert_object(info.details()).is_null()
	assert_array(_went).is_empty()
	_pad(JOY_BUTTON_BACK)
	assert_object(info.details()).is_not_null()
	_pad(JOY_BUTTON_BACK)
	assert_object(info.details()).is_null()


func test_the_highlight_leaves_the_grid_to_looks_places_and_the_switch() -> void:
	_open()
	_tile("mash").grab_focus()
	var looks: Button = _screen.get_node("%LooksButton")
	assert_bool(looks.visible).is_true()
	assert_str(looks.text).is_equal("Looks 4")
	_key(KEY_E)
	assert_object(_focus()).is_same(_place(0))
	_key(KEY_W)
	assert_object(_focus()).is_same(_tile("mash"))
	_key(KEY_F)
	assert_array(_screen.get_children().filter(func(c: Node) -> bool: return c is LookPicker)).has_size(1)
	_key(KEY_ESCAPE)
	await get_tree().process_frame
	assert_object(_focus()).is_same(_tile("mash"))
	assert_array(_went).is_empty()


func test_filter_chips_hide_tiles_but_never_empty_the_squad() -> void:
	SaveStore.save_squad(PackedStringArray(["mash", "mydei", "welt"]))
	_open()
	var roster: RosterGrid = _screen._roster
	var chips: FilterChips = _screen._chips
	var everyone := roster.shown_heroes().size()
	assert_bool(chips.visible).is_true()
	_tile(_ids()[0]).grab_focus()
	_key(KEY_W)  # up from the top row
	assert_object(_focus()).is_same(chips.button())
	assert_bool(chips.is_open()).is_false()
	_pad(JOY_BUTTON_A)  # the sheet opens on its first chip
	assert_bool(chips.is_open()).is_true()
	_key(KEY_D)
	var id: StringName = (_focus() as FilterChips.Chip).id
	_pad(JOY_BUTTON_A)
	assert_str(str(chips.active)).is_equal(str(id))
	assert_int(roster.shown_heroes().size()).is_between(1, everyone - 1)
	assert_bool(roster.shown_heroes().all(func(h: CharacterData) -> bool:
		return h.elements.has(id) or h.combat_class == id)).is_true()
	assert_array(_placed().slice(0, 4)).contains_exactly(["mash", "mydei", "welt", ""])
	assert_array(Array(SaveStore.load_squad())).contains_exactly(["mash", "mydei", "welt"])
	assert_bool(chips.is_open()).is_false()
	assert_object(_focus()).is_same(chips.button())
	assert_bool(chips.clear_button().visible).is_true()
	_key(KEY_S)  # back down to a tile that is still there
	assert_bool(_focus() is RosterGrid.Tile and _focus().visible).is_true()
	chips.clear_button().pressed.emit()  # the icon with the x: everyone
	assert_int(roster.shown_heroes().size()).is_equal(everyone)
	assert_bool(chips.clear_button().visible).is_false()


func test_the_filter_sheet_closes_with_back_and_leaves_the_screen_open() -> void:
	_open()
	var chips: FilterChips = _screen._chips
	_key(KEY_T)
	assert_bool(chips.is_open()).is_true()
	_key(KEY_ESCAPE)
	assert_bool(chips.is_open()).is_false()
	assert_object(_focus()).is_same(chips.button())
	_key(KEY_T)
	_pad(JOY_BUTTON_B)
	assert_bool(chips.is_open()).is_false()
	_key(KEY_T)
	_pad(JOY_BUTTON_Y)  # the screen's own buttons wait while the sheet is up
	assert_bool(chips.is_open()).is_true()
	_key(KEY_T)
	assert_bool(chips.is_open()).is_false()
	assert_array(_went).is_empty()


func test_the_filter_sheet_works_with_the_mouse() -> void:
	_open()
	await get_tree().process_frame
	var chips: FilterChips = _screen._chips
	_click(chips.button().get_global_rect().get_center())
	assert_bool(chips.is_open()).is_true()
	await get_tree().process_frame
	var first: FilterChips.Chip = chips.chips()[0]
	_click(first.get_global_rect().get_center())
	assert_bool(chips.is_open()).is_false()
	assert_str(str(chips.active)).is_equal(str(first.id))
	_click(chips.button().get_global_rect().get_center())
	await get_tree().process_frame
	_click(Vector2(20, 600))  # beside the sheet: only closes it
	assert_bool(chips.is_open()).is_false()
	assert_array(_went).is_empty()


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		_screen.get_viewport().push_input(event, true)


func test_class_and_type_are_written_in_the_info_panel() -> void:
	_open()
	_tile("mash").grab_focus()
	assert_str((_screen._info as HeroInfo).class_line()).is_equal("Shielder · Physical")


func test_the_full_squad_stands_together_and_the_second_can_be_swapped() -> void:
	SaveStore.save_squad(PackedStringArray(["mash", "mydei", "welt", "shirou"]))
	_open()
	assert_bool(_screen._lined_up).is_true()
	(_screen._line_up.spots()[1] as Control).grab_focus()
	_key(KEY_ENTER)
	assert_bool(_screen._lined_up).is_false()
	assert_str(str((_focus() as RosterGrid.Tile).hero.id)).is_equal("mydei")
	(_screen._roster as RosterGrid).focus_hero(&"saber")
	_key(KEY_ENTER)
	assert_array(Array(SaveStore.load_squad())).contains_exactly(["mash", "saber", "welt", "shirou"])
	assert_object(_focus()).is_same(_start())


func test_heroes_without_a_body_or_moves_are_hidden_in_developer_mode_too() -> void:
	var was := AnimationMapStore.developer_mode()
	AnimationMapStore.set_developer_mode(true)
	_open()
	for hero: CharacterData in (_screen._roster as RosterGrid).heroes():
		assert_bool(RosterGrid.is_finished(hero)).is_true()
	AnimationMapStore.set_developer_mode(was)

extends GdUnitTestSuite
## The Collection screen: highlight on open, keys and gamepad, Details, looks, the weapons tab, back.

const SCENE := "res://game/gallery/gallery.tscn"
const SAVE := "user://test_collection_tmp.cfg"

var _screen: Gallery
var _went: Array = []


func before_test() -> void:
	SaveStore.path_override = SAVE
	DirAccess.remove_absolute(SAVE)


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""


func _open() -> void:
	_went.clear()
	_screen = load(SCENE).instantiate()
	add_child(_screen)
	auto_free(_screen)
	var went := _went
	_screen._fade_to = func(path: String) -> void: went.append(path)


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		get_viewport().push_input(event)


func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		get_viewport().push_input(event)


func _highlighted() -> CharacterData:
	return (_screen._roster as RosterGrid).highlighted_hero()


func test_it_opens_on_the_first_finished_hero_and_keys_move_the_highlight() -> void:
	_open()
	var heroes := (_screen._roster as RosterGrid).heroes()
	assert_bool(RosterGrid.is_finished(heroes[0])).is_true()
	assert_object(_focus()).is_same(_screen._roster.tile(heroes[0].id))
	_key(KEY_D)
	assert_object(_highlighted()).is_same(heroes[1])
	assert_object(_screen._info.hero()).is_same(heroes[1])
	_key(KEY_RIGHT)
	assert_object(_highlighted()).is_same(heroes[2])
	_pad(JOY_BUTTON_DPAD_LEFT)
	assert_object(_highlighted()).is_same(heroes[1])


func test_details_open_with_tab_or_space_and_give_the_highlight_back() -> void:
	_open()
	var tile := _focus()
	for code: Key in [KEY_TAB, KEY_SPACE]:
		_key(code)
		assert_object(_screen._info.details()).is_not_null()
		_key(KEY_ESCAPE)
		assert_object(_screen._info.details()).is_null()
		assert_object(_focus()).is_same(tile)
	assert_array(_went).is_empty()


func test_looks_open_with_f_and_cancel_keeps_the_worn_one() -> void:
	_open()
	_screen._roster.focus_hero(&"mash")
	var tile := _focus()
	_key(KEY_F)
	assert_object(_screen._picker).is_not_null()
	_key(KEY_DOWN)
	_key(KEY_ESCAPE)
	assert_str(str(SaveStore.load_look(&"mash"))).is_equal("")
	assert_object(_focus()).is_same(tile)
	assert_array(_went).is_empty()


func test_the_weapons_tab_and_back_work_with_a_gamepad() -> void:
	_open()
	_pad(JOY_BUTTON_RIGHT_SHOULDER)
	assert_bool((_screen.get_node("%WeaponScroll") as Control).visible).is_true()
	assert_bool((_screen.get_node("%Roster") as Control).visible).is_false()
	var first := _focus()
	assert_bool(_screen._weapon_buttons.values().has(first)).is_true()
	_key(KEY_D)
	assert_object(_focus()).is_not_same(first)
	_pad(JOY_BUTTON_LEFT_SHOULDER)
	assert_bool(_focus() is RosterGrid.Tile).is_true()
	_pad(JOY_BUTTON_B)
	assert_array(_went).contains_exactly([Gallery.MENU_SCENE])

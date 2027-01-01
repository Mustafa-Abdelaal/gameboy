extends GdUnitTestSuite
## The Collection screen: highlight on open, keys and gamepad, a hero's page and its parts,
## the weapons shelf, back.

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
	assert_object(_screen._shown).is_same(heroes[1])
	_key(KEY_RIGHT)
	assert_object(_highlighted()).is_same(heroes[2])
	_pad(JOY_BUTTON_DPAD_LEFT)
	assert_object(_highlighted()).is_same(heroes[1])


func _page() -> HeroPage:
	return _screen._page


func _click(control: Control) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = control.get_global_rect().get_center()
		event.global_position = event.position
		get_viewport().push_input(event, true)


func test_a_page_opens_with_accept_tab_or_view_and_closes_back_onto_the_tile() -> void:
	_open()
	var tile := _focus()
	for code: Key in [KEY_ENTER, KEY_TAB, KEY_SPACE]:
		_key(code)
		assert_bool(_page().visible).is_true()
		assert_object(_focus()).is_same(_page().part_buttons()[HeroPage.Part.OVERVIEW])
		_key(KEY_ESCAPE)
		assert_bool(_page().visible).is_false()
		assert_object(_focus()).is_same(tile)
	for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_BACK]:
		_pad(button)
		assert_bool(_page().visible).is_true()
		_pad(JOY_BUTTON_B)
		assert_object(_focus()).is_same(tile)
	assert_array(_went).is_empty()


func test_the_page_changes_part_and_hero_with_keys_and_gamepad() -> void:
	_open()
	var heroes := (_screen._roster as RosterGrid).heroes()
	_key(KEY_ENTER)
	_key(KEY_DOWN)
	assert_int(_page().part).is_equal(HeroPage.Part.MOVES)
	_key(KEY_RIGHT)
	assert_object(_focus()).is_same(_page().rows()[0])
	_key(KEY_DOWN)
	assert_object(_focus()).is_same(_page().rows()[1])
	_key(KEY_E)
	assert_object(_page().hero).is_same(heroes[1])
	assert_object(_focus()).is_same(_page().part_buttons()[HeroPage.Part.MOVES])
	_pad(JOY_BUTTON_LEFT_SHOULDER)
	assert_object(_page().hero).is_same(heroes[0])
	_pad(JOY_BUTTON_DPAD_DOWN)
	_pad(JOY_BUTTON_DPAD_DOWN)
	assert_int(_page().part).is_equal(HeroPage.Part.WEAPON)
	_pad(JOY_BUTTON_RIGHT_SHOULDER)
	_pad(JOY_BUTTON_B)
	assert_object(_focus()).is_same(_screen._roster.tile(heroes[1].id))


func test_the_looks_part_previews_wears_and_keeps_the_worn_one_on_cancel() -> void:
	_open()
	var mash := Content.registry.find(&"CharacterData", &"mash") as CharacterData
	var view := _screen.get_node("%View") as HeroView
	_screen._roster.focus_hero(&"mash")
	var tile := _focus()
	_key(KEY_F)
	assert_int(_page().part).is_equal(HeroPage.Part.LOOKS)
	_key(KEY_DOWN)
	assert_object(view.shown_look()).is_same(mash.skins[1])
	_key(KEY_ESCAPE)
	assert_str(str(SaveStore.load_look(&"mash"))).is_equal("")
	assert_object(view.shown_look()).is_same(mash.skins[0])
	assert_object(_focus()).is_same(tile)
	_pad(JOY_BUTTON_Y)
	_pad(JOY_BUTTON_DPAD_DOWN)
	_pad(JOY_BUTTON_A)
	assert_str(str(SaveStore.load_look(&"mash"))).is_equal(str(mash.skins[1].id))
	assert_array(_went).is_empty()


func test_the_page_works_with_the_mouse_alone() -> void:
	_open()
	var heroes := (_screen._roster as RosterGrid).heroes()
	await get_tree().process_frame
	_click(_screen._roster.tile(heroes[0].id))
	assert_bool(_page().visible).is_true()
	await get_tree().create_timer(0.8).timeout
	_click(_page().portraits()[2])
	assert_object(_page().hero).is_same(heroes[2])
	_click(_page().part_buttons()[HeroPage.Part.MOVES])
	assert_int(_page().part).is_equal(HeroPage.Part.MOVES)
	await get_tree().create_timer(0.8).timeout
	_click(_screen.get_node("%BackButton") as Control)
	assert_bool(_page().visible).is_false()
	assert_array(_went).is_empty()


func test_only_finished_heroes_stand_on_the_shelf() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "developer_mode", false)
	cfg.save(SAVE)
	_open()
	for hero: CharacterData in (_screen._roster as RosterGrid).heroes():
		assert_bool(RosterGrid.is_finished(hero)).override_failure_message(String(hero.id)).is_true()


func test_no_filter_button_lies_on_the_weapons_tab() -> void:
	_open()
	await get_tree().process_frame
	var tab := (_screen.get_node("%WeaponsTab") as Control).get_global_rect()
	assert_bool(tab.intersects(_screen._chips.button().get_global_rect())).is_false()


func test_the_weapons_tab_and_back_work_with_a_gamepad() -> void:
	_open()
	_pad(JOY_BUTTON_RIGHT_SHOULDER)
	assert_bool((_screen.get_node("%WeaponScroll") as Control).visible).is_true()
	assert_bool((_screen.get_node("%Roster") as Control).visible).is_false()
	var first := _focus()
	assert_bool(_screen._weapon_buttons.values().has(first)).is_true()
	await get_tree().process_frame  # the grid lays its tiles out
	_key(KEY_D)
	assert_object(_focus()).is_not_same(first)
	_pad(JOY_BUTTON_LEFT_SHOULDER)
	assert_bool(_focus() is RosterGrid.Tile).is_true()
	_pad(JOY_BUTTON_B)
	assert_array(_went).contains_exactly([Gallery.MENU_SCENE])


## The Moves part's column from top to bottom: each heading's words and each move's name.
func _move_column() -> PackedStringArray:
	var words := PackedStringArray()
	for child in _page()._content.get_child(0).get_children():
		if child is Label:
			words.append((child as Label).text)
		elif child is HeroPage.PartButton:
			words.append((child as HeroPage.PartButton).word())
	return words


func _open_moves(id: StringName) -> void:
	_page().show_hero(Content.registry.find(&"CharacterData", id) as CharacterData)
	_page().set_part(HeroPage.Part.MOVES)


func test_a_transforming_hero_has_a_heading_over_each_set_of_moves() -> void:
	_open()
	_key(KEY_ENTER)
	_open_moves(&"shirou")
	var shirou := _page().hero
	assert_array(Array(_move_column())).contains_exactly([
			"Before Trace On", shirou.basic.display_name, HeroInfo.locked_text(shirou), shirou.heavy.display_name,
			HeroInfo.locked_text(shirou),
			"After Trace On", shirou.changed_basic.display_name, shirou.changed_light.display_name,
			shirou.changed_heavy.display_name, shirou.changed_ultimate.display_name,
			"Support", shirou.support_skill.display_name])
	_open_moves(&"welt")
	assert_str(", ".join(_move_column())).not_contains("Before ")


func test_the_longest_move_names_are_shown_whole() -> void:
	_open()
	_key(KEY_ENTER)
	var wrapped := 0
	for id: StringName in [&"saber", &"kurama", &"alice", &"mydei", &"minato_edo"]:
		_open_moves(id)
		for i in 3:
			await get_tree().process_frame
		for row: HeroPage.PartButton in _page().rows():
			var label: Label = row._word
			var wide := label.get_theme_font("font").get_string_size(label.text,
					HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
			if wide > label.size.x:
				wrapped += 1
				assert_int(label.get_line_count()).override_failure_message(label.text + " is cut off").is_greater(1)
			assert_int(label.get_visible_line_count()).is_equal(label.get_line_count())
			assert_float(row.size.y).override_failure_message(label.text + " sticks out of its row") \
					.is_greater_equal(label.get_combined_minimum_size().y)
	assert_int(wrapped).override_failure_message("no name was too long for one line").is_greater(0)

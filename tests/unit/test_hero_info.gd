extends GdUnitTestSuite
## The short info panel: move costs in words, an empty move slot, and the Details panel.

var _info: HeroInfo


func before_test() -> void:
	_info = auto_free(HeroInfo.new())
	add_child(_info)


func _move(title: String, kind: MoveData.Kind, points: int = 0, energy: int = 0) -> MoveData:
	var move := MoveData.new()
	move.display_name = title
	move.kind = kind
	move.skill_point_change = points
	move.energy_cost = energy
	return move


func _hero() -> CharacterData:
	var hero := CharacterData.new()
	hero.id = &"tester"
	hero.display_name = "Tester"
	hero.max_hp = 900
	hero.basic = _move("Poke", MoveData.Kind.BASIC, 1)
	hero.light = _move("Slash", MoveData.Kind.LIGHT, -1)
	hero.heavy = _move("Cleave", MoveData.Kind.HEAVY, -2)
	hero.ultimate = _move("Doom", MoveData.Kind.ULTIMATE, 0, 120)
	return hero


func test_costs_are_written_in_words() -> void:
	_info.show_hero(_hero())
	assert_array(_info.rows()).contains_exactly([
			PackedStringArray(["Basic", "Poke", "+1 point"]),
			PackedStringArray(["Light", "Slash", "-1 point"]),
			PackedStringArray(["Heavy", "Cleave", "-2 points"]),
			PackedStringArray(["Ultimate", "Doom", "120 energy"]),
			PackedStringArray(["Back row", HeroInfo.BACK_ROW_TEXT, ""])])


func test_an_empty_move_slot_says_what_unlocks_it() -> void:
	var hero := _hero()
	hero.ultimate = null
	_info.show_hero(hero)
	assert_array(_info.rows()[3]).contains_exactly(["Ultimate", "Locked until Cleave", ""])
	_info.open_details()
	assert_object(_info.details()).is_not_null()
	hero.heavy = null
	_info.show_hero(hero)
	assert_array(_info.rows()[2]).contains_exactly(["Heavy", "Locked", ""])


func test_details_scroll_by_keys_and_give_the_focus_back() -> void:
	var host: Control = auto_free(Control.new())
	add_child(host)
	host.size = Vector2(588, 300)
	_info.details_host = host
	_info.show_hero(Content.registry.character(&"mash"))
	_info.details_button().grab_focus()
	_info.open_details()
	await await_idle_frame()
	await await_idle_frame()
	var details := _info.details()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(details)
	details.scroll_by(1)
	assert_int(details.scroll().scroll_vertical).is_greater(0)
	details.close()
	assert_object(_info.details()).is_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(_info.details_button())


## The panel on team select is 480 wide and 788 high at 1920x1080 (team_select.tscn).
func test_every_hero_fits_the_panel_on_team_select() -> void:
	var room := Vector2(480, 788)
	var info: HeroInfo = auto_free(HeroInfo.new())
	add_child(info)
	for res in Content.registry.all_of(&"CharacterData"):
		var hero := res as CharacterData
		info.show_hero(hero)
		await await_idle_frame()  # the names wrap once the panel has its width
		await await_idle_frame()
		info.size = room
		await await_idle_frame()
		assert_vector(info.size).override_failure_message(
				"%s: the info panel needs %s, there is room for %s" % [hero.id, info.size, room]).is_equal(room)


## Reads the text of every content file, so a name nested inside a file (a status inside a move) counts too.
func test_no_name_or_description_in_content_says_placeholder() -> void:
	var field := RegEx.create_from_string('(?m)^(\\w*name|description) = "((?:\\\\.|[^"\\\\])*)"')
	var bad := PackedStringArray()
	var read := 0
	for path in ContentRegistry.list_files(ContentRegistry.DEFAULT_ROOT):
		for found in field.search_all(FileAccess.get_file_as_string(path)):
			read += 1
			if found.get_string(2).containsn("placeholder"):
				bad.append("%s: %s = %s" % [path, found.get_string(1), found.get_string(2)])
	assert_int(read).is_greater(0)  # no name read at all would pass for the wrong reason
	assert_str("\n".join(bad)).is_empty()

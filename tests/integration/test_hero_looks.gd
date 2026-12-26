extends GdUnitTestSuite
## The player's chosen look: it is remembered, falls back to the default when the save names a look the
## hero doesn't have, is picked on team select, and is the one that fights (single battle and run).

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const TEAM_SELECT := "res://game/main/team_select.tscn"
const SAVE := "user://test_hero_looks.cfg"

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


func test_team_select_offers_looks_and_the_picker_changes_and_saves_them() -> void:
	RunSetup.squad = [_mash]
	var screen: Control = load(TEAM_SELECT).instantiate()
	add_child(screen)
	auto_free(screen)
	var button: Button = screen.get_node("%LooksButton")  # the highlight is on Mash
	assert_bool(button.visible).is_true()
	button.pressed.emit()
	var picker: LookPicker = screen.get_children().filter(func(c: Node) -> bool: return c is LookPicker)[0]
	var right := InputEventAction.new()
	right.action = &"ui_right"
	right.pressed = true
	Input.parse_input_event(right)
	Input.flush_buffered_events()
	await get_tree().process_frame
	assert_str(picker.look_name()).is_equal("Mash (Gauntlets)")
	assert_str(str(SaveStore.load_look(&"mash"))).is_equal("mash_gauntlets")
	picker.close()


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
	assert_object(battle.hud._cards[unit.key]._ring._texture).is_same(unit.skin.portrait)

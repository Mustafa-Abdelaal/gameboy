extends GdUnitTestSuite
## A hero without a body (no model) or without moves (no move animations) is offered
## by no menu, in developer mode too, and every list of heroes written in content/ holds only finished heroes.

const SAVE := "user://test_hidden_heroes_tmp.cfg"
const UNFINISHED: Array[StringName] = [&"kurama"]
const FINISHED: Array[StringName] = [&"archer", &"mydei", &"saber", &"welt", &"kiana", &"alice", &"madara", &"phainon",
		&"raiden_mei", &"gilgamesh", &"gintoki", &"jotaro", &"kenshiro", &"mash", &"shirou", &"sonic", &"acheron", &"kafka", &"himeko", &"jingliu", &"shisui", &"silwolf", &"train", &"minato_edo", &"hashirama", &"lancer"]

var _was_developer: bool


func before_test() -> void:
	_was_developer = AnimationMapStore.developer_mode()
	SaveStore.path_override = SAVE
	DirAccess.remove_absolute(SAVE)
	AnimationMapStore.set_developer_mode(true)
	RunSetup.squad = [] as Array[CharacterData]
	RunSetup.picked_squad = false


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	AnimationMapStore.set_developer_mode(_was_developer)


func _heroes() -> Array[CharacterData]:
	var out: Array[CharacterData] = []
	for res in Content.registry.all_of(&"CharacterData"):
		out.append(res as CharacterData)
	return out


func _open(path: String) -> Node:
	var screen: Node = load(path).instantiate()
	add_child(screen)
	auto_free(screen)
	return screen


func _all_finished(heroes: Array, where: String) -> void:
	for hero: CharacterData in heroes:
		assert_bool(RosterGrid.is_finished(hero)).override_failure_message("%s offers %s" % [where, hero.id]).is_true()


func test_the_shared_rule_leaves_out_heroes_without_a_body_or_moves() -> void:
	var offered := RosterGrid.offered(_heroes())
	assert_array(offered).is_not_empty()
	_all_finished(offered, "the rule")
	for id in UNFINISHED:
		assert_bool(offered.has(Content.registry.character(id))).override_failure_message(String(id)).is_false()
	for id in FINISHED:
		assert_bool(offered.has(Content.registry.character(id))).override_failure_message(String(id)).is_true()


func test_team_select_and_the_collection_offer_none_even_from_a_saved_squad() -> void:
	SaveStore.save_squad(PackedStringArray(["kurama", "welt"]))
	var team := _open("res://game/main/team_select.tscn")
	_all_finished((team._roster as RosterGrid).heroes(), "team select")
	_all_finished(team._slots.filter(func(h: CharacterData) -> bool: return h != null), "the saved squad")
	team.queue_free()
	var gallery := _open("res://game/gallery/gallery.tscn")
	_all_finished((gallery._roster as RosterGrid).heroes(), "the Collection")


func test_the_main_menu_stands_no_unfinished_hero_in_its_place() -> void:
	SaveStore.save_squad(PackedStringArray(["kurama", "welt", "mash"]))
	var menu := _open("res://game/main/main_menu.tscn")
	assert_str((menu.find_child("Name", true, false) as Label).text).is_equal(Content.registry.character(&"welt").display_name)
	_all_finished(menu._squad._heroes, "the menu's squad")


func test_every_list_of_heroes_in_content_has_only_finished_heroes() -> void:
	var registry := Content.registry
	_all_finished(registry.meta().starting_roster, "the run's squad pick")
	_all_finished(registry.run_config().roster, "the run's summon and shop")
	var endless := registry.endless()
	_all_finished(endless.squad + endless.back_row + endless.support, "Endless")
	_all_finished((load("res://content/sandbox.tres") as SandboxConfig).party, "the test battle")
	for id in registry.ids_of(&"EncounterData"):
		_all_finished(registry.encounter(id).party, "battle %s" % id)

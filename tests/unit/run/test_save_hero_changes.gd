extends GdUnitTestSuite
## A saved run after the hero or weapon list changed: what left the game is taken out and paid back, the run
## goes on; a save that cannot go on says why in the menu and stays on disk.

## A path of its own, so the owner's saved run (user://run_save.json) is never touched.
const SAVE := "user://test_save_hero_changes_tmp.cfg"
const MENU := "res://game/main/main_menu.tscn"

var registry: ContentRegistry
var config: RunConfig


func before_test() -> void:
	registry = Content.registry
	config = registry.run_config()
	SaveStore.path_override = SAVE
	RunSession.profile = MetaProfile.new()


func after_test() -> void:
	SaveStore.delete_run()
	SaveStore.delete_profile()
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSession.profile = null
	RunSession.clear()


## A run with two heroes in the front row and nobody else.
func _run() -> RunState:
	var run := RunState.new(config, registry.balance(), [], [], &"short", 7)
	run.team.board.slots.fill(null)
	run.team.bench.slots.fill(null)
	for i in 2:
		run.team.board.slots[i] = OwnedHero.make(config.characters[i].character)
	run.gold = 10  # tune-ok: any amount
	return run


func _saved(run: RunState) -> Dictionary:
	return JSON.parse_string(JSON.stringify(run.to_dict()))


func test_every_hero_of_the_run_counts_as_in_the_game() -> void:
	for row in config.characters:
		assert_bool(RunState.hero_available(config, row.character)).override_failure_message(str(row.character.id)).is_true()


func test_an_unknown_hero_is_taken_out_and_paid_back() -> void:
	var run := _run()
	var data := _saved(run)
	var paid := run.sell_value(run.team.board.slots[1])
	data["board"][1]["id"] = "nobody"
	data["board"][1]["name"] = "Nobody"
	data["pool"]["nobody"] = 3
	data["shop"][0] = "nobody"
	var loaded := RunState.from_dict(data, registry)
	assert_int(loaded.owned.size()).is_equal(1)
	assert_int(loaded.gold).is_equal(run.gold + paid)
	assert_object(loaded.shop.offers[0]).is_null()
	assert_array(loaded.load_notes).contains_exactly(["Nobody is no longer in the game; you got %d gold back." % paid])


func test_a_save_without_stored_values_still_pays_something() -> void:
	var data := _saved(_run())
	data["board"][1] = {"id": "old_hero", "rank": 2}
	var loaded := RunState.from_dict(data, registry)
	assert_int(loaded.gold).is_greater(10)
	assert_str(loaded.load_notes[0]).starts_with("Old Hero is no longer in the game")


func test_an_unknown_weapon_is_taken_out_and_paid_back() -> void:
	var run := _run()
	run.bag.add(OwnedWeapon.make(config.weapons[0]))
	run.team.board.slots[0].weapon = OwnedWeapon.make(config.weapons[1])
	var data := _saved(run)
	var paid := run.weapon_sell_value(run.bag.items[0])
	var held := run.weapon_sell_value(run.team.board.slots[0].weapon)
	data["weapon_bag"][0]["id"] = "no_such_weapon"
	data["board"][0]["weapon"]["id"] = "no_other_weapon"
	data["weapon_shop"][0] = "no_such_weapon"
	var loaded := RunState.from_dict(data, registry)
	assert_array(loaded.bag.items).is_empty()
	assert_object(loaded.team.board.slots[0].weapon).is_null()
	assert_int(loaded.owned.size()).is_equal(2)
	assert_int(loaded.gold).is_equal(run.gold + paid + held)
	assert_int(loaded.load_notes.size()).is_equal(2)


func test_the_lost_front_hero_is_replaced_from_the_bench_and_his_weapon_kept() -> void:
	var run := _run()
	run.team.board.slots[1] = null
	run.team.board.slots[0].weapon = OwnedWeapon.make(config.weapons[0])
	run.team.bench.slots[2] = OwnedHero.make(config.characters[2].character)
	var data := _saved(run)
	data["board"][0]["id"] = "nobody"
	var loaded := RunState.from_dict(data, registry)
	assert_object(loaded.team.board.slots[0].data).is_same(config.characters[2].character)
	assert_object(loaded.team.bench.slots[2]).is_null()
	assert_bool(loaded.can_fight()).is_true()
	assert_int(loaded.bag.items.size()).is_equal(1)


func test_the_lost_front_hero_is_replaced_from_the_back_row() -> void:
	var run := _run()
	run.team.board.slots[1] = null
	run.team.board.slots[config.front_size] = OwnedHero.make(config.characters[2].character)
	var data := _saved(run)
	data["board"][0]["id"] = "nobody"
	var loaded := RunState.from_dict(data, registry)
	assert_object(loaded.team.board.slots[0].data).is_same(config.characters[2].character)
	assert_object(loaded.team.board.slots[config.front_size]).is_null()


func test_no_hero_left_cannot_load_and_says_why() -> void:
	var data := _saved(_run())
	for i in 2:
		data["board"][i]["id"] = "nobody"
	SaveStore.save_run(data)
	assert_bool(RunSession.resume()).is_false()
	assert_str(RunSession.load_problem()).is_equal("Your saved run could not be loaded: none of its heroes are in the game any more.")
	assert_bool(SaveStore.has_run()).is_true()


func test_an_old_save_shows_its_reason_in_the_menu_and_stays() -> void:
	var data := _saved(_run())
	data["version"] = RunState.SAVE_VERSION - 1
	SaveStore.save_run(data)
	var menu: Control = auto_free(load(MENU).instantiate())
	add_child(menu)
	var line := menu.find_child("LoadProblem", true, false) as Label
	assert_str(line.text).is_equal("Your saved run could not be loaded: it was made by an older version of the game.")
	assert_object(menu.find_child("ContinueButton", true, false)).is_null()
	assert_bool(SaveStore.has_run()).is_true()


func test_the_hub_says_what_left_the_game_once() -> void:
	var data := _saved(_run())
	data["board"][1]["id"] = "nobody"
	SaveStore.save_run(data)
	assert_bool(RunSession.resume()).is_true()
	var first := _hub()
	assert_object(first.find_child("LoadNotes", true, false)).is_not_null()
	assert_object(_hub().find_child("LoadNotes", true, false)).is_null()


func test_the_line_survives_closing_the_game_before_the_hub() -> void:
	var data := _saved(_run())
	data["board"][1]["id"] = "nobody"
	SaveStore.save_run(data)
	assert_bool(RunSession.resume()).is_true()
	var line := RunSession.state.load_notes[0]
	RunSession.save()  # what the reward screen does on opening
	RunSession.clear()  # the game is closed
	assert_bool(RunSession.resume()).is_true()
	assert_array(RunSession.state.load_notes).contains_exactly([line])
	_hub()
	RunSession.clear()
	assert_bool(RunSession.resume()).is_true()
	assert_array(RunSession.state.load_notes).is_empty()


func test_a_save_without_the_lines_loads_and_a_wrong_kind_is_refused() -> void:
	var data := _saved(_run())
	data.erase("load_notes")
	assert_array(RunState.from_dict(data, registry).load_notes).is_empty()
	for wrong: Variant in ["text", [1]]:
		data["load_notes"] = wrong
		assert_object(RunState.from_dict(data, registry)).is_null()


func test_the_item_shop_drops_a_weapon_taken_off_the_runs_list() -> void:
	var data := _saved(_run())
	var all := config.weapons
	var gone := all[0]
	data["weapon_shop"][0] = str(gone.id)
	config.weapons = all.duplicate()
	config.weapons.erase(gone)
	var loaded := RunState.from_dict(data, registry)
	config.weapons = all
	assert_object(loaded.weapon_shop.offers[0]).is_null()


func test_loading_again_does_not_pay_twice() -> void:
	var data := _saved(_run())
	data["board"][1]["id"] = "nobody"
	var once := RunState.from_dict(data, registry)
	var twice := RunState.from_dict(_saved(once), registry)
	assert_int(once.gold).is_greater(10)
	assert_int(twice.gold).is_equal(once.gold)
	assert_array(twice.load_notes).is_equal(once.load_notes)


func test_a_lost_support_hero_and_a_lost_bench_hero_are_paid_back() -> void:
	var run := _run()
	var support := run.team.board.slots.size() - 1
	run.team.board.slots[support] = OwnedHero.make(config.characters[2].character)
	run.team.bench.slots[0] = OwnedHero.make(config.characters[3].character)
	var paid := run.sell_value(run.team.board.slots[support]) + run.sell_value(run.team.bench.slots[0])
	var data := _saved(run)
	data["board"][support]["id"] = "nobody"
	data["bench"][0]["id"] = "no_one"
	var loaded := RunState.from_dict(data, registry)
	assert_object(loaded.team.board.slots[support]).is_null()
	assert_object(loaded.team.bench.slots[0]).is_null()
	assert_int(loaded.owned.size()).is_equal(2)
	assert_int(loaded.gold).is_equal(run.gold + paid)
	assert_int(loaded.load_notes.size()).is_equal(2)


func test_a_lost_hero_whose_weapon_is_gone_too_pays_for_both() -> void:
	var run := _run()
	run.team.board.slots[1].weapon = OwnedWeapon.make(config.weapons[0])
	var paid := run.sell_value(run.team.board.slots[1])
	var held := run.weapon_sell_value(run.team.board.slots[1].weapon)
	var data := _saved(run)
	data["board"][1]["id"] = "nobody"
	data["board"][1]["weapon"]["id"] = "no_such_weapon"
	var loaded := RunState.from_dict(data, registry)
	assert_array(loaded.bag.items).is_empty()
	assert_int(loaded.gold).is_equal(run.gold + paid + held)
	assert_int(loaded.load_notes.size()).is_equal(2)


func test_a_hero_on_the_list_with_no_body_or_no_moves_is_paid_back() -> void:
	var run := _run()
	var hero := run.team.board.slots[1].data
	var paid := run.sell_value(run.team.board.slots[1])
	var data := _saved(run)
	var skin := hero.default_skin
	var no_moves := SkinData.new()
	no_moves.model_scene = skin.worn().model_scene
	for broken: SkinData in [null, no_moves]:
		hero.default_skin = broken
		var loaded := RunState.from_dict(data, registry)
		hero.default_skin = skin
		assert_int(loaded.owned.size()).is_equal(1)
		assert_int(loaded.gold).is_equal(run.gold + paid)
		assert_int(loaded.load_notes.size()).is_equal(1)


func _hub() -> Control:
	var hub: Control = auto_free(load(RunSession.MAP_SCENE).instantiate())
	add_child(hub)
	return hub

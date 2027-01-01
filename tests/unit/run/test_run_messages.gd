extends GdUnitTestSuite
## What the run's screens say must be true: merged ranks, the stop counter, the run length, a full team,
## the weapon shop's team size and each weapon's picture.

const SAVE := "user://test_run_messages_tmp.cfg"

var registry: ContentRegistry
var config: RunConfig


func before_test() -> void:
	SaveStore.path_override = SAVE
	registry = Content.registry
	config = registry.run_config()


func after_test() -> void:
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSession.clear()


func _run() -> RunState:
	return RunState.new(config, registry.balance(), config.roster.duplicate(), registry.upgrades(), &"short", 7)


func _open(scene: String, run: RunState) -> Node:
	RunSession.state = run
	var screen: Node = load(scene).instantiate()
	add_child(screen)
	auto_free(screen)
	for i in 4:
		await get_tree().process_frame
	return screen


func _texts(root: Node) -> String:
	var out := PackedStringArray()
	for label: Label in root.find_children("*", "Label", true, false):
		out.append(label.text)
	return "\n".join(out)


func test_a_merged_hero_with_a_weapon_shows_the_numbers_a_fight_uses() -> void:
	var run := _run()
	var hero := OwnedHero.make(config.characters[0].character)
	hero.rank = 2  # tune-ok: one merge
	hero.weapon = OwnedWeapon.make(registry.all_of(&"WeaponData")[0])
	var fight := run.make_combatant(hero, 0, Board.Zone.FRONT)
	var hub := await _open("res://game/run_ui/team_hub.tscn", run)
	var panel := hub.find_child("HeroPanel", true, false)
	panel.call("show_hero", hero)
	assert_str(_texts(panel)).contains("Health %d    Attack %d" % [fight.max_hp, fight.attack])
	assert_int(fight.max_hp).is_greater(run.ranked_stats(hero)["max_hp"])


func test_an_old_save_offers_a_hero_added_since() -> void:
	var pool := CharacterPool.new(config)
	var saved := pool.to_dict()
	var added := config.characters[0].character.id
	saved.erase(str(added))
	assert_bool(pool.load_dict(saved)).is_true()
	assert_int(pool.count(added)).is_equal(config.pool_copies)


func test_the_hub_counts_stops_on_the_path_not_every_node() -> void:
	var run := _run()
	var hub := await _open("res://game/run_ui/team_hub.tscn", run)
	assert_str(_texts(hub)).contains("Stops cleared: 0 / %d" % run.map.layers.size())


func test_a_full_team_at_the_top_level_is_not_told_to_buy_xp() -> void:
	var run := _run()
	run.level = run.max_level()
	var hub: RunTeamHub = await _open("res://game/run_ui/team_hub.tscn", run)
	assert_str(hub._team_full_text()).not_contains("XP").contains("extra team slot")
	run.bonus_team_slots = config.bonus_team_slots_max
	assert_str(hub._team_full_text()).not_contains("XP").not_contains("extra team slot")


func test_the_weapon_shop_shows_the_team_size() -> void:
	var run := _run()
	run.enter_item_shop()
	var shop := await _open("res://game/run_ui/item_shop_screen.tscn", run)
	var label := shop.find_child("TeamSize", true, false) as Label
	assert_str(label.text).is_equal("Team %d/%d" % [run.team.board.heroes().size(), run.team_limit()])


## The screen says "about N stops" while each map rolls its own layer sizes, so one map can be two off
## (a long run has 11 to 14). The number must be close on average, and never further off than that.
func test_the_length_screen_counts_stops() -> void:
	const MAPS := 200  # tune-ok: seeds to average over
	for difficulty in config.difficulties:
		var stops := RunMap.expected_stops(config, difficulty.node_count)
		var total := 0
		for rng_seed in MAPS:
			var length := RunMap.generate(config, difficulty.node_count, rng_seed).layers.size()
			total += length
			assert_int(absi(length - stops)).is_less_equal(2)
		assert_float(absf(float(total) / MAPS - stops)).is_less_equal(1.0)


func test_a_weapon_that_is_no_sword_does_not_draw_one() -> void:
	for id in [&"welt", &"madara", &"mydei", &"kenshiro", &"jotaro", &"sonic", &"shirou"]:
		var found := false
		for weapon: WeaponData in registry.all_of(&"WeaponData"):
			if weapon.signature_owner == id:
				found = true
				assert_str(str(weapon.picture_id())).is_not_equal("sword")
		assert_bool(found).is_true()


func test_the_length_panel_names_stops_like_its_buttons() -> void:
	var screen := await _open("res://game/run_ui/run_difficulty.tscn", _run())
	var chosen := config.difficulties[0]
	screen.call("_show", chosen)
	var stops := "about %d stops" % RunMap.expected_stops(config, chosen.node_count)
	assert_str((screen.get("_name") as Label).text).contains(stops)
	assert_str(_texts(screen)).not_contains("nodes")


func test_a_bench_card_shows_the_weapon_s_own_picture() -> void:
	var run := _run()
	var fan: WeaponData = registry.all_of(&"WeaponData").filter(
			func(w: WeaponData) -> bool: return w.signature_owner == &"madara")[0]
	var hero := OwnedHero.make(config.characters[0].character)
	hero.weapon = OwnedWeapon.make(fan)
	run.team.bench.slots[0] = hero
	var hub := await _open("res://game/run_ui/team_hub.tscn", run)
	var card := hub.find_child("Bench_0", true, false)
	var glyphs := card.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is WeaponGlyph)
	assert_int(glyphs.size()).is_equal(1)
	assert_str(str((glyphs[0] as WeaponGlyph).weapon_class)).is_equal(str(fan.picture_id()))


func test_back_on_the_hub_asks_before_it_quits() -> void:
	var hub: RunTeamHub = await _open("res://game/run_ui/team_hub.tscn", _run())
	var went: Array[String] = []
	hub._fade_to = func(path: String) -> void: went.append(path)
	hub._on_back()
	var box := hub.find_child("ChoiceBox", true, false) as ChoiceBox
	assert_str(box.buttons[0].text).is_equal("No")
	assert_bool(box.buttons[0].has_focus()).is_true()
	box.answer(0)
	await get_tree().process_frame
	assert_array(went).is_empty()
	assert_object(RunSession.state).is_not_null()
	hub._on_back()
	(hub.find_child("ChoiceBox", true, false) as ChoiceBox).answer(1)
	await get_tree().process_frame
	assert_array(went).contains_exactly([RunSession.MENU_SCENE])


func test_a_message_stands_in_front_of_the_shop() -> void:
	var hub: RunTeamHub = await _open("res://game/run_ui/team_hub.tscn", _run())
	hub._open_shop()
	await get_tree().process_frame
	hub._flash("Merged!")
	assert_int(hub._message.z_index).is_greater(hub._modal.z_index)
	assert_float(hub._message.get_global_rect().end.y).is_less(hub.size.y / 2.0)


func test_switched_off_buttons_say_why() -> void:
	var run := _run()
	run.gold = 0
	var hub: RunTeamHub = await _open("res://game/run_ui/team_hub.tscn", run)
	hub._open_shop()
	assert_str((hub._modal.find_child("BuyXPWhy", true, false) as Label).text).is_equal("Not enough gold")
	hub._close_shop()
	hub._open_weapons()
	assert_str((hub._weapon_modal.find_child("UnequipWhy", true, false) as Label).text).is_equal("Pick a hero first")
	run.enter_item_shop()
	var shop := await _open("res://game/run_ui/item_shop_screen.tscn", run)
	for node_name: String in ["RefreshWhy", "BonusWhy"]:
		assert_str((shop.find_child(node_name, true, false) as Label).text).is_equal("Not enough gold")

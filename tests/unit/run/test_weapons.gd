extends GdUnitTestSuite
## Weapons (spec 05): drops, merging, equipping, the class and signature rules in a fight, the item shop, saving.

var registry: ContentRegistry
var config: RunConfig


func before_test() -> void:
	registry = ContentRegistry.new()
	registry.load_all()
	config = registry.run_config()


func _run(seed_value := 7) -> RunState:
	return RunState.new(config, registry.balance(), [], [], &"short", seed_value)


func _weapon(id: StringName, rank := 1) -> OwnedWeapon:
	return OwnedWeapon.make(registry.weapon(id), rank)


## A run whose board is empty except one hero of `character_id` in the front row (slot 0).
func _run_with_hero(character_id: StringName) -> RunState:
	var run := _run()
	for i in run.team.board.slots.size():
		run.team.board.slots[i] = null
	for i in run.team.bench.slots.size():
		run.team.bench.slots[i] = null
	run.team.board.slots[0] = OwnedHero.make(registry.character(character_id))
	return run


func _combatant(run: RunState, hero: OwnedHero) -> Combatant:
	return run.make_combatant(hero, 0, Board.Zone.FRONT)


# --- drops ---

func test_draw_is_the_same_for_the_same_seed() -> void:
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 5
	b.seed = 5
	for i in 20:
		assert_str(WeaponShop.draw(config, a, 0.0).id).is_equal(WeaponShop.draw(config, b, 0.0).id)


func test_draw_follows_the_rarity_weights_and_the_boost() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var custom: RunConfig = config.duplicate()
	custom.weapon_rarity_weights = [0.0, 0.0, 1.0] as Array[float]
	for i in 10:
		assert_int(WeaponShop.draw(custom, rng, 0.0).rarity).is_equal(3)
	custom.weapon_rarity_weights = [1.0, 0.0, 0.0] as Array[float]
	for i in 10:
		assert_int(WeaponShop.draw(custom, rng, 0.0).rarity).is_equal(1)
	# the reward-node boost adds to the rarity-3 weight: a huge boost makes every drop rarity 3
	for i in 10:
		assert_int(WeaponShop.draw(custom, rng, 1000000.0).rarity).is_equal(3)


func test_a_won_fight_drops_the_configured_number_of_weapons() -> void:
	var run := _run()
	run.choose_node(run.available_nodes()[0].id)
	while run.current().kind == RunNode.Kind.REWARD:
		run.open_reward()
		run.choose_node(run.available_nodes()[0].id)
	var sim := run.start_battle()
	sim.outcome = BattleSim.Outcome.VICTORY
	run.finish_battle(sim)
	assert_int(run.last_weapon_drops.size()).is_equal(config.weapon_drops_per_node)
	assert_int(run.weapon_bag().size()).is_equal(config.weapon_drops_per_node)


# --- merging ---

func test_three_bag_copies_merge_into_one_of_the_next_rank() -> void:
	var run := _run()
	for i in 3:
		run.bag.add(_weapon(&"saber_weapon"))
	assert_int(WeaponMerge.merge(run.bag, run.team, config)).is_equal(1)
	assert_int(run.bag.items.size()).is_equal(1)
	assert_int(run.bag.items[0].rank).is_equal(2)


func test_an_equipped_copy_counts_and_stays_equipped() -> void:
	var run := _run_with_hero(&"mydei")
	var hero := run.team.board.slots[0]
	hero.weapon = _weapon(&"saber_weapon")
	run.bag.add(_weapon(&"saber_weapon"))
	run.bag.add(_weapon(&"saber_weapon"))
	WeaponMerge.merge(run.bag, run.team, config)
	assert_int(run.bag.items.size()).is_equal(0)
	assert_int(hero.weapon.rank).is_equal(2)


func test_merging_stops_at_the_max_rank() -> void:
	var run := _run()
	for i in 3:
		run.bag.add(_weapon(&"saber_weapon", config.weapon_max_rank))
	assert_int(WeaponMerge.merge(run.bag, run.team, config)).is_equal(0)


func test_merged_hero_keeps_the_board_copys_weapon_and_returns_the_others() -> void:
	var run := _run_with_hero(&"mydei")
	var board_hero := run.team.board.slots[0]
	board_hero.weapon = _weapon(&"saber_weapon")
	var b1 := OwnedHero.make(registry.character(&"mydei"))
	b1.weapon = _weapon(&"kiana_weapon")
	run.team.add_to_bench(b1)
	run.team.add_to_bench(OwnedHero.make(registry.character(&"mydei")))
	run._merge_all()
	assert_int(run.team.all_heroes().size()).is_equal(1)
	assert_str(board_hero.weapon.data.id).is_equal(&"saber_weapon")
	assert_int(run.bag.items.size()).is_equal(1)
	assert_str(run.bag.items[0].data.id).is_equal(&"kiana_weapon")


func test_selling_a_hero_returns_its_weapon_to_the_bag() -> void:
	var run := _run()
	var hero := run.team.board.heroes()[0]
	hero.weapon = _weapon(&"saber_weapon")
	var place := RunTeam.Place.BOARD
	var index := run.team.board.slots.find(hero)
	assert_bool(run.sell_hero(place, index)).is_true()
	assert_int(run.bag.items.size()).is_equal(1)


# --- equipping ---

func test_any_hero_can_hold_any_weapon_and_equip_swaps() -> void:
	var run := _run_with_hero(&"mydei")
	run.bag.add(_weapon(&"madara_weapon"))
	run.bag.add(_weapon(&"alice_weapon"))
	assert_bool(run.equip_weapon(0, RunTeam.Place.BOARD, 0)).is_true()
	assert_str(run.team.board.slots[0].weapon.data.id).is_equal(&"madara_weapon")
	assert_int(run.bag.items.size()).is_equal(1)
	assert_bool(run.equip_weapon(0, RunTeam.Place.BOARD, 0)).is_true()
	assert_str(run.team.board.slots[0].weapon.data.id).is_equal(&"alice_weapon")
	assert_str(run.bag.items[0].data.id).is_equal(&"madara_weapon")
	assert_bool(run.equip_weapon(5, RunTeam.Place.BOARD, 0)).is_false()
	assert_bool(run.equip_weapon(0, RunTeam.Place.BOARD, 3)).is_false()


func test_unequip_needs_a_free_bag_slot() -> void:
	var run := _run_with_hero(&"mydei")
	run.team.board.slots[0].weapon = _weapon(&"archer_weapon")
	assert_bool(run.unequip_weapon(RunTeam.Place.BOARD, 0)).is_true()
	assert_int(run.bag.items.size()).is_equal(1)
	assert_bool(run.unequip_weapon(RunTeam.Place.BOARD, 0)).is_false()
	run.equip_weapon(0, RunTeam.Place.BOARD, 0)
	for i in config.weapon_bag_size:
		run.bag.add(_weapon(&"alice_weapon", 2))
	assert_bool(run.unequip_weapon(RunTeam.Place.BOARD, 0)).is_false()


func test_weapon_moves_with_the_hero_between_bench_and_board() -> void:
	var run := _run_with_hero(&"mydei")
	var hero := run.team.board.slots[0]
	hero.weapon = _weapon(&"archer_weapon")
	assert_bool(run.move_hero(RunTeam.Place.BOARD, 0, RunTeam.Place.BENCH, 2)).is_true()
	assert_object(run.team.bench.slots[2].weapon).is_same(hero.weapon)


# --- in a fight ---

func test_stats_are_added_times_the_rank_factor() -> void:
	var run := _run_with_hero(&"kiana")
	var hero := run.team.board.slots[0]
	var plain := _combatant(run, hero)
	hero.weapon = _weapon(&"madara_weapon", 2)
	var armed := _combatant(run, hero)
	var w := registry.weapon(&"madara_weapon")
	var factor := config.weapon_rank_multiplier(2)
	assert_int(armed.attack - plain.attack).is_equal(roundi(w.attack * factor))
	assert_int(armed.max_hp - plain.max_hp).is_equal(roundi(w.max_hp * factor))
	assert_int(armed.speed - plain.speed).is_equal(roundi(w.speed * factor))


func test_on_class_wielder_gets_the_normal_effect_scaled_by_rank() -> void:
	var run := _run_with_hero(&"saber")  # a sword
	var hero := run.team.board.slots[0]
	hero.weapon = _weapon(&"madara_weapon", 2)  # a sword: attack up
	var unit := _combatant(run, hero)
	assert_int(unit.innate_statuses.size()).is_equal(1)
	var base := registry.weapon(&"madara_weapon").normal_effects[0] as StatChangeEffect
	assert_float((unit.innate_statuses[0] as StatChangeEffect).share).is_equal_approx(base.share * config.weapon_rank_multiplier(2), 0.0001)


func test_off_class_wielder_gets_stats_only() -> void:
	var run := _run_with_hero(&"kiana")
	var hero := run.team.board.slots[0]
	hero.weapon = _weapon(&"madara_weapon")  # a sword
	var unit := _combatant(run, hero)
	assert_array(unit.innate_statuses).is_empty()
	assert_int(unit.attack).is_greater(_combatant(run, OwnedHero.make(registry.character(&"kiana"))).attack)


func test_the_effect_is_a_permanent_status_in_the_fight() -> void:
	var run := _run_with_hero(&"saber")
	run.team.board.slots[0].weapon = _weapon(&"madara_weapon")
	run.choose_node(run.available_nodes()[0].id)
	while run.current().kind == RunNode.Kind.REWARD:
		run.open_reward()
		run.choose_node(run.available_nodes()[0].id)
	var sim := run.start_battle()
	var unit := sim.party[0]
	assert_int(unit.statuses.size()).is_equal(1)
	assert_bool(unit.statuses[0].permanent).is_true()
	assert_float(unit.effective_attack()).is_greater(unit.attack)
	var turns := unit.statuses[0].turns_left
	sim._count_down_statuses(unit, [] as Array[BattleEvent])
	assert_int(unit.statuses.size()).is_equal(1)
	assert_int(unit.statuses[0].turns_left).is_equal(turns)


func test_only_the_signature_owner_gets_the_signature_move_and_can_use_it() -> void:
	var run := _run_with_hero(&"kiana")
	var kiana := run.team.board.slots[0]
	kiana.weapon = _weapon(&"kiana_weapon")
	var moves := _combatant(run, kiana).moves
	var signature := registry.weapon(&"kiana_weapon").signature_move
	assert_array(moves).contains([signature])
	assert_int(moves.size()).is_equal(registry.character(&"kiana").all_moves().size() + 1)
	# another gun hero holding it gets the effect but no extra move
	var gunner := registry.character(&"saber").duplicate() as CharacterData  # no second gun hero in runs
	gunner.weapon_class = &"gun"
	var other := OwnedHero.make(gunner)
	other.weapon = _weapon(&"kiana_weapon")
	assert_array(_combatant(run, other).moves).not_contains([signature])
	# the sim treats it as a normal turn move
	var sim := BattleSim.new([], [registry.enemy(&"aml_minion02")], registry.balance(), 1)
	var unit := _combatant(run, kiana)
	unit.speed = 9999
	sim.adopt_party([unit] as Array[Combatant])
	assert_array(sim.available_actions()).contains([signature])
	assert_array(sim.usable_actions()).contains([signature])


# --- item shop ---

func test_buying_needs_an_open_shop_gold_and_bag_room() -> void:
	var run := _run()
	run.gold = 1000
	assert_bool(run.buy_weapon_offer(0)).is_false()
	run.enter_item_shop()
	assert_int(run.weapon_offers().size()).is_equal(config.item_shop_size)
	var offer := run.weapon_offers()[0]
	var price := run.weapon_offer_price(0)
	assert_int(price).is_equal(config.weapon_price(offer.rarity))
	assert_bool(run.buy_weapon_offer(0)).is_true()
	assert_int(run.gold).is_equal(1000 - price)
	assert_int(run.bag.items.size()).is_equal(1)
	assert_object(run.weapon_offers()[0]).is_null()
	run.gold = 0
	assert_bool(run.can_buy_weapon_offer(1)).is_false()


func test_refresh_costs_gold_and_buying_every_offer_refreshes_free() -> void:
	var run := _run()
	run.enter_item_shop()
	run.gold = config.item_shop_refresh_cost
	assert_bool(run.refresh_weapon_shop()).is_true()
	assert_int(run.gold).is_equal(0)
	assert_bool(run.refresh_weapon_shop()).is_false()
	run.gold = 10000
	var before := run.gold
	var spent := 0
	for slot in config.item_shop_size:
		spent += run.weapon_offer_price(slot)
		assert_bool(run.buy_weapon_offer(slot)).is_true()
	assert_int(run.gold).is_equal(before - spent)
	for o in run.weapon_offers():
		assert_object(o).is_not_null()


func test_selling_a_weapon_pays_price_times_copies() -> void:
	var run := _run()
	run.bag.add(_weapon(&"archer_weapon", 3))  # rarity 2, rank 3 = 9 copies
	var expected := config.weapon_price(2) * config.weapon_merge_copies * config.weapon_merge_copies
	assert_int(run.weapon_sell_value(run.bag.items[0])).is_equal(expected)
	assert_bool(run.sell_weapon(0)).is_true()
	assert_int(run.gold).is_equal(expected)
	assert_bool(run.sell_weapon(0)).is_false()


# --- item shop is a special reward-node shop ---

func _first_reward(run: RunState) -> RunNode:
	for n in run.map.nodes:
		if n.kind == RunNode.Kind.REWARD:
			return n
	return null


## Opens the first reward node of the map as the current node, with the shop forced on or off.
func _open_reward_node(run: RunState, has_shop: bool) -> void:
	var node := _first_reward(run)
	node.has_item_shop = has_shop
	run.current_node = node.id
	run._node_open = true
	run.open_reward()


func test_only_reward_nodes_can_have_an_item_shop() -> void:
	var always := config.reward_item_shop_chance
	config.reward_item_shop_chance = 1.0
	var map := RunMap.generate(config, 12, 5)
	for n in map.nodes:
		assert_bool(n.has_item_shop).is_equal(n.kind == RunNode.Kind.REWARD)
	config.reward_item_shop_chance = 0.0
	for n in RunMap.generate(config, 12, 5).nodes:
		assert_bool(n.has_item_shop).is_false()
	config.reward_item_shop_chance = always


func test_item_shop_draw_is_deterministic_and_does_not_change_the_layout() -> void:
	var always := config.reward_item_shop_chance
	config.reward_item_shop_chance = 0.5
	var a := RunMap.generate(config, 14, 9)
	var b := RunMap.generate(config, 14, 9)
	config.reward_item_shop_chance = 0.0
	var c := RunMap.generate(config, 14, 9)
	config.reward_item_shop_chance = always
	for i in a.nodes.size():
		assert_bool(a.nodes[i].has_item_shop).is_equal(b.nodes[i].has_item_shop)
		assert_int(a.nodes[i].kind).is_equal(c.nodes[i].kind)
		assert_array(a.nodes[i].next).is_equal(c.nodes[i].next)


func test_opening_a_reward_node_with_a_shop_enters_it_and_leaving_discards_the_offers() -> void:
	var run := _run()
	_open_reward_node(run, true)
	assert_bool(run.item_shop_here()).is_true()
	assert_int(run.weapon_offers().size()).is_equal(config.item_shop_size)
	assert_object(run.weapon_offers()[0]).is_not_null()
	run.leave_item_shop()
	assert_bool(run.item_shop_here()).is_false()
	for o in run.weapon_offers():
		assert_object(o).is_null()
	run.gold = 1000
	assert_bool(run.buy_weapon_offer(0)).is_false()
	assert_bool(run.refresh_weapon_shop()).is_false()


func test_a_reward_node_without_a_shop_has_none_and_choosing_a_node_leaves_the_shop() -> void:
	var run := _run()
	_open_reward_node(run, false)
	assert_bool(run.item_shop_here()).is_false()
	var other := _run()
	_open_reward_node(other, true)
	other.choose_node(other.available_nodes()[0].id)
	assert_bool(other.item_shop_here()).is_false()


func test_save_mid_node_keeps_the_open_shop_and_its_offers() -> void:
	var a := _run(11)
	_open_reward_node(a, true)
	a.gold = 1000
	a.buy_weapon_offer(0)
	var b := RunState.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())), registry)
	assert_object(b).is_not_null()
	assert_bool(b.item_shop_here()).is_true()
	assert_array(b.weapon_shop.to_array()).is_equal(a.weapon_shop.to_array())
	a.leave_item_shop()
	var c := RunState.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())), registry)
	assert_bool(c.item_shop_here()).is_false()
	assert_bool(c.buy_weapon_offer(1)).is_false()


# --- saving ---

func test_save_round_trip_keeps_weapons_shop_and_equipment() -> void:
	var a := _run(11)
	a.enter_item_shop()
	a.bag.add(_weapon(&"saber_weapon", 2))
	a.team.board.heroes()[0].weapon = _weapon(&"madara_weapon", 3)
	var b := RunState.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())), registry)
	assert_object(b).is_not_null()
	assert_str(b.bag.items[0].data.id).is_equal(&"saber_weapon")
	assert_int(b.bag.items[0].rank).is_equal(2)
	assert_array(b.weapon_shop.to_array()).is_equal(a.weapon_shop.to_array())
	assert_str(b.team.board.heroes()[0].weapon.data.id).is_equal(&"madara_weapon")
	assert_int(b.team.board.heroes()[0].weapon.rank).is_equal(3)
	# the weapon stream continues the same way
	assert_str(WeaponShop.draw(config, a._weapon_rng, 0.0).id).is_equal(WeaponShop.draw(config, b._weapon_rng, 0.0).id)


func test_a_save_naming_an_unknown_weapon_is_discarded() -> void:
	var data := _run().to_dict()
	data["weapon_bag"] = [{"id": "no_such_weapon", "rank": 1}]
	assert_object(RunState.from_dict(data, registry)).is_null()


func test_every_map_has_a_weapon_shop() -> void:
	for difficulty in config.difficulties:
		for seed_value in 300:
			var map := RunMap.generate(config, difficulty.node_count, seed_value)
			assert_bool(map.nodes.any(func(n: RunNode) -> bool: return n.has_item_shop)).override_failure_message(
				"%s map %d has no weapon shop" % [difficulty.id, seed_value]).is_true()

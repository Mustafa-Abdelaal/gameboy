extends GdUnitTestSuite
## The hub economy (spec 04): pool, character shop, buying, board and bench moves, merging, reward nodes.

var registry: ContentRegistry
var config: RunConfig


func before_test() -> void:
	registry = Content.registry
	config = registry.run_config()


func _run(seed_value := 7) -> RunState:
	return RunState.new(config, registry.balance(), [], [], &"short", seed_value)


func _char(id: StringName) -> CharacterData:
	return registry.character(id)


## A hero the run's random starting squad does not hold, so a merge test starts from zero copies.
func _unowned(run: RunState) -> StringName:
	for row in config.characters:
		if run.team.count_of(row.character.id, 1) == 0:
			return row.character.id
	return &""


# --- pool ---

func test_pool_starts_with_the_configured_copies_of_every_character() -> void:
	var pool := CharacterPool.new(config)
	for row in config.characters:
		assert_int(pool.count(row.character.id)).is_equal(config.pool_copies)
	assert_int(pool.count(&"kiana")).is_equal(27)


func test_pool_remove_stops_at_zero() -> void:
	var pool := CharacterPool.new(config)
	for i in config.pool_copies:
		assert_bool(pool.remove(&"saber")).is_true()
	assert_bool(pool.remove(&"saber")).is_false()
	assert_int(pool.count(&"saber")).is_equal(0)


func test_starting_squad_comes_out_of_the_pool() -> void:
	var run := _run()
	assert_int(run.pool.total()).is_equal(config.pool_copies * config.characters.size() - config.starting_squad_size)


# --- shop ---

func test_shop_shows_shop_size_offers_and_buying_takes_a_copy_to_the_bench() -> void:
	var run := _run()
	run.gold = 100
	assert_int(run.shop_offers().size()).is_equal(config.shop_size)
	var id := run.shop_offers()[0].id
	var before := run.pool.count(id)
	var gold := run.gold
	var price := run.offer_price(0)
	assert_bool(run.buy_offer(0)).is_true()
	assert_int(run.pool.count(id)).is_equal(before - 1)
	assert_int(run.gold).is_equal(gold - price)
	assert_object(run.shop_offers()[0]).is_null()
	assert_int(run.team.bench.heroes().size()).is_equal(1)


func test_prices_follow_rarity() -> void:
	assert_int(config.row_for(&"kiana").rarity).is_equal(3)
	assert_int(config.row_for(&"kiana").price).is_equal(9)
	assert_int(config.row_for(&"saber").price).is_equal(1)


func test_refresh_costs_gold_and_fails_without_it() -> void:
	var run := _run()
	run.gold = 0
	assert_bool(run.refresh_shop()).is_false()
	run.gold = config.refresh_cost
	assert_bool(run.refresh_shop()).is_true()
	assert_int(run.gold).is_equal(0)


func test_finishing_a_node_redraws_the_shop_for_free() -> void:
	var run := _run()
	run.gold = 5
	var first := run.shop.to_array()
	var node := run.available_nodes()[0]
	assert_bool(run.choose_node(node.id)).is_true()
	run.finish_node()
	assert_int(run.gold).is_equal(5)
	assert_int(run.shop_offers().size()).is_equal(config.shop_size)
	assert_array(run.shop.to_array()).is_not_equal(first)


func test_buying_every_offer_refreshes_for_free() -> void:
	var run := _run()
	run.gold = 1000
	var first := run.shop.to_array()
	for slot in config.shop_size:
		assert_bool(run.buy_offer(slot)).is_true()
		if run.team.bench.is_full():
			break
	# five buys fit on the bench; the shop must be full again and not cost extra
	assert_bool(run.shop.all_taken()).is_false()
	assert_int(run.shop_offers().size()).is_equal(config.shop_size)
	assert_array(run.shop.to_array()).is_not_equal(first)


func test_cannot_buy_with_a_full_bench_or_too_little_gold() -> void:
	var run := _run()
	run.gold = 1000
	for i in config.bench_size:
		run.team.bench.slots[i] = OwnedHero.make(_char(&"welt"))
	assert_bool(run.can_buy_offer(0)).is_false()
	assert_bool(run.buy_offer(0)).is_false()
	run.team.bench.slots[0] = null
	run.gold = 0
	var cheapest := run.offer_price(0)
	assert_bool(cheapest > 0).is_true()
	assert_bool(run.buy_offer(0)).is_false()


func test_offers_never_exceed_copies_left() -> void:
	var run := _run()
	# leave one copy of every character except kiana: no offer may repeat a character with 1 copy left
	for row in config.characters:
		while run.pool.count(row.character.id) > 1:
			run.pool.remove(row.character.id)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	run.shop.refresh(run.pool, rng, 0.0)
	var seen := {}
	for o in run.shop_offers():
		if o != null:
			assert_bool(seen.has(o.id)).is_false()
			seen[o.id] = true


func test_rarity_boost_makes_rarity_3_more_likely() -> void:
	var pool := CharacterPool.new(config)
	var shop := CharacterShop.new(config)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var plain := 0
	var boosted := 0
	for i in 400:
		shop.refresh(pool, rng, 0.0)
		plain += shop.offers.count(_char(&"kiana"))
		shop.refresh(pool, rng, config.rarity_3_boost_cap)
		boosted += shop.offers.count(_char(&"kiana"))
	assert_bool(plain > 0).is_true()
	assert_bool(boosted > plain).is_true()


# --- board and bench ---

func test_move_and_swap_between_bench_and_board() -> void:
	var run := _run()
	var a := OwnedHero.make(_char(&"welt"))
	run.team.bench.slots[0] = a
	var on_board := run.team.board.slots[0]
	assert_bool(run.move_hero(RunTeam.Place.BENCH, 0, RunTeam.Place.BOARD, 0)).is_true()
	assert_object(run.team.board.slots[0]).is_same(a)
	assert_object(run.team.bench.slots[0]).is_same(on_board)  # swapped


func test_any_hero_may_stand_in_the_back_row_and_support_needs_a_support_skill() -> void:
	var run := _run()
	run.level = 5  # tune-ok: room on the board
	var back_slot := config.front_size
	var support_slot := config.front_size + config.back_size
	run.team.bench.slots[0] = OwnedHero.make(_char(&"archer"))
	assert_bool(run.move_hero(RunTeam.Place.BENCH, 0, RunTeam.Place.BOARD, support_slot)).is_true()
	var no_support := OwnedHero.make(_char(&"kiana"))
	run.team.bench.slots[1] = no_support
	assert_bool(run.move_hero(RunTeam.Place.BENCH, 1, RunTeam.Place.BOARD, support_slot)).is_false()
	assert_bool(run.move_hero(RunTeam.Place.BENCH, 1, RunTeam.Place.BOARD, back_slot)).is_true()
	assert_object(run.team.board.slots[back_slot]).is_same(no_support)
	var bare := _char(&"kiana").duplicate() as CharacterData
	bare.support_skill = null
	assert_bool(run.team.board.can_place(bare, back_slot)).is_true()


func test_move_inside_the_board() -> void:
	var run := _run()
	var h := run.team.board.slots[0]
	assert_bool(run.move_hero(RunTeam.Place.BOARD, 0, RunTeam.Place.BOARD, 3)).is_true()
	assert_object(run.team.board.slots[3]).is_same(h)
	assert_object(run.team.board.slots[0]).is_null()


# --- merging ---

func test_three_copies_merge_into_one_of_the_next_rank_and_the_pool_is_not_refilled() -> void:
	var run := _run()
	var id := _unowned(run)
	var left := run.pool.count(id)
	for i in 3:
		run.team.add_to_bench(OwnedHero.make(_char(id)))
	assert_int(run.team.merge()).is_equal(1)
	assert_int(run.team.count_of(id, 1)).is_equal(0)
	assert_int(run.team.count_of(id, 2)).is_equal(1)
	assert_int(run.pool.count(id)).is_equal(left)


func test_buying_the_third_copy_merges_at_once() -> void:
	var run := _run()
	run.gold = 1000
	# force a hero the squad does not hold into shop slot 0
	var id := _unowned(run)
	run.shop.offers[0] = _char(id)
	run.team.add_to_bench(OwnedHero.make(_char(id)))
	run.team.add_to_bench(OwnedHero.make(_char(id)))
	var before := run.pool.count(id)
	assert_bool(run.buy_offer(0)).is_true()
	assert_int(run.team.count_of(id, 1)).is_equal(0)
	assert_int(run.team.count_of(id, 2)).is_equal(1)
	assert_int(run.pool.count(id)).is_equal(before - 1)


func test_a_full_bench_can_buy_the_copy_that_merges_at_once() -> void:
	var run := _run()
	run.gold = 1000
	run.team.board.slots.fill(null)
	for i in config.bench_size:
		run.team.bench.slots[i] = OwnedHero.make(_char(&"welt"))
	run.team.bench.slots[0] = OwnedHero.make(_char(&"saber"))
	run.shop.offers[0] = _char(&"saber")
	assert_bool(run.can_buy_offer(0)).is_false()  # one copy owned: the second would need a place
	run.team.bench.slots[1] = OwnedHero.make(_char(&"saber"))
	var left := run.pool.count(&"saber")
	assert_bool(run.buy_offer(0)).is_true()
	assert_int(run.team.count_of(&"saber", 1)).is_equal(0)
	assert_int(run.team.count_of(&"saber", 2)).is_equal(1)
	assert_int(run.team.bench.slots.size()).is_equal(config.bench_size)
	assert_int(run.pool.count(&"saber")).is_equal(left - 1)


func test_merge_keeps_the_copy_on_the_board_in_its_slot() -> void:
	var team := RunTeam.new(config)
	team.board.slots[2] = OwnedHero.make(_char(&"mydei"))
	team.add_to_bench(OwnedHero.make(_char(&"mydei")))
	team.add_to_bench(OwnedHero.make(_char(&"mydei")))
	team.merge()
	assert_int(team.board.slots[2].rank).is_equal(2)
	assert_int(team.bench.heroes().size()).is_equal(0)


func test_merges_chain_up_to_the_rank_cap() -> void:
	var run := _run()
	var copies := int(pow(config.merge_copies, config.max_rank - 1))
	var team := RunTeam.new(config)
	team.bench = Bench.new(copies + 5)
	for i in copies:
		team.bench.add(OwnedHero.make(_char(&"saber")))
		team.merge()
	assert_int(team.count_of(&"saber", config.max_rank)).is_equal(1)
	assert_int(team.all_heroes().size()).is_equal(1)
	# at the cap nothing merges further
	for i in config.merge_copies:
		team.bench.add(OwnedHero.make(_char(&"saber")))
	for h in team.all_heroes():
		h.rank = config.max_rank
	assert_int(team.merge()).is_equal(0)
	assert_object(run).is_not_null()


# --- reward node and fights ---

func _open_reward(run: RunState) -> int:
	run.current_node = run.map.layers[0][0]
	run.map.nodes[run.current_node].kind = RunNode.Kind.REWARD
	run._node_open = true
	return run.open_reward()


func test_reward_node_pays_gold_and_sets_the_boost_and_closes() -> void:
	var run := _run()
	assert_int(_open_reward(run)).is_equal(config.reward_gold)
	assert_int(run.gold).is_equal(config.gold_start + config.reward_gold)
	assert_float(run.rarity_boost).is_equal(config.rarity_3_boost)
	assert_bool(run.is_open()).is_false()
	assert_int(run.nodes_cleared).is_equal(1)


func test_reward_node_with_item_shop_enters_it_without_a_permanent_flag() -> void:
	var run := _run()
	run.current_node = run.map.layers[0][0]
	run.map.nodes[run.current_node].kind = RunNode.Kind.REWARD
	run.map.nodes[run.current_node].has_item_shop = true
	run._node_open = true
	run.open_reward()
	assert_bool(run.item_shop_here()).is_true()
	assert_float(run.rarity_boost).is_equal(config.rarity_3_boost)


func test_boost_stays_after_a_fight_starts_and_stack_to_the_cap() -> void:
	var run := _run()
	_open_reward(run)
	run.current_node = run.map.node(run.current_node).next[0]
	run.map.nodes[run.current_node].kind = RunNode.Kind.EASY_FIGHT
	run._node_open = true
	run.start_battle()
	assert_float(run.rarity_boost).is_equal(config.rarity_3_boost)
	for i in 20:
		run._node_open = true
		run.map.nodes[run.current_node].kind = RunNode.Kind.REWARD
		run.open_reward()
	assert_float(run.rarity_boost).is_equal(config.rarity_3_boost_cap)


# --- selling ---

func test_selling_pays_price_times_base_copies_and_puts_them_back_in_the_pool() -> void:
	var run := _run()
	var id := &"kiana"
	var hero := OwnedHero.make(_char(id), 3)
	run.team.add_to_bench(hero)
	run.pool.counts[str(id)] = 0
	var gold := run.gold
	assert_int(run.sell_value(hero)).is_equal(config.row_for(id).price * config.merge_copies * config.merge_copies)
	assert_bool(run.sell_hero(RunTeam.Place.BENCH, 0)).is_true()
	assert_int(run.gold).is_equal(gold + config.row_for(id).price * 9)
	assert_object(run.team.bench.slots[0]).is_null()
	assert_int(run.pool.count(id)).is_equal(config.merge_copies * config.merge_copies)


func test_the_share_a_sale_pays_back_is_data() -> void:
	config = config.duplicate()
	config.sell_share = 0.5
	var run := _run()
	var hero := OwnedHero.make(_char(&"kiana"), 2)
	assert_int(run.sell_value(hero)).is_equal(roundi(config.row_for(&"kiana").price * config.merge_copies * 0.5))


func test_cannot_sell_an_empty_slot_or_the_last_hero() -> void:
	var run := _run()
	assert_bool(run.sell_hero(RunTeam.Place.BENCH, 0)).is_false()
	for i in range(1, run.team.board.slots.size()):
		run.team.board.slots[i] = null
	assert_bool(run.sell_hero(RunTeam.Place.BOARD, 0)).is_false()


func test_swapping_with_a_taken_board_slot_is_allowed() -> void:
	var run := _run()
	var a := OwnedHero.make(_char(&"welt"))
	run.team.bench.slots[4] = a
	var was := run.team.board.slots[1]
	assert_bool(run.move_hero(RunTeam.Place.BENCH, 4, RunTeam.Place.BOARD, 1)).is_true()
	assert_object(run.team.bench.slots[4]).is_same(was)


func test_fights_use_run_base_stats_and_rank_bonus() -> void:
	var run := _run()
	var hero := run.team.board.heroes()[0]
	var row := config.row_for(hero.data.id)
	hero.rank = 2
	var unit := run.make_combatant(hero, 0, Board.Zone.FRONT)
	assert_int(unit.max_hp).is_equal(roundi(row.max_hp * (1.0 + config.stat_bonus_per_rank)))
	assert_int(unit.speed).is_equal(row.speed)


func test_kiana_is_clearly_stronger_than_a_one_star_hero() -> void:
	var kiana := config.row_for(&"kiana")
	var ones := config.characters.filter(func(r: RunCharacterRow) -> bool: return r.rarity == 1)
	assert_array(ones).is_not_empty()
	for other: RunCharacterRow in ones:
		# A sturdy 1-star (Mydei) has more than half her health, so health and attack count together.
		assert_bool(kiana.max_hp > other.max_hp).is_true()
		assert_bool(kiana.max_hp * kiana.attack >= other.max_hp * other.attack * 2).is_true()
		assert_bool(kiana.attack >= other.attack * 2 - 1).is_true()

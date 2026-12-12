extends GdUnitTestSuite
## Run rules (spec 02): map shape, gold, buying, defeat, winning on the boss, save round trip.
## Numbers come from content/run/run.tres.

var registry: ContentRegistry
var config: RunConfig


func before_test() -> void:
	registry = ContentRegistry.new()
	registry.load_all()
	config = registry.run_config()


func _run(difficulty := &"short", seed_value := 7, bonus: MetaBonus = null) -> RunState:
	return RunState.new(config, registry.balance(), config.roster.duplicate(), registry.upgrades(), difficulty, seed_value, bonus)


## Plays the open fight node to a forced outcome.
func _fight(run: RunState, outcome: BattleSim.Outcome) -> int:
	var sim := run.start_battle()
	sim.outcome = outcome
	return run.finish_battle(sim)


func test_maps_have_right_size_and_a_lone_boss() -> void:
	for d in config.difficulties:
		var map := RunMap.generate(config, d.node_count, 3)
		assert_int(map.nodes.size()).is_equal(d.node_count)
		assert_int(map.boss_node().kind).is_equal(RunNode.Kind.BOSS)
		assert_int(map.layers[map.layers.size() - 1].size()).is_equal(1)
		assert_bool(map.is_reachable_all()).is_true()


func test_same_seed_gives_same_map() -> void:
	var a := _run(&"normal", 42)
	var b := _run(&"normal", 42)
	var kinds := func(r: RunState) -> Array: return r.map.nodes.map(func(n: RunNode) -> int: return n.kind)
	assert_array(kinds.call(a)).is_equal(kinds.call(b))


func test_start_gold_and_squad_size() -> void:
	var run := _run()
	assert_int(run.gold).is_equal(config.gold_start)
	assert_int(run.owned.size()).is_equal(config.starting_squad_size)


func test_buying_a_duplicate_raises_star_and_costs_gold() -> void:
	var run := _run()
	run.gold = config.character_price * 3
	var item := ShopItem.new()
	item.kind = ShopItem.Kind.CHARACTER
	item.character = run.owned[0].data
	item.price = config.character_price
	assert_bool(run.buy(item)).is_true()
	assert_int(run.owned[0].star).is_equal(2)
	assert_int(run.gold).is_equal(config.character_price * 2)
	assert_bool(run.buy(item)).is_false()  # already sold


func test_cannot_buy_without_gold() -> void:
	var run := _run()
	run.gold = 0
	var item := ShopItem.new()
	item.kind = ShopItem.Kind.CHARACTER
	item.character = run.owned[0].data
	item.price = config.character_price
	assert_bool(run.buy(item)).is_false()
	assert_int(run.owned[0].star).is_equal(1)


func test_defeat_ends_the_run_without_gold() -> void:
	var run := _run()
	run.choose_node(run.available_nodes()[0].id)
	var gold_before := run.gold
	assert_int(_fight(run, BattleSim.Outcome.DEFEAT)).is_equal(0)
	assert_bool(run.over).is_true()
	assert_bool(run.won).is_false()
	assert_int(run.gold).is_equal(gold_before)
	assert_array(run.available_nodes()).is_empty()


func test_victory_pays_gold_for_the_fight_kind() -> void:
	var run := _run()
	run.choose_node(run.available_nodes()[0].id)
	var kind := run.current().kind
	var expected := config.gold_hard if kind == RunNode.Kind.HARD_FIGHT else config.gold_easy
	assert_bool(run.current().is_fight()).is_true()
	assert_int(_fight(run, BattleSim.Outcome.VICTORY)).is_equal(expected)
	assert_int(run.nodes_cleared).is_equal(1)


func test_beating_the_boss_wins_the_run() -> void:
	var run := _run(&"short", 5)
	for i in 200:
		if run.is_finished():
			break
		run.choose_node(run.available_nodes()[0].id)
		if run.current().is_fight():
			_fight(run, BattleSim.Outcome.VICTORY)
		else:
			run.finish_node()
	assert_bool(run.won).is_true()
	assert_bool(run.over).is_false()
	assert_int(run.current().kind).is_equal(RunNode.Kind.BOSS)


func test_run_save_round_trip() -> void:
	var a := _run(&"normal", 11)
	a.gold = 1000
	a.choose_node(a.available_nodes()[0].id)
	if a.current().is_fight():
		_fight(a, BattleSim.Outcome.VICTORY)
	else:
		a.finish_node()
	var b := RunState.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())), registry)
	assert_object(b).is_not_null()
	assert_int(b.gold).is_equal(a.gold)
	assert_int(b.nodes_cleared).is_equal(a.nodes_cleared)
	var ids := func(r: RunState) -> Array: return r.available_nodes().map(func(n: RunNode) -> int: return n.id)
	assert_array(ids.call(b)).is_equal(ids.call(a))

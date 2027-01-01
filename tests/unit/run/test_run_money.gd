extends GdUnitTestSuite
## Money in a run: what each fight and reward pays and that it pays once, what is refused one gold short, and selling.
## Numbers come from content/run/run.tres.

var registry: ContentRegistry
var config: RunConfig


func before_test() -> void:
	registry = Content.registry
	config = registry.run_config()


func _run() -> RunState:
	return RunState.new(config, registry.balance(), [], [], &"short", 7)


## Opens the first node of the map as the given kind.
func _open(run: RunState, kind: RunNode.Kind) -> void:
	run.choose_node(run.available_nodes()[0].id)
	run.current().kind = kind


func _win(run: RunState) -> int:
	var sim := run.start_battle()
	sim.outcome = BattleSim.Outcome.VICTORY
	return run.finish_battle(sim)


# --- earning ---

func test_hard_and_boss_fights_pay_their_own_gold() -> void:
	var hard := _run()
	_open(hard, RunNode.Kind.HARD_FIGHT)
	assert_int(_win(hard)).is_equal(config.gold_hard)
	assert_int(hard.gold).is_equal(config.gold_start + config.gold_hard)
	assert_bool(hard.won).is_false()
	var boss := _run()
	_open(boss, RunNode.Kind.BOSS)
	assert_int(_win(boss)).is_equal(config.gold_boss)
	assert_int(boss.gold).is_equal(config.gold_start + config.gold_boss)
	assert_bool(boss.won).is_true()


func test_a_fight_pays_only_once_and_only_when_over() -> void:
	var run := _run()
	_open(run, RunNode.Kind.EASY_FIGHT)
	var sim := run.start_battle()
	assert_int(run.finish_battle(sim)).is_equal(0)  # still being fought
	assert_bool(run.is_open()).is_true()
	assert_int(run.gold).is_equal(config.gold_start)
	sim.outcome = BattleSim.Outcome.VICTORY
	assert_int(run.finish_battle(sim)).is_equal(config.gold_easy)
	var gold := run.gold
	var cleared := run.nodes_cleared
	var level := run.level
	var xp := run.xp
	assert_int(run.finish_battle(sim)).is_equal(0)
	assert_int(run.gold).is_equal(gold)
	assert_int(run.nodes_cleared).is_equal(cleared)
	assert_int(run.level).is_equal(level)
	assert_int(run.xp).is_equal(xp)


func test_a_reward_pays_once_and_never_on_a_fight_node() -> void:
	var fight := _run()
	_open(fight, RunNode.Kind.EASY_FIGHT)
	assert_int(fight.open_reward()).is_equal(0)
	assert_int(fight.gold).is_equal(config.gold_start)
	assert_bool(fight.is_open()).is_true()
	var run := _run()
	_open(run, RunNode.Kind.REWARD)
	assert_int(run.open_reward()).is_equal(config.reward_gold)
	assert_int(run.open_reward()).is_equal(0)
	assert_int(run.gold).is_equal(config.gold_start + config.reward_gold)


func test_a_fallen_hero_comes_back_at_the_fallen_share() -> void:
	config = config.duplicate()
	config.restore_hp_after_fight = false
	var run := _run()
	_open(run, RunNode.Kind.EASY_FIGHT)
	var sim := run.start_battle()
	sim.party[0].hp = 0
	sim.party[1].hp = sim.party[1].max_hp / 2
	sim.outcome = BattleSim.Outcome.VICTORY
	run.finish_battle(sim)
	var heroes := run.lineup_front()
	assert_float(heroes[0].hp_share).is_equal(config.fallen_hp_share)
	assert_float(heroes[1].hp_share).is_equal_approx(0.5, 0.01)


# --- spending, refused one gold short ---

func test_buying_a_hero_one_gold_short_changes_nothing() -> void:
	var run := _run()
	var id := run.shop_offers()[0].id
	var copies := run.pool.count(id)
	run.gold = run.offer_price(0) - 1
	var gold := run.gold
	assert_bool(run.can_buy_offer(0)).is_false()
	assert_bool(run.buy_offer(0)).is_false()
	assert_int(run.gold).is_equal(gold)
	assert_int(run.pool.count(id)).is_equal(copies)
	assert_str(run.shop_offers()[0].id).is_equal(id)
	assert_array(run.team.bench.heroes()).is_empty()


func test_refreshing_the_shop_one_gold_short_keeps_the_offers() -> void:
	var run := _run()
	run.gold = config.refresh_cost - 1
	var offers := run.shop.to_array()
	assert_bool(run.refresh_shop()).is_false()
	assert_int(run.gold).is_equal(config.refresh_cost - 1)
	assert_array(run.shop.to_array()).is_equal(offers)


func test_the_item_shop_refuses_a_buy_and_a_refresh_one_gold_short() -> void:
	var run := _run()
	run.enter_item_shop()
	var offers := run.weapon_shop.to_array()
	run.gold = run.weapon_offer_price(0) - 1
	var gold := run.gold
	assert_bool(run.buy_weapon_offer(0)).is_false()
	assert_int(run.gold).is_equal(gold)
	run.gold = config.item_shop_refresh_cost - 1
	assert_bool(run.refresh_weapon_shop()).is_false()
	assert_int(run.gold).is_equal(config.item_shop_refresh_cost - 1)
	assert_array(run.weapon_bag()).is_empty()
	assert_array(run.weapon_shop.to_array()).is_equal(offers)


func test_a_full_bag_refuses_a_weapon_purchase() -> void:
	var run := _run()
	run.enter_item_shop()
	run.gold = 1000
	for i in config.weapon_bag_size:
		run.bag.add(OwnedWeapon.make(config.weapons[i % config.weapons.size()]))
	var offers := run.weapon_shop.to_array()
	assert_bool(run.can_buy_weapon_offer(0)).is_false()
	assert_bool(run.buy_weapon_offer(0)).is_false()
	assert_int(run.gold).is_equal(1000)
	assert_int(run.weapon_bag().size()).is_equal(config.weapon_bag_size)
	assert_array(run.weapon_shop.to_array()).is_equal(offers)


func test_an_empty_pool_leaves_empty_offers() -> void:
	var run := _run()
	for row in config.characters:
		while run.pool.remove(row.character.id):
			pass
	run.gold = config.refresh_cost
	assert_bool(run.refresh_shop()).is_true()
	assert_int(run.gold).is_equal(0)
	run.gold = 1000
	for slot in config.shop_size:
		assert_object(run.shop_offers()[slot]).is_null()
		assert_bool(run.can_buy_offer(slot)).is_false()
		assert_bool(run.buy_offer(slot)).is_false()
	assert_int(run.gold).is_equal(1000)


# --- selling ---

func test_selling_a_bought_hero_pays_the_share_back_and_returns_the_copy_to_the_pool() -> void:
	var run := _run()
	run.gold = 1000
	var id := run.shop_offers()[0].id
	var price := run.offer_price(0)
	assert_bool(run.buy_offer(0)).is_true()
	var slot := run.team.bench.slots.find_custom(func(h: OwnedHero) -> bool: return h != null)
	var copies := run.pool.count(id)
	var gold := run.gold
	# the starting squad may hold this hero too, but two copies do not merge
	assert_bool(run.sell_hero(RunTeam.Place.BENCH, slot)).is_true()
	assert_int(run.gold).is_equal(gold + roundi(price * config.sell_share))
	assert_int(run.pool.count(id)).is_equal(copies + 1)
	assert_bool(run.sell_hero(RunTeam.Place.BENCH, slot)).is_false()  # already gone: no second payment
	assert_int(run.gold).is_equal(gold + roundi(price * config.sell_share))

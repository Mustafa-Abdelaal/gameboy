extends GdUnitTestSuite
## The player level of a run: buying XP, the team limit it gives, the bonus team slots, the front-row rule and old saves.
## Numbers come from content/run/run.tres.

var registry: ContentRegistry
var config: RunConfig


func before_test() -> void:
	registry = Content.registry
	config = registry.run_config()


func _run() -> RunState:
	return RunState.new(config, registry.balance(), [], [], &"short", 7)


## A run at `level` whose board holds as many heroes as it may, every one able to stand anywhere, with one more on the bench.
func _full_team(level: int, bonus := 0) -> RunState:
	var run := _run()
	run.level = level
	run.bonus_team_slots = bonus
	run.team.board.slots.fill(null)
	run.team.bench.slots.fill(null)
	var able := _all_round()
	for i in run.team_limit():
		run.team.board.slots[i] = OwnedHero.make(able)
	run.team.bench.slots[0] = OwnedHero.make(able)
	return run


## A hero who can stand in the front row, the back row and the support zone.
func _all_round() -> CharacterData:
	for row in config.characters:
		if row.character.can_be_support():
			return row.character
	return null


func _saved(data: Dictionary) -> RunState:
	return RunState.from_dict(JSON.parse_string(JSON.stringify(data)), registry)


func _open_fight(run: RunState) -> void:
	for node in run.map.nodes:
		if node.is_fight():
			run.current_node = node.id
			run._node_open = true
			return


func test_a_run_starts_at_level_1_with_a_board_the_limit_holds() -> void:
	var run := _run()
	assert_int(run.level).is_equal(1)
	assert_int(run.team_limit()).is_equal(3)
	assert_int(run.lineup_front().size()).is_equal(3)
	assert_int(run.team.bench.slots.size()).is_equal(15)
	assert_array([run.team.board.front_size, run.team.board.back_size, run.team.board.support_size]).is_equal([4, 10, 1])


func test_more_starting_heroes_than_the_limit_wait_on_the_bench() -> void:
	var picks: Array = config.roster.slice(0, 5)
	var roomy: RunConfig = config.duplicate()
	roomy.starting_squad_size = picks.size()
	var run := RunState.new(roomy, registry.balance(), [], [], &"short", 7, picks)
	assert_int(run.team.board.heroes().size()).is_equal(3)
	assert_int(run.team.bench.heroes().size()).is_equal(2)


func test_buying_xp_goes_up_to_the_highest_level_and_stops_there() -> void:
	var run := _run()
	run.gold = config.xp_buy_cost - 1
	assert_bool(run.buy_xp()).is_false()  # one gold short
	assert_int(run.xp).is_equal(0)
	var wanted := 0
	for xp in config.xp_to_next:
		wanted += xp
	var bought := 0
	for level in range(1, run.max_level()):
		assert_int(run.level).is_equal(level)
		assert_int(run.xp_needed()).is_equal(config.xp_to_next[level - 1])
		while run.level == level:
			run.gold = config.xp_buy_cost
			assert_bool(run.buy_xp()).is_true()
			assert_int(run.gold).is_equal(0)
			bought += config.xp_buy_amount
		assert_int(run.team_limit()).is_equal(config.team_limits[level])
	assert_int(bought).is_between(wanted, wanted + config.xp_buy_amount - 1)
	assert_int(run.level).is_equal(10)
	run.gold = 1000
	assert_bool(run.can_buy_xp()).is_false()
	assert_bool(run.buy_xp()).is_false()
	assert_int(run.gold).is_equal(1000)
	assert_int(run.xp_needed()).is_equal(0)


func test_one_big_gain_can_pay_for_several_levels_and_keeps_the_rest() -> void:
	var run := _run()
	run.gain_xp(config.xp_to_next[0] + config.xp_to_next[1] + 1)
	assert_int(run.level).is_equal(3)
	assert_int(run.xp).is_equal(1)


func test_a_won_fight_gives_xp() -> void:
	var run := _run()
	_open_fight(run)
	var sim := run.start_battle()
	sim.outcome = BattleSim.Outcome.VICTORY
	run.finish_battle(sim)
	var gained := run.xp  # plus what the levels it filled took
	for i in run.level - 1:
		gained += config.xp_to_next[i]
	assert_int(gained).is_equal(config.xp_per_win)


func test_the_team_limit_refuses_one_hero_too_many() -> void:
	for level: int in [1, 5, 10]:
		var run := _full_team(level)
		assert_int(run.team_limit()).is_equal(config.team_limits[level - 1])
		var spare := run.team.bench.slots[0]
		var free := run.team_limit()
		assert_object(run.team.board.slots[free]).is_null()
		assert_bool(run.move_hero(RunTeam.Place.BENCH, 0, RunTeam.Place.BOARD, free)).override_failure_message("level %d" % level).is_false()
		run.team.auto_arrange()
		assert_int(run.team.board.heroes().size()).is_equal(run.team_limit())
		assert_bool(run.move_hero(RunTeam.Place.BOARD, 1, RunTeam.Place.BOARD, free)).is_true()  # moving around is free
		assert_bool(run.move_hero(RunTeam.Place.BENCH, 0, RunTeam.Place.BOARD, 0)).is_true()  # so is swapping
		assert_object(run.team.board.slots[0]).is_same(spare)
		if level < run.max_level():
			run.level += 1
			assert_bool(run.move_hero(RunTeam.Place.BENCH, 0, RunTeam.Place.BOARD, 1)).is_true()


func test_bonus_slots_are_sold_in_the_item_shop_only_and_stop_at_two() -> void:
	var run := _run()
	run.gold = 1000
	assert_bool(run.buy_bonus_slot()).is_false()  # not in an item shop
	run.enter_item_shop()
	for n: int in [1, 2]:
		run.gold = config.bonus_team_slot_price - 1
		assert_bool(run.buy_bonus_slot()).is_false()
		run.gold = config.bonus_team_slot_price
		assert_bool(run.buy_bonus_slot()).is_true()
		assert_int(run.gold).is_equal(0)
		assert_int(run.team_limit()).is_equal(config.team_limits[0] + n)
	run.gold = 1000
	assert_bool(run.buy_bonus_slot()).is_false()
	assert_int(run.gold).is_equal(1000)
	assert_int(run.bonus_team_slots).is_equal(2)


## At level 10 with a full board, each bought bonus place lets exactly one more hero move up from the bench.
func test_each_bought_bonus_slot_takes_one_more_hero_on_the_board() -> void:
	var run := _full_team(10)
	var able := _all_round()
	run.team.bench.slots[1] = OwnedHero.make(able)
	run.team.bench.slots[2] = OwnedHero.make(able)
	run.enter_item_shop()
	var next := config.team_limits[9]  # the first empty board slot
	assert_bool(run.move_hero(RunTeam.Place.BENCH, 0, RunTeam.Place.BOARD, next)).is_false()
	for bench in 2:
		run.gold = config.bonus_team_slot_price
		assert_bool(run.buy_bonus_slot()).is_true()
		assert_bool(run.move_hero(RunTeam.Place.BENCH, bench, RunTeam.Place.BOARD, next)).is_true()
		next += 1
		assert_bool(run.move_hero(RunTeam.Place.BENCH, bench + 1, RunTeam.Place.BOARD, next)).is_false()
	assert_int(run.team.board.heroes().size()).is_equal(config.team_limits[9] + 2)


func test_no_fight_without_a_hero_in_the_front_row() -> void:
	var run := _run()
	var hero := OwnedHero.make(_all_round())
	run.team.board.slots.fill(null)
	run.team.board.slots[config.front_size] = hero
	var fight := run.available_nodes()[0]
	fight.kind = RunNode.Kind.EASY_FIGHT
	assert_bool(run.can_fight()).is_false()
	assert_bool(run.choose_node(fight.id)).is_false()
	assert_bool(run.is_open()).is_false()
	assert_bool(run.move_hero(RunTeam.Place.BOARD, config.front_size, RunTeam.Place.BOARD, 0)).is_true()
	assert_bool(run.choose_node(fight.id)).is_true()  # one hero alone may fight
	var sim := run.start_battle()
	assert_int(sim.party.size()).is_equal(1)
	assert_int(sim.back_row.size() + sim.support.size()).is_equal(0)


func test_a_save_keeps_level_xp_bonus_slots_and_every_place() -> void:
	var a := _full_team(6, 1)
	a.gain_xp(3)
	a.team.board.slots[config.front_size + 9] = OwnedHero.make(_all_round())
	a.team.board.slots[-1] = OwnedHero.make(_all_round())
	a.team.bench.slots[14] = OwnedHero.make(_all_round())
	var b := _saved(a.to_dict())
	assert_array([b.level, b.xp, b.bonus_team_slots, b.team_limit()]).is_equal([6, 3, 1, config.team_limits[5] + 1])
	assert_int(b.team.limit).is_equal(b.team_limit())
	for i in a.team.board.slots.size():
		assert_bool(b.team.board.slots[i] != null).is_equal(a.team.board.slots[i] != null)
	assert_object(b.team.bench.slots[14]).is_not_null()


## A save from before levels: no level in it, a board list of 4 + 4 + 1 places and a bench of 10.
func test_an_old_save_gets_the_lowest_level_that_holds_its_board() -> void:
	for heroes: int in [2, 3, 7, 9]:
		var run := _run()
		var data := run.to_dict()
		for key in ["level", "xp", "bonus_team_slots"]:
			data.erase(key)
		var entry := {"id": str(_all_round().id), "rank": 1, "hp_share": 1.0, "weapon": null}
		var board: Array = []
		for i in 9:
			board.append(entry if i < heroes - 1 or i == 8 else null)  # the last one is the support hero
		data["board"] = board
		data["bench"] = [entry]
		var loaded := _saved(data)
		assert_int(loaded.level).is_equal(maxi(heroes - 2, 1))
		assert_int(loaded.team.board.heroes().size()).is_equal(heroes)
		assert_int(loaded.lineup_front().size()).is_equal(mini(heroes - 1, 4))
		assert_int(loaded.lineup_support().size()).is_equal(1)
		assert_int(loaded.team.bench.slots.size()).is_equal(15)
		assert_array([loaded.xp, loaded.bonus_team_slots]).is_equal([0, 0])


## Every hero in the ten back places takes part in the fight the same way.
func test_ten_back_heroes_all_go_into_the_fight() -> void:
	var run := _run()
	run.level = run.max_level()
	for i in config.back_size:
		run.team.board.slots[config.front_size + i] = OwnedHero.make(_all_round())
	_open_fight(run)
	var sim := run.start_battle()
	assert_int(sim.back_row.size()).is_equal(10)
	var keys := {}
	for unit in sim.back_row:
		keys[unit.key] = true
	assert_int(keys.size()).is_equal(10)

extends GdUnitTestSuite
## The numbers of the end screen: turns, damage and the hero who dealt the most (BattleTally), and how the
## panel writes big numbers.

const F := preload("res://tests/helpers/combat_fixtures.gd")

var _a: Combatant
var _b: Combatant
var _foe: Combatant
var _tally: BattleTally


func before_test() -> void:
	_a = Combatant.from_character(F.hero(&"a"), 0)
	_b = Combatant.from_character(F.hero(&"b"), 1)
	_foe = Combatant.from_enemy(F.enemy(&"foe"), 0, 0)
	_tally = BattleTally.new()


func _event(type: BattleEvent.Type, source: Combatant, target: Combatant = null, amount := 0) -> BattleEvent:
	var ev := BattleEvent.new(type)
	ev.source = source
	ev.target = target
	ev.amount = amount
	return ev


func _hit(source: Combatant, target: Combatant, amount: int) -> BattleEvent:
	return _event(BattleEvent.Type.DAMAGE_DEALT, source, target, amount)


func test_nothing_counted_yet() -> void:
	assert_int(_tally.turns).is_equal(0)
	assert_int(_tally.total_damage).is_equal(0)
	assert_object(_tally.top_hero()).is_null()


func test_counts_the_heroes_turns_only() -> void:
	_tally.count([_event(BattleEvent.Type.TURN_STARTED, _a), _event(BattleEvent.Type.TURN_STARTED, _foe)] as Array[BattleEvent])
	_tally.count([_event(BattleEvent.Type.TURN_STARTED, _b)] as Array[BattleEvent])
	assert_int(_tally.turns).is_equal(2)


func test_adds_up_hits_and_damage_over_time_on_enemies() -> void:
	_tally.count([_hit(_a, _foe, 100), _hit(_a, _foe, 20), _event(BattleEvent.Type.DOT_TICK, _b, _foe, 5)] as Array[BattleEvent])
	assert_int(_tally.total_damage).is_equal(125)
	assert_int(_tally.damage_of(_a)).is_equal(120)
	assert_int(_tally.damage_of(_b)).is_equal(5)


func test_leaves_out_enemy_damage_healing_and_damage_without_a_source() -> void:
	_tally.count([_hit(_foe, _a, 500), _event(BattleEvent.Type.HEALED, _a, _b, 80),
			_event(BattleEvent.Type.DOT_TICK, null, _foe, 9), _hit(_a, _b, 7), _hit(_a, _foe, 0)] as Array[BattleEvent])
	assert_int(_tally.total_damage).is_equal(0)
	assert_object(_tally.top_hero()).is_null()


func test_top_hero_dealt_the_most() -> void:
	_tally.count([_hit(_a, _foe, 100), _hit(_b, _foe, 60), _hit(_b, _foe, 60)] as Array[BattleEvent])
	assert_object(_tally.top_hero()).is_same(_b)


func test_on_a_tie_the_first_to_deal_damage_leads() -> void:
	_tally.count([_hit(_b, _foe, 50), _hit(_a, _foe, 100), _hit(_b, _foe, 50)] as Array[BattleEvent])
	assert_object(_tally.top_hero()).is_same(_b)


func test_reset_forgets_everything() -> void:
	_tally.count([_event(BattleEvent.Type.TURN_STARTED, _a), _hit(_a, _foe, 100)] as Array[BattleEvent])
	_tally.reset()
	test_nothing_counted_yet()


## The total is what the enemies really lost, in a battle played by the simulation itself.
func test_agrees_with_the_simulation() -> void:
	var sim := BattleSim.new([F.hero(&"a", 1000, 200, 50, 200), F.hero(&"b", 1000, 150, 50, 150)], [F.enemy(&"e", 100000)], F.balance(), 1)
	_tally.count(sim.start())
	for i in 20:  # tune-ok
		var actor := sim.current_actor()
		_tally.count(sim.perform(actor.moves[0], sim.enemies[0]) if actor.is_party() else sim.run_enemy_turn())
	assert_int(_tally.turns).is_greater(0)
	assert_int(_tally.total_damage).is_equal(sim.enemies[0].max_hp - sim.enemies[0].hp)
	assert_int(_tally.damage_of(sim.party[0]) + _tally.damage_of(sim.party[1])).is_equal(_tally.total_damage)


func test_big_numbers_are_grouped_by_three() -> void:
	assert_str(ResultPanel.grouped(0)).is_equal("0")
	assert_str(ResultPanel.grouped(999)).is_equal("999")
	assert_str(ResultPanel.grouped(1000)).is_equal("1,000")
	assert_str(ResultPanel.grouped(1234567)).is_equal("1,234,567")

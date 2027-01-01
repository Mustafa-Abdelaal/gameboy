extends GdUnitTestSuite
## Front-row heroes falling while back-row heroes still stand: the player replaces them, and the fight is lost only when all are down.

const F := preload("res://tests/helpers/combat_fixtures.gd")


## `front` one-health heroes, the given back row and one fast enemy that hits every front hero at once.
func _sim(front: int, back: Array) -> BattleSim:
	var party: Array = []
	for i in front:
		party.append(F.hero(StringName("front%d" % i), 1))
	var foe := F.enemy(&"e", 100000, 100, 100, 200)
	foe.moves[0].move = F.damage_move(&"sweep", MoveData.Kind.BASIC, 0, 0, 0, true, 1.0)
	return BattleSim.new(party, [foe], F.balance(), 1, back)


func _replace(sim: BattleSim) -> Array[BattleEvent]:
	assert_bool(sim.queue_replacement(sim.replacement_choices()[0])).is_true()
	return sim.resolve_all()


func test_two_heroes_falling_at_once_need_two_replacements() -> void:
	var sim := _sim(2, [F.hero(&"back0"), F.hero(&"back1")])
	var newcomers := sim.back_row.duplicate()
	sim.run_enemy_turn()
	assert_array(sim.living(sim.party)).is_empty()
	var events := _replace(sim)
	assert_bool(sim.needs_replacement()).is_true()
	assert_int(F.events_of(events, BattleEvent.Type.REPLACEMENT_NEEDED).size()).is_equal(1)
	assert_int(F.events_of(events, BattleEvent.Type.TURN_STARTED).size()).is_equal(0)
	events = _replace(sim)
	assert_bool(sim.needs_replacement()).is_false()
	assert_array(sim.party).contains_exactly(newcomers)
	assert_int(F.events_of(events, BattleEvent.Type.TURN_STARTED).size()).is_equal(1)
	assert_bool(sim.current_actor().is_alive()).is_true()


func test_two_heroes_falling_with_one_reserve_fight_on_with_one() -> void:
	var sim := _sim(2, [F.hero(&"back")])
	var reserve := sim.back_row[0]
	sim.run_enemy_turn()
	var events := _replace(sim)
	assert_bool(sim.needs_replacement()).is_false()
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.ONGOING)
	assert_array(sim.living(sim.party)).contains_exactly([reserve])
	assert_int(F.events_of(events, BattleEvent.Type.TURN_STARTED).size()).is_equal(1)


func test_front_row_down_with_back_row_alive_is_not_a_defeat() -> void:
	var sim := _sim(1, [F.hero(&"back")])
	var events := sim.run_enemy_turn()
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.ONGOING)
	assert_int(F.events_of(events, BattleEvent.Type.BATTLE_ENDED).size()).is_equal(0)


func test_the_fight_is_lost_when_the_last_reserve_falls_too() -> void:
	var sim := _sim(1, [F.hero(&"back", 1)])
	sim.run_enemy_turn()
	_replace(sim)
	var events := sim.run_enemy_turn()
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.DEFEAT)
	assert_int(events[-1].type).is_equal(BattleEvent.Type.BATTLE_ENDED)


## The answer to "who steps in?" counts even when the waiting list is full. Skipped until BattleSim.queue_replacement
## stops refusing on a full list (queue row RD7); then drop the two skip arguments.
@warning_ignore("unused_parameter")
func test_the_replacement_is_taken_with_a_full_waiting_list(do_skip := true,
		skip_reason := "RD7: queue_replacement still refuses on a full list") -> void:
	var sim := _sim(1, [F.hero(&"back0")])
	sim.run_enemy_turn()
	assert_bool(sim.needs_replacement()).is_true()
	var waiting := QueuedAction.new(QueuedAction.Kind.ULTIMATE, sim.back_row[0])
	while sim.action_queue.size() < sim.balance.action_queue_max:
		sim.action_queue.append(waiting)
	assert_bool(sim.queue_replacement(sim.replacement_choices()[0])).is_true()

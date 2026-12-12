extends GdUnitTestSuite
## Back row: assist turns, swapping, replacement on defeat.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func test_assist_turn_plays_itself_and_gives_energy_not_skill_points() -> void:
	var front := F.hero(&"front", 1000, 200, 50, 50)
	var back := F.with_assist(F.hero(&"back", 1000, 200, 50, 200))
	var sim := BattleSim.new([front], [F.enemy(&"e", 100000)], F.balance(), 1, [back])
	var unit := sim.back_row[0]
	assert_object(sim.current_actor()).is_same(unit)
	assert_bool(sim.is_player_turn()).is_false()
	var sp := sim.skill_points
	var events := sim.run_enemy_turn()
	var used := F.events_of(events, BattleEvent.Type.ACTION_USED)
	assert_int(used.size()).is_equal(1)
	assert_object(used[0].source).is_same(unit)
	assert_object(used[0].targets[0]).is_same(sim.enemies[0])
	assert_int(unit.energy).is_equal(15)
	assert_int(sim.skill_points).is_equal(sp)
	assert_int(F.events_of(events, BattleEvent.Type.SKILL_POINTS_CHANGED).size()).is_equal(0)


func test_back_row_hero_without_assist_takes_no_turns() -> void:
	var front := F.hero(&"front", 1000, 200, 50, 50)
	var back := F.hero(&"back", 1000, 200, 50, 500)
	var sim := BattleSim.new([front], [F.enemy(&"e", 100000)], F.balance(), 1, [back])
	assert_array(sim.preview_turns(8)).not_contains([sim.back_row[0]])
	assert_object(sim.current_actor()).is_not_same(sim.back_row[0])


func test_swap_uses_the_turn_costs_no_skill_points_and_resets_countdowns() -> void:
	var front := F.hero(&"front", 1000, 200, 50, 200)
	var back := F.hero(&"back", 1000, 200, 50, 100)
	var sim := BattleSim.new([front], [F.enemy(&"e", 100000)], F.balance(), 1, [back])
	var out := sim.party[0]
	var incoming := sim.back_row[0]
	var sp := sim.skill_points
	assert_bool(sim.queue_swap(incoming)).is_true()
	var events := sim.resolve_all()
	assert_int(F.events_of(events, BattleEvent.Type.SWAPPED).size()).is_equal(1)
	assert_object(sim.party[0]).is_same(incoming)
	assert_object(sim.back_row[0]).is_same(out)
	assert_int(sim.skill_points).is_equal(sp)
	assert_int(sim.turn_number).is_equal(2)
	# The newcomer got a full countdown (100) and the enemy acts first, after 61.1 more.
	assert_object(sim.current_actor()).is_same(sim.enemies[0])
	assert_float(incoming.action_value).is_equal_approx(100.0 - 10000.0 / 90.0 + 50.0, 0.01)


func test_defeated_front_hero_is_replaced_from_the_back_row() -> void:
	var front := F.hero(&"front", 1, 200, 50, 50)
	var back := F.hero(&"back", 1000, 200, 50, 50)
	var sim := BattleSim.new([front], [F.enemy(&"e", 100000, 100, 100, 90)], F.balance(), 1, [back])
	var fallen := sim.party[0]
	var reserve := sim.back_row[0]
	var events := sim.run_enemy_turn()
	assert_int(F.events_of(events, BattleEvent.Type.REPLACEMENT_NEEDED).size()).is_equal(1)
	assert_bool(sim.needs_replacement()).is_true()
	assert_bool(sim.is_over()).is_false()
	assert_int(sim.run_enemy_turn().size()).is_equal(0)
	assert_bool(sim.queue_replacement(reserve)).is_true()
	events = sim.resolve_all()
	var swapped := F.events_of(events, BattleEvent.Type.SWAPPED)
	assert_int(swapped[0].amount).is_equal(1)
	assert_object(sim.party[0]).is_same(reserve)
	assert_object(sim.back_row[0]).is_same(fallen)
	assert_bool(sim.needs_replacement()).is_false()
	assert_int(F.events_of(events, BattleEvent.Type.TURN_STARTED).size()).is_equal(1)


func test_enemies_never_hit_the_back_row() -> void:
	var front := F.hero(&"front", 100000, 200, 50, 100)
	var back := F.with_assist(F.hero(&"back", 1000, 200, 50, 100))
	var sim := BattleSim.new([front], [F.enemy(&"e", 100000), F.enemy(&"f", 100000)], F.balance(), 3, [back])
	F.auto_play(sim, 40)
	assert_int(sim.back_row[0].hp).is_equal(1000)
	assert_int(sim.back_row[0].energy).is_greater(0)

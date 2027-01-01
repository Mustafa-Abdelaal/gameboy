extends GdUnitTestSuite
## A boss's charged attack on everyone warns one turn ahead like one on a single hero, without marking anybody.

const F := preload("res://tests/helpers/combat_fixtures.gd")


## Three slow heroes against a fast boss whose only move hits everyone and needs 100 damage to break.
func _sim(hero_attack := 1) -> BattleSim:
	var foe := F.enemy(&"boss", 1000000, 100, 0, 200)
	foe.moves[0].move = F.damage_move(&"wave", MoveData.Kind.BASIC, 0, 0, 0, true, 1.0)
	foe.moves[0].telegraphed = true
	foe.moves[0].break_threshold = 0.0001
	foe.moves[0].delay_turns = 1
	var heroes := [F.hero(&"a", 1000, hero_attack, 0, 50), F.hero(&"b", 1000, 1, 0, 50), F.hero(&"c", 1000, 1, 0, 50)]
	return BattleSim.new(heroes, [foe], F.balance(), 1)


func test_it_warns_one_turn_and_then_hits_everyone() -> void:
	var sim := _sim()
	var warned := sim.run_enemy_turn()
	assert_int(F.events_of(warned, BattleEvent.Type.DAMAGE_DEALT).size()).is_equal(0)
	var telegraphs := F.events_of(warned, BattleEvent.Type.BOSS_TELEGRAPH)
	assert_int(telegraphs.size()).is_equal(1)
	assert_object(telegraphs[0].target).is_null()
	assert_int(telegraphs[0].amount).is_equal(100)
	var fired := sim.run_enemy_turn()
	assert_int(F.events_of(fired, BattleEvent.Type.ACTION_USED).size()).is_equal(1)
	assert_int(F.events_of(fired, BattleEvent.Type.DAMAGE_DEALT).size()).is_equal(3)


func test_a_fallen_hero_neither_stops_it_nor_repeats_the_warning() -> void:
	var sim := _sim()
	assert_bool(sim.enemies[0].is_charging()).is_false()
	sim.run_enemy_turn()
	sim.party[1].hp = 0
	sim.enemies[0].charge_left = 2  # one more turn of waiting, in which the fallen hero is noticed
	var waited := sim.run_enemy_turn()
	assert_int(F.events_of(waited, BattleEvent.Type.BOSS_TELEGRAPH).size()).is_equal(0)
	assert_int(F.events_of(waited, BattleEvent.Type.TURN_SKIPPED).size()).is_equal(1)
	while not sim.current_actor() == sim.enemies[0]:
		F.play_turn(sim)
	assert_int(F.events_of(sim.run_enemy_turn(), BattleEvent.Type.DAMAGE_DEALT).size()).is_equal(2)


func test_enough_damage_breaks_it() -> void:
	var sim := _sim(200)
	sim.run_enemy_turn()
	sim.enemies[0].charge_left = 9  # it waits until a hero has had a turn
	while not sim.is_player_turn():
		sim.run_enemy_turn()
	var hit := sim.perform(sim.party[0].move_of_kind(MoveData.Kind.BASIC), sim.enemies[0])
	assert_int(F.events_of(hit, BattleEvent.Type.BOSS_BREAK).size()).is_equal(1)

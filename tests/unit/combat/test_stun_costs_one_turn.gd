extends GdUnitTestSuite
## A one-turn stun costs exactly one turn, whenever it lands, and a stunned hero can neither swap nor fire its ultimate.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _stun(sim: BattleSim, holder: Combatant, turns := 1) -> void:
	var stun := StunEffect.new()
	stun.id = &"stun"
	stun.good = false
	stun.duration = turns
	var status := ActiveStatus.new(stun, holder, sim.turn_number)
	holder.statuses.append(status)


## How many turns the enemy loses when it is stunned right as its own turn has started.
func _lost_turns(stun_turns: int) -> int:
	var sim := BattleSim.new([F.hero(&"h", 100000, 1, 50, 100)], [F.enemy(&"e", 1000000, 1, 100, 200)], F.balance(), 1)
	assert_object(sim.current_actor()).is_same(sim.enemies[0])
	_stun(sim, sim.enemies[0], stun_turns)
	var lost := 0
	for i in 12:
		if sim.is_player_turn():
			F.play_turn(sim)
			continue
		if F.events_of(sim.run_enemy_turn(), BattleEvent.Type.TURN_SKIPPED).is_empty():
			break
		lost += 1
	return lost


func test_a_stun_during_the_holders_turn_costs_as_many_turns_as_it_lasts() -> void:
	assert_int(_lost_turns(1)).is_equal(1)
	assert_int(_lost_turns(2)).is_equal(2)


func test_a_stunned_hero_cannot_swap() -> void:
	var sim := BattleSim.new([F.hero(&"h", 1000, 200, 50, 200)], [F.enemy(&"e", 1000000, 1, 100, 1)], F.balance(), 1, [F.hero(&"b")])
	assert_bool(sim.can_swap()).is_true()
	_stun(sim, sim.party[0])
	assert_bool(sim.can_swap()).is_false()
	assert_bool(sim.queue_swap(sim.back_row[0])).is_false()
	assert_int(F.events_of(sim.skip_turn(), BattleEvent.Type.TURN_SKIPPED).size()).is_equal(1)
	assert_bool(sim.can_swap()).is_true()  # the stun cost that turn and is gone


func test_a_stunned_hero_cannot_fire_its_ultimate() -> void:
	var sim := BattleSim.new([F.hero(&"h", 1000, 200, 50, 200)], [F.enemy(&"e", 1000000, 1, 100, 1)], F.balance(), 1)
	var hero := sim.party[0]
	hero.energy = hero.max_energy
	assert_bool(sim.queue_ultimate(hero)).is_true()
	_stun(sim, hero)  # the stun lands while the ultimate waits
	assert_array(sim.resolve_all()).is_empty()
	assert_int(hero.energy).is_equal(hero.max_energy)  # dropped, and nothing paid
	assert_bool(sim.can_ultimate(hero)).is_false()
	assert_bool(sim.queue_ultimate(hero)).is_false()
	assert_int(F.events_of(sim.skip_turn(), BattleEvent.Type.TURN_SKIPPED).size()).is_equal(1)
	assert_bool(sim.can_ultimate(hero)).is_true()  # the stun cost that turn and is gone


func test_a_boss_both_broken_and_stunned_loses_one_turn() -> void:
	var foe := F.enemy(&"boss", 1000000, 1, 0, 200)
	foe.moves[0].telegraphed = true
	foe.moves[0].break_threshold = 0.0001  # 100 damage
	foe.moves[0].delay_turns = 1
	var sim := BattleSim.new([F.hero(&"h", 100000, 200, 50, 100)], [foe], F.balance(), 1)
	var boss := sim.enemies[0]
	assert_int(F.events_of(sim.run_enemy_turn(), BattleEvent.Type.BOSS_TELEGRAPH).size()).is_equal(1)
	assert_bool(sim.is_player_turn()).is_true()
	var hit := sim.perform(sim.party[0].move_of_kind(MoveData.Kind.BASIC), boss)
	assert_int(F.events_of(hit, BattleEvent.Type.BOSS_BREAK).size()).is_equal(1)
	_stun(sim, boss)
	assert_int(F.events_of(sim.run_enemy_turn(), BattleEvent.Type.TURN_SKIPPED).size()).is_equal(1)
	while sim.is_player_turn():
		sim.perform(sim.party[0].move_of_kind(MoveData.Kind.BASIC), boss)
	var next := sim.run_enemy_turn()
	assert_int(F.events_of(next, BattleEvent.Type.TURN_SKIPPED).size()).is_equal(0)
	assert_int(F.events_of(next, BattleEvent.Type.BOSS_TELEGRAPH).size()).is_equal(1)

extends GdUnitTestSuite
## The first fighter of a new wave gets its healing or damage over time, and the turn strip knows that
## back-row heroes may wait longer after they help.

const F := preload("res://tests/helpers/combat_fixtures.gd")


## A new wave for one hero that carries `effect`, given in the wave before.
func _next_wave(effect: StatusEffect, hero_hp: int) -> BattleSim:
	effect.id = &"carried"
	effect.duration = 2
	var hero := BattleSim.new([F.hero(&"h", 1000, 200, 50, 100)], [F.enemy(&"e")], F.balance(), 1).party[0]
	hero.hp = hero_hp
	var status := ActiveStatus.new(effect, hero, 7)
	status.amount = 50.0
	hero.statuses.append(status)
	var sim := BattleSim.new([], [F.enemy(&"e", 1000000, 0, 100, 1)], F.balance(), 1)
	sim.balance.minimum_damage = 0
	sim.adopt_party([hero] as Array[Combatant], [], [], true)
	return sim


func test_a_two_turn_heal_heals_twice_in_a_new_wave() -> void:
	var heal := HealOverTimeEffect.new()
	heal.share = 0.1
	var sim := _next_wave(heal, 500)
	var first := sim.start()
	assert_int(first[0].type).is_equal(BattleEvent.Type.TURN_STARTED)
	assert_int(F.events_of(first, BattleEvent.Type.HEALED).size()).is_equal(1)
	assert_int(sim.party[0].hp).is_equal(600)
	for i in 4:
		sim.perform(sim.party[0].move_of_kind(MoveData.Kind.BASIC), sim.enemies[0])
	assert_int(sim.party[0].hp).is_equal(700)
	assert_int(sim.party[0].statuses.size()).is_equal(0)


func test_damage_over_time_can_end_the_fight_at_the_first_turn() -> void:
	var sim := _next_wave(DamageOverTimeEffect.new(), 40)
	var events := sim.start()
	assert_int(F.events_of(events, BattleEvent.Type.DOT_TICK).size()).is_equal(1)
	assert_int(events[-1].type).is_equal(BattleEvent.Type.BATTLE_ENDED)
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.DEFEAT)


func test_the_turn_strip_counts_the_longer_wait_after_an_assist() -> void:
	var balance := F.balance()
	balance.assist_turn_delay_multiplier = 1.5
	var sim := BattleSim.new([F.hero(&"h", 1000000, 1, 50, 95)], [F.enemy(&"e", 1000000, 1, 50, 80)], balance, 1,
			[F.with_assist(F.hero(&"b", 1000000, 1, 50, 100))])
	var preview := sim.preview_turns(12)
	for i in 12:
		assert_object(sim.current_actor()).override_failure_message("turn %d" % (i + 1)).is_same(preview[i])
		if sim.is_player_turn():
			sim.perform(sim.party[0].move_of_kind(MoveData.Kind.BASIC), sim.enemies[0])
		else:
			sim.run_auto_turn()

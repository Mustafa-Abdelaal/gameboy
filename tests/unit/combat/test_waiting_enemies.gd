extends GdUnitTestSuite
## More enemies than the field holds: the rest wait, step into a fallen one's place, and must fall too before the fight is won.

const F := preload("res://tests/helpers/combat_fixtures.gd")


## One hero who kills a 1-health enemy with any attack, on a field of `field` enemies.
func _sim(foes: Array, field := 1) -> BattleSim:
	var b := F.balance()
	b.enemy_field_size = field
	return BattleSim.new([F.hero(&"h")], foes, b, 1)


func _basic(sim: BattleSim, target: Combatant) -> Array[BattleEvent]:
	return sim.perform(sim.current_actor().move_of_kind(MoveData.Kind.BASIC), target)


func test_enemies_past_the_field_size_wait_outside() -> void:
	var sim := _sim([F.enemy(&"a"), F.enemy(&"b"), F.enemy(&"c")], 2)
	assert_int(sim.enemies.size()).is_equal(2)
	assert_int(sim.enemy_queue.size()).is_equal(1)
	assert_array(sim.preview_turns(12)).not_contains([sim.enemy_queue[0]])


func test_a_waiting_enemy_takes_the_fallen_ones_place() -> void:
	var sim := _sim([F.enemy(&"weak", 1), F.enemy(&"next", 100000)])
	var waiting := sim.enemy_queue[0]
	var events := _basic(sim, sim.enemies[0])
	assert_bool(sim.is_over()).is_false()
	assert_array(sim.enemy_queue).is_empty()
	assert_array(sim.enemies).contains([waiting])
	assert_int(waiting.slot).is_equal(0)
	var entered := F.events_of(events, BattleEvent.Type.ENEMY_ENTERED)
	assert_int(entered.size()).is_equal(1)
	assert_object(entered[0].target).is_same(waiting)


func test_two_enemies_falling_at_once_let_two_waiting_ones_in() -> void:
	var sim := _sim([F.enemy(&"a", 1), F.enemy(&"b", 1), F.enemy(&"c", 100000), F.enemy(&"d", 100000)], 2)
	var waiting := sim.enemy_queue.duplicate()
	sim.perform(sim.current_actor().move_of_kind(MoveData.Kind.LIGHT))  # the light hits every enemy
	assert_array(sim.enemy_queue).is_empty()
	assert_int(waiting[0].slot).is_equal(0)
	assert_int(waiting[1].slot).is_equal(1)
	assert_int(waiting[0].hp).is_equal(waiting[0].max_hp)  # the attack that made room does not hit the newcomers
	assert_int(waiting[1].hp).is_equal(waiting[1].max_hp)


func test_victory_waits_for_the_waiting_enemies() -> void:
	var sim := _sim([F.enemy(&"a", 1), F.enemy(&"b", 1)])
	_basic(sim, sim.enemies[0])
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.ONGOING)
	while not sim.is_player_turn():
		sim.run_enemy_turn()
	var events := _basic(sim, sim.enemies[-1])
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.VICTORY)
	assert_int(events[-1].type).is_equal(BattleEvent.Type.BATTLE_ENDED)

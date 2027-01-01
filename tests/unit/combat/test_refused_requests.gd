extends GdUnitTestSuite
## The rules refuse wrong requests by themselves, without trusting the screen.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _sim() -> BattleSim:
	return BattleSim.new([F.hero(&"h", 100000, 200, 50, 200), F.hero(&"b", 100000, 200, 50, 190)],
			[F.enemy(&"e", 1000, 1, 100, 10), F.enemy(&"f", 1000000, 1, 100, 10)], F.balance(), 1, [F.hero(&"back")])


func test_a_hero_gets_one_turn_action_in_the_queue() -> void:
	var sim := _sim()
	var hero := sim.party[0]
	var basic := hero.move_of_kind(MoveData.Kind.BASIC)
	assert_bool(sim.queue_move(basic, sim.enemies[1])).is_true()
	assert_bool(sim.queue_move(basic, sim.enemies[1])).is_false()
	assert_bool(sim.queue_swap(sim.back_row[0])).is_false()
	hero.energy = hero.max_energy
	assert_bool(sim.queue_ultimate(hero)).is_true()  # an ultimate is not a turn action
	assert_int(sim.action_queue.size()).is_equal(2)


func test_a_turn_is_not_skipped_while_a_fallen_hero_must_be_replaced() -> void:
	var sim := _sim()
	sim.party[1].hp = 0
	assert_bool(sim.needs_replacement()).is_true()
	assert_array(sim.skip_turn()).is_empty()
	assert_bool(sim.has_queued_actions()).is_false()
	assert_bool(sim.queue_replacement(sim.back_row[0])).is_true()
	assert_array(F.events_of(sim.resolve_all(), BattleEvent.Type.TURN_SKIPPED)).is_empty()
	assert_object(sim.current_actor()).is_same(sim.party[0])  # still this hero's own turn


func test_an_action_without_a_move_cannot_be_aimed() -> void:
	var sim := _sim()
	assert_bool(sim.queue_swap(sim.back_row[0])).is_true()
	assert_bool(sim.retarget_next(sim.enemies[0])).is_false()
	assert_object(sim.next_queued().target).is_same(sim.back_row[0])


func test_an_ultimate_that_costs_skill_points_needs_them() -> void:
	var sim := _sim()
	var hero := sim.party[0]
	hero.energy = hero.max_energy
	sim.ultimate_of(hero).skill_point_change = -2
	sim.skill_points = 1
	assert_bool(sim.can_ultimate(hero)).is_false()
	assert_bool(sim.queue_ultimate(hero)).is_false()
	sim.skill_points = 2
	assert_bool(sim.can_ultimate(hero)).is_true()


func test_a_status_only_ultimate_costs_nothing_when_its_target_died_first() -> void:
	var slow := StatChangeEffect.new()
	slow.id = &"slow"
	slow.stat = StatChangeEffect.Stat.SPEED
	slow.share = -0.3
	slow.duration = 2
	var sim := _sim()
	var hero := sim.party[1]
	var ult := F._move(&"slow_ult", MoveData.Kind.ULTIMATE, 0, 5, 100, MoveData.Pick.OPPONENT, [slow])
	hero.moves[hero.moves.find(sim.ultimate_of(hero))] = ult
	hero.energy = hero.max_energy
	assert_bool(sim.queue_ultimate(hero, sim.enemies[0])).is_true()
	sim.enemies[0].hp = 0
	assert_array(sim.resolve_all()).is_empty()
	assert_int(hero.energy).is_equal(100)
	assert_bool(sim.queue_ultimate(hero, sim.enemies[1])).is_true()  # and it can be used again
	assert_int(F.events_of(sim.resolve_all(), BattleEvent.Type.STATUS_APPLIED).size()).is_equal(1)


func test_a_damage_ultimate_still_moves_on_to_a_living_enemy() -> void:
	var sim := _sim()
	var hero := sim.party[1]
	hero.moves[hero.moves.find(sim.ultimate_of(hero))] = F.damage_move(&"hit_ult", MoveData.Kind.ULTIMATE, 0, 5, 100, false, 1.0)
	hero.energy = hero.max_energy
	assert_bool(sim.queue_ultimate(hero, sim.enemies[0])).is_true()
	sim.enemies[0].hp = 0
	assert_int(F.events_of(sim.resolve_all(), BattleEvent.Type.HIT_RETARGETED).size()).is_equal(1)

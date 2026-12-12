extends GdUnitTestSuite
## Shared skill points and per-unit energy.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _sim(b: BalanceConfig) -> BattleSim:
	var hero := F.hero(&"h", 1000, 10, 50, 200)
	var foe := F.enemy(&"e", 1000000, 10, 50, 100)
	return BattleSim.new([hero], [foe], b, 1)


func test_basic_gains_a_skill_point() -> void:
	var b := F.balance()
	var sim := _sim(b)
	var actor := sim.current_actor()
	var events := sim.perform(actor.moves[0], sim.enemies[0])
	assert_int(sim.skill_points).is_equal(b.skill_point_start + 1)
	var sp := F.events_of(events, BattleEvent.Type.SKILL_POINTS_CHANGED)
	assert_int(sp.size()).is_equal(1)
	assert_int(sp[0].amount).is_equal(1)
	assert_int(sp[0].value).is_equal(b.skill_point_start + 1)


func test_skill_spends_a_skill_point() -> void:
	var b := F.balance()
	var sim := _sim(b)
	var skill := sim.current_actor().move_of_kind(MoveData.Kind.LIGHT)
	sim.perform(skill)
	assert_int(sim.skill_points).is_equal(b.skill_point_start - 1)


func test_skill_refused_at_zero_skill_points() -> void:
	var b := F.balance()
	b.skill_point_start = 0
	var sim := _sim(b)
	var actor := sim.current_actor()
	var skill := actor.move_of_kind(MoveData.Kind.LIGHT)
	assert_bool(sim.can_use(skill)).is_false()
	assert_array(sim.usable_actions()).not_contains([skill])
	assert_array(sim.perform(skill)).is_empty()
	assert_object(sim.current_actor()).is_same(actor)
	assert_int(sim.skill_points).is_equal(0)


func test_skill_points_stop_at_the_cap() -> void:
	var b := F.balance()
	b.skill_point_start = b.skill_point_max
	var sim := _sim(b)
	var events := sim.perform(sim.current_actor().moves[0], sim.enemies[0])
	assert_int(sim.skill_points).is_equal(b.skill_point_max)
	assert_array(F.events_of(events, BattleEvent.Type.SKILL_POINTS_CHANGED)).is_empty()


func test_acting_gains_energy() -> void:
	var sim := _sim(F.balance())
	var actor := sim.current_actor()
	var basic := actor.move_of_kind(MoveData.Kind.BASIC)
	sim.perform(basic, sim.enemies[0])
	assert_int(actor.energy).is_equal(basic.energy_gain)


func test_ultimate_needs_full_energy_then_spends_it() -> void:
	var sim := _sim(F.balance())
	var actor := sim.current_actor()
	var ult := actor.move_of_kind(MoveData.Kind.ULTIMATE)
	assert_bool(sim.can_ultimate(actor)).is_false()
	assert_bool(sim.queue_ultimate(actor)).is_false()
	actor.energy = ult.energy_cost - 1
	assert_bool(sim.can_ultimate(actor)).is_false()
	actor.energy = ult.energy_cost
	assert_bool(sim.queue_ultimate(actor)).is_true()
	var events := sim.resolve_all()
	assert_array(events).is_not_empty()
	assert_int(actor.energy).is_equal(ult.energy_gain)
	var damage := F.events_of(events, BattleEvent.Type.DAMAGE_DEALT)
	assert_int(damage.size()).is_equal(1)
	# An ultimate does not use up the turn.
	assert_object(sim.current_actor()).is_same(actor)


func test_energy_never_exceeds_max() -> void:
	var sim := _sim(F.balance())
	var actor := sim.current_actor()
	actor.energy = actor.max_energy
	sim.perform(actor.moves[0], sim.enemies[0])
	assert_int(actor.energy).is_equal(actor.max_energy)

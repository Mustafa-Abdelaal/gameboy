extends GdUnitTestSuite
## Two shields side by side, and a shield's damage reduction.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _shield(id: StringName, multiplier: float, duration := 3, reduction := 0.0) -> ShieldEffect:
	var e := ShieldEffect.new()
	e.id = id
	e.display_name = String(id)
	e.duration = duration
	e.multiplier = multiplier
	e.damage_reduction = reduction
	e.timing = EffectData.Timing.ONCE
	e.target = EffectData.Target.CASTER
	return e


## Hero with 200 attack and no defense; the enemy's hit does 100.
func _sim() -> BattleSim:
	return BattleSim.new([F.hero(&"h", 1000, 200, 0, 10)], [F.enemy(&"e", 1000000, 100, 0, 1000)], F.balance(), 1)


func _cast(sim: BattleSim, effect: ShieldEffect) -> void:
	var events: Array[BattleEvent] = []
	var hero := sim.party[0]
	var ctx := EffectContext.new(hero, F._move(&"s", MoveData.Kind.HEAVY, 0, 0, 0, MoveData.Pick.NONE, [effect]),
			sim.balance, sim.rng, events, sim.party, sim.enemies, null)
	ctx.apply_status(hero, effect)


func test_two_shields_stand_side_by_side_and_the_older_is_eaten_first() -> void:
	var sim := _sim()
	var hero := sim.party[0]
	_cast(sim, _shield(&"first", 0.25))  # 50
	_cast(sim, _shield(&"second", 1.0))  # 200
	assert_int(hero.shield_pool()).is_equal(250)
	_cast(sim, _shield(&"first", 0.1))  # the same again: larger pool kept, still two
	assert_int(hero.statuses.size()).is_equal(2)
	assert_int(hero.shield_pool()).is_equal(250)
	var events := sim.run_enemy_turn()
	var soaked := F.events_of(events, BattleEvent.Type.SHIELD_ABSORBED)
	assert_int(soaked[0].amount).is_equal(50)
	assert_str(String(soaked[1].status.effect.id)).is_equal("second")
	assert_int(hero.shield_pool()).is_equal(150)
	assert_int(hero.statuses.size()).is_equal(1)


func test_reduction_applies_before_the_soak_and_ends_with_its_shield() -> void:
	var sim := _sim()
	var hero := sim.party[0]
	_cast(sim, _shield(&"wall", 0.2, 3, 0.5))  # 40 points, half damage
	var events := sim.run_enemy_turn()  # 100 -> 50: 40 soaked, 10 through
	assert_int(F.events_of(events, BattleEvent.Type.SHIELD_ABSORBED)[0].amount).is_equal(40)
	assert_int(hero.hp).is_equal(990)
	assert_int(hero.statuses.size()).is_equal(0)
	sim.run_enemy_turn()
	assert_int(hero.hp).is_equal(890)


func test_reductions_do_not_add_up() -> void:
	var sim := _sim()
	var hero := sim.party[0]
	_cast(sim, _shield(&"a", 1.0, 3, 0.2))
	_cast(sim, _shield(&"b", 1.0, 3, 0.4))
	assert_int(hero.reduced(100)).is_equal(60)


func test_shipped_mash_shields_the_party_twice() -> void:
	var sim := BattleSim.new([load("res://content/characters/mash.tres"), F.hero(&"b", 1000, 200, 50, 10)], [F.enemy(&"e", 1000000, 1, 0, 1)], F.balance(), 1)
	var mash := sim.party[0]
	sim.start()
	assert_array(sim.perform(mash.move_of_kind(MoveData.Kind.HEAVY))).is_not_empty()
	mash.energy = mash.max_energy
	assert_bool(sim.queue_ultimate(mash)).is_true()
	sim.resolve_all()
	for unit in sim.party:
		assert_int(unit.statuses.filter(func(s: ActiveStatus) -> bool: return s.effect is ShieldEffect).size()).is_equal(2)


func test_content_check_refuses_a_full_reduction() -> void:
	assert_array(Array(_shield(&"s", 1.0, 3, 1.0).validate())).is_not_empty()

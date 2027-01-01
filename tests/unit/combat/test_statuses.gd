extends GdUnitTestSuite
## Statuses (docs/adr/0002, ticket 11): stat changes, damage over time, shields,
## taunt, and when they are cleared.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _status(effect: StatusEffect, status_id: StringName, good: bool, duration: int,
		target := EffectData.Target.CASTER) -> StatusEffect:
	effect.id = status_id
	effect.display_name = String(status_id)
	effect.good = good
	effect.duration = duration
	effect.target = target
	return effect


func _attack_up(share: float, status_id: StringName, duration := 2) -> StatChangeEffect:
	var e := StatChangeEffect.new()
	e.stat = StatChangeEffect.Stat.ATTACK
	e.share = share
	_status(e, status_id, true, duration)
	return e


func _shield(multiplier: float, status_id := &"shield") -> ShieldEffect:
	var e := ShieldEffect.new()
	e.multiplier = multiplier
	_status(e, status_id, true, 5)
	return e


func _dot(multiplier: float, target: EffectData.Target) -> DamageOverTimeEffect:
	var e := DamageOverTimeEffect.new()
	e.multiplier = multiplier
	e.max_stacks = 1
	_status(e, &"dot", false, 5, target)
	return e


func _taunt(duration := 99) -> TauntEffect:
	var e := TauntEffect.new()
	_status(e, &"taunt", true, duration)
	return e


func _move_with(move_id: StringName, kind: MoveData.Kind, pick: MoveData.Pick, effects: Array) -> MoveData:
	return F._move(move_id, kind, 0, 0, 0, pick, effects)


## Puts `effect` on its targets as if `caster` had cast a move now.
func _cast(sim: BattleSim, caster: Combatant, effect: EffectData, picked: Combatant = null) -> Array[BattleEvent]:
	var events: Array[BattleEvent] = []
	var ctx := EffectContext.new(caster, _move_with(&"m", MoveData.Kind.BASIC, MoveData.Pick.NONE, [effect]),
			sim.balance, sim.rng, events, sim.allies_of(caster), sim.opponents_of(caster), picked)
	ctx.turn_number = sim.turn_number
	effect.apply(ctx, 0)
	return events


func test_stat_changes_add_on_base_and_expire_after_own_turns() -> void:
	var c := F.hero(&"h", 1000, 200, 50, 100)
	c.basic = _move_with(&"buff", MoveData.Kind.BASIC, MoveData.Pick.NONE,
			[_attack_up(0.2, &"up_a"), _attack_up(0.3, &"up_b")])
	c.basic.skill_point_change = 1
	var sim := BattleSim.new([c], [F.enemy(&"e", 1000000, 100, 100, 10)], F.balance(), 1)
	var hero := sim.party[0]
	sim.perform(hero.moves[0])
	assert_float(hero.effective_attack()).is_equal_approx(300.0, 0.001)  # 200 + 20% + 30% of base
	assert_int(hero.statuses[0].turns_left).is_equal(2)
	sim.perform(hero.move_of_kind(MoveData.Kind.HEAVY), sim.enemies[0])
	assert_float(hero.effective_attack()).is_equal_approx(300.0, 0.001)  # the applying turn did not count
	sim.perform(hero.move_of_kind(MoveData.Kind.HEAVY), sim.enemies[0])
	assert_float(hero.effective_attack()).is_equal_approx(200.0, 0.001)
	assert_int(hero.statuses.size()).is_equal(0)


func test_damage_over_time_snapshots_ignores_defense_and_can_kill() -> void:
	var c := F.hero(&"h", 120, 200, 1000, 100)
	var sim := BattleSim.new([c], [F.enemy(&"e", 1000000, 100, 100, 90)], F.balance(), 1)
	_cast(sim, sim.enemies[0], _dot(0.5, EffectData.Target.PICKED), sim.party[0])
	sim.enemies[0].attack = 1  # the amount was fixed when applied: 0.5 x 100
	var all: Array[BattleEvent] = []
	var guard := 0
	while not sim.is_over() and guard < 40:
		all.append_array(F.play_turn(sim))
		guard += 1
	var ticks: Array[int] = []
	for ev in F.events_of(all, BattleEvent.Type.DOT_TICK):
		ticks.append(ev.amount)
	assert_int(ticks[0]).is_equal(50)  # defense 1000 does not reduce it
	assert_int(ticks[1]).is_equal(50)
	assert_int(ticks.size()).is_equal(3)  # the third tick kills (120 hp)
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.DEFEAT)
	assert_int(sim.party[0].statuses.size()).is_equal(0)


func test_shield_soaks_before_hp_keeps_larger_pool_and_breaks() -> void:
	var sim := BattleSim.new([F.hero(&"h", 1000, 200, 50, 10)], [F.enemy(&"e", 1000000, 100, 100, 1000)], F.balance(), 1)
	var hero := sim.party[0]
	_cast(sim, hero, _shield(2.0))  # pool 400
	_cast(sim, hero, _shield(1.0))  # the same one again, smaller: does not add or replace
	assert_int(hero.shield_pool()).is_equal(400)
	var hit := sim.run_enemy_turn()  # enemy hit: 100 x (1 - 50/150) = 67
	assert_int(F.events_of(hit, BattleEvent.Type.SHIELD_ABSORBED)[0].amount).is_equal(67)
	assert_int(hero.hp).is_equal(1000)
	assert_int(hero.shield_pool()).is_equal(333)
	hero.statuses.clear()
	_cast(sim, hero, _shield(0.15))  # pool 30, less than the next hit
	sim.perform(hero.move_of_kind(MoveData.Kind.BASIC), sim.enemies[0])
	var broke := sim.run_enemy_turn()
	assert_int(hero.hp).is_equal(1000 - 37)
	assert_int(F.events_of(broke, BattleEvent.Type.STATUS_EXPIRED).size()).is_equal(1)
	assert_int(hero.statuses.size()).is_equal(0)


func test_taunt_forces_enemy_targets_and_limits_player_targets() -> void:
	var foe := F.enemy(&"e", 1000000, 100, 100, 100)
	var sim := BattleSim.new([F.hero(&"a", 100000, 200, 50, 100), F.hero(&"b", 100000, 200, 50, 100)], [foe, F.enemy(&"f", 1000000)], F.balance(), 3)
	_cast(sim, sim.party[1], _taunt())
	var hits := 0
	for i in 30:
		for ev in F.play_turn(sim):
			if ev.type == BattleEvent.Type.DAMAGE_DEALT and not ev.source.is_party():
				assert_object(ev.target).is_same(sim.party[1])
				hits += 1
	assert_int(hits).is_greater(0)
	_cast(sim, sim.enemies[1], _taunt())
	while not sim.is_player_turn():
		sim.run_enemy_turn()
	assert_array(sim.valid_targets(sim.current_actor().move_of_kind(MoveData.Kind.BASIC))).contains_exactly([sim.enemies[1]])


func test_status_that_needs_damage_does_not_land_on_a_zero_hit() -> void:
	var balance := F.balance()
	balance.minimum_damage = 0
	var c := F.hero(&"h", 1000, 200, 50, 100)
	var debuff := StatChangeEffect.new()
	debuff.share = -0.2
	debuff.needs_damage = true
	_status(debuff, &"weak", false, 2, EffectData.Target.PICKED)
	var hit := DamageEffect.new()
	hit.multiplier = 1.0
	c.basic = _move_with(&"b", MoveData.Kind.BASIC, MoveData.Pick.OPPONENT, [hit, debuff])
	c.basic.skill_point_change = 1
	var tough := F.enemy(&"tough", 1000000, 100, 100, 10)
	tough.flat_damage_cut = 100000
	var soft := F.enemy(&"soft", 1000000, 100, 100, 10)
	var sim := BattleSim.new([c], [tough, soft], F.balance(), 1)
	sim.balance.minimum_damage = 0
	sim.perform(sim.party[0].moves[0], sim.enemies[0])
	assert_int(sim.enemies[0].statuses.size()).is_equal(0)
	while not sim.is_player_turn():
		sim.run_enemy_turn()
	sim.perform(sim.party[0].moves[0], sim.enemies[1])
	assert_int(sim.enemies[1].statuses.size()).is_equal(1)


func test_defeat_and_a_new_wave_clear_statuses() -> void:
	var sim := BattleSim.new([F.hero(&"a", 1, 200, 0, 10), F.hero(&"b", 1000, 200, 50, 10)], [F.enemy(&"e", 1000000, 100, 100, 1000)], F.balance(), 1)
	var weak := sim.party[0]
	_cast(sim, weak, _attack_up(0.2, &"up"))
	assert_int(weak.statuses.size()).is_equal(1)
	sim.run_enemy_turn()
	while weak.is_alive() and not sim.is_over():
		sim.run_enemy_turn() if not sim.is_player_turn() else F.play_turn(sim)
	assert_int(weak.statuses.size()).is_equal(0)
	var keeper := sim.party[1]
	_cast(sim, keeper, _attack_up(0.2, &"up"))
	var next := BattleSim.new([], [F.enemy(&"e2")], F.balance(), 2)
	next.adopt_party([keeper] as Array[Combatant])
	assert_int(keeper.statuses.size()).is_equal(0)


func test_zero_max_stacks_never_stops() -> void:
	var sim := BattleSim.new([F.hero(&"h", 1000, 200, 50, 200)], [F.enemy(&"e")], F.balance(), 1)
	var up := _attack_up(0.1, &"no_limit")
	up.max_stacks = 0
	assert_array(up.validate()).is_empty()
	for i in 150:
		_cast(sim, sim.party[0], up)
	assert_int(sim.party[0].statuses[0].stacks).is_equal(150)
	up.max_stacks = -1
	assert_array(up.validate()).is_not_empty()


func test_leftover_hits_of_a_move_follow_a_taunt() -> void:
	for battle_seed in 10:
		var hero := F.hero(&"h", 1000, 200, 50, 200)
		(hero.basic.effects[0] as DamageEffect).hits = 4
		var foes := [F.enemy(&"first", 1), F.enemy(&"x", 100000), F.enemy(&"taunter", 100000), F.enemy(&"y", 100000)]
		var sim := BattleSim.new([hero], foes, F.balance(), battle_seed)
		_cast(sim, sim.enemies[0], _taunt())
		_cast(sim, sim.enemies[2], _taunt())
		var moved := F.events_of(sim.perform(sim.party[0].moves[0], sim.enemies[0]), BattleEvent.Type.HIT_RETARGETED)
		assert_int(moved.size()).is_equal(1)
		assert_object(moved[0].target).is_same(sim.enemies[2])

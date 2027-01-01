extends GdUnitTestSuite
## Stun, speed changes, heal over time, cleanse and enemy shield layers (the "more statuses" batch).

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _status(effect: StatusEffect, status_id: StringName, good: bool, duration: int) -> StatusEffect:
	effect.id = status_id
	effect.display_name = String(status_id)
	effect.good = good
	effect.duration = duration
	effect.target = EffectData.Target.PICKED
	return effect


func _cast(sim: BattleSim, caster: Combatant, effect: EffectData, picked: Combatant) -> void:
	var events: Array[BattleEvent] = []
	var move := F._move(&"m", MoveData.Kind.BASIC, 0, 0, 0, MoveData.Pick.OPPONENT, [effect])
	var ctx := EffectContext.new(caster, move, sim.balance, sim.rng, events, sim.allies_of(caster), sim.opponents_of(caster), picked)
	ctx.turn_number = sim.turn_number
	effect.apply(ctx, 0)


func _speed(share: float, status_id: StringName) -> StatChangeEffect:
	var e := StatChangeEffect.new()
	e.stat = StatChangeEffect.Stat.SPEED
	e.share = share
	_status(e, status_id, share > 0, 2)
	return e


func test_stun_skips_the_holders_turn_then_wears_off() -> void:
	var sim := BattleSim.new([F.hero(&"h", 100000, 200, 50, 100)], [F.enemy(&"e", 1000000, 1, 100, 200)], F.balance(), 1)
	var hero := sim.party[0]
	var stun := StunEffect.new()
	_status(stun, &"stun", false, 1)
	_cast(sim, sim.enemies[0], stun, hero)
	sim.run_enemy_turn()
	assert_object(sim.current_actor()).is_same(hero)
	assert_int(sim.usable_actions().size()).is_equal(0)
	var skipped := F.events_of(sim.skip_turn(), BattleEvent.Type.TURN_SKIPPED)
	assert_int(skipped.size()).is_equal(1)
	assert_int(skipped[0].amount).is_equal(1)  # 1 = stunned
	assert_int(hero.statuses.size()).is_equal(0)
	F.play_turn(sim)  # the enemy
	assert_int(sim.usable_actions().size()).is_greater(0)


func test_speed_change_rescales_the_wait_and_the_next_wait() -> void:
	var sim := BattleSim.new([F.hero(&"a", 100000, 200, 50, 100), F.hero(&"b", 100000, 200, 50, 90)], [F.enemy(&"e", 1000000, 1, 100, 1)], F.balance(), 1)
	var other := sim.party[1]
	var before := other.action_value
	assert_float(before).is_greater(0.0)
	_cast(sim, sim.party[0], _speed(1.0, &"up"), other)  # +100% speed: half the wait left
	assert_float(other.action_value).is_equal_approx(before * 0.5, 0.001)
	assert_float(other.effective_speed()).is_equal_approx(180.0, 0.001)
	_cast(sim, sim.party[0], _speed(-0.5, &"down"), sim.party[0])  # -50%: the next wait doubles
	assert_float(sim.party[0].effective_speed()).is_equal_approx(50.0, 0.001)
	assert_float(sim._base_action_value(sim.party[0])).is_equal_approx(sim.balance.action_value_base / 50.0, 0.01)


func test_heal_over_time_heals_a_share_of_max_hp_at_turn_start() -> void:
	var sim := BattleSim.new([F.hero(&"h", 1000, 200, 50, 100)], [F.enemy(&"e", 1000000, 1, 100, 90)], F.balance(), 1)
	var hero := sim.party[0]
	hero.hp = 500
	var hot := HealOverTimeEffect.new()
	hot.share = 0.1
	_status(hot, &"hot", true, 3)
	_cast(sim, hero, hot, hero)
	var healed: Array[BattleEvent] = []
	for i in 6:
		healed.append_array(F.events_of(F.play_turn(sim), BattleEvent.Type.HEALED))
	assert_int(healed.size()).is_greater(0)
	assert_int(healed[0].amount).is_equal(100)
	assert_object(healed[0].target).is_same(hero)


func test_cleanse_removes_only_bad_statuses_oldest_first() -> void:
	var sim := BattleSim.new([F.hero(&"h", 1000, 200, 50, 100)], [F.enemy(&"e", 1000000, 1, 100, 90)], F.balance(), 1)
	var hero := sim.party[0]
	var good := StatChangeEffect.new()
	good.share = 0.2
	_status(good, &"up", true, 5)
	_cast(sim, hero, good, hero)
	_cast(sim, hero, _speed(-0.2, &"slow"), hero)
	var stun := StunEffect.new()
	_status(stun, &"stun", false, 5)
	_cast(sim, hero, stun, hero)
	var one := CleanseEffect.new()
	one.count = 1
	_cast(sim, hero, one, hero)
	assert_int(hero.statuses.size()).is_equal(2)  # the oldest bad one (slow) went
	assert_bool(hero.is_stunned()).is_true()
	var all := CleanseEffect.new()
	_cast(sim, hero, all, hero)
	assert_int(hero.statuses.size()).is_equal(1)  # only the good one is left
	assert_bool(hero.statuses[0].is_good()).is_true()


func _layered_sim() -> BattleSim:
	var balance := F.balance()
	balance.layer_damage_multiplier = 0.5
	balance.break_damage_multiplier = 2.0
	var hero := F.hero(&"h", 100000, 300, 50, 100)
	hero.basic = F.damage_move(&"h_basic", MoveData.Kind.BASIC, 1, 20, 0, false, 1.0, 3)
	var foe := F.enemy(&"e", 1000000, 1, 100, 150)
	foe.shield_layers = 2
	hero.elements = [&"fire"]
	foe.weaknesses = [&"fire"]
	return BattleSim.new([hero], [foe], balance, 1)


func test_each_hit_takes_one_layer_and_the_last_one_breaks() -> void:
	var sim := _layered_sim()
	sim.run_enemy_turn()
	var events := sim.perform(sim.party[0].moves[0], sim.enemies[0])
	var damage: Array[int] = []
	for ev in F.events_of(events, BattleEvent.Type.DAMAGE_DEALT):
		damage.append(ev.amount)
	assert_array(damage).is_equal([25, 25, 100])  # two layered hits at x0.5, then broken at x2
	assert_int(F.events_of(events, BattleEvent.Type.LAYER_LOST).size()).is_equal(2)
	assert_int(F.events_of(events, BattleEvent.Type.LAYERS_BROKEN).size()).is_equal(1)


func test_a_broken_enemy_is_delayed_and_refills_when_its_turn_starts() -> void:
	var sim := _layered_sim()
	sim.run_enemy_turn()
	var events := sim.perform(sim.party[0].moves[0], sim.enemies[0])
	# The enemy (speed 150) would have been next; broken, it still comes before the hero but later.
	assert_int(F.events_of(events, BattleEvent.Type.LAYERS_REFILLED).size()).is_equal(1)
	assert_object(sim.current_actor()).is_same(sim.enemies[0])
	assert_int(sim.enemies[0].layers).is_equal(2)
	assert_bool(sim.enemies[0].is_broken()).is_false()
	assert_int(F.events_of(sim.run_enemy_turn(), BattleEvent.Type.DAMAGE_DEALT).size()).is_equal(1)


func test_a_phase_speed_up_shortens_the_wait_the_boss_is_in() -> void:
	var phase := BossPhase.new()
	phase.hp_threshold = 50.0
	phase.speed_mult = 2.0
	var foe := F.enemy(&"boss", 1000, 1, 100, 50)
	foe.phases = [phase] as Array[BossPhase]
	var sim := BattleSim.new([F.hero(&"h", 1000, 200, 50, 100)], [foe], F.balance(), 1)
	var boss := sim.enemies[0]
	boss.hp = 501
	assert_float(boss.action_value).is_equal_approx(100.0, 0.001)
	sim.perform(sim.party[0].move_of_kind(MoveData.Kind.BASIC), boss)
	assert_int(boss.speed).is_equal(100)
	assert_object(sim.current_actor()).is_same(boss)  # 100 left at speed 50 is 50 left at speed 100
	assert_float(sim.party[0].action_value).is_equal_approx(50.0, 0.001)

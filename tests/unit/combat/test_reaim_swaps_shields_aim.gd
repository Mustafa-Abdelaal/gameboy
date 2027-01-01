extends GdUnitTestSuite
## Aiming a queued ultimate again, swapping to a fallen back-row hero, shields taking damage over time first,
## enemies aiming at the weakest front-row hero, and a stunned back-row hero that does not act.

const F := preload("res://tests/helpers/combat_fixtures.gd")


## A hero whose ultimate hits one chosen enemy for 2x attack, with full energy to fire it.
func _single_target_ultimate_hero(id: StringName) -> CharacterData:
	var c := F.hero(id)
	c.ultimate = F.damage_move(StringName(id + "_ult"), MoveData.Kind.ULTIMATE, 0, 5, 100, false, 2.0)
	return c


## A hero whose basic does nothing, so only the damage over time can hurt.
func _idle_hero(id: StringName, spd := 100) -> CharacterData:
	var c := F.hero(id, 1000, 200, 50, spd)
	var nothing := SkillPointsEffect.new()  # a move needs someone it affects: this one only touches its caster
	nothing.target = EffectData.Target.CASTER
	c.basic = F._move(&"wait", MoveData.Kind.BASIC, 0, 0, 0, MoveData.Pick.NONE, [nothing])
	return c


## The hero whose turn it is passes the turn on without hurting anyone.
func _wait(sim: BattleSim) -> Array[BattleEvent]:
	return sim.perform(sim.current_actor().move_of_kind(MoveData.Kind.BASIC))


func _stun(unit: Combatant) -> void:
	var stun := StunEffect.new()
	stun.id = &"stun"
	stun.duration = 1
	unit.statuses.append(ActiveStatus.new(stun, unit, 0))


func test_a_queued_ultimate_can_be_reaimed_or_cancelled() -> void:
	var sim := BattleSim.new([_single_target_ultimate_hero(&"h")], [F.enemy(&"a", 100000), F.enemy(&"b", 100000)],
			F.balance(), 1)
	var hero := sim.party[0]
	var first := sim.enemies[0]
	var second := sim.enemies[1]
	hero.fill_energy(1.0)
	assert_bool(sim.queue_ultimate(hero, first)).is_true()
	assert_bool(sim.retarget_next(second)).is_true()
	assert_bool(sim.retarget_next(hero)).is_false()  # a hero is not an enemy: the aim stays on enemy 1
	assert_object(sim.next_queued().target).is_same(second)
	sim.cancel_next()
	assert_bool(sim.has_queued_actions()).is_false()
	assert_int(hero.energy).is_equal(100)


func test_swapping_to_a_fallen_back_hero_is_refused() -> void:
	# Two back-row heroes, so that a living one keeps swapping possible and only the fallen one's hp is the reason.
	var fallen := F.hero(&"fallen", 1000, 200, 50, 200)
	var alive := F.hero(&"alive", 1000, 200, 50, 200)
	var sim := BattleSim.new([F.hero(&"front", 1000, 200, 50, 1000)], [F.enemy(&"e", 100000)], F.balance(), 1,
			[fallen, alive])
	assert_bool(sim.is_player_turn()).is_true()
	sim.back_row[0].hp = 0
	assert_bool(sim.queue_swap(sim.back_row[0])).is_false()
	assert_bool(sim.queue_swap(null)).is_false()
	assert_bool(sim.has_queued_actions()).is_false()
	assert_bool(sim.queue_swap(sim.back_row[1])).is_true()  # the living one may still be swapped in
	assert_bool(sim.has_queued_actions()).is_true()


func test_a_shield_takes_damage_over_time_first() -> void:
	var sim := BattleSim.new([_idle_hero(&"first", 200), _idle_hero(&"second", 150)],
			[F.enemy(&"e", 100000, 100, 100, 10)], F.balance(), 1)
	var shielded := sim.party[1]
	var shield_effect := ShieldEffect.new()
	shield_effect.id = &"shield"
	shield_effect.display_name = "shield"
	shield_effect.duration = 3
	shield_effect.timing = EffectData.Timing.ONCE
	shield_effect.target = EffectData.Target.CASTER
	var shield := ActiveStatus.new(shield_effect, shielded, 0)
	shield.amount = 200.0  # bigger than one tick of the burn below
	shielded.statuses.append(shield)
	var burn := DamageOverTimeEffect.new()
	burn.id = &"burn"
	burn.duration = 3
	var status := ActiveStatus.new(burn, sim.enemies[0], 0)
	status.amount = 10.0
	shielded.statuses.append(status)
	var hp_before := shielded.hp
	var pool_before := shielded.shield_pool()
	var events := _wait(sim)  # the burn ticks when the second hero's turn starts
	assert_int(F.events_of(events, BattleEvent.Type.DOT_TICK).size()).is_equal(1)
	assert_int(F.events_of(events, BattleEvent.Type.SHIELD_ABSORBED).size()).is_equal(1)
	assert_int(shielded.hp).is_equal(hp_before)
	assert_int(pool_before - shielded.shield_pool()).is_equal(10)


func test_an_enemy_aims_at_the_hero_with_the_least_health() -> void:
	var sim := BattleSim.new([F.hero(&"first"), F.hero(&"low")], [F.enemy(&"e", 100000, 100, 100, 1000)],
			F.balance(), 1)
	var low := sim.party[1]
	low.hp = 10
	assert_object(sim.current_actor()).is_same(sim.enemies[0])
	var events := sim.run_enemy_turn()
	var used := F.events_of(events, BattleEvent.Type.ACTION_USED)
	assert_int(used.size()).is_equal(1)
	assert_object(used[0].targets[0]).is_same(low)


## One fast back-row hero (it acts before the front hero and the enemy) and one slow front hero.
func _sim_with_fast_back_hero() -> BattleSim:
	return BattleSim.new([F.hero(&"front", 100000, 200, 50, 50)], [F.enemy(&"e", 100000)], F.balance(), 1,
			[F.hero(&"back", 1000, 200, 50, 1000)])


func test_a_stunned_back_hero_does_not_act() -> void:
	# Control first: without a stun the back-row hero does act, so the check below is not empty.
	var free := _sim_with_fast_back_hero()
	var unit := free.back_row[0]
	assert_object(free.current_actor()).is_same(unit)
	var free_events := free.run_enemy_turn()
	assert_bool(F.events_of(free_events, BattleEvent.Type.ACTION_USED).any(
			func(ev: BattleEvent) -> bool: return ev.source == unit)).is_true()

	var sim := _sim_with_fast_back_hero()
	var stunned := sim.back_row[0]
	_stun(stunned)
	assert_object(sim.current_actor()).is_same(stunned)
	var events := sim.run_enemy_turn()
	assert_bool(F.events_of(events, BattleEvent.Type.ACTION_USED).any(
			func(ev: BattleEvent) -> bool: return ev.source == stunned)).is_false()
	assert_int(F.events_of(events, BattleEvent.Type.TURN_SKIPPED).size()).is_equal(1)

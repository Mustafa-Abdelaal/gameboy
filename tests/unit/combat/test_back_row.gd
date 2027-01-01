extends GdUnitTestSuite
## Back row: turns and ultimates the computer plays, swapping, replacement on defeat.

const F := preload("res://tests/helpers/combat_fixtures.gd")


## One slow front hero, a back-row hero of the given speed and one enemy that lasts.
func _sim(back: CharacterData, foe: EnemyData = null) -> BattleSim:
	return BattleSim.new([F.hero(&"front", 100000, 200, 50, 50)], [foe if foe != null else F.enemy(&"e", 100000)], F.balance(), 1, [back])


func _stun(unit: Combatant) -> void:
	var stun := StunEffect.new()
	stun.id = &"stun"
	stun.duration = 1
	unit.statuses.append(ActiveStatus.new(stun, unit, 0))


## The kinds of the moves `unit` used, in order.
func _kinds(events: Array[BattleEvent], unit: Combatant) -> Array:
	return F.events_of(events, BattleEvent.Type.ACTION_USED) \
			.filter(func(ev: BattleEvent) -> bool: return ev.source == unit).map(func(ev: BattleEvent) -> int: return ev.move.kind)


func test_back_row_turn_plays_the_light() -> void:
	var sim := _sim(F.hero(&"back", 1000, 200, 50, 200))
	var unit := sim.back_row[0]
	assert_object(sim.current_actor()).is_same(unit)
	assert_bool(sim.is_player_turn()).is_false()
	sim.skill_points = 0  # it may use its light with an empty pool
	var events := sim.run_enemy_turn()
	assert_array(_kinds(events, unit)).is_equal([MoveData.Kind.LIGHT])
	assert_int(F.events_of(events, BattleEvent.Type.ACTION_USED).size()).is_equal(1)
	assert_int(unit.energy).is_equal(30)
	assert_int(sim.skill_points).is_equal(0)
	assert_int(F.events_of(events, BattleEvent.Type.SKILL_POINTS_CHANGED).size()).is_equal(0)


func test_back_row_alternates_light_and_heavy() -> void:
	var sim := _sim(F.hero(&"back", 1000, 200, 50, 1000))
	var events: Array[BattleEvent] = []
	for i in 3:
		events.append_array(sim.run_enemy_turn())
	assert_array(_kinds(events, sim.back_row[0])).is_equal([MoveData.Kind.LIGHT, MoveData.Kind.HEAVY, MoveData.Kind.LIGHT])
	assert_int(sim.skill_points).is_equal(3)


func test_no_effect_of_a_back_row_move_gives_skill_points() -> void:
	var back := F.hero(&"back", 1000, 200, 50, 200)
	var gift := SkillPointsEffect.new()
	gift.amount = 1
	gift.timing = EffectData.Timing.ONCE
	back.light.effects.append(gift)
	var sim := _sim(back)
	assert_int(F.events_of(sim.run_enemy_turn(), BattleEvent.Type.SKILL_POINTS_CHANGED).size()).is_equal(0)
	assert_int(sim.skill_points).is_equal(3)


func test_every_back_row_hero_takes_turns() -> void:
	var sim := _sim(F.hero(&"back", 1000, 200, 50, 500))
	assert_bool(sim.preview_turns(8).has(sim.back_row[0])).is_true()
	assert_object(sim.current_actor()).is_same(sim.back_row[0])


func test_changed_move_is_used_from_the_back_row() -> void:
	var back := F.hero(&"back", 1000, 200, 50, 200)
	back.changed_light = F.damage_move(&"changed", MoveData.Kind.LIGHT, -1, 30, 0, false, 1.0)
	var sim := _sim(back)
	sim.back_row[0].transform()
	assert_object(F.events_of(sim.run_enemy_turn(), BattleEvent.Type.ACTION_USED)[0].move).is_same(back.changed_light)


func test_a_locked_move_falls_back() -> void:
	var no_heavy := F.hero(&"back", 1000, 200, 50, 1000)
	no_heavy.heavy = null
	var sim := _sim(no_heavy)
	var events := sim.run_enemy_turn()
	events.append_array(sim.run_enemy_turn())
	assert_array(_kinds(events, sim.back_row[0])).is_equal([MoveData.Kind.LIGHT, MoveData.Kind.LIGHT])
	var only_basic := F.hero(&"back", 1000, 200, 50, 1000)
	only_basic.heavy = null
	only_basic.light = null
	sim = _sim(only_basic)
	assert_array(_kinds(sim.run_enemy_turn(), sim.back_row[0])).is_equal([MoveData.Kind.BASIC])
	assert_int(sim.skill_points).is_equal(3)  # its basic earns none either


func test_back_row_ultimate_fires_by_itself() -> void:
	var sim := _sim(F.hero(&"back", 1000, 200, 50, 200))
	var unit := sim.back_row[0]
	unit.energy = 80
	var events := sim.run_enemy_turn()
	assert_array(_kinds(events, unit)).is_equal([MoveData.Kind.LIGHT, MoveData.Kind.ULTIMATE])
	assert_int(F.events_of(events, BattleEvent.Type.TURN_STARTED).size()).is_equal(1)
	assert_int(events[-1].type).is_equal(BattleEvent.Type.TURN_STARTED)  # the ultimate came before the next turn
	assert_int(unit.energy).is_equal(5)
	unit.energy = 100
	assert_bool(sim.can_ultimate(unit)).is_false()  # never by a click


## The computer pays no skill points, so an empty pool never holds the ultimate back.
func test_a_back_row_ultimate_ignores_the_skill_points() -> void:
	var sim := _sim(F.hero(&"back", 1000, 200, 50, 200))
	var unit := sim.back_row[0]
	sim.ultimate_of(unit).skill_point_change = -2
	sim.skill_points = 0
	unit.energy = 100
	var events := sim.run_enemy_turn()
	assert_array(_kinds(events, unit)).is_equal([MoveData.Kind.LIGHT, MoveData.Kind.ULTIMATE])
	assert_int(sim.skill_points).is_equal(0)
	assert_array(F.events_of(events, BattleEvent.Type.SKILL_POINTS_CHANGED)).is_empty()


func test_a_click_never_fires_a_back_row_ultimate() -> void:
	var sim := _sim(F.hero(&"back"))
	sim.back_row[0].energy = 100
	assert_bool(sim.queue_ultimate(sim.back_row[0], sim.enemies[0])).is_false()
	assert_bool(sim.has_queued_actions()).is_false()


func test_a_stunned_back_row_hero_keeps_its_ultimate_until_it_is_free() -> void:
	var sim := BattleSim.new([F.hero(&"front", 1000, 200, 50, 500)], [F.enemy(&"e", 100000)], F.balance(), 1, [F.hero(&"back", 1000, 200, 50, 50)])
	var unit := sim.back_row[0]
	unit.energy = 100
	_stun(unit)
	assert_array(_kinds(F.play_turn(sim), unit)).is_empty()
	assert_int(unit.energy).is_equal(100)
	unit.statuses.clear()
	assert_array(_kinds(F.play_turn(sim), unit)).is_equal([MoveData.Kind.ULTIMATE])


func test_several_full_back_row_heroes_fire_in_slot_order() -> void:
	var back := [F.hero(&"b0", 1000, 200, 50, 10), F.hero(&"b1", 1000, 200, 50, 10)]
	var sim := BattleSim.new([F.hero(&"front", 1000, 200, 50, 500)], [F.enemy(&"e", 100000)], F.balance(), 1, back)
	for unit in sim.back_row:
		unit.energy = 100
	var used := F.events_of(F.play_turn(sim), BattleEvent.Type.ACTION_USED)
	assert_array(used.map(func(ev: BattleEvent) -> Combatant: return ev.source)).is_equal([sim.party[0], sim.back_row[0], sim.back_row[1]])


func test_with_no_enemy_left_the_energy_is_kept() -> void:
	var sim := BattleSim.new([F.hero(&"front", 1000, 200, 50, 500)], [F.enemy(&"e", 1)], F.balance(), 1, [F.hero(&"back")])
	sim.back_row[0].energy = 100
	var events := F.play_turn(sim)
	assert_int(sim.back_row[0].energy).is_equal(100)
	assert_int(events[-1].type).is_equal(BattleEvent.Type.BATTLE_ENDED)


func test_a_back_row_ultimate_can_win_the_battle_once() -> void:
	var sim := BattleSim.new([F.hero(&"front", 1000, 200, 50, 500)], [F.enemy(&"e", 250)], F.balance(), 1, [F.hero(&"back")])
	sim.back_row[0].energy = 100
	var events := F.play_turn(sim)
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.VICTORY)
	assert_int(F.events_of(events, BattleEvent.Type.BATTLE_ENDED).size()).is_equal(1)
	assert_int(events[-1].type).is_equal(BattleEvent.Type.BATTLE_ENDED)


func test_the_replacement_is_asked_once_after_a_back_row_ultimate() -> void:
	var sim := BattleSim.new([F.hero(&"front", 1, 200, 50, 50)], [F.enemy(&"e", 100000, 100, 100, 90)], F.balance(), 1, [F.hero(&"back", 1000, 200, 50, 50)])
	sim.back_row[0].energy = 100
	var events := sim.run_enemy_turn()
	assert_array(_kinds(events, sim.back_row[0])).is_equal([MoveData.Kind.ULTIMATE])
	assert_int(F.events_of(events, BattleEvent.Type.REPLACEMENT_NEEDED).size()).is_equal(1)
	assert_int(events[-1].type).is_equal(BattleEvent.Type.REPLACEMENT_NEEDED)


## An enemy broken in its own turn waits a quarter turn longer (break_delay) than one that was not.
func test_an_enemy_broken_in_its_own_turn_keeps_the_delay() -> void:
	var waits: Array[float] = []
	for energy in [0, 100]:
		var back := F.hero(&"back", 1000, 1, 50, 10)
		back.elements = [&"fire"] as Array[StringName]
		var foe := F.enemy(&"e", 100000, 1, 100, 90)
		foe.weaknesses = [&"fire"] as Array[StringName]
		foe.shield_layers = 1
		var sim := _sim(back, foe)
		sim.back_row[0].energy = energy
		sim.run_enemy_turn()
		assert_bool(sim.enemies[0].broken).is_equal(energy == 100)
		assert_object(sim.current_actor()).is_same(sim.party[0])
		waits.append(sim.enemies[0].action_value)
	assert_float(waits[1] - waits[0]).is_equal_approx(0.25 * 10000.0 / 90.0, 0.01)


func test_stunned_back_row_hero_skips() -> void:
	var sim := _sim(F.hero(&"back", 1000, 200, 50, 200))
	_stun(sim.back_row[0])
	var events := sim.run_enemy_turn()
	assert_int(F.events_of(events, BattleEvent.Type.TURN_SKIPPED).size()).is_equal(1)
	assert_int(F.events_of(events, BattleEvent.Type.ACTION_USED).size()).is_equal(0)


func test_swap_uses_the_turn_costs_no_skill_points_and_resets_countdowns() -> void:
	var front := F.hero(&"front", 1000, 200, 50, 200)
	var back := F.hero(&"back", 1000, 200, 50, 100)
	var sim := BattleSim.new([front], [F.enemy(&"e", 100000)], F.balance(), 1, [back])
	var out := sim.party[0]
	var incoming := sim.back_row[0]
	var sp := sim.skill_points
	assert_bool(sim.queue_swap(incoming)).is_true()
	var events := sim.resolve_all()
	assert_int(F.events_of(events, BattleEvent.Type.SWAPPED).size()).is_equal(1)
	assert_object(sim.party[0]).is_same(incoming)
	assert_object(sim.back_row[0]).is_same(out)
	assert_int(sim.skill_points).is_equal(sp)
	assert_int(sim.turn_number).is_equal(2)
	# Both got a full countdown: the newcomer 100, the one who left 50, so that one acts next, from the back row.
	assert_object(sim.current_actor()).is_same(out)
	assert_float(incoming.action_value).is_equal_approx(100.0 - 50.0, 0.01)


func test_defeated_front_hero_is_replaced_from_the_back_row() -> void:
	var front := F.hero(&"front", 1, 200, 50, 50)
	var back := F.hero(&"back", 1000, 200, 50, 50)
	var sim := BattleSim.new([front], [F.enemy(&"e", 100000, 100, 100, 90)], F.balance(), 1, [back])
	var fallen := sim.party[0]
	var reserve := sim.back_row[0]
	var events := sim.run_enemy_turn()
	assert_int(F.events_of(events, BattleEvent.Type.REPLACEMENT_NEEDED).size()).is_equal(1)
	assert_bool(sim.needs_replacement()).is_true()
	assert_bool(sim.is_over()).is_false()
	assert_int(sim.run_enemy_turn().size()).is_equal(0)
	assert_bool(sim.queue_replacement(reserve)).is_true()
	events = sim.resolve_all()
	var swapped := F.events_of(events, BattleEvent.Type.SWAPPED)
	assert_int(swapped[0].amount).is_equal(1)
	assert_object(sim.party[0]).is_same(reserve)
	assert_object(sim.back_row[0]).is_same(fallen)
	assert_bool(sim.needs_replacement()).is_false()
	assert_int(F.events_of(events, BattleEvent.Type.TURN_STARTED).size()).is_equal(1)


func test_enemies_never_hit_the_back_row() -> void:
	var front := F.hero(&"front", 100000, 200, 50, 100)
	var back := F.hero(&"back", 1000, 200, 50, 100)
	var sim := BattleSim.new([front], [F.enemy(&"e", 100000), F.enemy(&"f", 100000)], F.balance(), 3, [back])
	F.auto_play(sim, 40)
	assert_int(sim.back_row[0].hp).is_equal(1000)
	assert_int(sim.back_row[0].energy).is_greater(0)

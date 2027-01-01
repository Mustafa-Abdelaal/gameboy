extends GdUnitTestSuite
## A hero's own counter (HeroCounter): what fills it, what spends it, and when it goes back to its start value.

const F := preload("res://tests/helpers/combat_fixtures.gd")
const On = KitTrigger.Event
const By = KitTrigger.By


## Hero A, which has the counter and is the fastest.
func _a(triggers: Array, start := 0) -> CharacterData:
	return F.with_counter(F.hero(&"a", 1000, 200, 50, 300), triggers, start)


func _sim(party: Array, foe: EnemyData = null, back: Array = [], support: Array = []) -> BattleSim:
	return BattleSim.new(party, [foe if foe != null else F.enemy(&"e", 100000, 100, 100, 50)], F.balance(), 1, back, support)


## The hero whose turn it is uses this kind of move on the first enemy.
func _use(sim: BattleSim, kind := MoveData.Kind.BASIC) -> Array[BattleEvent]:
	var move := sim.current_actor().move_of_kind(kind)
	return sim.perform(move, sim.enemies[0] if move.needs_target_choice() else null)


func _changes(events: Array[BattleEvent]) -> Array[BattleEvent]:
	return F.events_of(events, BattleEvent.Type.COUNTER_CHANGED)


func test_counter_fills_from_its_triggers() -> void:
	var sim := _sim([_a([F.trigger(On.LIGHT_USED), F.trigger(On.ULTIMATE_USED, By.SELF, 2)])])
	var a := sim.party[0]
	assert_array(_changes(_use(sim))).is_empty()  # a basic is none of its triggers
	var changes := _changes(_use(sim, MoveData.Kind.LIGHT))
	assert_int(changes.size()).is_equal(1)
	assert_object(changes[0].source).is_same(a)
	assert_object(changes[0].move).is_null()
	assert_int(changes[0].amount).is_equal(1)
	assert_int(changes[0].value).is_equal(1)
	a.energy = 100
	assert_bool(sim.queue_ultimate(a)).is_true()
	assert_int(_changes(sim.resolve_all())[0].amount).is_equal(2)
	assert_int(a.counter_points).is_equal(3)


func test_counter_has_no_upper_limit() -> void:
	var sim := _sim([_a([F.trigger(On.ATTACK_USED, By.SELF, 100000)])])
	for i in 3:
		_use(sim)
	assert_int(sim.party[0].counter_points).is_equal(300000)


func test_a_follow_up_attack_fills_it_too() -> void:
	var a := F.with_follow_up(_a([F.trigger(On.ATTACK_USED)]), [F.trigger(On.ATTACK_USED)], 1)
	var sim := _sim([a])
	_use(sim)
	assert_int(sim.party[0].counter_points).is_equal(2)


func test_supporter_move_gives_no_points() -> void:
	var charger := F.with_counter(F.hero(&"s"), [F.trigger(On.HIT_LANDED, By.ANY_HERO)], 1)
	charger.support_skill = F.damage_move(&"s_support", MoveData.Kind.SUPPORT, 0, 0, 0, false, 0.5)
	charger.support_skill.charge_source = MoveData.ChargeSource.BASIC_USED
	charger.support_skill.charge_per_event = 5
	charger.support_skill.charge_needed = 5
	var sim := _sim([_a([F.trigger(On.HIT_LANDED, By.ANY_HERO)])], null, [], [charger])
	var events := _use(sim)
	assert_int(F.events_of(events, BattleEvent.Type.SUPPORT_FIRED).size()).is_equal(1)
	assert_int(sim.party[0].counter_points).is_equal(1)
	assert_int(_changes(events).size()).is_equal(1)  # the supporter's own counter stays quiet
	assert_object(sim.support[0].counter).is_null()


func test_back_row_hero_collects_points() -> void:
	var back := F.with_counter(F.hero(&"back", 1000, 200, 50, 500), [F.trigger(On.HIT_LANDED), F.trigger(On.ATTACK_USED, By.TEAMMATE, 10)])
	var sim := _sim([F.hero(&"b", 1000, 200, 50, 300)], null, [back])
	assert_bool(sim.is_player_turn()).is_false()
	sim.run_enemy_turn()  # its own turn in the back row
	assert_int(sim.back_row[0].counter_points).is_equal(1)
	while not sim.is_player_turn():
		sim.run_enemy_turn()
	var before := sim.back_row[0].counter_points
	_use(sim)
	assert_int(sim.back_row[0].counter_points).is_equal(before + 10)


func test_defeat_resets_the_counter() -> void:
	var a := _a([F.trigger(On.ATTACK_USED)], 1)
	a.max_hp = 10
	var sim := _sim([a], F.enemy(&"e", 100000, 100, 100, 500), [F.hero(&"back", 1000, 200, 50, 1)])
	sim.party[0].counter_points = 4
	var changes := _changes(sim.run_enemy_turn())
	assert_bool(sim.party[0].is_alive()).is_false()
	assert_int(sim.party[0].counter_points).is_equal(1)
	assert_int(changes.size()).is_equal(1)
	assert_int(changes[0].amount).is_equal(-3)
	assert_int(changes[0].value).is_equal(1)


func test_defeat_that_ends_the_battle_resets_it_too() -> void:
	var a := _a([F.trigger(On.ATTACK_USED)], 1)
	a.max_hp = 10
	var sim := _sim([a], F.enemy(&"e", 100000, 100, 100, 500))
	sim.party[0].counter_points = 4
	var events := sim.run_enemy_turn()
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.DEFEAT)
	assert_int(sim.party[0].counter_points).is_equal(1)
	assert_int(events[-1].type).is_equal(BattleEvent.Type.BATTLE_ENDED)


func test_counter_is_kept_between_waves() -> void:
	var a := _a([F.trigger(On.ATTACK_USED)], 1)
	var sim := _sim([a])
	_use(sim)
	var next_wave := _sim([a])
	next_wave.adopt_party(sim.party)
	assert_int(next_wave.party[0].counter_points).is_equal(2)


func test_new_fight_starts_fresh() -> void:
	var a := _a([F.trigger(On.ATTACK_USED)], 1)
	_use(_sim([a]))
	assert_int(_sim([a]).party[0].counter_points).is_equal(1)
	assert_int(a.counter.points_start).is_equal(1)


func test_move_is_refused_without_enough_points() -> void:
	var a := _a([F.trigger(On.LIGHT_USED)])
	a.heavy.counter_cost = 2
	var sim := _sim([a])
	sim.party[0].counter_points = 1
	assert_bool(sim.can_use(a.heavy)).is_false()
	assert_array(sim.usable_actions()).not_contains([a.heavy]).contains([a.basic, a.light])
	sim.party[0].counter_points = 2
	assert_bool(sim.can_use(a.heavy)).is_true()


func test_counter_cost_spends_only_that_many() -> void:
	var a := _a([F.trigger(On.LIGHT_USED)])
	a.heavy.counter_cost = 2
	var sim := _sim([a])
	sim.party[0].counter_points = 5
	var events := _use(sim, MoveData.Kind.HEAVY)
	assert_int(sim.party[0].counter_points).is_equal(3)
	var changes := _changes(events)
	assert_int(changes.size()).is_equal(1)
	assert_object(changes[0].move).is_same(a.heavy)
	assert_int(changes[0].amount).is_equal(-2)
	assert_int(changes[0].value).is_equal(3)
	# Paid before the first hit.
	assert_int(events.find(changes[0])).is_less(events.find(F.events_of(events, BattleEvent.Type.DAMAGE_DEALT)[0]))


func test_emptying_move_still_gains_its_own_points_after() -> void:
	var a := _a([F.trigger(On.HEAVY_USED)])
	a.heavy.empties_counter = true
	var sim := _sim([a])
	sim.party[0].counter_points = 4
	var values: Array = _changes(_use(sim, MoveData.Kind.HEAVY)).map(func(ev: BattleEvent) -> int: return ev.value)
	assert_array(values).is_equal([0, 1])
	assert_int(sim.party[0].counter_points).is_equal(1)


func test_emptying_move_needs_only_its_cost() -> void:
	var a := _a([F.trigger(On.LIGHT_USED)])
	a.heavy.empties_counter = true
	var sim := _sim([a])
	assert_bool(sim.can_use(a.heavy)).is_true()  # no cost: also with nothing to spend
	a.heavy.counter_cost = 3
	assert_bool(sim.can_use(a.heavy)).is_false()
	sim.party[0].counter_points = 7
	_use(sim, MoveData.Kind.HEAVY)
	assert_int(sim.party[0].counter_points).is_equal(0)


func test_counter_powers_the_ultimate() -> void:
	var a := _a([F.trigger(On.LIGHT_USED)])
	a.ultimate.energy_cost = 0
	a.ultimate.counter_cost = 3
	var sim := _sim([a])
	var hero := sim.party[0]
	hero.counter_points = 2
	hero.energy = 100
	assert_bool(sim.can_ultimate(hero)).is_false()
	assert_bool(sim.queue_ultimate(hero)).is_false()
	hero.counter_points = 3
	hero.energy = 0
	assert_bool(sim.queue_ultimate(hero)).is_true()
	assert_int(F.events_of(sim.resolve_all(), BattleEvent.Type.DAMAGE_DEALT).size()).is_equal(1)
	assert_int(hero.counter_points).is_equal(0)
	assert_bool(sim.can_ultimate(hero)).is_false()


func test_stunned_hero_may_not_fire_a_counter_ultimate() -> void:
	var a := _a([F.trigger(On.LIGHT_USED)])
	a.ultimate.energy_cost = 0
	a.ultimate.counter_cost = 3
	var sim := _sim([a])
	var hero := sim.party[0]
	hero.counter_points = 3
	var stun := StunEffect.new()
	stun.id = &"stun"
	stun.duration = 1
	hero.statuses.append(ActiveStatus.new(stun, hero, 0))
	assert_bool(sim.can_ultimate(hero)).is_false()
	assert_bool(sim.queue_ultimate(hero)).is_false()
	hero.statuses.clear()
	assert_bool(sim.can_ultimate(hero)).is_true()  # the stun was the only thing in the way


func test_a_revived_hero_starts_the_next_wave_at_the_start_value() -> void:
	var a := _a([F.trigger(On.ATTACK_USED)], 1)
	a.max_hp = 10
	var sim := _sim([a], F.enemy(&"e", 100000, 100, 100, 500), [F.hero(&"back", 1000, 200, 50, 1)])
	var hero := sim.party[0]
	hero.counter_points = 4
	sim.run_enemy_turn()
	assert_bool(hero.is_alive()).is_false()
	var next_wave := _sim([a])
	hero.hp = hero.max_hp  # revived between the waves
	next_wave.adopt_party(sim.party)
	assert_object(next_wave.party[0]).is_same(hero)
	assert_bool(hero.is_alive()).is_true()
	assert_int(hero.counter_points).is_equal(1)


func test_queued_ultimate_is_checked_again_at_the_front() -> void:
	var a := _a([F.trigger(On.LIGHT_USED)])
	a.ultimate.energy_cost = 0
	a.ultimate.counter_cost = 3
	var sim := _sim([a])
	sim.party[0].counter_points = 3
	assert_bool(sim.queue_ultimate(sim.party[0])).is_true()
	sim.party[0].counter_points = 2
	assert_array(F.events_of(sim.resolve_all(), BattleEvent.Type.ACTION_USED)).is_empty()
	assert_int(sim.party[0].counter_points).is_equal(2)


func test_back_row_plays_another_move_without_the_points() -> void:
	var back := F.with_counter(F.hero(&"back"), [F.trigger(On.LIGHT_USED)])
	var unit := Combatant.from_character(back, 0, true)
	back.light.counter_cost = 2
	assert_object(unit.back_row_move()).is_same(back.heavy)
	back.heavy.counter_cost = 1
	assert_object(unit.back_row_move()).is_same(back.basic)
	unit.counter_points = 1
	assert_object(unit.back_row_move()).is_same(back.heavy)
	unit.counter_points = 2
	assert_object(unit.back_row_move()).is_same(back.light)


func test_back_row_ultimate_fires_once_it_has_the_points() -> void:
	var back := F.with_counter(F.hero(&"back", 1000, 200, 50, 1), [F.trigger(On.ATTACK_USED, By.TEAMMATE)])
	back.ultimate.energy_cost = 0
	back.ultimate.counter_cost = 2
	var sim := _sim([F.hero(&"b", 1000, 200, 50, 300)], null, [back])
	var fired := func(events: Array[BattleEvent]) -> bool:
		return events.any(func(ev: BattleEvent) -> bool: return ev.type == BattleEvent.Type.ACTION_USED and ev.move == back.ultimate)
	assert_bool(fired.call(_use(sim))).is_false()
	assert_int(sim.back_row[0].counter_points).is_equal(1)
	assert_bool(fired.call(_use(sim))).is_true()
	assert_int(sim.back_row[0].counter_points).is_equal(0)


func test_same_seed_same_fight() -> void:
	var lines: Array[PackedStringArray] = []
	for run in 2:
		var a := _a([F.trigger(On.HIT_LANDED, By.ANY_HERO)])
		a.light.counter_cost = 2
		var sim := _sim([a], null, [F.with_counter(F.hero(&"back"), [F.trigger(On.ATTACK_USED)])])
		sim.balance.base_crit_chance = 0.5
		lines.append(F.auto_play(sim, 40))
	assert_str("\n".join(lines[0])).is_equal("\n".join(lines[1]))
	assert_str("\n".join(lines[0])).contains("COUNTER_CHANGED")

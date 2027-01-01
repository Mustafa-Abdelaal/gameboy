extends GdUnitTestSuite
## Follow-up attacks: a front-row hero's extra attack, set off by what happens in the fight (docs/adr/0007).
## With the fixtures an attack of 200 at 1.0x against 100 defense does 100 damage.

const F := preload("res://tests/helpers/combat_fixtures.gd")
const On = KitTrigger.Event
const By = KitTrigger.By


## Hero A, which has the follow-up. Slower than B, faster than the enemy.
func _a(triggers: Array, needed := 1, start := 0) -> CharacterData:
	return F.with_follow_up(F.hero(&"a", 1000, 200, 50, 100), triggers, needed, start)


func _b() -> CharacterData:
	return F.hero(&"b", 1000, 200, 50, 200)


func _sim(party: Array, foe: EnemyData = null, back: Array = [], support: Array = []) -> BattleSim:
	return BattleSim.new(party, [foe if foe != null else F.enemy(&"e", 100000, 100, 100, 50)], F.balance(), 1, back, support)


## The hero whose turn it is uses its basic on the first enemy.
func _basic(sim: BattleSim) -> Array[BattleEvent]:
	return sim.perform(sim.current_actor().move_of_kind(MoveData.Kind.BASIC), sim.enemies[0])


func _count(events: Array[BattleEvent], type: BattleEvent.Type) -> int:
	return F.events_of(events, type).size()


func _fires(events: Array[BattleEvent]) -> int:
	return _count(events, BattleEvent.Type.FOLLOW_UP_ATTACK)


func _stun(unit: Combatant) -> void:
	var stun := StunEffect.new()
	stun.id = &"stun"
	stun.duration = 1
	unit.statuses.append(ActiveStatus.new(stun, unit, 0))


func test_fires_straight_after_the_action() -> void:
	var sim := _sim([_a([F.trigger(On.ATTACK_USED, By.TEAMMATE)]), _b()])
	assert_object(sim.current_actor()).is_same(sim.party[1])
	var events := _basic(sim)
	var order: Array = events.map(func(ev: BattleEvent) -> int: return ev.type).filter(func(type: int) -> bool:
		return type in [BattleEvent.Type.ACTION_USED, BattleEvent.Type.FOLLOW_UP_ATTACK, BattleEvent.Type.TURN_STARTED])
	assert_array(order).is_equal([BattleEvent.Type.ACTION_USED, BattleEvent.Type.FOLLOW_UP_ATTACK, BattleEvent.Type.ACTION_USED,
			BattleEvent.Type.TURN_STARTED])
	var fired := F.events_of(events, BattleEvent.Type.FOLLOW_UP_ATTACK)[0]
	assert_object(fired.source).is_same(sim.party[0])
	assert_object(fired.target).is_same(sim.enemies[0])
	assert_array(fired.targets).is_equal([sim.enemies[0]])
	assert_object(F.events_of(events, BattleEvent.Type.ACTION_USED)[1].source).is_same(sim.party[0])
	var hits := F.events_of(events, BattleEvent.Type.DAMAGE_DEALT)
	assert_int(hits[1].amount).is_equal(100)
	assert_int(sim.enemies[0].hp).is_equal(100000 - 200)


func test_costs_nothing() -> void:
	var with := _sim([_a([F.trigger(On.ATTACK_USED, By.TEAMMATE)]), _b()])
	var without := _sim([F.hero(&"a", 1000, 200, 50, 100), _b()])
	assert_int(_fires(_basic(with))).is_equal(1)
	assert_int(_fires(_basic(without))).is_equal(0)
	assert_int(with.party[0].energy).is_equal(without.party[0].energy)
	assert_float(with.party[0].action_value).is_equal(without.party[0].action_value)
	assert_int(with.skill_points).is_equal(without.skill_points)
	assert_object(with.current_actor().data).is_not_null()
	assert_str(with.current_actor().key).is_equal(without.current_actor().key)


func test_an_attack_counts_once_but_hits_count_each() -> void:
	for pair: Array in [[On.ATTACK_USED, 1], [On.HIT_LANDED, 5]]:
		var b := _b()
		b.basic = F.damage_move(&"b_basic", MoveData.Kind.BASIC, 1, 20, 0, false, 1.0, 5)
		var sim := _sim([_a([F.trigger(pair[0], By.TEAMMATE)], 100), b])
		var points := F.events_of(_basic(sim), BattleEvent.Type.FOLLOW_UP_POINTS)
		assert_int(sim.party[0].follow_up_points[0]).is_equal(pair[1])
		assert_int(points.size()).is_equal(1)
		assert_int(points[0].amount).is_equal(pair[1])
		assert_int(points[0].value).is_equal(pair[1])


func test_two_full_bars_fire_twice_and_the_rest_stays() -> void:
	var b := _b()
	b.basic = F.damage_move(&"b_basic", MoveData.Kind.BASIC, 1, 20, 0, false, 1.0, 5)
	var sim := _sim([_a([F.trigger(On.HIT_LANDED, By.TEAMMATE)], 2), b])
	assert_int(_fires(_basic(sim))).is_equal(2)
	assert_int(sim.party[0].follow_up_points[0]).is_equal(1)


func test_fires_on_an_enemy_turn() -> void:
	var sim := _sim([_a([F.trigger(On.HURT_BY_ATTACK)])], F.enemy(&"e", 100000, 100, 100, 500))
	assert_bool(sim.is_player_turn()).is_false()
	assert_int(_fires(sim.run_enemy_turn())).is_equal(1)
	assert_int(sim.enemies[0].hp).is_equal(100000 - 100)


func test_fires_after_an_ultimate() -> void:
	var sim := _sim([_a([F.trigger(On.ULTIMATE_USED, By.TEAMMATE)]), _b(), F.hero(&"c", 1000, 200, 50, 300)])
	var up := sim.current_actor()
	sim.party[1].energy = 100
	assert_bool(sim.queue_ultimate(sim.party[1])).is_true()
	var events := sim.resolve_all()
	assert_int(_fires(events)).is_equal(1)
	assert_int(_count(events, BattleEvent.Type.TURN_STARTED)).is_equal(0)
	assert_object(sim.current_actor()).is_same(up)


func test_never_triggers_itself() -> void:
	var a := _a([F.trigger(On.ATTACK_USED, By.ANY_HERO)])
	a.speed = 300
	var sim := _sim([a])
	assert_int(_fires(_basic(sim))).is_equal(1)
	assert_int(sim.party[0].follow_up_points[0]).is_equal(0)


## Every hero attacks after every attack: each can only fire once inside its own chain, so it ends.
func test_heroes_setting_each_other_off_ends() -> void:
	for pair: Array in [[2, 3], [4, 15]]:
		var party: Array = []
		for i: int in pair[0]:
			party.append(F.with_follow_up(F.hero(StringName("h%d" % i), 1000, 200, 50, 200), [F.trigger(On.ATTACK_USED, By.ANY_HERO)], 1))
		var sim := _sim(party)
		assert_int(_fires(_basic(sim))).is_equal(pair[1])


## The same with moves of five hits and a bar that fills by hits: more hits never make the chain longer.
func test_four_follow_ups_of_many_hits_end() -> void:
	var party: Array = []
	for i in 4:
		party.append(F.with_follow_up(F.hero(StringName("h%d" % i), 1000, 200, 50, 200), [F.trigger(On.HIT_LANDED, By.ANY_HERO)], 5, 4, 5))
	assert_int(_fires(_basic(_sim(party)))).is_equal(15)


## Data files save these as numbers, so the order of the list may never change.
func test_the_saved_numbers_of_the_triggers() -> void:
	assert_array([On.ATTACK_USED, On.LIGHT_USED, On.HEAVY_USED, On.ULTIMATE_USED, On.HIT_LANDED, On.HURT_BY_ATTACK,
			On.ENEMY_LAYERS_BROKEN, On.ENEMY_DEFEATED, On.SKILL_POINTS_CHANGED]).is_equal(range(9))
	assert_array([By.SELF, By.TEAMMATE, By.ANY_HERO]).is_equal(range(3))


func test_stunned_hero_waits() -> void:
	var sim := _sim([_a([F.trigger(On.ATTACK_USED, By.TEAMMATE)]), _b()])
	_stun(sim.party[0])
	assert_int(_fires(_basic(sim))).is_equal(0)
	assert_int(sim.party[0].follow_up_points[0]).is_equal(1)
	sim.party[0].statuses.clear()
	assert_object(sim.current_actor()).is_same(sim.party[0])
	assert_int(_fires(_basic(sim))).is_equal(1)
	assert_int(sim.party[0].follow_up_points[0]).is_equal(0)


func test_back_row_hero_neither_collects_nor_fires() -> void:
	var sim := _sim([_b()], null, [_a([F.trigger(On.ATTACK_USED, By.ANY_HERO)], 5)])
	var a := sim.back_row[0]
	_basic(sim)
	assert_int(a.follow_up_points[0]).is_equal(0)
	a.follow_up_points[0] = 5  # even a full one stays quiet there
	while not sim.is_player_turn():
		assert_int(_fires(sim.run_enemy_turn())).is_equal(0)
	a.follow_up_points[0] = 1
	sim.queue_swap(a)
	sim.resolve_all()
	while sim.current_actor() != a:
		sim.run_enemy_turn()
	_basic(sim)
	assert_int(a.follow_up_points[0]).is_greater(1)


func test_supporters_give_no_points() -> void:
	var charger := F.hero(&"s")
	charger.support_skill = F.damage_move(&"s_support", MoveData.Kind.SUPPORT, 0, 0, 0, false, 0.5)
	charger.support_skill.charge_source = MoveData.ChargeSource.BASIC_USED
	charger.support_skill.charge_per_event = 5
	charger.support_skill.charge_needed = 5
	var sim := _sim([_a([F.trigger(On.HIT_LANDED, By.ANY_HERO)], 100), _b()], null, [], [charger])
	var events := _basic(sim)
	assert_int(_count(events, BattleEvent.Type.SUPPORT_FIRED)).is_equal(1)
	assert_int(sim.party[0].follow_up_points[0]).is_equal(1)


func test_skill_points_count_each_point() -> void:
	var b := _b()
	b.light.skill_point_change = -2
	var sim := _sim([_a([F.trigger(On.SKILL_POINTS_CHANGED, By.ANY_HERO)], 100), b])
	sim.perform(b.light)
	assert_int(sim.party[0].follow_up_points[0]).is_equal(2)


func test_a_broken_shield_counts_whoever_broke_it() -> void:
	var b := _b()
	b.elements = [&"fire"] as Array[StringName]
	var foe := F.enemy(&"e", 100000, 100, 100, 50)
	foe.weaknesses = [&"fire"] as Array[StringName]
	foe.shield_layers = 1
	var sim := _sim([_a([F.trigger(On.ENEMY_LAYERS_BROKEN, By.ANY_HERO)], 3, 1), b], foe)
	_basic(sim)
	assert_int(sim.party[0].follow_up_points[0]).is_equal(2)


func test_a_full_back_row_ultimate_sets_it_off() -> void:
	var sim := _sim([_a([F.trigger(On.ULTIMATE_USED, By.TEAMMATE)]), _b()], null, [F.hero(&"back", 1000, 200, 50, 1)])
	sim.back_row[0].energy = 100
	var events := _basic(sim)
	assert_int(_fires(events)).is_equal(1)
	assert_int(_count(events, BattleEvent.Type.TURN_STARTED)).is_equal(1)


## The order after one action: follow-ups first, then the full back-row ultimate, then what that one set off.
func test_a_full_back_row_ultimate_comes_after_the_follow_ups() -> void:
	var sim := _sim([_a([F.trigger(On.ATTACK_USED, By.TEAMMATE)]), _b()], null, [F.hero(&"back", 1000, 200, 50, 1)])
	sim.back_row[0].energy = 100
	var who: Array = F.events_of(_basic(sim), BattleEvent.Type.ACTION_USED).map(func(ev: BattleEvent) -> Combatant: return ev.source)
	assert_array(who).is_equal([sim.party[1], sim.party[0], sim.back_row[0], sim.party[0]])


func test_killing_the_last_enemy_wins_once() -> void:
	var sim := _sim([_a([F.trigger(On.ATTACK_USED, By.TEAMMATE)]), _b()], F.enemy(&"e", 150, 100, 100, 50))
	var events := _basic(sim)
	assert_int(_fires(events)).is_equal(1)
	assert_int(_count(events, BattleEvent.Type.BATTLE_ENDED)).is_equal(1)
	assert_int(events[-1].type).is_equal(BattleEvent.Type.BATTLE_ENDED)
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.VICTORY)


func test_no_enemy_left_keeps_the_points() -> void:
	var sim := _sim([_a([F.trigger(On.ATTACK_USED, By.TEAMMATE)]), _b()], F.enemy(&"e", 50, 100, 100, 50))
	assert_int(_fires(_basic(sim))).is_equal(0)
	assert_int(sim.party[0].follow_up_points[0]).is_equal(1)


func test_replacement_is_asked_once_after_the_follow_up() -> void:
	var weak := F.hero(&"b", 10, 200, 50, 60)
	var foe := F.enemy(&"e", 100000, 100, 100, 500)
	var sim := _sim([_a([F.trigger(On.HURT_BY_ATTACK, By.TEAMMATE)]), weak], foe, [F.hero(&"back", 1000, 200, 50, 1)])
	var taunt := TauntEffect.new()
	taunt.id = &"taunt"
	taunt.duration = 5
	sim.party[1].statuses.append(ActiveStatus.new(taunt, sim.party[1], 0))
	var types: Array = sim.run_enemy_turn().map(func(ev: BattleEvent) -> int: return ev.type)
	assert_int(types.count(BattleEvent.Type.FOLLOW_UP_ATTACK)).is_equal(1)
	assert_int(types.count(BattleEvent.Type.REPLACEMENT_NEEDED)).is_equal(1)
	assert_int(types.find(BattleEvent.Type.REPLACEMENT_NEEDED)).is_greater(types.find(BattleEvent.Type.FOLLOW_UP_ATTACK))
	assert_bool(sim.needs_replacement()).is_true()


func test_gives_no_extra_turn() -> void:
	var foe := F.enemy(&"boss", 1000, 100, 100, 300)
	foe.moves[0].telegraphed = true
	foe.moves[0].break_threshold = 0.15
	foe.moves[0].delay_turns = 1
	var balance := F.balance()
	balance.follow_up_turns_per_break = 1
	balance.follow_up_chain_limit = 1
	var sim := BattleSim.new([_a([F.trigger(On.ATTACK_USED, By.TEAMMATE)]), _b()], [foe], balance, 1)
	assert_int(_count(sim.run_enemy_turn(), BattleEvent.Type.BOSS_TELEGRAPH)).is_equal(1)
	assert_object(sim.current_actor()).is_same(sim.party[1])
	var events := _basic(sim)
	assert_int(_count(events, BattleEvent.Type.BOSS_BREAK)).is_equal(1)
	assert_int(_count(events, BattleEvent.Type.FOLLOW_UP_TURN)).is_equal(0)


func test_enemy_broken_in_its_own_turn_keeps_the_delay() -> void:
	var waits: Array[float] = []
	for weakness: StringName in [&"fire", &"ice"]:
		var a := F.with_follow_up(F.hero(&"a", 100000, 200, 50, 150), [F.trigger(On.HURT_BY_ATTACK)], 1)
		a.elements = [&"fire"] as Array[StringName]
		var foe := F.enemy(&"e", 100000, 100, 100, 200)
		foe.weaknesses = [weakness] as Array[StringName]
		foe.shield_layers = 1
		var sim := _sim([a], foe)
		assert_int(_fires(sim.run_enemy_turn())).is_equal(1)
		assert_bool(sim.enemies[0].broken).is_equal(weakness == &"fire")
		waits.append(sim.enemies[0].action_value)
	assert_float(waits[0] - waits[1]).is_equal_approx(0.25 * 10000.0 / 200, 0.001)


func test_points_reset_each_fight_and_stay_between_waves() -> void:
	var a := _a([F.trigger(On.ATTACK_USED)], 5, 1)
	a.speed = 300
	var sim := _sim([a])
	_basic(sim)
	var next_wave := _sim([a])
	next_wave.adopt_party(sim.party)
	assert_int(next_wave.party[0].follow_up_points[0]).is_equal(2)
	assert_int(Combatant.from_character(a, 0).follow_up_points[0]).is_equal(1)


func test_defeat_resets_the_points() -> void:
	var a := _a([F.trigger(On.ATTACK_USED)], 5, 1)
	a.max_hp = 10
	var sim := _sim([a], F.enemy(&"e", 100000, 100, 100, 500), [F.hero(&"back", 1000, 200, 50, 1)])
	sim.party[0].follow_up_points[0] = 2
	sim.run_enemy_turn()
	assert_bool(sim.party[0].is_alive()).is_false()
	assert_int(sim.party[0].follow_up_points[0]).is_equal(1)


func test_same_seed_same_fight() -> void:
	var lines: Array[PackedStringArray] = []
	for run in 2:
		var sim := _sim([_a([F.trigger(On.HIT_LANDED, By.ANY_HERO)], 3), _b()], null, [F.hero(&"back")])
		sim.balance.base_crit_chance = 0.5
		lines.append(F.auto_play(sim, 40))
	assert_str("\n".join(lines[0])).is_equal("\n".join(lines[1]))
	assert_str("\n".join(lines[0])).contains("FOLLOW_UP_ATTACK")

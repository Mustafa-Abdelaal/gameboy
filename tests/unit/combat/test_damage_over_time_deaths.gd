extends GdUnitTestSuite
## A fighter who falls to damage over time at the start of their turn: the fight goes on as after any other defeat.

const F := preload("res://tests/helpers/combat_fixtures.gd")


## A hero whose basic does nothing, so only the damage over time can hurt an enemy.
func _idle_hero(id: StringName, spd := 100) -> CharacterData:
	var c := F.hero(id, 1000, 200, 50, spd)
	var nothing := SkillPointsEffect.new()  # a move needs someone it affects: this one only touches its caster
	nothing.target = EffectData.Target.CASTER
	c.basic = F._move(&"wait", MoveData.Kind.BASIC, 0, 0, 0, MoveData.Pick.NONE, [nothing])
	return c


## Puts a 10-damage burn on `unit` and leaves it 1 health.
func _doom(unit: Combatant, caster: Combatant) -> void:
	var burn := DamageOverTimeEffect.new()
	burn.id = &"burn"
	burn.duration = 3
	var status := ActiveStatus.new(burn, caster, 0)
	status.amount = 10.0
	unit.statuses.append(status)
	unit.hp = 1


## The hero whose turn it is passes the turn on without hurting anyone.
func _wait(sim: BattleSim) -> Array[BattleEvent]:
	return sim.perform(sim.current_actor().move_of_kind(MoveData.Kind.BASIC))


## Two front heroes and a slow enemy; the second hero falls to the burn when its turn starts.
func _doomed_second_hero(back: Array) -> BattleSim:
	var sim := BattleSim.new([_idle_hero(&"first", 200), _idle_hero(&"second", 150)],
			[F.enemy(&"e", 100000, 100, 100, 10)], F.balance(), 1, back)
	_doom(sim.party[1], sim.enemies[0])
	return sim


func test_damage_over_time_killing_a_front_hero_asks_for_a_replacement() -> void:
	var sim := _doomed_second_hero([_idle_hero(&"back", 1)])
	var fallen := sim.party[1]
	var events := _wait(sim)
	assert_bool(fallen.is_alive()).is_false()
	assert_bool(sim.needs_replacement()).is_true()
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.ONGOING)
	var asked := F.events_of(events, BattleEvent.Type.REPLACEMENT_NEEDED)
	assert_int(asked.size()).is_equal(1)
	assert_object(asked[0].source).is_same(fallen)


func test_the_fight_goes_on_after_replacing_a_hero_lost_to_damage_over_time() -> void:
	var sim := _doomed_second_hero([_idle_hero(&"back", 1)])
	_wait(sim)
	assert_bool(sim.queue_replacement(sim.back_row[0])).is_true()
	var events := sim.resolve_all()
	assert_bool(sim.needs_replacement()).is_false()
	assert_int(F.events_of(events, BattleEvent.Type.TURN_STARTED).size()).is_equal(1)
	assert_bool(sim.current_actor().is_alive()).is_true()


func test_damage_over_time_killing_a_hero_with_no_back_row_moves_on_to_the_next_turn() -> void:
	var sim := _doomed_second_hero([])
	var events := _wait(sim)
	assert_bool(sim.needs_replacement()).is_false()
	assert_bool(sim.current_actor().is_alive()).is_true()
	assert_int(events[-1].type).is_equal(BattleEvent.Type.TURN_STARTED)


func test_damage_over_time_killing_the_last_hero_loses() -> void:
	var sim := BattleSim.new([_idle_hero(&"h", 100)], [F.enemy(&"e", 100000, 0, 100, 150)], F.balance(), 1)
	_doom(sim.party[0], sim.enemies[0])
	sim.party[0].hp = 5  # survives the enemy's 1 minimum damage, not the burn
	var events := sim.run_enemy_turn()
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.DEFEAT)
	assert_int(events[-1].type).is_equal(BattleEvent.Type.BATTLE_ENDED)


func test_damage_over_time_killing_the_last_enemy_wins() -> void:
	var sim := BattleSim.new([_idle_hero(&"h")], [F.enemy(&"e")], F.balance(), 1)
	_doom(sim.enemies[0], sim.party[0])
	var events := _wait(sim)
	assert_int(F.events_of(events, BattleEvent.Type.DOT_TICK).size()).is_equal(1)
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.VICTORY)
	assert_int(events[-1].type).is_equal(BattleEvent.Type.BATTLE_ENDED)


func test_damage_over_time_killing_an_enemy_lets_a_waiting_one_in() -> void:
	var b := F.balance()
	b.enemy_field_size = 1
	var sim := BattleSim.new([_idle_hero(&"h")], [F.enemy(&"a"), F.enemy(&"b")], b, 1)
	var waiting := sim.enemy_queue[0]
	_doom(sim.enemies[0], sim.party[0])
	var events := _wait(sim)
	assert_int(F.events_of(events, BattleEvent.Type.ENEMY_ENTERED).size()).is_equal(1)
	assert_int(waiting.slot).is_equal(0)
	assert_int(sim.outcome).is_equal(BattleSim.Outcome.ONGOING)
	assert_bool(sim.current_actor().is_alive()).is_true()

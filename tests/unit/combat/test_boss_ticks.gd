extends GdUnitTestSuite
## Damage over time on a boss: it counts toward breaking a charged attack (docs/adr/0006), and a boss it drops
## under a phase line changes before it acts.

const F := preload("res://tests/helpers/combat_fixtures.gd")


## Three stacks of a Shock from a caster with 145 attack: 145 x 15% x 3 = 65 a tick.
func _shock(sim: BattleSim, holder: Combatant) -> void:
	var shock := DamageOverTimeEffect.new()
	shock.id = &"shock"
	shock.multiplier = 0.15
	shock.max_stacks = 3
	shock.duration = 5
	shock.good = false
	var kafka := Combatant.from_character(F.hero(&"kafka", 1000, 145), 1)
	var move := F._move(&"m", MoveData.Kind.BASIC, 0, 0, 0, MoveData.Pick.OPPONENT, [shock])
	var events: Array[BattleEvent] = []
	var ctx := EffectContext.new(kafka, move, sim.balance, sim.rng, events, sim.party, sim.enemies, holder)
	ctx.turn_number = sim.turn_number
	for i in 3:
		shock.apply(ctx, 0)


func _phase(moves: Array[EnemyMoveEntry]) -> BossPhase:
	var phase := BossPhase.new()
	phase.hp_threshold = 50.0
	phase.attack_mult = 1.2
	phase.moves = moves
	return phase


## One hero (speed 100) against a boss with 4000 health, no defense and speed 90.
func _sim(hero_attack: int, telegraphed: bool, phases: Array[BossPhase] = []) -> BattleSim:
	var foe := F.enemy(&"boss", 4000, 100, 0, 90)
	foe.moves[0].telegraphed = telegraphed
	foe.moves[0].break_threshold = 0.12
	foe.moves[0].delay_turns = 1
	foe.phases = phases
	var balance := F.balance()
	balance.minimum_damage = 0
	return BattleSim.new([F.hero(&"h", 100000, hero_attack, 0, 100)], [foe], balance, 1)


func _basic(sim: BattleSim) -> Array[BattleEvent]:
	return sim.perform(sim.party[0].move_of_kind(MoveData.Kind.BASIC), sim.enemies[0])


func test_a_tick_can_break_a_charged_attack() -> void:
	var sim := _sim(450, true)
	var boss := sim.enemies[0]
	_basic(sim)
	assert_int(F.events_of(sim.run_enemy_turn(), BattleEvent.Type.BOSS_TELEGRAPH).size()).is_equal(1)
	_shock(sim, boss)
	var events := _basic(sim)  # 450 of the 480 needed, then the boss's turn starts with 65 from the Shock
	assert_int(F.events_of(events, BattleEvent.Type.DOT_TICK)[0].amount).is_equal(65)
	var broke := F.events_of(events, BattleEvent.Type.BOSS_BREAK)
	assert_int(broke.size()).is_equal(1)
	if broke.is_empty():
		return
	assert_int(broke[0].amount).is_equal(515)
	assert_int(broke[0].value).is_equal(480)
	assert_int(F.events_of(events, BattleEvent.Type.FOLLOW_UP_TURN).size()).is_equal(0)  # a tick earns no extra turn
	assert_object(sim.current_actor()).is_same(boss)
	var turn := sim.run_enemy_turn()
	assert_int(F.events_of(turn, BattleEvent.Type.ACTION_USED).size()).is_equal(0)
	assert_int(F.events_of(turn, BattleEvent.Type.TURN_SKIPPED).size()).is_equal(1)
	assert_bool(boss.is_charging()).is_false()


func test_a_tick_that_is_not_enough_leaves_the_charge() -> void:
	var sim := _sim(400, true)
	_basic(sim)
	sim.run_enemy_turn()
	_shock(sim, sim.enemies[0])
	assert_int(F.events_of(_basic(sim), BattleEvent.Type.BOSS_BREAK).size()).is_equal(0)
	assert_int(sim.enemies[0].charge_damage).is_equal(465)
	assert_int(F.events_of(sim.run_enemy_turn(), BattleEvent.Type.ACTION_USED).size()).is_equal(1)  # it fires


func test_a_tick_over_a_phase_line_starts_the_phase_before_the_boss_acts() -> void:
	var entry := EnemyMoveEntry.new()
	entry.move = F.damage_move(&"new_hit", MoveData.Kind.BASIC, 0, 0, 0, false, 1.0)
	entry.weight = 1.0
	var sim := _sim(0, false, [_phase([entry] as Array[EnemyMoveEntry])] as Array[BossPhase])
	var boss := sim.enemies[0]
	boss.hp = 2010
	_shock(sim, boss)
	var events := _basic(sim)
	assert_int(boss.hp).is_equal(1945)
	assert_object(sim.current_actor()).is_same(boss)
	assert_int(F.events_of(events, BattleEvent.Type.BOSS_PHASE_STARTED).size()).is_equal(1)
	var turn := sim.run_enemy_turn()
	assert_str(String(F.events_of(turn, BattleEvent.Type.ACTION_USED)[0].move.id)).is_equal("new_hit")
	assert_int(F.events_of(turn, BattleEvent.Type.DAMAGE_DEALT)[0].amount).is_equal(120)  # 100 x 1.2
	assert_int(F.events_of(turn, BattleEvent.Type.BOSS_PHASE_STARTED).size()).is_equal(0)

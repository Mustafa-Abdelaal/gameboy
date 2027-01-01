extends GdUnitTestSuite
## Statuses that make their holder hit harder or get hurt more (StatChangeEffect with DAMAGE_DEALT and
## DAMAGE_TAKEN). The test hero has 200 attack and the test enemy 100 defense, so a plain hit does 100.

const F := preload("res://tests/helpers/combat_fixtures.gd")
const DEALT := StatChangeEffect.Stat.DAMAGE_DEALT
const TAKEN := StatChangeEffect.Stat.DAMAGE_TAKEN


func _change(stat: StatChangeEffect.Stat, share: float, duration := 5, status_id := &"change") -> StatChangeEffect:
	var e := StatChangeEffect.new()
	e.id = status_id
	e.stat = stat
	e.share = share
	e.duration = duration
	e.good = e.helps_holder()
	e.target = EffectData.Target.PICKED
	return e


## A burn of 100 a turn when a hero with 200 attack puts it on.
func _burn() -> DamageOverTimeEffect:
	var e := DamageOverTimeEffect.new()
	e.id = &"burn"
	e.multiplier = 0.5
	e.duration = 9
	e.good = false
	e.target = EffectData.Target.PICKED
	return e


## A hero of 200 attack who acts first, a second one, and a slow enemy that never dies.
func _sim() -> BattleSim:
	return BattleSim.new([F.hero(&"h", 100000, 200, 50, 100), F.hero(&"second", 100000, 200, 50, 60)],
			[F.enemy(&"e", 1000000, 100, 100, 50)], F.balance(), 1)


## Plays `effect` from `caster` on `target` as part of a move used now.
func _cast(sim: BattleSim, caster: Combatant, effect: EffectData, target: Combatant) -> Array[BattleEvent]:
	var events: Array[BattleEvent] = []
	var move := F._move(&"m", MoveData.Kind.BASIC, 0, 0, 0, MoveData.Pick.OPPONENT, [effect])
	var ctx := EffectContext.new(caster, move, sim.balance, sim.rng, events, sim.allies_of(caster), sim.opponents_of(caster), target)
	ctx.turn_number = sim.turn_number
	effect.apply(ctx, 0)
	return events


## The damage of one hit of `multiplier` times the attack.
func _hit(sim: BattleSim, caster: Combatant, target: Combatant, multiplier := 1.0) -> int:
	var damage := DamageEffect.new()
	damage.multiplier = multiplier
	return F.events_of(_cast(sim, caster, damage, target), BattleEvent.Type.DAMAGE_DEALT)[0].amount


func _ticks(sim: BattleSim, turns: int) -> Array[int]:
	var ticks: Array[int] = []
	for i in turns:
		for ev in F.events_of(F.play_turn(sim), BattleEvent.Type.DOT_TICK):
			ticks.append(ev.amount)
	return ticks


func test_damage_taken_up_raises_every_hit() -> void:
	var c := F.hero(&"h", 1000, 200, 50, 100)
	c.basic = F.damage_move(&"two_hits", MoveData.Kind.BASIC, 1, 20, 0, false, 2.0, 2)
	var sim := BattleSim.new([c], [F.enemy(&"e", 1000000, 100, 100, 50)], F.balance(), 1)
	_cast(sim, sim.party[0], _change(TAKEN, 0.25), sim.enemies[0])
	var hits := F.events_of(sim.perform(sim.party[0].move_of_kind(MoveData.Kind.BASIC), sim.enemies[0]), BattleEvent.Type.DAMAGE_DEALT)
	assert_int(hits.size()).is_equal(2)
	assert_int(hits[0].amount).is_equal(125)
	assert_int(hits[1].amount).is_equal(125)
	assert_int(sim.enemies[0].hp).is_equal(1000000 - 250)


func test_damage_dealt_up_raises_the_casters_hits_only() -> void:
	var sim := _sim()
	var hero := sim.party[0]
	var foe := sim.enemies[0]
	var back := _hit(sim, foe, hero)
	_cast(sim, hero, _change(DEALT, 0.2), hero)
	assert_int(_hit(sim, hero, foe)).is_equal(120)
	assert_int(_hit(sim, sim.party[1], foe)).is_equal(100)
	assert_int(_hit(sim, foe, hero)).is_equal(back)  # hitting harder does not change what the holder takes


func test_two_bonuses_of_the_same_kind_add_up() -> void:
	var sim := _sim()
	var foe := sim.enemies[0]
	_cast(sim, sim.party[0], _change(TAKEN, 0.25, 5, &"mark_a"), foe)
	_cast(sim, sim.party[1], _change(TAKEN, 0.2, 5, &"mark_b"), foe)
	assert_int(_hit(sim, sim.party[0], foe)).is_equal(145)


func test_dealt_and_taken_multiply_with_each_other() -> void:
	var sim := _sim()
	var hero := sim.party[0]
	_cast(sim, hero, _change(DEALT, 0.2), hero)
	_cast(sim, hero, _change(TAKEN, 0.25), sim.enemies[0])
	assert_int(_hit(sim, hero, sim.enemies[0])).is_equal(150)


## Rin's heavy is 1.56 times her 158 attack. Her ultimate marks the enemy (takes 20% more) and Bronya's buff
## lets her deal 66% more. No defense here, so the numbers are the ones of docs/plans/next-battle-rules.md.
func test_the_rin_and_bronya_example() -> void:
	var sim := BattleSim.new([F.hero(&"rin", 1000, 158), F.hero(&"bronya")], [F.enemy(&"e", 1000000, 100, 0)], F.balance(), 1)
	var rin := sim.party[0]
	var foe := sim.enemies[0]
	assert_int(_hit(sim, rin, foe, 1.56)).is_equal(246)
	_cast(sim, rin, _change(TAKEN, 0.2, 3, &"exposed"), foe)
	assert_int(_hit(sim, rin, foe, 1.56)).is_equal(296)
	_cast(sim, sim.party[1], _change(DEALT, 0.66, 3, &"bronya_buff"), rin)
	assert_int(_hit(sim, rin, foe, 1.56)).is_equal(491)


func test_stacks_count_each_time() -> void:
	var sim := _sim()
	var mark := _change(TAKEN, 0.1)
	mark.max_stacks = 0  # no limit
	for i in 2:
		_cast(sim, sim.party[0], mark, sim.enemies[0])
	assert_int(_hit(sim, sim.party[0], sim.enemies[0])).is_equal(120)
	for i in 48:
		_cast(sim, sim.party[0], mark, sim.enemies[0])
	assert_int(_hit(sim, sim.party[0], sim.enemies[0])).is_equal(600)  # 50 stacks: nothing caps them


func test_less_damage_always_lets_some_through() -> void:
	for stat: StatChangeEffect.Stat in [TAKEN, DEALT]:
		var sim := _sim()
		sim.balance.minimum_damage = 0
		var hero := sim.party[0]
		var foe := sim.enemies[0]
		var holder := foe if stat == TAKEN else hero
		_cast(sim, hero, _change(stat, -0.6, 5, &"less_a"), holder)
		assert_int(_hit(sim, hero, foe)).is_equal(40)
		_cast(sim, hero, _change(stat, -0.6, 5, &"less_b"), holder)
		var hp := foe.hp
		assert_int(_hit(sim, hero, foe)).is_equal(10)  # the test balance's lowest_damage_share is 0.1
		assert_int(foe.hp).is_equal(hp - 10)


func test_damage_each_turn_also_stops_at_the_floor() -> void:
	var sim := _sim()
	var foe := sim.enemies[0]
	_cast(sim, sim.party[0], _burn(), foe)
	_cast(sim, sim.party[0], _change(TAKEN, -0.6, 5, &"less_a"), foe)
	_cast(sim, sim.party[0], _change(TAKEN, -0.6, 5, &"less_b"), foe)
	var ticks := _ticks(sim, 12)
	assert_int(ticks.size()).is_greater_equal(1)
	assert_int(ticks[0]).is_equal(10)


func test_bonus_ends_after_its_turns() -> void:
	var sim := BattleSim.new([F.hero(&"h", 100000, 200, 50, 100)], [F.enemy(&"e", 1000000, 100, 100, 1)], F.balance(), 1)
	var hero := sim.party[0]
	_cast(sim, hero, _change(DEALT, 0.2, 1), hero)
	var amounts: Array[int] = []
	for i in 3:
		var events := sim.perform(hero.move_of_kind(MoveData.Kind.BASIC), sim.enemies[0])
		amounts.append(F.events_of(events, BattleEvent.Type.DAMAGE_DEALT)[0].amount)
	assert_array(amounts).is_equal([120, 120, 100] as Array[int])  # the turn it lands on does not count


func test_damage_each_turn_keeps_the_casters_bonus_from_landing() -> void:
	var sim := _sim()
	var hero := sim.party[0]
	_cast(sim, hero, _change(DEALT, 0.2), hero)
	_cast(sim, hero, _burn(), sim.enemies[0])
	hero.statuses.clear()
	var ticks := _ticks(sim, 12)
	assert_int(ticks.size()).is_greater_equal(2)
	assert_int(ticks[0]).is_equal(120)
	assert_int(ticks[1]).is_equal(120)


func test_damage_each_turn_reads_damage_taken_at_each_tick() -> void:
	var sim := _sim()
	var foe := sim.enemies[0]
	_cast(sim, sim.party[0], _burn(), foe)
	_cast(sim, sim.party[0], _change(TAKEN, 0.25, 1), foe)
	var ticks := _ticks(sim, 12)
	assert_int(ticks.size()).is_greater_equal(2)
	assert_int(ticks[0]).is_equal(125)
	assert_int(ticks[1]).is_equal(100)


## Status files save the position number of a stat, so these two may never move.
func test_the_saved_numbers_of_the_two_stats() -> void:
	assert_int(DEALT).is_equal(3)
	assert_int(TAKEN).is_equal(4)

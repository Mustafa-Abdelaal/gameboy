extends GdUnitTestSuite
## Damage, heals, shields and damage over time that grow from a chosen stat (`scale_with`, HealEffect.ScaleWith).
## The test hero has 1200 health, 110 attack and 300 defense; the enemy has no defense, so a hit does its raw number.

const F := preload("res://tests/helpers/combat_fixtures.gd")
const ATTACK := HealEffect.ScaleWith.CASTER_ATTACK
const TARGET_HP := HealEffect.ScaleWith.TARGET_MAX_HP
const HP := HealEffect.ScaleWith.CASTER_MAX_HP
const DEFENSE := HealEffect.ScaleWith.CASTER_DEFENSE


## The hero, a friend with 2000 health, and a slow enemy that never dies.
func _sim() -> BattleSim:
	return BattleSim.new([F.hero(&"h", 1200, 110, 300, 100), F.hero(&"friend", 2000, 50, 70, 60)],
			[F.enemy(&"e", 1000000, 1, 0, 50)], F.balance(), 1)


## Plays `effect` from the hero on `target` as part of a move used now.
func _cast(sim: BattleSim, effect: EffectData, target: Combatant) -> Array[BattleEvent]:
	var events: Array[BattleEvent] = []
	var hero := sim.party[0]
	var move := F._move(&"m", MoveData.Kind.BASIC, 0, 0, 0, MoveData.Pick.OPPONENT, [effect])
	var ctx := EffectContext.new(hero, move, sim.balance, sim.rng, events, sim.allies_of(hero), sim.opponents_of(hero), target)
	ctx.turn_number = sim.turn_number
	for i in maxi(effect.hit_count(), 1):
		effect.apply(ctx, i)
	return events


func _damage(multiplier: float, scale: HealEffect.ScaleWith, hits := 1) -> DamageEffect:
	var e := DamageEffect.new()
	e.multiplier = multiplier
	e.scale_with = scale
	e.hits = hits
	return e


func _heal(multiplier: float, scale: HealEffect.ScaleWith) -> HealEffect:
	var e := HealEffect.new()
	e.multiplier = multiplier
	e.scale_with = scale
	e.timing = EffectData.Timing.ONCE
	return e


func _shield(multiplier: float, scale: HealEffect.ScaleWith, target := EffectData.Target.ALL_ALLIES) -> ShieldEffect:
	var e := ShieldEffect.new()
	e.id = &"shield"
	e.multiplier = multiplier
	e.scale_with = scale
	e.duration = 3
	e.target = target
	return e


func _burn(multiplier: float, scale: HealEffect.ScaleWith) -> DamageOverTimeEffect:
	var e := DamageOverTimeEffect.new()
	e.id = &"burn"
	e.multiplier = multiplier
	e.scale_with = scale
	e.duration = 9
	e.good = false
	return e


func _stat_up(stat: StatChangeEffect.Stat, share: float) -> StatChangeEffect:
	var e := StatChangeEffect.new()
	e.id = &"stat_up"
	e.stat = stat
	e.share = share
	e.duration = 5
	e.target = EffectData.Target.CASTER
	return e


func _amounts(events: Array[BattleEvent], type: BattleEvent.Type) -> Array[int]:
	var amounts: Array[int] = []
	for ev in F.events_of(events, type):
		amounts.append(ev.amount)
	return amounts


func _hit(sim: BattleSim, effect: DamageEffect) -> Array[int]:
	return _amounts(_cast(sim, effect, sim.enemies[0]), BattleEvent.Type.DAMAGE_DEALT)


## The damage of the first tick, with the effect already on the enemy.
func _first_tick(sim: BattleSim) -> int:
	for i in 12:
		var ticks := _amounts(F.play_turn(sim), BattleEvent.Type.DOT_TICK)
		if not ticks.is_empty():
			return ticks[0]
	return 0


func test_heal_grows_from_casters_max_health() -> void:
	var sim := _sim()
	var friend := sim.party[1]
	friend.hp = 100
	assert_array(_amounts(_cast(sim, _heal(0.1, HP), friend), BattleEvent.Type.HEALED)).is_equal([120] as Array[int])
	assert_int(friend.hp).is_equal(220)
	assert_array(_amounts(_cast(sim, _heal(0.1, DEFENSE), friend), BattleEvent.Type.HEALED)).is_equal([30] as Array[int])


func test_shield_grows_from_casters_defense() -> void:
	var sim := _sim()
	_cast(sim, _shield(0.5, DEFENSE), null)
	for unit in sim.party:  # the caster's own 300 for everyone, not each one's own defense
		assert_int(unit.shield_pool()).is_equal(150)


## Zhongli has 1300 health: a shield of 0.1 of it is 130 on every ally (docs/plans/next-battle-rules.md).
func test_the_zhongli_example() -> void:
	var sim := BattleSim.new([F.hero(&"zhongli", 1300), F.hero(&"friend", 2000)], [F.enemy(&"e")], F.balance(), 1)
	_cast(sim, _shield(0.1, HP), null)
	for unit in sim.party:
		assert_int(unit.shield_pool()).is_equal(130)


## A weapon's shield sits on its holder from the start of the fight, so it grows from the holder's own stats.
func test_a_weapons_shield_grows_from_its_holder() -> void:
	var unit := _sim().party[0]
	assert_float(_shield(0.1, HP).innate_amount(unit)).is_equal_approx(120.0, 0.001)
	assert_float(_shield(0.1, TARGET_HP).innate_amount(unit)).is_equal_approx(120.0, 0.001)
	assert_float(_shield(0.1, DEFENSE).innate_amount(unit)).is_equal_approx(30.0, 0.001)
	assert_float(_shield(0.1, ATTACK).innate_amount(unit)).is_equal_approx(11.0, 0.001)


func test_old_heals_and_shields_give_the_same_numbers() -> void:
	assert_int(HealEffect.new().scale_with).is_equal(ATTACK)
	assert_int(ShieldEffect.new().scale_with).is_equal(ATTACK)
	var sim := _sim()
	var friend := sim.party[1]
	friend.hp = 100
	_cast(sim, _heal(2.0, ATTACK), friend)
	assert_int(friend.hp).is_equal(100 + 220)
	_cast(sim, _heal(0.25, TARGET_HP), friend)
	assert_int(friend.hp).is_equal(320 + 500)
	_cast(sim, _shield(2.0, ATTACK, EffectData.Target.PICKED), friend)
	assert_int(friend.shield_pool()).is_equal(220)
	friend.statuses.clear()
	_cast(sim, _shield(0.1, TARGET_HP, EffectData.Target.PICKED), friend)
	assert_int(friend.shield_pool()).is_equal(200)


## Fu Xuan: 0.083 of 1200 health is about 0.9 of 110 attack, and 0.156 of it is 187.
func test_damage_grows_from_max_health() -> void:
	var sim := _sim()
	assert_array(_hit(sim, _damage(0.083, HP))).is_equal([100] as Array[int])
	assert_array(_hit(sim, _damage(0.156, HP))).is_equal([187] as Array[int])
	assert_array(_hit(sim, _damage(0.1, HP, 2))).is_equal([60, 60] as Array[int])  # the total is split over the hits
	sim.party[0].hp = 1  # being hurt does not matter, a bigger maximum does
	sim.party[0].max_hp = 1800
	assert_array(_hit(sim, _damage(0.1, HP))).is_equal([180] as Array[int])


func test_damage_grows_from_defense() -> void:
	assert_array(_hit(_sim(), _damage(0.5, DEFENSE))).is_equal([150] as Array[int])


func test_a_defense_buff_raises_defense_damage() -> void:
	var sim := _sim()
	_cast(sim, _stat_up(StatChangeEffect.Stat.DEFENSE, 0.2), sim.party[0])
	assert_array(_hit(sim, _damage(0.5, DEFENSE))).is_equal([180] as Array[int])
	assert_array(_hit(sim, _damage(1.0, ATTACK))).is_equal([110] as Array[int])


func test_an_attack_buff_leaves_health_and_defense_damage_alone() -> void:
	var sim := _sim()
	_cast(sim, _stat_up(StatChangeEffect.Stat.ATTACK, 1.0), sim.party[0])
	assert_array(_hit(sim, _damage(0.5, DEFENSE))).is_equal([150] as Array[int])
	assert_array(_hit(sim, _damage(0.1, HP))).is_equal([120] as Array[int])


func test_damage_over_time_grows_from_defense() -> void:
	var sim := _sim()
	_cast(sim, _stat_up(StatChangeEffect.Stat.DEFENSE, 0.2), sim.party[0])
	_cast(sim, _burn(0.5, DEFENSE), sim.enemies[0])
	sim.party[0].statuses.clear()  # a tick keeps the defense of the moment it landed
	assert_int(_first_tick(sim)).is_equal(180)


func test_damage_over_time_grows_from_max_health() -> void:
	var sim := _sim()
	_cast(sim, _burn(0.1, HP), sim.enemies[0])
	assert_int(_first_tick(sim)).is_equal(120)


func test_old_damage_gives_the_same_numbers() -> void:
	assert_int(DamageEffect.new().scale_with).is_equal(ATTACK)
	assert_int(DamageOverTimeEffect.new().scale_with).is_equal(ATTACK)
	var sim := _sim()
	var plain := DamageEffect.new()
	plain.multiplier = 0.9
	assert_array(_hit(sim, plain)).is_equal([99] as Array[int])
	var burn := _burn(0.5, ATTACK)
	_cast(sim, burn, sim.enemies[0])
	assert_int(_first_tick(sim)).is_equal(55)


## Files save the position number of a choice, so these may never move.
func test_the_saved_numbers_of_the_choices() -> void:
	assert_array([ATTACK, TARGET_HP, HP, DEFENSE]).is_equal([0, 1, 2, 3])

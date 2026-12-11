extends GdUnitTestSuite
## Damage: attack x multiplier, then defense, crits and the minimum, all from BalanceConfig.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _expected(attack: float, multiplier: float, defense: float, b: BalanceConfig) -> int:
	return roundi(attack * multiplier * (1.0 - defense / (defense + b.defense_constant)))


func _first_hit(hero: CharacterData, foe: EnemyData, b: BalanceConfig, rng_seed := 1) -> BattleEvent:
	var sim := BattleSim.new([hero], [foe], b, rng_seed)
	var events := sim.perform(hero.basic, sim.enemies[0])
	return F.events_of(events, BattleEvent.Type.DAMAGE_DEALT)[0]


func test_damage_matches_formula() -> void:
	var b := F.balance()
	var hero := F.hero(&"h", 1000, 200, 50, 200)
	var foe := F.enemy(&"e", 5000, 100, 100, 100)
	var hit := _first_hit(hero, foe, b)
	assert_int(hit.amount).is_equal(_expected(200, 1.0, 100, b))
	assert_int(hit.amount).is_equal(100)  # 200 * (1 - 100/200)
	assert_bool(hit.is_crit).is_false()
	assert_int(hit.value).is_equal(5000 - 100)


func test_defense_constant_from_balance_changes_damage() -> void:
	var b := F.balance()
	var hero := F.hero(&"h", 1000, 200, 50, 200)
	var foe := F.enemy(&"e", 5000, 100, 100, 100)
	var before := _first_hit(hero, foe, b).amount
	var tuned := b.duplicate() as BalanceConfig
	tuned.defense_constant = 300.0
	var after := _first_hit(hero, foe, tuned).amount
	assert_int(after).is_equal(_expected(200, 1.0, 100, tuned))
	assert_int(after).is_greater(before)


func test_crit_multiplies_damage() -> void:
	var b := F.balance()
	b.base_crit_chance = 1.0
	var hero := F.hero(&"h", 1000, 200, 50, 200)
	var foe := F.enemy(&"e", 5000, 100, 100, 100)
	var hit := _first_hit(hero, foe, b)
	assert_bool(hit.is_crit).is_true()
	assert_int(hit.amount).is_equal(_expected(200 * b.base_crit_multiplier, 1.0, 100, b))


func test_crits_repeat_with_the_same_seed() -> void:
	var b := F.balance()
	b.base_crit_chance = 0.5
	var hero := F.hero(&"h", 1000, 200, 50, 200)
	var foe := F.enemy(&"e", 1000000, 1, 100, 1)
	var runs: Array[String] = []
	for attempt in 2:
		var sim := BattleSim.new([hero], [foe], b, 42)
		var crits := ""
		for i in 40:
			for ev in F.events_of(F.play_turn(sim), BattleEvent.Type.DAMAGE_DEALT):
				crits += "C" if ev.is_crit else "."
		runs.append(crits)
	assert_str(runs[0]).is_equal(runs[1])
	assert_str(runs[0]).contains("C")
	assert_str(runs[0]).contains(".")


func test_minimum_damage_applies() -> void:
	var b := F.balance()
	var hero := F.hero(&"h", 1000, 1, 50, 200)
	var foe := F.enemy(&"e", 5000, 100, 100000, 100)
	assert_int(_first_hit(hero, foe, b).amount).is_equal(b.minimum_damage)


func test_tweak_hero_attack_in_data_raises_damage() -> void:
	# The owner's workflow: change a number in the data, no code change.
	var shipped: CharacterData = load("res://content/characters/ashbrand.tres")
	var foe: EnemyData = load("res://content/enemies/mire_gnawer.tres")
	var b := F.balance()
	var before := _first_hit(shipped, foe, b).amount
	var tweaked := shipped.duplicate() as CharacterData
	tweaked.attack = shipped.attack + 100
	var after := _first_hit(tweaked, foe, b).amount
	assert_int(after).is_greater(before)
	assert_int(after).is_equal(_expected(tweaked.attack, 1.0, foe.defense, b))


func test_sim_never_changes_the_data() -> void:
	var hero := F.hero(&"h", 1000, 200, 50, 200)
	var foe := F.enemy(&"e", 5000, 100, 100, 100)
	_first_hit(hero, foe, F.balance())
	assert_int(foe.max_hp).is_equal(5000)
	assert_int(hero.max_hp).is_equal(1000)


func test_taking_a_hit_gives_energy() -> void:
	var b := F.balance()
	var hero := F.hero(&"h", 5000, 10, 50, 50)
	var foe := F.enemy(&"e", 5000, 100, 100, 200)
	var sim := BattleSim.new([hero], [foe], b, 1)
	assert_bool(sim.is_player_turn()).is_false()
	var events := sim.run_enemy_turn()
	assert_int(sim.party[0].energy).is_equal(b.energy_on_hit_taken)
	var energy := F.events_of(events, BattleEvent.Type.ENERGY_CHANGED)
	assert_int(energy.size()).is_equal(1)
	assert_object(energy[0].target).is_same(sim.party[0])

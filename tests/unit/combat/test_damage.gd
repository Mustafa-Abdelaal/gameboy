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
	var shipped: CharacterData = load("res://content/characters/saber.tres")
	var foe: EnemyData = load("res://content/enemies/automaton_grizzly.tres")  # slower than Saber, so she acts first, and nothing cuts the damage
	var b := F.balance()
	var before := _first_hit(shipped, foe, b).amount
	var tweaked := shipped.duplicate() as CharacterData
	tweaked.attack = shipped.attack + 100
	var after := _first_hit(tweaked, foe, b).amount
	assert_int(after).is_greater(before)
	# Read the multiplier from the shipped move so retuning it never breaks this test.
	var hit := shipped.basic.effects[0] as DamageEffect
	assert_int(hit.hit_count()).is_equal(1)
	assert_int(after).is_equal(_expected(tweaked.attack, hit.multiplier, foe.defense, b))


## Plays a whole battle, then checks every saved field of every resource the
## sim read (characters, enemies, skills, effects, balance) is unchanged, and
## that the runtime state (current HP, energy) never landed on the Resources.
func test_sim_never_changes_the_data() -> void:
	var hero := F.hero(&"h", 1000, 200, 50, 200)
	var helper := F.support(&"s", 1000, 100, 50, 150)
	var foe := F.enemy(&"e", 5000, 100, 100, 100)
	var b := F.balance()
	var data: Array[Resource] = [hero, helper, foe, b]
	for c: CharacterData in [hero, helper]:
		for s: MoveData in c.all_moves():
			data.append(s)
			data.append_array(s.effects)
	for entry in foe.moves:
		data.append(entry)
		data.append(entry.move)
		data.append_array(entry.move.effects)
	var before := data.map(_snapshot)

	var sim := BattleSim.new([hero, helper], [foe], b, 1)
	F.auto_play(sim)
	assert_bool(sim.is_over()).is_true()

	assert_array(data.map(_snapshot)).is_equal(before)
	for res in data:
		for runtime_field in ["hp", "energy", "action_value"]:
			assert_object(res.get(runtime_field)).override_failure_message(
				"%s got a '%s' field" % [res, runtime_field]).is_null()


## Every saved (exported) field of `res`, as text; objects by identity.
func _snapshot(res: Resource) -> Dictionary:
	var out := {}
	for prop in res.get_property_list():
		if prop.usage & PROPERTY_USAGE_STORAGE:
			out[prop.name] = var_to_str(res.get(prop.name))
	return out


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


func test_every_hit_taken_gives_energy() -> void:
	var b := F.balance()
	var foe := F.enemy(&"e", 5000, 100, 100, 200)
	(foe.moves[0].move.effects[0] as DamageEffect).hits = 5
	var sim := BattleSim.new([F.hero(&"h", 5000, 10, 50, 50)], [foe], b, 1)
	var events := sim.run_enemy_turn()
	assert_int(F.events_of(events, BattleEvent.Type.ENERGY_CHANGED).size()).is_equal(5)
	assert_int(sim.party[0].energy).is_equal(5 * b.energy_on_hit_taken)


func test_per_hit_minimum_zero_flat_cut_and_one_event_per_hit() -> void:
	var b := F.balance()
	b.minimum_damage = 0
	var hero := F.hero(&"h", 1000, 100, 50, 200)
	(hero.basic.effects[0] as DamageEffect).hits = 3
	var foe := F.enemy(&"e", 5000, 100, 0, 100)
	foe.flat_damage_cut = 20
	var events := BattleSim.new([hero], [foe], b, 1)
	var hits := F.events_of(events.perform(hero.basic, events.enemies[0]), BattleEvent.Type.DAMAGE_DEALT)
	assert_int(hits.size()).is_equal(3)
	assert_int(hits[0].amount).is_equal(roundi(100.0 / 3.0) - 20)  # 33 - 20
	foe.flat_damage_cut = 50  # more than a hit: 0 damage, still an event
	var sim := BattleSim.new([hero], [foe], b, 1)
	hits = F.events_of(sim.perform(hero.basic, sim.enemies[0]), BattleEvent.Type.DAMAGE_DEALT)
	assert_int(hits.size()).is_equal(3)
	assert_int(hits[2].amount).is_equal(0)


func test_hits_move_to_another_enemy_when_the_target_dies() -> void:
	var b := F.balance()
	var hero := F.hero(&"h", 1000, 1000, 50, 200)
	(hero.basic.effects[0] as DamageEffect).hits = 2
	var sim := BattleSim.new([hero], [F.enemy(&"a", 1, 10, 0, 100), F.enemy(&"b", 5000, 10, 0, 100)], b, 1)
	var events := sim.perform(hero.basic, sim.enemies[0])
	assert_int(F.events_of(events, BattleEvent.Type.HIT_RETARGETED).size()).is_equal(1)
	var hits := F.events_of(events, BattleEvent.Type.DAMAGE_DEALT)
	assert_object(hits[0].target).is_same(sim.enemies[0])
	assert_object(hits[1].target).is_same(sim.enemies[1])


func test_queued_ultimate_fires_before_the_turn_move_and_is_dropped_when_invalid() -> void:
	var hero := F.hero(&"h", 1000, 100, 50, 200)
	var sim := BattleSim.new([hero], [F.enemy(&"e", 100000, 10, 50, 100)], F.balance(), 1)
	var actor := sim.current_actor()
	actor.energy = actor.max_energy
	assert_bool(sim.queue_ultimate(actor)).is_true()
	assert_bool(sim.queue_move(actor.move_of_kind(MoveData.Kind.BASIC), sim.enemies[0])).is_true()
	actor.energy = 0  # no longer valid when it reaches the front
	var first := sim.resolve_next()
	assert_array(first).is_empty()
	assert_bool(F.events_of(sim.resolve_next(), BattleEvent.Type.DAMAGE_DEALT).is_empty()).is_false()

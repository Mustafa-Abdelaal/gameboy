extends GdUnitTestSuite
## Elements and toughness, the class table, combat type and tags (docs/plans/attributes.md).

const F := preload("res://tests/helpers/combat_fixtures.gd")


## Hero (attack 100, no defense) against one enemy with no defense, so a plain hit does 100.
## Speeds: the hero waits 100, the enemy 10000 / foe_speed.
func _sim(hero_elements: Array, weaknesses: Array, layers := 5, foe_speed := 50, balance: BalanceConfig = null) -> BattleSim:
	if balance == null:
		balance = F.balance()
	var hero := F.hero(&"h", 100000, 100, 0, 100)
	hero.elements.assign(hero_elements)
	var foe := F.enemy(&"e", 100000, 100, 0, foe_speed)
	foe.weaknesses.assign(weaknesses)
	foe.shield_layers = layers
	return BattleSim.new([hero], [foe], balance, 1)


func _basic(sim: BattleSim) -> Array[BattleEvent]:
	return sim.perform(sim.party[0].moves[0], sim.enemies[0])


func _damage(events: Array[BattleEvent]) -> BattleEvent:
	return F.events_of(events, BattleEvent.Type.DAMAGE_DEALT)[0]


func test_only_a_matching_element_takes_a_layer() -> void:
	var sim := _sim([&"water"], [&"fire"])
	var ev := _damage(_basic(sim))
	assert_int(sim.enemies[0].layers).is_equal(5)
	assert_bool(ev.weakness).is_false()

	sim = _sim([&"fire"], [&"fire"])
	ev = _damage(_basic(sim))
	assert_int(sim.enemies[0].layers).is_equal(4)
	assert_bool(ev.weakness).is_true()
	assert_int(ev.amount).is_equal(100)  # an element alone does not change damage


func test_the_second_element_counts_too() -> void:
	var sim := _sim([&"water", &"fire"], [&"ice", &"fire"])
	_basic(sim)
	assert_int(sim.enemies[0].layers).is_equal(4)


func test_a_move_with_its_own_element_uses_that_instead_of_the_heros() -> void:
	var sim := _sim([&"fire"], [&"fire"])
	sim.party[0].moves[0].elements = [&"water"]
	_basic(sim)
	assert_int(sim.enemies[0].layers).is_equal(5)
	sim = _sim([&"water"], [&"fire"])
	sim.party[0].moves[0].elements = [&"fire"]
	_basic(sim)
	assert_int(sim.enemies[0].layers).is_equal(4)


func test_break_delays_the_enemy_and_refills_when_its_turn_starts() -> void:
	var balance := F.balance()
	balance.layer_damage_multiplier = 0.5
	balance.break_damage_multiplier = 2.0
	var sim := _sim([&"fire"], [&"fire"], 1, 50, balance)
	var foe := sim.enemies[0]
	var first := _basic(sim)  # enemy had 100 left to wait; 0.25 x 200 is added
	assert_int(_damage(first).amount).is_equal(50)
	assert_float(foe.action_value).is_equal_approx(50.0, 0.001)  # 150, less the 100 that passed
	assert_bool(foe.is_broken()).is_true()
	assert_bool(sim.current_actor().is_party()).is_true()  # the hero comes first now
	var second := _basic(sim)
	assert_int(_damage(second).amount).is_equal(200)  # broken until its turn starts
	var types := second.map(func(e: BattleEvent) -> int: return e.type)
	assert_int(types.find(BattleEvent.Type.LAYERS_REFILLED)).is_greater(types.find(BattleEvent.Type.TURN_STARTED))
	assert_object(sim.current_actor()).is_same(foe)
	assert_int(foe.layers).is_equal(1)
	assert_bool(foe.is_broken()).is_false()
	assert_int(F.events_of(sim.run_enemy_turn(), BattleEvent.Type.DAMAGE_DEALT).size()).is_equal(1)  # no lost turn


func test_an_ultimate_that_breaks_the_current_enemy_moves_its_turn_back() -> void:
	var balance := F.balance()
	balance.break_delay = 2.0
	var sim := _sim([&"fire"], [&"fire"], 1, 200, balance)
	sim.start_heroes_with_energy(1.0)
	var foe := sim.enemies[0]
	assert_object(sim.current_actor()).is_same(foe)
	assert_bool(sim.queue_ultimate(sim.party[0])).is_true()
	sim.resolve_all()
	assert_bool(sim.current_actor().is_party()).is_true()
	assert_bool(foe.is_broken()).is_true()


func test_damage_over_time_takes_no_layer_and_ignores_class_and_type() -> void:
	var balance := F.balance()
	balance.combat_type_bonus = 3.0
	balance.class_table.rows[&"saber"].fill(3.0)
	var sim := _sim([&"fire"], [&"fire"], 5, 50, balance)
	sim.party[0].combat_class = &"saber"
	sim.party[0].combat_type = &"physical"
	sim.enemies[0].combat_class = &"lancer"
	sim.enemies[0].combat_type = &"magical"
	var burn := DamageOverTimeEffect.new()
	burn.id = &"burn"
	burn.multiplier = 1.0
	burn.duration = 3
	burn.max_stacks = 1
	burn.target = EffectData.Target.PICKED
	burn.timing = EffectData.Timing.ONCE
	sim.party[0].moves[0].effects.append(burn)
	_basic(sim)
	var events := _basic(sim)  # the enemy's turn starts and the burn ticks
	assert_int(F.events_of(events, BattleEvent.Type.DOT_TICK)[0].amount).is_equal(100)
	assert_int(sim.enemies[0].layers).is_equal(3)  # the two hits, not the tick


func test_the_shipped_class_table_known_cells_both_directions() -> void:
	var table := load("res://content/balance/class_table.tres") as ClassTable
	assert_array(Array(table.validate())).is_empty()
	assert_float(table.multiplier(&"saber", &"lancer")).is_equal_approx(2.0, 0.001)
	assert_float(table.multiplier(&"lancer", &"saber")).is_equal_approx(0.5, 0.001)
	assert_float(table.multiplier(&"archer", &"lancer")).is_equal_approx(0.5, 0.001)
	assert_float(table.multiplier(&"lancer", &"archer")).is_equal_approx(2.0, 0.001)
	assert_float(table.multiplier(&"berserker", &"foreigner")).is_equal_approx(0.5, 0.001)
	assert_float(table.multiplier(&"foreigner", &"berserker")).is_equal_approx(2.0, 0.001)
	assert_float(table.multiplier(&"", &"lancer")).is_equal_approx(1.0, 0.001)


func test_class_counts_for_hero_and_enemy_hits() -> void:
	var balance := F.balance()
	balance.class_table = load("res://content/balance/class_table.tres")
	var sim := _sim([], [], 0, 50, balance)
	sim.party[0].combat_class = &"saber"
	sim.enemies[0].combat_class = &"lancer"
	var ev := _damage(_basic(sim))
	assert_int(ev.amount).is_equal(200)
	assert_float(ev.class_multiplier).is_equal_approx(2.0, 0.001)
	_basic(sim)
	assert_int(_damage(sim.run_enemy_turn()).amount).is_equal(50)


func test_combat_type_bonus_only_between_different_types() -> void:
	var balance := F.balance()
	balance.combat_type_bonus = 1.2
	for row: Array in [[&"physical", &"magical", 120], [&"magical", &"physical", 120], [&"physical", &"physical", 100], [&"physical", &"", 100]]:
		var sim := _sim([], [], 0, 50, balance)
		sim.party[0].combat_type = row[0]
		sim.enemies[0].combat_type = row[1]
		assert_int(_damage(_basic(sim)).amount).is_equal(row[2])


func test_tags_change_nothing() -> void:
	var sim := _sim([&"fire"], [&"fire"])
	var data := sim.party[0].data as CharacterData
	data.tags = [&"servant", &"king"]
	assert_int(_damage(_basic(sim)).amount).is_equal(100)


func test_matchup_answers_without_changing_the_battle() -> void:
	var balance := F.balance()
	balance.class_table = load("res://content/balance/class_table.tres")
	var sim := _sim([&"fire"], [&"fire"], 5, 50, balance)
	sim.party[0].combat_class = &"archer"
	sim.enemies[0].combat_class = &"saber"
	var answer := sim.matchup(sim.party[0], sim.party[0].moves[0], sim.enemies[0])
	assert_bool(answer["weakness"]).is_true()
	assert_float(answer["class_multiplier"]).is_equal_approx(2.0, 0.001)
	assert_int(sim.enemies[0].layers).is_equal(5)
	assert_int(sim.enemies[0].hp).is_equal(sim.enemies[0].max_hp)


# --- Content check ---------------------------------------------------------------

func _content_set() -> Array:
	var hero := F.hero(&"h")
	hero.elements = [&"fire"]
	var foe := F.enemy(&"e")
	var balance := F.balance()
	var encounter := EncounterData.new()
	encounter.id = &"enc"
	encounter.enemies = [foe] as Array[EnemyData]
	return [balance, hero, foe, encounter]


func _assert_problem(resources: Array, text: String) -> void:
	var problems := ContentValidator.validate(resources)
	assert_bool(" | ".join(problems).contains(text)).override_failure_message("expected '%s' in %s" % [text, problems]).is_true()


func test_content_check_finds_bad_attributes() -> void:
	var resources := _content_set()
	var hero: CharacterData = resources[1]
	var foe: EnemyData = resources[2]
	hero.elements = [&"fire", &"ice", &"plasma"]
	hero.combat_class = &"beast"
	hero.combat_type = &"psychic"
	hero.tags = [&"nobody"]
	foe.shield_layers = 2
	foe.combat_class = &"jester"
	(resources[0] as BalanceConfig).class_table.rows.erase(&"ruler")
	for text in ["unknown element 'plasma'", "more than two elements", "for enemies only", "unknown combat type 'psychic'",
			"unknown tag 'nobody'", "no weakness", "unknown class 'jester'", "row 'ruler'"]:
		_assert_problem(resources, text)


func test_content_check_only_warns_about_a_hero_without_element() -> void:
	var resources := _content_set()
	(resources[1] as CharacterData).elements = [] as Array[StringName]
	var problems := ContentValidator.validate(resources)
	assert_bool(" | ".join(problems).contains("element")).is_false()
	assert_bool(" | ".join(ContentValidator.warnings).contains("has no element")).is_true()

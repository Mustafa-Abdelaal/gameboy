extends GdUnitTestSuite
## What the player fights in a run: the boss, hard fights, growth by map layer, which enemies may appear,
## how many there are, and the helpers a boss calls in. Numbers come from content/run/run.tres; a test
## that needs a bigger step puts its own numbers on a copy of the config.

const F := preload("res://tests/helpers/combat_fixtures.gd")

## Fights built per layer when a test looks at which enemies can turn up.
const TRIES := 30

var registry: ContentRegistry
var config: RunConfig


func before_test() -> void:
	registry = Content.registry
	config = registry.run_config()


func _run(difficulty := &"short", seed_value := 7) -> RunState:
	return RunState.new(config, registry.balance(), [], [], difficulty, seed_value)


## A run standing in an open node. Its settings are a copy, so a test may change them. The run length's extra
## growth table is empty, so a test sees one rule at a time; `growth` puts a table in.
func _open_run(growth: Array[EnemyGrowthRow] = [], difficulty := &"short") -> RunState:
	var run := _run(difficulty)
	run.config = config.duplicate()
	run.difficulty = run.difficulty.duplicate()
	run.difficulty.enemy_growth = growth
	run.choose_node(run.available_nodes()[0].id)
	return run


## Builds the fight the open node would give if it were of this kind, on this layer (0 = the first).
func _fight(run: RunState, kind: RunNode.Kind, layer: int) -> BattleSim:
	run.current().kind = kind
	run.current().layer = layer
	return run.start_battle()


## Every enemy of a fight: those on the field and those waiting for a free place.
func _all_enemies(sim: BattleSim) -> Array[Combatant]:
	var all: Array[Combatant] = sim.enemies.duplicate()
	all.append_array(sim.enemy_queue)
	return all


## An enemy's health or attack on a layer, before any hard-fight or boss boost.
func _scaled(base: int, growth: float, layer: int, mult := 1.0) -> int:
	return maxi(roundi(base * (EndlessRun.growth_factor(growth, layer + 1) * mult)), 1)


func _assert_scaled(run: RunState, unit: Combatant, layer: int, hp_mult := 1.0, attack_mult := 1.0) -> void:
	var data: EnemyData = unit.data
	assert_int(unit.max_hp).is_equal(_scaled(data.max_hp, run.config.hp_growth, layer, hp_mult))
	assert_int(unit.hp).is_equal(unit.max_hp)
	assert_int(unit.attack).is_equal(_scaled(data.attack, run.config.attack_growth, layer, attack_mult))


# --- the boss ----------------------------------------------------------------------------

func test_the_boss_stop_of_every_run_length_holds_the_runs_boss() -> void:
	for d in config.difficulties:
		var run := _run(d.id, 5)
		for i in run.map.nodes.size():
			run.choose_node(run.available_nodes()[0].id)
			if run.current().kind == RunNode.Kind.BOSS:
				break
			if run.current().is_fight():
				var sim := run.start_battle()
				sim.outcome = BattleSim.Outcome.VICTORY
				run.finish_battle(sim)
			else:
				run.open_reward()
		assert_int(run.current().kind).is_equal(RunNode.Kind.BOSS)
		var boss_sim := run.start_battle()
		assert_bool(config.bosses.has(run.boss)).is_true()
		assert_object(boss_sim.enemies[0].data).is_same(run.boss)


func test_no_boss_turns_up_in_an_ordinary_fight() -> void:
	assert_array(config.bosses).is_not_empty()
	for row in config.pool:
		assert_bool(config.bosses.has(row.enemy)).is_false()


func test_the_boss_alone_gets_the_boss_boost() -> void:
	var run := _open_run()
	run.config.boss_escorts = 1
	var sim := _fight(run, RunNode.Kind.BOSS, 0)
	assert_int(_all_enemies(sim).size()).is_equal(2)
	assert_object(sim.enemies[0].data).is_same(run.boss)
	_assert_scaled(run, sim.enemies[0], 0, run.config.boss_hp_mult, run.config.boss_attack_mult)
	_assert_scaled(run, sim.enemies[1], 0)


# --- hard fights and map layers ----------------------------------------------------------

func test_hard_enemies_are_stronger_than_easy_ones() -> void:
	var run := _open_run()
	var state := run._rng.state
	var easy := _fight(run, RunNode.Kind.EASY_FIGHT, 0).enemies[0]
	run._rng.state = state  # same rolls, so the same enemy comes up first
	var hard := _fight(run, RunNode.Kind.HARD_FIGHT, 0).enemies[0]
	assert_object(hard.data).is_same(easy.data)
	_assert_scaled(run, easy, 0)
	_assert_scaled(run, hard, 0, run.config.hard_hp_mult, run.config.hard_attack_mult)
	assert_int(hard.max_hp).is_greater(easy.max_hp)
	assert_int(hard.attack).is_greater(easy.attack)


func test_enemies_grow_with_the_layer() -> void:
	var run := _open_run()
	run.config.hp_growth = 2.0
	run.config.attack_growth = 2.0
	var state := run._rng.state
	var first := _fight(run, RunNode.Kind.EASY_FIGHT, 0).enemies[0]
	run._rng.state = state
	var second := _fight(run, RunNode.Kind.EASY_FIGHT, 1).enemies[0]
	assert_object(second.data).is_same(first.data)
	_assert_scaled(run, first, 0)
	_assert_scaled(run, second, 1)
	assert_int(second.max_hp).is_equal(first.max_hp * 2)
	assert_int(second.attack).is_equal(first.attack * 2)


func test_a_layer_only_brings_enemies_allowed_that_deep() -> void:
	var run := _open_run()
	var deepest := 0
	for row in run.config.pool:
		deepest = maxi(deepest, row.first_wave)
	for layer in deepest + 1:
		var allowed: Array[EnemyData] = []
		for row in run.config.pool:
			if row.first_wave <= layer + 1:
				allowed.append(row.enemy)
		for i in TRIES:
			for unit in _all_enemies(_fight(run, RunNode.Kind.HARD_FIGHT, layer)):
				assert_bool(allowed.has(unit.data)) \
						.override_failure_message("%s turned up on layer %d" % [unit.data.id, layer + 1]).is_true()


func test_a_late_enemy_appears_once_its_layer_is_reached() -> void:
	var early := EndlessPoolRow.new()
	early.enemy = F.enemy(&"early")
	early.first_wave = 1
	early.weight = 1.0
	var late := EndlessPoolRow.new()
	late.enemy = F.enemy(&"late")
	late.first_wave = 3
	late.weight = 1.0
	var run := _open_run()
	var rows: Array[EndlessPoolRow] = [early, late]
	run.config.pool = rows
	var seen := func(layer: int) -> Array:
		var ids := {}
		for i in TRIES:
			for unit in _all_enemies(_fight(run, RunNode.Kind.EASY_FIGHT, layer)):
				ids[(unit.data as EnemyData).id] = true
		return ids.keys()
	assert_array(seen.call(1)).contains_exactly_in_any_order([&"early"])
	assert_array(seen.call(2)).contains_exactly_in_any_order([&"early", &"late"])


# --- the growth table of a run length -----------------------------------------------------

func _row(from_stop: int, hp: float, attack: float, boss_hp := 1.0, boss_attack := 1.0) -> EnemyGrowthRow:
	var row := EnemyGrowthRow.new()
	row.from_stop = from_stop
	row.hp_mult = hp
	row.attack_mult = attack
	row.boss_hp_mult = boss_hp
	row.boss_attack_mult = boss_attack
	return row


## The first enemy of a fight, always the same kind of enemy for the same run: the dice and the pool are fixed.
func _first_enemy(run: RunState, kind: RunNode.Kind, layer: int) -> Combatant:
	var only := EndlessPoolRow.new()
	only.enemy = config.pool[0].enemy
	only.first_wave = 1
	only.weight = 1.0
	run.config.pool = [only] as Array[EndlessPoolRow]
	return _fight(run, kind, layer).enemies[0]


func test_a_growth_row_counts_from_its_stop_until_the_next_one() -> void:
	var rows: Array[EnemyGrowthRow] = [_row(1, 1.0, 1.0), _row(3, 2.0, 1.0), _row(5, 4.0, 1.0)]
	var run := _open_run(rows)
	var found: Array[float] = []
	for stop in range(1, 8):
		found.append(run.difficulty.growth_row(stop).hp_mult)
	assert_array(found).is_equal([1.0, 1.0, 2.0, 2.0, 4.0, 4.0, 4.0])
	run.difficulty.enemy_growth = []
	assert_object(run.difficulty.growth_row(1)).is_null()


func test_the_growth_table_changes_the_enemies_of_a_fight() -> void:
	for kind in [RunNode.Kind.EASY_FIGHT, RunNode.Kind.HARD_FIGHT]:
		var run := _open_run()
		run.config.hp_growth = 1.0
		run.config.attack_growth = 1.0
		run.config.hard_hp_mult = 2.0
		run.config.hard_attack_mult = 2.0
		var plain := _first_enemy(run, kind, 2)
		run.difficulty.enemy_growth = [_row(1, 1.0, 1.0), _row(3, 3.0, 2.0, 50.0, 50.0)] as Array[EnemyGrowthRow]
		var early := _first_enemy(run, kind, 1)
		var late := _first_enemy(run, kind, 2)
		assert_int(early.max_hp).is_equal(plain.max_hp)
		assert_int(early.attack).is_equal(plain.attack)
		assert_int(late.max_hp).is_equal(plain.max_hp * 3)
		assert_int(late.hp).is_equal(late.max_hp)
		assert_int(late.attack).is_equal(plain.attack * 2)


func test_the_boss_grows_by_its_own_numbers_and_its_helpers_like_the_rest() -> void:
	var run := _open_run()
	run.config.hp_growth = 1.0
	run.config.attack_growth = 1.0
	run.config.boss_hp_mult = 2.0
	run.config.boss_attack_mult = 2.0
	run.config.boss_escorts = 1
	run.difficulty.enemy_growth = [_row(1, 3.0, 4.0, 5.0, 6.0)] as Array[EnemyGrowthRow]
	var sim := _fight(run, RunNode.Kind.BOSS, 0)
	var escort: EnemyData = sim.enemies[1].data
	assert_int(sim.enemies[0].max_hp).is_equal(run.boss.max_hp * 2 * 5)
	assert_int(sim.enemies[0].attack).is_equal(run.boss.attack * 2 * 6)
	assert_int(sim.enemies[1].max_hp).is_equal(escort.max_hp * 3)
	assert_int(sim.enemies[1].attack).is_equal(escort.attack * 4)
	var called := Combatant.from_enemy(F.enemy(&"called", 100, 10), 0, 99)
	sim.summon_scaler.call(called)
	assert_int(called.max_hp).is_equal(300)
	assert_int(called.attack).is_equal(40)


func test_in_every_run_length_stop_one_is_as_written_and_later_stops_are_stronger() -> void:
	for d in config.difficulties:
		var last := RunMap.expected_stops(config, d.node_count) - 1
		for kind in [RunNode.Kind.EASY_FIGHT, RunNode.Kind.HARD_FIGHT]:
			var run := _open_run(d.enemy_growth, d.id)
			var hard: bool = kind == RunNode.Kind.HARD_FIGHT
			var before := _first_enemy(run, kind, 0)
			_assert_scaled(run, before, 0, config.hard_hp_mult if hard else 1.0, config.hard_attack_mult if hard else 1.0)
			for layer in range(1, last):
				var unit := _first_enemy(run, kind, layer)
				assert_object(unit.data).is_same(before.data)
				assert_int(unit.max_hp).is_greater(before.max_hp)
				assert_int(unit.attack).is_greater(before.attack)
				before = unit


## The table is never written to the save: a run saved before the table existed loads and meets it at its next fight.
func test_a_loaded_run_uses_the_growth_table_of_its_length() -> void:
	var run := _run(&"normal")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	assert_bool(saved.has("enemy_growth")).is_false()
	var loaded := RunState.from_dict(saved, registry)
	assert_object(loaded).is_not_null()
	assert_array(loaded.difficulty.enemy_growth).is_not_empty()
	run.choose_node(run.available_nodes()[0].id)
	loaded.choose_node(loaded.available_nodes()[0].id)
	var stats := func(u: Combatant) -> String: return "%s %d %d" % [u.data.id, u.max_hp, u.attack]
	var late := 7
	assert_array(_all_enemies(_fight(loaded, RunNode.Kind.HARD_FIGHT, late)).map(stats)) \
			.is_equal(_all_enemies(_fight(run, RunNode.Kind.HARD_FIGHT, late)).map(stats))


# --- how many enemies --------------------------------------------------------------------

func test_enemy_count_grows_with_layers_and_stops_at_the_cap() -> void:
	var run := _open_run()
	run.config.easy_enemies = 2
	run.config.enemy_step_layers = 2
	run.config.enemy_cap = 4
	var counts: Array[int] = []
	for layer in [0, 1, 2, 4, 20]:
		counts.append(_all_enemies(_fight(run, RunNode.Kind.EASY_FIGHT, layer)).size())
	assert_array(counts).is_equal([2, 2, 3, 4, 4])


func test_enemy_count_stays_inside_the_data_limits_on_every_layer() -> void:
	var run := _open_run()
	var longest := 0
	for d in config.difficulties:
		longest = maxi(longest, RunMap.expected_stops(config, d.node_count))
	var base := {RunNode.Kind.EASY_FIGHT: config.easy_enemies, RunNode.Kind.HARD_FIGHT: config.hard_enemies}
	for kind in base:
		assert_int(_all_enemies(_fight(run, kind, 0)).size()).is_equal(base[kind])
		for layer in longest:
			assert_int(_all_enemies(_fight(run, kind, layer)).size()) \
					.is_between(base[kind], maxi(config.enemy_cap, base[kind]))


# --- called-in helpers -------------------------------------------------------------------

## The data side: a phase that says it calls helpers must name them, and a helper calls no more.
func test_every_boss_phase_that_summons_is_set_up() -> void:
	for boss in config.bosses:
		for phase in boss.phases:
			assert_bool(phase.summon_count > 0).is_equal(not phase.summons.is_empty())
			for helper in phase.summons:
				assert_object(helper).is_not_null()
				assert_array(helper.phases).is_empty()


func test_a_called_in_helper_is_scaled_like_the_other_enemies() -> void:
	var helper := F.enemy(&"helper", 100, 10)
	var phase := BossPhase.new()
	phase.hp_threshold = 50.0
	phase.summons = [helper] as Array[EnemyData]
	phase.summon_count = 2
	var boss := F.enemy(&"boss", 1000, 10, 0, 1)
	boss.phases = [phase] as Array[BossPhase]
	var run := _open_run()
	run.config.hp_growth = 2.0
	run.config.attack_growth = 2.0
	run.boss = boss
	var layer := 2
	var sim := _fight(run, RunNode.Kind.BOSS, layer)
	var data := F.hero(&"h")
	var hero := Combatant.from_character(data, 0)
	var party: Array[Combatant] = [hero]
	sim.adopt_party(party)
	sim.start()
	var target := sim.enemies[0]
	@warning_ignore("integer_division")
	target.hp = target.max_hp / 2 + 1  # the next hit takes it under the phase line
	assert_object(sim.current_actor()).is_same(hero)
	sim.perform(data.basic, target)
	var called := _all_enemies(sim).filter(func(u: Combatant) -> bool: return u.data == helper)
	assert_int(called.size()).is_equal(phase.summon_count)
	for unit in called:
		_assert_scaled(run, unit, layer)

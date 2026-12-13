extends GdUnitTestSuite
## Endless wave pattern: 5 normal enemies, then a random boss plus 2, repeating. Numbers from content/endless/endless.tres.

var registry: ContentRegistry
var config: EndlessConfig


func before_test() -> void:
	registry = ContentRegistry.new()
	registry.load_all()
	config = registry.endless()


func _run(seed_value := 5) -> EndlessRun:
	return EndlessRun.new(config, registry.balance(), [], seed_value)


func _count(sim: BattleSim) -> int:
	return sim.enemies.size() + sim.enemy_queue.size()


func _all(sim: BattleSim) -> Array[Combatant]:
	var all: Array[Combatant] = sim.enemies.duplicate()
	all.append_array(sim.enemy_queue)
	return all


func _is_boss(unit: Combatant) -> bool:
	return not (unit.data as EnemyData).phases.is_empty()


func test_pattern_gives_right_counts_and_repeats() -> void:
	var run := _run()
	for wave in range(1, 7):
		var sim := run.start_wave()
		var entry := config.pattern[(wave - 1) % config.pattern.size()]
		assert_int(_count(sim)).is_equal(entry.normal_count + entry.boss_count)
		var bosses := _all(sim).filter(_is_boss)
		assert_int(bosses.size()).is_equal(entry.boss_count)
		assert_bool(run.is_boss_wave()).is_equal(entry.boss_count > 0)


func test_boss_comes_from_the_pool_and_is_stronger() -> void:
	var run := _run()
	run.start_wave()
	var sim := run.start_wave()
	var entry := config.pattern[1]
	var boss := _all(sim)[0]
	assert_bool(entry.boss_pool.has(boss.data)).is_true()
	var base: int = (boss.data as EnemyData).max_hp
	assert_bool(boss.max_hp > base).is_true()


func test_same_seed_same_waves_and_bosses_vary_across_seeds() -> void:
	var names := func(seed_value: int) -> Array:
		var run := _run(seed_value)
		var out: Array = []
		for i in 4:
			out.append(_all(run.start_wave()).map(func(u: Combatant) -> String: return u.display_name))
		return out
	assert_array(names.call(11)).is_equal(names.call(11))
	var seen := {}
	for s in 30:
		var run := _run(s)
		run.start_wave()
		seen[_all(run.start_wave())[0].display_name] = true
	assert_int(seen.size()).is_equal(config.pattern[1].boss_pool.size())


func test_empty_pattern_keeps_old_behaviour() -> void:
	var old := config.duplicate() as EndlessConfig
	old.pattern = [] as Array[EndlessWaveEntry]
	var run := EndlessRun.new(old, registry.balance(), [], 5)
	var sim := run.start_wave()
	assert_int(_count(sim)).is_equal(run.wave_size(1))
	assert_bool(run.is_boss_wave()).is_false()

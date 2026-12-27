extends GdUnitTestSuite
## A fixed fight of several waves with a starting-energy share (the golden battle, content/encounters/golden.tres):
## heroes start with the share of their energy, and HP, energy and statuses go from wave to wave.

const F := preload("res://tests/helpers/combat_fixtures.gd")

var registry: ContentRegistry


func before_test() -> void:
	registry = ContentRegistry.new()
	registry.load_all()


func _wave(enemies: Array, boss := false) -> EncounterWave:
	var wave := EncounterWave.new()
	wave.enemies.assign(enemies)
	wave.is_boss = boss
	return wave


func _encounter(share: float) -> EncounterData:
	var enc := EncounterData.new()
	enc.id = &"fixed"
	enc.start_energy_share = share
	enc.waves.assign([_wave([F.enemy(&"a"), F.enemy(&"b")]), _wave([F.enemy(&"boss")], true)])
	return enc


func _run(enc: EncounterData) -> EndlessRun:
	RunSetup.squad.assign([F.hero(&"h1", 1000, 200, 50, 100, 100), F.hero(&"h2", 1000, 200, 50, 100, 60)])
	RunSetup.back_row.assign([F.hero(&"h3", 1000, 200, 50, 100, 50)])
	RunSetup.support.clear()
	var run := EndlessRun.new(registry.endless(), registry.balance(), [], 7)
	run.encounter = enc
	return run


func after_test() -> void:
	RunSetup.squad.clear()
	RunSetup.back_row.clear()


func test_golden_content_is_two_waves_at_seventy_percent() -> void:
	var golden := registry.encounter(&"golden")
	assert_object(golden).is_not_null()
	assert_int(golden.wave_count()).is_equal(2)
	assert_int(golden.enemies_of_wave(0).size()).is_equal(2)
	assert_int(golden.enemies_of_wave(1).size()).is_equal(1)
	assert_bool(golden.is_boss_wave(1)).is_true()
	assert_float(golden.start_energy_share).is_equal_approx(0.7, 0.0001)


func test_heroes_start_with_the_share_of_their_energy() -> void:
	var sim := _run(_encounter(0.7)).start_wave()
	assert_int(sim.party[0].energy).is_equal(70)
	assert_int(sim.party[1].energy).is_equal(42)
	assert_int(sim.back_row[0].energy).is_equal(35)
	for foe in sim.enemies:
		assert_int(foe.energy).is_equal(0)


func test_default_share_leaves_every_other_battle_empty() -> void:
	assert_float(EncounterData.new().start_energy_share).is_equal(0.0)
	var sim := _run(_encounter(0.0)).start_wave()
	for unit in sim.party + sim.back_row:
		assert_int(unit.energy).is_equal(0)
	# the sandbox battle (bog_ambush) is untouched too
	var sandbox := BattleSim.from_sandbox(registry.sandbox(), registry.balance())
	for unit in sandbox.party:
		assert_int(unit.energy).is_equal(0)


func test_sandbox_uses_the_share_when_the_encounter_has_one() -> void:
	var sandbox := registry.sandbox().duplicate() as SandboxConfig
	sandbox.encounter = _encounter(0.5)
	var sim := BattleSim.from_sandbox(sandbox, registry.balance())
	assert_int(sim.party[0].energy).is_equal(int(sim.party[0].max_energy * 0.5))


## Plays the battle until it ends: heroes strike, enemies strike back.
func _fight_to_the_end(sim: BattleSim) -> void:
	var guard := 200  # tune-ok: test safety
	while not sim.is_over() and guard > 0:
		F.play_turn(sim)
		guard -= 1
	assert_bool(sim.is_over()).is_true()


func test_wave_two_has_the_boss_and_keeps_hp_energy_and_statuses() -> void:
	var enc := _encounter(0.7)
	for wave in enc.waves:  # one-hit enemies that hit back for a little
		for foe in wave.enemies:
			foe.max_hp = 1
			foe.attack = 40
	var run := _run(enc)
	var first := run.start_wave()
	assert_int(first.enemies.size()).is_equal(2)
	assert_bool(run.is_boss_wave()).is_false()
	assert_bool(run.is_final_wave()).is_false()
	var hero := first.party[0]
	hero.hp = 600
	var buff := StatChangeEffect.new()
	buff.id = &"keep_me"
	buff.stat = StatChangeEffect.Stat.ATTACK
	buff.share = 0.2
	buff.good = true
	buff.duration = 9
	var active := ActiveStatus.new(buff, hero, 1)
	hero.statuses.append(active)
	_fight_to_the_end(first)
	run.record_wave_result()
	assert_bool(first.outcome == BattleSim.Outcome.VICTORY).is_true()
	assert_bool(run.is_over()).is_false()
	var hp_after := hero.hp
	var energy_after := hero.energy
	var left_after := active.turns_left
	assert_int(hp_after).is_less_equal(600)  # wounded stays wounded, so the check means something
	var second := run.start_wave()
	assert_bool(run.is_boss_wave()).is_true()
	assert_bool(run.is_final_wave()).is_true()
	assert_int(second.enemies.size()).is_equal(1)
	assert_object(second.party[0]).is_same(hero)
	assert_int(hero.hp).is_equal(hp_after)
	assert_int(hero.energy).is_equal(energy_after)  # neither topped up to 70% again nor reset
	assert_array(hero.statuses).contains_exactly([active])
	assert_int(active.turns_left).is_equal(left_after)
	assert_int(active.applied_turn).is_equal(0)  # counts down from the new wave's first turn


func test_endless_wave_still_clears_statuses() -> void:
	RunSetup.squad.assign([F.hero(&"h1")])
	var run := EndlessRun.new(registry.endless(), registry.balance(), [], 7)
	var sim := run.start_wave()
	var buff := StatChangeEffect.new()
	buff.id = &"gone"
	buff.duration = 3
	sim.party[0].statuses.append(ActiveStatus.new(buff, sim.party[0], 1))
	sim.party[0].energy = 33
	run.start_wave()
	assert_array(sim.party[0].statuses).is_empty()
	assert_int(sim.party[0].energy).is_equal(33)  # endless keeps energy as before


func test_no_reward_and_the_run_is_over_after_the_last_win() -> void:
	var enc := _encounter(0.0)
	for wave in enc.waves:
		for foe in wave.enemies:
			foe.max_hp = 1
	var run := _run(enc)
	var first := run.start_wave()
	_fight_to_the_end(first)
	run.record_wave_result()
	assert_bool(run.reward_due()).is_false()
	assert_bool(run.is_over()).is_false()
	var second := run.start_wave()
	assert_bool(run.is_over()).is_false()  # last wave not won yet
	_fight_to_the_end(second)
	assert_bool(run.is_over()).is_true()
	run.record_wave_result()
	assert_int(run.waves_cleared).is_equal(2)


func _ids(units: Array) -> Array:
	return units.map(func(unit: Combatant) -> StringName: return (unit.data as CharacterData).id)


func test_the_encounter_party_replaces_the_squad_and_leaves_it_saved() -> void:
	var enc := _encounter(0.0)
	enc.party.assign([F.hero(&"p1"), F.hero(&"p2")])
	RunSetup.squad.assign([F.hero(&"h1")])
	RunSetup.back_row.assign([F.hero(&"h2")])
	var saved_squad := RunSetup.squad.duplicate()
	var saved_back := RunSetup.back_row.duplicate()
	var run := EndlessRun.new(registry.endless(), registry.balance(), [], 7, enc)
	assert_array(_ids(run.squad)).contains_exactly([&"p1", &"p2"])
	assert_array(run.back_squad).is_empty()
	assert_array(run.support_squad).is_empty()
	assert_int(run.start_wave().party.size()).is_equal(2)
	assert_array(RunSetup.squad).contains_exactly(saved_squad)
	assert_array(RunSetup.back_row).contains_exactly(saved_back)


func test_golden_party_is_the_four_heroes_and_endless_is_unchanged() -> void:
	var golden := registry.encounter(&"golden")
	var run := EndlessRun.new(registry.endless(), registry.balance(), [], 7, golden)
	assert_array(_ids(run.squad)).contains_exactly([&"alice", &"archer", &"welt", &"madara"])
	RunSetup.squad.clear()
	var endless := EndlessRun.new(registry.endless(), registry.balance(), [], 7)
	assert_array(_ids(endless.squad)).contains_exactly(registry.endless().squad.map(
			func(hero: CharacterData) -> StringName: return hero.id))
	assert_int(endless.back_squad.size()).is_equal(registry.endless().back_row.size())

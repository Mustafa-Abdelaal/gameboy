extends GdUnitTestSuite
## The load warm-up (ShaderWarmup): every named effect and the later waves' enemies are drawn once,
## and the battle is left as it was. Headless skips it in the battle, so the test runs it itself.

const BATTLE_SCENE := "res://game/battle/battle.tscn"


func after_test() -> void:
	RunSetup.fixed_encounter = &""
	RunSetup.golden_flag_used = false


func test_golden_warm_up_covers_vfx_and_wave_two_and_changes_nothing() -> void:
	RunSetup.fixed_encounter = &"golden"
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	var config: BattlePresentationConfig = battle.config
	var sim: BattleSim = battle.sim
	var units := sim.party + sim.enemies
	var hp := units.map(func(unit: Combatant) -> int: return unit.hp)
	var view_count: int = battle.views.size()
	assert_int(config.shader_warmup_frames).is_greater(0)

	var warm := ShaderWarmup.new()
	battle.add_child(warm)
	await warm.run(battle)

	assert_array(warm.named_effects).contains_exactly_in_any_order(config.vfx.named_effects.keys())
	assert_array(warm.enemies).contains([&"flame_reaver"])
	assert_int(warm.status_count).is_greater(0)
	assert_int(warm.kept.size()).is_greater(0)
	var held := warm.props.map(func(scene: PackedScene) -> String: return scene.resource_path.get_file())
	assert_array(held).contains(["alice_spark.tscn", "alice_orb.tscn", "alice_sigil.tscn", "alice_bomb.tscn", "alice_seal.tscn", "alice_grimoire_grand.tscn", "storybook.tscn", "pages.tscn"])
	for material: String in ["storybook_floor", "storybook_walls", "storybook_sky", "storybook_streams", "storybook_pillar", "pages_burst", "pages_snow"]:
		assert_bool(warm.kept.has(load("res://content/presentation/stage_sets/%s.tres" % material))).override_failure_message(material).is_true()
	assert_bool(warm.kept.has(load("res://content/presentation/props/alice_shell.tres"))).is_true()
	# The layered effects of the party's schedules are drawn once too, crystals included.
	for unit in sim.party:
		var path := FxSchedule.path_for("%s_ultimate" % unit.data.id)
		if not ResourceLoader.exists(path):
			continue
		for entry in (load(path) as FxSchedule).entries:
			var made: Node = auto_free(entry.scene.instantiate()) if entry.scene != null else null
			if made is GravityFx:
				assert_array(warm.schedule_scenes).contains([entry.scene])
				for layer in (made as GravityFx).look.layers:
					assert_bool(warm.kept.has(layer.material)).override_failure_message("%s %s" % [path, layer.name]).is_true()
	assert_object(battle.sim).is_same(sim)
	assert_int(battle.views.size()).is_equal(view_count)
	assert_int(sim.enemies.size()).is_equal(units.size() - sim.party.size())
	assert_array(units.map(func(unit: Combatant) -> int: return unit.hp)).is_equal(hp)
	await await_idle_frame()
	assert_int(warm.get_child_count()).is_equal(0)


func test_a_heros_own_stage_set_is_held_from_the_load() -> void:
	var archer := Combatant.new()
	archer.data = load("res://content/characters/archer.tres")
	var warm: ShaderWarmup = auto_free(ShaderWarmup.new())
	var party: Array[Combatant] = [archer]
	warm.hold_sets(party)
	var held := warm.set_scenes.map(func(scene: PackedScene) -> String: return scene.resource_path.get_file())
	assert_array(held).contains_exactly(["archer_unlimited_blade_works.tscn"])

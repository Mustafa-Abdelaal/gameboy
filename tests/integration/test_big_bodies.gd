extends "res://tests/integration/cue_battle_suite.gd"
## Fighting something much bigger than a human: the practice option that puts it there, the stand-off by body size,
## and no tossing of a huge body.

const GIANT := &"flame_reaver"
const NEAR := 0.05  # metres


func _giant_battle(cues: Array[TimelineCue]) -> Node3D:
	var battle := _battle("heavy", cues)
	battle._rehearse_enemy = GIANT
	_skin.timelines = _kept
	battle.restart()
	_use(battle, "heavy", cues)
	return battle


func test_the_practice_enemy_has_the_dummys_toughness_and_leaves_the_content_alone() -> void:
	var real := Content.registry.enemy(GIANT)
	var dummy := Content.registry.enemy(&"training_dummy")
	var phases := real.phases.size()
	var battle := _giant_battle([])
	var unit: Combatant = battle.sim.enemies[0]
	assert_str(String(unit.data.id)).is_equal(String(GIANT))
	assert_str(String(unit.size_class)).is_equal("huge")
	assert_int(unit.max_hp).is_equal(dummy.max_hp)
	assert_int((unit.data as EnemyData).speed).is_equal(dummy.speed)
	assert_int(real.phases.size()).is_equal(phases)
	assert_int(real.max_hp).is_less(dummy.max_hp)


func test_an_unknown_practice_enemy_is_the_training_dummy() -> void:
	var battle := _battle("heavy", [])
	battle._rehearse_enemy = &"nobody"
	var sim: BattleSim = battle._rehearsal_sim()
	assert_str(String(sim.enemies[0].data.id)).is_equal("training_dummy")


func test_the_stand_off_is_zero_for_a_human_and_the_extra_depth_for_a_giant() -> void:
	var battle := _battle("heavy", [])
	assert_float(battle._cues._front_extra(_foe(battle))).is_equal(0.0)
	_skin.timelines = _kept
	battle._rehearse_enemy = GIANT
	battle.restart()
	_use(battle, "heavy", [])
	var human: float = battle.config.body_cues.human_front_depth
	var deep: float = Content.registry.enemy(GIANT).skin.front_depth
	assert_float(deep).is_greater(human)
	assert_float(battle._cues._front_extra(_foe(battle))).is_equal_approx(deep - human, 0.001)


func test_a_giant_is_not_launched(timeout := 600000) -> void:
	var battle := _giant_battle([_path(FLIGHT), _cue(&"react", 0, LAST, &"launch"), _cue(&"react", 36, LAST, &"get_up")])
	var foe := _foe(battle)
	var over := _fire(battle)
	var seen := {"high": 0.0, "far": 0.0, "held": false}
	await _until(func() -> bool:
		seen.high = maxf(seen.high, foe.path_offset().y)
		seen.far = maxf(seen.far, Vector2(foe.path_offset().x, foe.path_offset().z).length())
		seen.held = seen.held or foe.is_reaction_held()
		return not over.is_empty())
	assert_float(seen.high).is_less(1.2 * battle.config.body_cues.huge_lift_share + NEAR)
	assert_float(seen.far).is_greater(2.5)  # it is still driven back
	assert_bool(seen.held).is_false()
	_check_settled(battle)

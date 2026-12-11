extends GdUnitTestSuite
## The battle scene builds one view per unit and plays a whole battle to the
## end screen. Runs headless: autoplay picks the actions and a big time scale
## makes the animations finish quickly.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
## Fast enough that a full battle takes a second or two of real time.
const TEST_TIME_SCALE := 60.0  # tune-ok
const TIMEOUT_MS := 30000  # tune-ok


func _battle(autoplay: int) -> Node3D:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = autoplay
	battle.autoplay_time_scale = TEST_TIME_SCALE
	add_child(battle)
	auto_free(battle)
	return battle


func after_test() -> void:
	Engine.time_scale = 1.0


func test_creates_one_view_per_combatant() -> void:
	var battle := _battle(0)
	var keys: Array = battle.sim.all_units().map(func(u: Combatant) -> String: return u.key)
	assert_array(battle.views.keys()).contains_exactly_in_any_order(keys)
	assert_array(battle.statuses.keys()).contains_exactly_in_any_order(keys)
	for key: String in keys:
		assert_object(battle.views[key]).is_instanceof(CombatantView)
	assert_bool(battle.is_end_screen_visible()).is_false()


func test_autoplay_to_the_end_shows_the_end_screen() -> void:
	var battle := _battle(1000)
	await assert_signal(battle).wait_until(TIMEOUT_MS).is_emitted("battle_finished", [any()])
	assert_bool(battle.sim.is_over()).is_true()
	assert_bool(battle.is_end_screen_visible()).is_true()
	assert_bool(battle.is_autoplaying()).is_false()


func test_restart_builds_a_fresh_battle() -> void:
	var battle := _battle(0)
	var old_sim: BattleSim = battle.sim
	battle.restart()
	assert_object(battle.sim).is_not_same(old_sim)
	assert_int(battle.views.size()).is_equal(battle.sim.all_units().size())


func test_reload_mid_battle_restarts_with_fresh_data() -> void:
	var battle := _battle(1000)
	await await_millis(100)
	var old_sim: BattleSim = battle.sim
	battle.reload_content()
	assert_object(battle.sim).is_not_same(old_sim)
	assert_int(battle.views.size()).is_equal(battle.sim.all_units().size())
	assert_bool(battle.sim.is_over()).is_false()
	assert_bool(battle.is_end_screen_visible()).is_false()
	assert_bool((battle.get_node("%Toast") as Label).visible).is_true()

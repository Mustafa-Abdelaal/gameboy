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


## Waits frame by frame until `condition` is true; false on timeout.
func _wait_until(condition: Callable, timeout_ms := TIMEOUT_MS) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await get_tree().process_frame
	return true


## Waits until the player is picking an action.
func _wait_for_player(battle: Node3D) -> void:
	var ok: bool = await _wait_until(func() -> bool: return battle._choosing)
	assert_bool(ok).override_failure_message("the player never got a turn").is_true()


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


## F9 during the short pause after the winning blow, before the end screen:
## the old battle's paused code must not show its end screen over the new
## battle, and the new battle must play on normally.
func test_reload_during_the_final_pause_leaves_the_new_battle_alone() -> void:
	var battle := _battle(0)
	await _wait_for_player(battle)
	var finished := [0]
	battle.battle_finished.connect(func(_outcome: BattleSim.Outcome) -> void: finished[0] += 1)

	# Leave one enemy at 1 HP and hit it: this action wins the battle.
	var target: Combatant = battle._selected_target
	for unit: Combatant in battle.sim.enemies:
		unit.hp = 1 if unit == target else 0
	battle._confirm_selected()
	assert_bool(battle.sim.is_over()).is_true()

	# BATTLE_ENDED walks the attacker back (_lunging goes null), then pauses.
	var returning: bool = await _wait_until(func() -> bool: return battle._lunging == null)
	assert_bool(returning).is_true()
	var config: BattlePresentationConfig = battle.config
	await await_millis(int(config.lunge_return_duration * 1000 + config.after_action_pause * 500))  # tune-ok
	assert_bool(battle.is_end_screen_visible()).override_failure_message("reload came too late").is_false()
	battle.reload_content()

	# Let the old pause run out (and then some).
	await await_millis(int((config.after_action_pause + config.lunge_return_duration) * 1000 + 300))  # tune-ok
	assert_bool(battle.sim.is_over()).is_false()
	assert_bool(battle.is_end_screen_visible()).is_false()
	assert_int(finished[0]).is_equal(0)

	await _wait_for_player(battle)
	assert_bool(battle.is_end_screen_visible()).is_false()
	var turn: int = battle.sim.turn_number
	battle._confirm_selected()
	assert_int(battle.sim.turn_number).is_greater(turn)


## Makes the current hero's only action cost more skill points than exist,
## so it has no usable action (bad data the validator would flag).
func _strand_current_hero(battle: Node3D) -> void:
	var sim: BattleSim = battle.sim
	var actor := sim.current_actor()
	var costly: SkillData = actor.skill_of_kind(SkillData.Kind.BASIC).duplicate()
	costly.skill_point_change = -sim.balance.skill_point_max - 1
	actor.skills = [costly] as Array[SkillData]
	assert_array(sim.usable_actions()).is_empty()


## A hero with no usable action loses its turn instead of freezing the battle.
func test_hero_with_no_usable_action_skips_its_turn() -> void:
	var battle := _battle(0)
	await _wait_for_player(battle)
	_strand_current_hero(battle)
	var turn: int = battle.sim.turn_number
	battle._begin_player_choice()
	assert_int(battle.sim.turn_number).is_equal(turn + 1)
	assert_str((battle.get_node("%Banner") as Label).text).contains("turn skipped")


## Autoplay used to index usable_actions()[0] on an empty list and crash.
func test_autoplay_skips_a_hero_with_no_usable_action() -> void:
	var battle := _battle(0)
	await _wait_for_player(battle)
	_strand_current_hero(battle)
	battle._choosing = false
	battle._autoplaying = true
	battle._autoplay_left = 1
	var turn: int = battle.sim.turn_number
	battle._next_turn()
	assert_int(battle.sim.turn_number).is_equal(turn + 1)

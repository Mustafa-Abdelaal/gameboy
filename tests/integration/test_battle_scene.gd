extends GdUnitTestSuite
## The battle scene builds one view per unit and plays a whole battle to the
## end screen. Runs headless: autoplay picks the actions and a big time scale
## makes the animations finish quickly.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const F := preload("res://tests/helpers/combat_fixtures.gd")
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


## Another test file may have picked a squad in this same process; these battles use their own.
func before_test() -> void:
	RunSetup.picked_squad = false


func after_test() -> void:
	Engine.time_scale = 1.0
	RunSetup.fixed_encounter = &""
	RunSetup.golden_flag_used = false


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


## Engine.time_scale also speeds up the test timeout, so this test asks for a long one.
func test_autoplay_a_whole_endless_run_to_defeat(timeout := 36000000) -> void:  # tune-ok
	var battle := _battle(1000000)  # tune-ok
	# This test is about the run going through its waves, not about the balance numbers: hit hard enough to clear some.
	for hero: Combatant in battle.run.squad + battle.run.back_squad:
		hero.attack *= 2  # tune-ok
	await assert_signal(battle).wait_until(120000).is_emitted("battle_finished", [any()])
	assert_bool(battle.run.is_over()).is_true()
	assert_bool(battle.is_end_screen_visible()).is_true()
	assert_int(battle.run.waves_cleared).is_greater(0)
	assert_int(battle.run.enemies_defeated).is_greater(0)
	assert_str((battle.get_node("%StatsLabel") as Label).text).contains("Waves cleared: %d" % battle.run.waves_cleared)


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
	battle.sim.enemy_queue.clear()
	battle._confirm_selected()
	assert_bool(battle.sim.is_over()).is_true()

	# BATTLE_ENDED walks the attacker back (_lunging goes null), then pauses.
	var returning: bool = await _wait_until(func() -> bool: return battle._lunging == null)
	assert_bool(returning).is_true()
	var config: BattlePresentationConfig = battle.config
	await await_millis(int(config.lunge_return_duration * 1000 + config.after_action_pause * 500))  # tune-ok
	assert_bool(battle.is_reward_visible()).override_failure_message("reload came too late").is_false()
	battle.reload_content()

	# Let the old pause run out (and then some).
	await await_millis(int((config.after_action_pause + config.lunge_return_duration) * 1000 + 300))  # tune-ok
	assert_bool(battle.sim.is_over()).is_false()
	assert_bool(battle.is_reward_visible()).is_false()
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
	var costly: MoveData = actor.move_of_kind(MoveData.Kind.BASIC).duplicate()
	costly.skill_point_change = -sim.balance.skill_point_max - 1
	actor.moves = [costly] as Array[MoveData]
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


## A follow-up attack is played through, and the screen goes on to ask for the next move.
func test_a_follow_up_plays_and_the_next_move_is_asked_for() -> void:
	var battle := _battle(0)
	await _wait_for_player(battle)
	var actor: Combatant = battle.sim.current_actor()
	actor.follow_ups = F.with_follow_up(F.hero(&"fu"), [F.trigger(KitTrigger.Event.ATTACK_USED)], 1).follow_ups
	actor.reset_follow_up_points()
	for unit: Combatant in battle.sim.enemies:
		unit.max_hp = 10000000  # tune-ok: the wave goes on
		unit.hp = unit.max_hp
	battle._confirm_selected()
	assert_bool(battle._choosing).is_false()
	# The screen gives a follow-up's hero the view while it plays. (Its word over the head is left out in a close view.)
	var shown: bool = await _wait_until(func() -> bool: return battle._ult_focus == actor)
	assert_bool(shown).override_failure_message("the follow-up was never shown").is_true()
	await _wait_for_player(battle)
	assert_object(battle._ult_focus).is_null()
	assert_int(actor.follow_up_points[0]).is_equal(0)
	assert_bool(battle.sim.is_player_turn()).is_true()


func test_back_row_has_views_and_cards() -> void:
	var battle := _battle(0)
	assert_int(battle.sim.back_row.size()).is_greater(0)
	assert_int((battle.hud.get_node("%BackCards") as Control).get_child_count()).is_equal(battle.sim.back_row.size())
	for unit: Combatant in battle.sim.back_row:
		assert_bool(battle.views.has(unit.key)).is_true()
	assert_bool((battle.hud.get_node("%SwapButton") as Button).visible).is_true()


func test_swap_through_the_scene_trades_places() -> void:
	var battle := _battle(0)
	await _wait_for_player(battle)
	var actor: Combatant = battle.sim.current_actor()
	var back_hero: Combatant = battle.sim.back_row[0]
	battle._on_swap_button()
	assert_bool(battle._swap_mode).is_true()
	battle._do_swap(back_hero)
	var ok: bool = await _wait_until(func() -> bool: return actor.in_back_row and not battle._choosing or battle.sim.is_over())
	assert_bool(ok).is_true()
	assert_bool(actor.in_back_row).is_true()
	assert_bool(back_hero.in_back_row).is_false()
	await _wait_until(func() -> bool: return battle._choosing or battle.sim.is_over())
	assert_vector(battle.views[back_hero.key].home_position).is_equal(battle._home_for(back_hero))
	assert_int((battle.hud.get_node("%BackCards") as Control).get_child_count()).is_equal(battle.sim.back_row.size())


func test_replacement_prompt_appears_when_a_front_hero_falls() -> void:
	var battle := _battle(0)
	await _wait_for_player(battle)
	var actor: Combatant = battle.sim.current_actor()
	var fallen: Combatant = battle.sim.party.filter(func(u: Combatant) -> bool: return u != actor)[0]
	fallen.hp = 0
	battle._play(battle.sim.skip_turn())
	var ok: bool = await _wait_until(func() -> bool: return battle.is_replacement_prompt_visible())
	assert_bool(ok).override_failure_message("no replacement prompt").is_true()
	var back_hero: Combatant = battle.sim.back_row[0]
	battle._answer_replacement(back_hero)
	ok = await _wait_until(func() -> bool: return not back_hero.in_back_row and not battle.is_replacement_prompt_visible())
	assert_bool(ok).is_true()


func test_a_back_row_card_never_glows_for_its_ultimate() -> void:
	var battle := _battle(0)
	await _wait_for_player(battle)
	var back_hero: Combatant = battle.sim.back_row[0]
	back_hero.energy = back_hero.max_energy
	battle.hud.set_card_energy(back_hero, back_hero.max_energy)
	assert_bool(battle.hud.ult_ready(back_hero)).is_false()


func test_the_card_glows_only_when_the_sim_allows_the_ultimate() -> void:
	var battle := _battle(0)
	await _wait_for_player(battle)
	var hero: Combatant = battle.sim.current_actor()
	battle.hud.set_card_energy(hero, hero.max_energy)  # shown full, but the sim's energy is not
	hero.energy = 0
	battle.hud.refresh_cards()
	assert_bool(battle.hud.ult_ready(hero)).is_false()


func test_f9_restarts_only_in_developer_mode() -> void:
	SaveStore.path_override = "user://test_f9_tmp.cfg"
	var battle := _battle(0)
	await _wait_for_player(battle)
	var sim: BattleSim = battle.sim
	var press := InputEventKey.new()
	press.keycode = KEY_F9
	press.pressed = true
	AnimationMapStore.set_developer_mode(false)
	battle._unhandled_input(press)
	assert_object(battle.sim).is_same(sim)
	AnimationMapStore.set_developer_mode(true)
	battle._unhandled_input(press)
	assert_object(battle.sim).is_not_same(sim)
	DirAccess.remove_absolute(SaveStore.path_override)
	SaveStore.path_override = ""


func test_give_up_closes_the_who_steps_in_prompt() -> void:
	SaveStore.path_override = "user://test_give_up_tmp.cfg"  # giving up records a best result
	var battle := _battle(0)
	await _wait_for_player(battle)
	var actor: Combatant = battle.sim.current_actor()
	var fallen: Combatant = battle.sim.party.filter(func(u: Combatant) -> bool: return u != actor)[0]
	fallen.hp = 0
	battle._play(battle.sim.skip_turn())
	var ok: bool = await _wait_until(func() -> bool: return battle.is_replacement_prompt_visible())
	assert_bool(ok).override_failure_message("no replacement prompt").is_true()
	var back_hero: Combatant = battle.sim.back_row[0]
	battle._open_pause()
	battle._give_up()
	assert_bool(battle.is_replacement_prompt_visible()).is_false()
	assert_bool(battle.is_end_screen_visible()).is_true()
	battle._answer_replacement(back_hero)
	assert_bool(back_hero.in_back_row).is_true()
	assert_bool(battle.sim.has_queued_actions()).is_false()
	DirAccess.remove_absolute(SaveStore.path_override)
	SaveStore.path_override = ""


func _taunt_event(type: BattleEvent.Type, active: ActiveStatus, target: Combatant) -> BattleEvent:
	var ev := BattleEvent.new(type)
	ev.target = target
	ev.status = active
	ev.amount = 1
	ev.value = active.turns_left
	return ev


func test_status_chips_follow_played_events_only() -> void:
	var battle := _battle(0)
	var unit: Combatant = battle.sim.enemies[0]
	var effect: StatusEffect = load("res://content/statuses/placeholder_taunt.tres")
	var active := ActiveStatus.new(effect, unit, 0)
	# The sim has not "played" anything yet: no chip, even if the live unit had the status.
	unit.statuses.append(active)
	var chips: StatusChips = battle.statuses[unit.key].chips
	assert_int(chips.chip_count()).is_equal(0)
	chips.on_event(_taunt_event(BattleEvent.Type.STATUS_APPLIED, active, unit))
	assert_int(chips.chip_count()).is_equal(1)
	chips.on_event(_taunt_event(BattleEvent.Type.STATUS_EXPIRED, active, unit))
	assert_int(chips.chip_count()).is_equal(0)


func test_defeat_event_clears_chips() -> void:
	var battle := _battle(0)
	var unit: Combatant = battle.sim.enemies[0]
	var effect: StatusEffect = load("res://content/statuses/placeholder_taunt.tres")
	var active := ActiveStatus.new(effect, unit, 0)
	var chips: StatusChips = battle.statuses[unit.key].chips
	chips.on_event(_taunt_event(BattleEvent.Type.STATUS_APPLIED, active, unit))
	var defeated := BattleEvent.new(BattleEvent.Type.UNIT_DEFEATED)
	defeated.target = unit
	battle._present(defeated)
	assert_int(chips.chip_count()).is_equal(0)


func test_hud_is_built_and_target_mode_backs_out() -> void:
	var battle := _battle(-1)
	await _wait_for_player(battle)
	assert_int(battle.hud.card_count()).is_equal(battle.sim.party.size() + battle.sim.back_row.size())
	assert_int(battle.hud.turn_entry_count()).is_greater(0)
	assert_bool(battle.hud.action_button_visible(0)).is_true()
	assert_bool(battle.hud.action_button_enabled(0)).is_true()
	battle._on_action_button(MoveData.Kind.LIGHT)
	assert_bool(battle._target_mode).is_true()
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	battle._unhandled_input(cancel)
	assert_bool(battle._target_mode).is_false()
	assert_int(battle._selected_skill.kind).is_equal(MoveData.Kind.BASIC)
	assert_bool(battle._pause_menu.visible).is_false()


## The golden battle (content/encounters/golden.tres): wave 1, then wave 2 in the same scene, then the end screen.
func test_golden_battle_plays_two_waves_to_the_end_screen(timeout := 36000000) -> void:  # tune-ok
	RunSetup.fixed_encounter = &"golden"
	var battle := _battle(1000000)  # tune-ok
	var finished := [false]
	battle.battle_finished.connect(func(_outcome: BattleSim.Outcome) -> void: finished[0] = true)
	var first_hero: Combatant = battle.sim.party[0]
	assert_int(first_hero.energy).is_greater_equal(roundi(first_hero.max_energy * 0.7))  # tune-ok: the share, plus any early hits
	assert_str(String((first_hero.data as CharacterData).id)).is_equal("alice")  # the encounter's own party
	assert_int(battle.sim.enemies.size()).is_equal(2)
	# This test is about the scene's flow, not balance. The autoplayer (first move, no ultimates) loses
	# to the boss by design, so the heroes are made too tough to fall. tools/balance_sim.sh measures balance.
	for hero: Combatant in battle.sim.party:
		hero.max_hp = 10000000  # tune-ok
		hero.hp = hero.max_hp
	await assert_signal(battle).wait_until(120000).is_emitted("battle_finished", [any()])
	assert_bool(finished[0]).is_true()
	assert_int(battle.run.wave).is_equal(2)  # the boss wave was reached in the same scene
	assert_bool(battle.is_end_screen_visible()).is_true()
	assert_int(battle.run.waves_cleared).is_equal(2)
	assert_str((battle.get_node("%ResultLabel") as Label).text).is_equal("Victory")


## The `--golden` flag starts the golden battle once; after the menu, battles are endless again.
func test_golden_flag_counts_only_once() -> void:
	var battle := _battle(0)
	assert_object(battle._golden_encounter(true)).is_not_null()  # first use: golden
	assert_object(battle._golden_encounter(false)).is_not_null()  # a restart replays it
	RunSetup.fixed_encounter = &""  # the main menu clears this
	assert_object(battle._golden_encounter(true)).is_null()  # the flag is used up: endless

extends GdUnitTestSuite
## The screens at the end of a fixed fight: their numbers and buttons, the keys on them, and Retry, which
## must give a fresh battle. Headless and sped up, like test_battle_scene.gd.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const TEST_TIME_SCALE := 60.0  # tune-ok
const TIMEOUT_MS := 60000  # tune-ok
const SAVE := "user://test_battle_end_tmp.cfg"  # never the player's own save


func before_test() -> void:
	SaveStore.path_override = SAVE
	RunSession.profile = MetaProfile.new()


func after_test() -> void:
	SaveStore.delete_run()
	SaveStore.delete_profile()
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSession.profile = null
	Engine.time_scale = 1.0
	RunSetup.fixed_encounter = &""
	RunSession.state = null


func _wait_until(condition: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await get_tree().process_frame
	return true


## The golden battle, played by itself to its end: the heroes fall at the first blow, or can't fall.
func _ended_battle(win: bool) -> Node3D:
	RunSetup.fixed_encounter = &"golden"
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = 1000000  # tune-ok
	battle.autoplay_time_scale = TEST_TIME_SCALE
	add_child(battle)
	auto_free(battle)
	for hero: Combatant in battle.sim.party:
		if win:
			hero.max_hp = 10000000  # tune-ok
		hero.hp = hero.max_hp if win else 1
	var ended: bool = await _wait_until(func() -> bool: return battle.is_end_screen_visible())
	assert_bool(ended).override_failure_message("the battle never reached its end screen").is_true()
	return battle


func _button(battle: Node3D, unique_name: String) -> Button:
	return battle.get_node("%" + unique_name)


func _shown_buttons(battle: Node3D) -> Array:
	return ["RestartButton", "ChangeSquadButton", "MenuButton"] \
			.filter(func(n: String) -> bool: return _button(battle, n).visible) \
			.map(func(n: String) -> String: return _button(battle, n).text)


func _press(battle: Node3D, action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		battle.get_viewport().push_input(event)


func _texts_in(node: Node) -> Array:
	return node.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_a_win_shows_the_numbers_and_three_buttons(timeout := 36000000) -> void:  # tune-ok
	var battle: Node3D = await _ended_battle(true)
	var look := ResultPanel.look()
	var tally: BattleTally = battle._tally
	assert_int(tally.turns).is_greater(0)
	assert_int(tally.total_damage).is_greater(0)
	var texts := _texts_in(battle.get_node("%EndScreen"))
	assert_array(texts).contains([look.victory_title, look.turns_text, ResultPanel.grouped(tally.turns),
			look.damage_text, ResultPanel.grouped(tally.total_damage), look.top_hero_text,
			tally.top_hero().display_name, ResultPanel.grouped(tally.damage_of(tally.top_hero()))])
	assert_array(_shown_buttons(battle)).is_equal([look.play_again_text, look.change_squad_text, look.main_menu_text])
	assert_bool(_button(battle, "RestartButton").has_focus()).is_true()
	assert_bool(_button(battle, "ChangeSquadButton").pressed.is_connected(battle._on_change_squad_pressed)).is_true()


func test_a_loss_offers_retry_squad_and_menu_and_the_keys_move_the_mark(timeout := 36000000) -> void:  # tune-ok
	var battle: Node3D = await _ended_battle(false)
	var look := ResultPanel.look()
	assert_str((battle.get_node("%ResultLabel") as Label).text).is_equal(look.defeat_title)
	assert_array(_shown_buttons(battle)).is_equal([look.retry_text, look.change_squad_text, look.main_menu_text])
	var retry := _button(battle, "RestartButton")
	var squad := _button(battle, "ChangeSquadButton")
	var menu := _button(battle, "MenuButton")
	assert_bool(retry.has_focus()).is_true()
	assert_bool(battle.hud.visible).is_false()  # nothing of the fight's controls behind the panel
	_press(battle, &"ui_down")
	assert_bool(squad.has_focus()).is_true()
	_press(battle, &"ui_down")
	assert_bool(menu.has_focus()).is_true()
	_press(battle, &"ui_down")  # goes round, and never to a button of the HUD behind the panel
	assert_bool(retry.has_focus()).is_true()
	_press(battle, &"ui_up")
	assert_bool(menu.has_focus()).is_true()
	retry.mouse_entered.emit()
	assert_bool(retry.has_focus()).is_true()
	assert_bool(menu.pressed.is_connected(battle._on_menu_pressed)).is_true()


func test_retry_gives_a_fresh_battle(timeout := 36000000) -> void:  # tune-ok
	var battle: Node3D = await _ended_battle(false)
	var old_sim: BattleSim = battle.sim
	var old_run: EndlessRun = battle.run
	var old_views: Array = battle.views.values()
	var seed_before: int = battle._run_seed
	battle._autoplay_left = 0  # the new battle waits for the player
	_press(battle, &"ui_accept")  # Retry has the mark

	assert_object(battle.sim).is_not_same(old_sim)
	assert_object(battle.run).is_not_same(old_run)
	assert_object(battle.run.encounter).is_same(old_run.encounter)
	assert_int(battle._run_seed).is_equal(seed_before)
	assert_int(battle.run.wave).is_equal(1)
	assert_int(battle.run.enemies_defeated).is_equal(0)
	for unit: Combatant in battle.sim.all_units():
		assert_int(unit.hp).is_equal(unit.max_hp)
		assert_array(unit.statuses).is_empty()
	for view: CombatantView in battle.views.values():
		assert_array(old_views).not_contains([view])
	assert_int(battle._tally.turns).is_equal(0)
	assert_int(battle._tally.total_damage).is_equal(0)
	assert_bool(battle.is_end_screen_visible()).is_false()
	assert_bool(battle._hud_was_visible.is_empty()).is_true()
	assert_bool(battle._hub._ducked).is_false()
	for old_view: Variant in old_views:
		if is_instance_valid(old_view):
			assert_bool((old_view as Node).is_queued_for_deletion()).is_true()

	# Nothing of the lost battle comes back: the first turn starts and the end screen stays away.
	Engine.time_scale = TEST_TIME_SCALE
	var playing: bool = await _wait_until(func() -> bool: return battle._choosing or battle.is_end_screen_visible())
	assert_bool(playing).is_true()
	assert_bool(battle.is_end_screen_visible()).is_false()
	assert_int(battle.sim.outcome).is_equal(BattleSim.Outcome.ONGOING)


## The node-map run keeps its gold line and its two buttons.
func test_a_run_fight_keeps_the_gold_and_offers_continue() -> void:
	RunSession.start_demo(5)  # tune-ok
	RunSession.state.choose_node(RunSession.state.available_nodes()[0].id)
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	var look := ResultPanel.look()
	var pause: Control = battle._pause_menu
	pause.visible = true  # in a run the button leaves, and says the run is kept
	assert_str((pause.get_node("%GiveUpButton") as Button).text).is_equal(pause.LEAVE_TEXT)
	pause.visible = false
	for unit: Combatant in battle.sim.enemies + battle.sim.enemy_queue:
		unit.hp = 0
	battle.sim.enemy_queue.clear()
	battle.sim.outcome = BattleSim.Outcome.VICTORY
	battle._show_run_end(BattleSim.Outcome.VICTORY)

	var stats := (battle.get_node("%StatsLabel") as Label).text
	assert_str(stats).contains("Gold won:")
	var drops: PackedStringArray = RunScreen.drop_lines(RunSession.state)
	assert_bool(drops.is_empty()).override_failure_message("a won fight dropped nothing").is_false()
	for line in drops:
		assert_str(stats).contains(line)
	await await_idle_frame()
	await await_idle_frame()
	var rows: Control = battle.get_node("%EndScreen").get_node("Center/Panel/VBox")
	assert_float(rows.size.x).override_failure_message("a long drop line widens the panel off the screen").is_less_equal(look.width)
	# No weapon's line, however long its name and class, may widen the panel.
	for weapon: WeaponData in Content.registry.all_of(&"WeaponData"):
		(battle.get_node("%StatsLabel") as Label).text = "Weapon dropped: %s %s (%s)" % [
				weapon.display_name, WeaponText.stars(weapon), WeaponText.kind(weapon)]
		var panel: ResultPanel = battle.get_node("%EndScreen")
		panel.open(battle._hud, Color.GOLD, false, battle._tally, ResultPanel.Choice.RUN)
		await await_idle_frame()
		await await_idle_frame()
		assert_float(rows.size.x).override_failure_message("%s widens the panel" % weapon.display_name).is_less_equal(look.width)
	assert_array(battle._team_ids()).is_not_empty()
	assert_array(_shown_buttons(battle)).is_equal([look.continue_text, look.main_menu_text])
	assert_bool(_button(battle, "RestartButton").has_focus()).is_true()


## A won fight is saved the moment the sim decides it: leaving before the victory screen loses nothing.
func test_a_won_run_fight_is_saved_before_the_ending_plays(timeout := 36000000) -> void:  # tune-ok
	RunSession.start_demo(5)  # tune-ok
	var state := RunSession.state
	state.choose_node(state.available_nodes()[0].id)
	RunSession.save()  # as the map does before the fight
	var gold_before := state.gold
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	Engine.time_scale = TEST_TIME_SCALE
	assert_bool(await _wait_until(func() -> bool: return battle._choosing)).is_true()
	var target: Combatant = battle._selected_target
	for unit: Combatant in battle.sim.enemies:
		unit.hp = 1 if unit == target else 0  # tune-ok
	battle.sim.enemy_queue.clear()
	battle._confirm_selected()

	assert_bool(battle.sim.is_over()).is_true()
	assert_bool(battle.is_end_screen_visible()).is_false()
	var saved := RunState.from_dict(SaveStore.load_run(), Content.registry)
	assert_int(saved.nodes_cleared).is_equal(1)
	assert_bool(saved.is_open()).is_false()
	assert_int(state.last_fight_gold).is_greater(0)
	assert_int(saved.gold).is_equal(gold_before + state.last_fight_gold)
	var next := func(run: RunState) -> Array: return run.available_nodes().map(func(n: RunNode) -> int: return n.id)
	assert_array(next.call(saved)).is_not_empty().is_equal(next.call(state))

	assert_bool(await _wait_until(func() -> bool: return battle.is_end_screen_visible())).is_true()
	assert_str((battle.get_node("%StatsLabel") as Label).text) \
			.contains("Gold won: %d\nGold: %d" % [state.last_fight_gold, saved.gold])
	assert_int(state.gold).is_equal(saved.gold)  # paid once
	assert_int(state.nodes_cleared).is_equal(1)


## A lost fight ends the run, and its save goes the moment the sim decides it: leaving before the defeat screen must
## not leave a run to Continue.
func test_a_lost_run_fight_is_saved_before_the_ending_plays(timeout := 36000000) -> void:  # tune-ok
	RunSession.start_demo(5)  # tune-ok
	var state := RunSession.state
	state.choose_node(state.available_nodes()[0].id)
	RunSession.save()  # as the map does before the fight
	assert_bool(SaveStore.has_run()).is_true()
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = 1000000  # tune-ok
	battle.autoplay_time_scale = TEST_TIME_SCALE
	add_child(battle)
	auto_free(battle)
	for hero: Combatant in battle.sim.party:
		hero.hp = 1  # tune-ok
	for hero: Combatant in battle.sim.back_row:
		hero.hp = 0  # nobody to step in
	for unit: Combatant in battle.sim.enemies + battle.sim.enemy_queue:
		unit.max_hp = 10000000  # tune-ok
		unit.hp = unit.max_hp

	assert_bool(await _wait_until(func() -> bool: return battle.sim.is_over())).is_true()
	assert_int(battle.sim.outcome).is_equal(BattleSim.Outcome.DEFEAT)
	assert_bool(battle.is_end_screen_visible()).is_false()
	assert_bool(SaveStore.has_run()).override_failure_message("the lost run is still saved").is_false()
	assert_bool(state.over).is_true()
	assert_bool(state.is_open()).is_false()

	assert_bool(await _wait_until(func() -> bool: return battle.is_end_screen_visible())).is_true()
	assert_bool(SaveStore.has_run()).is_false()


## A run fight on the screen, waiting: `outcome` other than ONGOING decides and books it with no ending played.
func _run_fight(outcome: BattleSim.Outcome) -> Node3D:
	RunSession.start_demo(5)  # tune-ok
	RunSession.state.choose_node(RunSession.state.available_nodes()[0].id)
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	if outcome != BattleSim.Outcome.ONGOING:
		battle.sim.outcome = outcome
		battle._settle_if_decided()
	return battle


func test_the_pause_box_says_what_leaving_a_run_fight_keeps() -> void:
	var cases := [
		[BattleSim.Outcome.ONGOING, "Leave (run is saved)", "To the menu. Continue brings the run back; this fight starts over.",
				"Leave? Your run is saved; this fight starts over."],
		[BattleSim.Outcome.VICTORY, "Leave (run is saved)", "To the menu. Continue brings the run back; this fight is already won.",
				"Leave? This fight is won and saved."],
		[BattleSim.Outcome.DEFEAT, "Leave", "To the menu. This run is over.", "Leave? This run is over."],
	]
	for case: Array in cases:
		var battle := _run_fight(case[0])
		var pause: Control = battle._pause_menu
		pause.visible = true
		var leave: Button = pause.get_node("%GiveUpButton")
		leave.grab_focus()
		assert_str(leave.text).is_equal(case[1])
		assert_str(pause._explain.text).is_equal(case[2])
		leave.pressed.emit()
		assert_array(_texts_in(pause)).contains([case[3]])
		battle.free()
		RunSession.clear()


## A battle waiting for the player's first choice: the golden fight, or endless.
func _waiting_battle(golden: bool) -> Node3D:
	RunSetup.fixed_encounter = &"golden" if golden else &""
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	Engine.time_scale = TEST_TIME_SCALE
	assert_bool(await _wait_until(func() -> bool: return battle._choosing)).is_true()
	return battle


## The blow that wins the wave: the sim has decided it, the screen has yet to show it.
func _strike_the_last_blow(battle: Node3D) -> void:
	var target: Combatant = battle._selected_target
	for unit: Combatant in battle.sim.enemies:
		unit.hp = 1 if unit == target else 0  # tune-ok
	battle.sim.enemy_queue.clear()
	battle._confirm_selected()
	assert_int(battle.sim.outcome).is_equal(BattleSim.Outcome.VICTORY)
	assert_bool(battle.is_end_screen_visible()).is_false()


## Give up during the ending, then the outcomes the battle announces by the time its panel is up.
func _give_up_and_watch(battle: Node3D) -> Array:
	var finished := []
	battle.battle_finished.connect(func(outcome: int) -> void: finished.append(outcome))
	battle._open_pause()
	battle._give_up()
	assert_bool(await _wait_until(func() -> bool: return battle.is_end_screen_visible())).is_true()
	for i in 30:  # tune-ok
		await get_tree().process_frame
	return finished


func test_give_up_during_the_golden_win_keeps_the_win(timeout := 36000000) -> void:  # tune-ok
	var battle: Node3D = await _waiting_battle(true)
	battle.run.wave = battle.run.encounter.wave_count()  # the last wave
	_strike_the_last_blow(battle)
	var finished: Array = await _give_up_and_watch(battle)
	assert_str((battle.get_node("%ResultLabel") as Label).text).is_equal(ResultPanel.look().victory_title)
	assert_array(finished).is_equal([BattleSim.Outcome.VICTORY])
	assert_int(battle.run.waves_cleared).is_equal(1)
	assert_int(battle.run.enemies_defeated).is_equal(battle.sim.enemies.size())


func test_give_up_during_an_endless_kill_counts_the_cleared_wave(timeout := 36000000) -> void:  # tune-ok
	var battle: Node3D = await _waiting_battle(false)
	_strike_the_last_blow(battle)
	var finished: Array = await _give_up_and_watch(battle)
	assert_str((battle.get_node("%ResultLabel") as Label).text).is_equal(ResultPanel.look().gave_up_title)
	assert_int(finished.size()).is_equal(1)
	assert_int(battle.run.waves_cleared).is_equal(1)
	assert_int(battle.run.enemies_defeated).is_equal(battle.sim.enemies.size())
	assert_int(SaveStore.load_best().get("waves_cleared", 0)).is_equal(1)


func test_give_up_during_a_golden_defeat_shows_that_defeat(timeout := 36000000) -> void:  # tune-ok
	RunSetup.fixed_encounter = &"golden"
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = 1000000  # tune-ok
	battle.autoplay_time_scale = TEST_TIME_SCALE
	add_child(battle)
	auto_free(battle)
	for hero: Combatant in battle.sim.party:
		hero.hp = 1  # tune-ok
	assert_bool(await _wait_until(func() -> bool: return battle.sim.is_over())).is_true()
	assert_bool(battle.is_end_screen_visible()).is_false()
	var finished: Array = await _give_up_and_watch(battle)
	assert_str((battle.get_node("%ResultLabel") as Label).text).is_equal(ResultPanel.look().defeat_title)
	assert_array(finished).is_equal([BattleSim.Outcome.DEFEAT])


## Leaving a run's fight during the ending keeps the win, paid once.
func test_leaving_a_won_run_fight_during_the_ending_keeps_it(timeout := 36000000) -> void:  # tune-ok
	var runner := get_tree().current_scene
	var battle := _run_fight(BattleSim.Outcome.ONGOING)
	var state := RunSession.state
	var gold_before := state.gold
	Engine.time_scale = TEST_TIME_SCALE
	assert_bool(await _wait_until(func() -> bool: return battle._choosing)).is_true()
	battle.reparent(get_tree().root)
	get_tree().current_scene = battle  # leaving changes the scene; the test runner must stay
	_strike_the_last_blow(battle)
	var menu_scene: String = battle.MENU_SCENE  # the battle is gone once the menu is up
	battle._open_pause()
	battle._give_up()
	var left: bool = await _wait_until(func() -> bool:
		var now := get_tree().current_scene
		return now != null and now.scene_file_path == menu_scene)
	var landed := get_tree().current_scene
	get_tree().current_scene = runner
	if landed != null and landed != runner:
		landed.free()
	assert_bool(left).is_true()
	var saved := RunState.from_dict(SaveStore.load_run(), Content.registry)
	assert_int(saved.nodes_cleared).is_equal(1)
	assert_int(state.last_fight_gold).is_greater(0)
	assert_int(saved.gold).is_equal(gold_before + state.last_fight_gold)


func test_the_pause_box_says_what_giving_up_does_once_decided(timeout := 36000000) -> void:  # tune-ok
	var cases := [
		[true, true, BattleSim.Outcome.ONGOING, "End this battle now. It counts as lost.", "Give up this battle?"],
		[true, true, BattleSim.Outcome.VICTORY, "This fight is already won. Giving up changes nothing.",
				"Give up? This fight is already won."],
		[true, true, BattleSim.Outcome.DEFEAT, "This fight is already lost. Giving up changes nothing.",
				"Give up? This fight is already lost."],
		[false, false, BattleSim.Outcome.VICTORY, "This wave is won and counted. Giving up ends the battle here.",
				"Give up? This wave is already won."],
	]
	for case: Array in cases:
		var battle: Node3D = await _waiting_battle(case[0])
		if case[1]:
			battle.run.wave = battle.run.encounter.wave_count()
		battle.sim.outcome = case[2]
		var pause: Control = battle._pause_menu
		battle._open_pause()
		var give_up: Button = pause.get_node("%GiveUpButton")
		give_up.grab_focus()
		assert_str(give_up.text).is_equal("Give up")
		assert_str(pause._explain.text).is_equal(case[3])
		give_up.pressed.emit()
		assert_array(_texts_in(pause)).contains([case[4]])
		battle._close_pause()
		battle.free()


## Restart in the winning moment (or after a won wave) says what it throws away before it does it.
func test_restart_during_a_won_ending_asks_with_plain_words(timeout := 36000000) -> void:  # tune-ok
	var cases := [
		[true, "This fight is already won. Restarting throws the win away."],
		[false, "This wave is already won. Restarting goes back to wave 1."],
	]
	for case: Array in cases:
		var battle: Node3D = await _waiting_battle(case[0])
		if case[0]:
			battle.run.wave = battle.run.encounter.wave_count()
		_strike_the_last_blow(battle)
		var old_sim: BattleSim = battle.sim
		var pause: Control = battle._pause_menu
		battle._open_pause()
		var restart: Button = pause.get_node("%PauseRestartButton")
		restart.pressed.emit()
		assert_array(_texts_in(pause)).contains([case[1]])
		var no := get_viewport().gui_get_focus_owner() as Button
		assert_str(no.text).is_equal("No")
		no.pressed.emit()
		assert_object(battle.sim).is_same(old_sim)
		assert_bool(pause.visible).is_true()
		restart.pressed.emit()
		(pause.get_node("ChoiceBox") as ChoiceBox).buttons[1].pressed.emit()  # Yes
		assert_object(battle.sim).is_not_same(old_sim)
		assert_bool(pause.visible).is_false()
		assert_bool(get_tree().paused).is_false()
		battle.free()


## F9 after a decided run fight goes back to the map instead of fighting it twice.
func test_f9_after_a_decided_run_fight_goes_to_the_map() -> void:
	var runner := get_tree().current_scene
	AnimationMapStore.set_developer_mode(true)
	var battle := _run_fight(BattleSim.Outcome.VICTORY)
	battle.reparent(get_tree().root)
	get_tree().current_scene = battle  # the change of scene must not take the test runner with it
	_key(battle, KEY_F9)
	for i in 3:
		await get_tree().process_frame
	var landed := get_tree().current_scene
	var path: String = landed.scene_file_path if landed != null else ""
	get_tree().current_scene = runner
	if landed != null and landed != runner:
		landed.free()
	assert_str(path).is_equal(RunSession.MAP_SCENE)


## The first press while the lines come in shows the finished panel and chooses nothing; the next one answers.
func test_the_first_press_finishes_the_panel_and_the_next_one_answers(timeout := 36000000) -> void:  # tune-ok
	var battle: Node3D = await _ended_battle(true)
	var panel: ResultPanel = battle.get_node("%EndScreen")
	panel.close()
	panel.open(battle._hud, Color.GOLD, true, battle._tally, ResultPanel.Choice.LOST)
	Engine.time_scale = 1.0
	var clicks := [0]
	for connection in _button(battle, "RestartButton").pressed.get_connections():
		_button(battle, "RestartButton").pressed.disconnect(connection.callable)
	_button(battle, "RestartButton").pressed.connect(func() -> void: clicks[0] += 1)
	assert_bool(panel._tween.is_running()).is_true()
	_press(battle, &"ui_accept")
	assert_int(clicks[0]).is_equal(0)
	assert_float(_button(battle, "RestartButton").modulate.a).is_equal(1.0)
	assert_array(_texts_in(panel)).contains([ResultPanel.grouped(battle._tally.total_damage)])
	_press(battle, &"ui_accept")
	assert_int(clicks[0]).is_equal(1)


## A hero who still speaks when the panel opens stays readable: the subtitle box ends before the leaning sheet.
func test_the_subtitle_stands_beside_the_sheet_and_goes_back(timeout := 36000000) -> void:  # tune-ok
	var battle: Node3D = await _ended_battle(true)
	var panel: ResultPanel = battle.get_node("%EndScreen")
	var strip: SubtitleStrip = battle.get_node("HUD/Root/Subtitles")
	await get_tree().process_frame
	assert_float(strip._box.get_global_rect().end.x).is_less_equal(panel.size.x - panel._cover())
	assert_float(strip._box.get_global_rect().position.x).is_greater_equal(0.0)
	panel.close()
	assert_float(strip.offset_right).is_equal(0.0)


func test_every_hero_is_listed_highest_damage_first(timeout := 36000000) -> void:  # tune-ok
	var battle: Node3D = await _ended_battle(true)
	var panel: ResultPanel = battle.get_node("%EndScreen")
	var heroes: Array[Combatant] = battle._result_heroes()
	heroes[1].hp = 0
	panel.close()
	panel.open(battle._hud, Color.GOLD, false, battle._tally, ResultPanel.Choice.WON, heroes)
	var texts := _texts_in(panel)
	var dealt: Array = []
	for hero in heroes:
		assert_array(texts).contains([hero.display_name])
	for label: Label in panel.find_children("*", "Label", true, false):
		for hero in heroes:
			if label.text == hero.display_name:
				dealt.append(battle._tally.damage_of(hero))
	var sorted := dealt.duplicate()
	sorted.sort()
	sorted.reverse()
	assert_array(dealt).is_equal(sorted)
	assert_int(dealt.size()).is_equal(heroes.size())


## A loss drains the colour and takes the music away; Retry gives both back.
func test_retry_after_a_loss_brings_back_colour_and_music(timeout := 36000000) -> void:  # tune-ok
	var battle: Node3D = await _ended_battle(false)
	var style := UiStyle.get_style()
	assert_float(battle.lighting._grey).is_equal_approx(style.defeat_grey, 0.001)
	assert_float(battle._director.stand_back).is_equal_approx(style.defeat_back, 0.001)
	assert_bool(battle._hub.is_music_silenced()).is_true()
	battle._autoplay_left = 0
	_press(battle, &"ui_accept")
	assert_float(battle.lighting._grey).is_equal(0.0)
	assert_float(battle._director.stand_back).is_equal(0.0)
	assert_bool(battle._hub.is_music_silenced()).is_false()
	assert_float(battle.hud.modulate.a).is_equal(1.0)


func _key(battle: Node3D, keycode: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = down
		battle.get_viewport().push_input(event)


func _pad(battle: Node3D, button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		battle.get_viewport().push_input(event)


func test_the_reward_is_answered_with_keys_and_gamepad(timeout := 36000000) -> void:  # tune-ok
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	for gamepad: bool in [false, true]:
		battle._show_rewards()
		var cards: Array[Node] = battle._cards_box.get_children()
		await get_tree().process_frame
		assert_bool((cards[0] as Button).has_focus()).is_true()
		if gamepad:
			_pad(battle, JOY_BUTTON_DPAD_RIGHT)
		else:
			_key(battle, KEY_RIGHT)
		assert_bool((cards[1] as Button).has_focus()).is_true()
		var picked := [false]
		(cards[1] as Button).pressed.connect(func() -> void: picked[0] = true)
		if gamepad:
			_pad(battle, JOY_BUTTON_A)
		else:
			_key(battle, KEY_ENTER)
		assert_bool(picked[0]).is_true()
		assert_bool(battle.is_reward_visible()).is_false()


func test_who_steps_in_names_the_hero_whose_place_is_taken(timeout := 36000000) -> void:  # tune-ok
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	Engine.time_scale = TEST_TIME_SCALE
	assert_bool(await _wait_until(func() -> bool: return battle._choosing)).is_true()
	var actor: Combatant = battle.sim.current_actor()
	var fallen: Array = battle.sim.party.filter(func(u: Combatant) -> bool: return u != actor)
	assert_int(fallen.size()).is_greater_equal(2)
	var first: Combatant = fallen[0]
	var second: Combatant = fallen[1]
	first.hp = 0
	second.hp = 0
	battle._play(battle.sim.skip_turn())
	assert_bool(await _wait_until(func() -> bool: return battle.is_replacement_prompt_visible())).is_true()
	var question := "%s has fallen: who steps in?"
	assert_array(_texts_in(battle._replace_prompt)).contains([question % first.display_name])
	var back_hero: Combatant = battle.sim.back_row[0]
	var place: int = battle.sim.party.find(first)
	battle._answer_replacement(back_hero)
	assert_bool(await _wait_until(func() -> bool: return battle.sim.party[place] == back_hero)).is_true()


func test_who_steps_in_is_answered_with_keys_and_gamepad(timeout := 36000000) -> void:  # tune-ok
	for gamepad: bool in [false, true]:
		var battle: Node3D = load(BATTLE_SCENE).instantiate()
		add_child(battle)
		auto_free(battle)
		Engine.time_scale = TEST_TIME_SCALE
		assert_bool(await _wait_until(func() -> bool: return battle._choosing)).is_true()
		var actor: Combatant = battle.sim.current_actor()
		var fallen: Combatant = battle.sim.party.filter(func(u: Combatant) -> bool: return u != actor)[0]
		fallen.hp = 0
		battle._play(battle.sim.skip_turn())
		assert_bool(await _wait_until(func() -> bool: return battle.is_replacement_prompt_visible())).is_true()
		var back_hero: Combatant = battle.sim.back_row[0]
		if gamepad:
			_pad(battle, JOY_BUTTON_A)
		else:
			_key(battle, KEY_ENTER)
		assert_bool(battle.is_replacement_prompt_visible()).is_false()
		assert_bool(await _wait_until(func() -> bool: return not back_hero.in_back_row)).is_true()
		battle.queue_free()
		await get_tree().process_frame

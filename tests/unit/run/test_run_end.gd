extends GdUnitTestSuite
## How a run ends: its save is gone at once, the run-over screen says what happened and what the last boss
## dropped, and one press leads to the menu or to a new run.

const SAVE := "user://test_run_end_tmp.cfg"


class Spy extends RunOverScreen:
	var went := ""

	func _go(path: String) -> void:
		went = path


func before_test() -> void:
	SaveStore.path_override = SAVE
	RunSession.profile = MetaProfile.new()


func after_test() -> void:
	SaveStore.delete_run()
	SaveStore.delete_profile()
	DirAccess.remove_absolute(SAVE)
	SaveStore.path_override = ""
	RunSession.profile = null
	RunSession.args_override = PackedStringArray()
	RunSession.clear()


## A saved run whose boss fight has just been fought to `outcome`.
func _boss_fight(outcome: BattleSim.Outcome, bag_cap := -1) -> RunState:
	RunSession.start(&"short")
	var run := RunSession.state
	if bag_cap >= 0:
		run.bag.cap = bag_cap
	run.current_node = run.map.boss_node().id
	run._node_open = true
	var sim := run.start_battle()
	RunSession.save()
	assert_bool(SaveStore.has_run()).is_true()
	sim.outcome = outcome
	run.finish_battle(sim)
	return run


func _screen() -> Spy:
	var screen := Spy.new()
	add_child(screen)
	auto_free(screen)
	for i in 4:
		await get_tree().process_frame
	return screen


func _text(screen: Node, node_name: String) -> String:
	var label := screen.find_child(node_name, true, false) as Label
	return label.text if label != null else ""


func test_a_lost_run_is_not_offered_again_and_says_so() -> void:
	var run := _boss_fight(BattleSim.Outcome.DEFEAT)
	assert_bool(SaveStore.has_run()).is_false()
	assert_int(int(RunSession.profile.wins.get("short", 0))).is_equal(0)
	var screen := await _screen()
	assert_str(_text(screen, "Title")).is_equal("Run over")
	assert_object(screen.find_child("BossDrop", true, false)).is_null()
	assert_str(_text(screen, "Stops")).contains("0 of %d" % run.map.layers.size())


func test_a_won_run_records_the_win_once_and_shows_the_boss_drop() -> void:
	var run := _boss_fight(BattleSim.Outcome.VICTORY)
	assert_bool(SaveStore.has_run()).is_false()
	var screen := await _screen()
	assert_int(int(RunSession.profile.wins.get("short", 0))).is_equal(1)
	assert_str(_text(screen, "Title")).is_equal("Run complete")
	assert_str(_text(screen, "BossDrop")).contains("+%d gold" % run.last_fight_gold)
	assert_str(_text(screen, "BossDrop")).contains(run.last_weapon_drops[0].data.display_name)


func test_the_last_boss_drop_lost_to_a_full_bag_is_said() -> void:
	var run := _boss_fight(BattleSim.Outcome.VICTORY, 0)
	var text := _text(await _screen(), "BossDrop")
	assert_str(text).contains("bag full")
	assert_str(text).contains(run.last_lost_drops[0].data.display_name)


func _send(event: InputEvent) -> void:
	for down: bool in [true, false]:
		var sent := event.duplicate()
		sent.set("pressed", down)
		get_viewport().push_input(sent, true)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	_send(event)


func _pad(index: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	_send(event)


func _click(screen: Node, node_name: String) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = (screen.find_child(node_name, true, false) as Control).get_global_rect().get_center()
	event.global_position = event.position
	_send(event)


func test_one_press_leaves_for_a_new_run_or_the_menu() -> void:
	_boss_fight(BattleSim.Outcome.DEFEAT)
	var run := RunSession.state
	var screen := await _screen()
	var expect := func(path: String) -> void:
		assert_str(screen.went).is_equal(path)
		assert_object(RunSession.state).is_null()
		screen.went = ""
		RunSession.state = run
	_key(KEY_ENTER)  # New run holds the highlight
	expect.call(RunSession.DIFFICULTY_SCENE)
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	expect.call(RunSession.MENU_SCENE)
	_pad(JOY_BUTTON_DPAD_LEFT)
	_pad(JOY_BUTTON_A)
	expect.call(RunSession.DIFFICULTY_SCENE)
	_key(KEY_ESCAPE)  # the menu drops the run itself when it opens
	assert_str(screen.went).is_equal(RunSession.MENU_SCENE)
	screen.went = ""
	await get_tree().create_timer(1.0).timeout  # the buttons have popped in
	_click(screen, "MainMenu")
	expect.call(RunSession.MENU_SCENE)
	_click(screen, "NewRun")
	expect.call(RunSession.DIFFICULTY_SCENE)


## `--boss` (the picture option) books its fights and ends its run, but the player's saved run stays as it was.
func test_a_boss_picture_session_leaves_the_saved_run_alone() -> void:
	var path := SAVE.get_basename() + "_run.json"
	RunSession.start(&"short")
	RunSession.save()
	var saved := FileAccess.get_file_as_string(path)
	assert_str(saved).is_not_empty()
	RunSession.clear()
	RunSession.args_override = PackedStringArray(["--boss"])
	# a fight that does not end the run: the save is not written over
	RunSession.start(&"short")
	var run := RunSession.state
	run.choose_node(run.available_nodes()[0].id)
	var sim := run.start_battle()
	sim.outcome = BattleSim.Outcome.VICTORY
	run.finish_battle(sim, false)
	RunSession.save()
	assert_str(FileAccess.get_file_as_string(path)).is_equal(saved)
	# the boss fight ends the run: neither that moment nor the run-over screen deletes the save
	for outcome: BattleSim.Outcome in [BattleSim.Outcome.VICTORY, BattleSim.Outcome.DEFEAT]:
		run = _boss_fight(outcome)
		assert_bool(run.is_finished()).is_true()
		assert_str(FileAccess.get_file_as_string(path)).is_equal(saved)
		await _screen()
		assert_str(FileAccess.get_file_as_string(path)).is_equal(saved)

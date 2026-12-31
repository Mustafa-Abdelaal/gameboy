extends GdUnitTestSuite
## Leaving a battle while a move still plays: nothing that was waiting on it may run on and fail.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const TIMEOUT_MS := 30000  # tune-ok
const FRAMES_AFTER := 30  # tune-ok


func after_test() -> void:
	Engine.time_scale = 1.0
	RunSetup.squad.clear()
	RunSetup.back_row.clear()
	RunSetup.support.clear()


func test_leaving_in_the_middle_of_a_move_raises_no_error() -> void:
	RunSetup.squad.assign([Content.registry.character(&"welt"), Content.registry.character(&"archer")])
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while not battle._choosing and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	assert_bool(battle._choosing).is_true()
	battle._play(battle.sim.perform(battle._selected_skill, battle._selected_target))
	while battle._pending_hits == 0 and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	assert_int(battle._pending_hits).override_failure_message("no cue of the move was waiting").is_greater(0)
	var leave := func() -> void:
		remove_child(battle)  # what a change of scene does: out of the tree, freed later
		for i: int in FRAMES_AFTER:
			await get_tree().process_frame
	await assert_error(leave).is_success()
	battle.free()

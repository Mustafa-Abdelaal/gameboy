extends GdUnitTestSuite
## Every key the player can press in a battle makes a sound (buttons get theirs from the AudioHub).

const BATTLE_SCENE := "res://game/battle/battle.tscn"


func after_test() -> void:
	Engine.time_scale = 1.0


func _press(battle: Node3D, action: String) -> int:
	var before := AudioHub.play_count
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	battle._unhandled_input(event)
	return AudioHub.play_count - before


func test_keys_sound_when_they_work_and_when_they_do_not() -> void:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = 0
	battle.autoplay_time_scale = 60.0  # tune-ok
	add_child(battle)
	auto_free(battle)
	var deadline := Time.get_ticks_msec() + 30000  # tune-ok
	while not battle._choosing and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	assert_bool(battle._choosing).is_true()
	assert_int(_press(battle, "battle_action_1")).override_failure_message("picking an action is silent").is_equal(1)
	battle.sim.party[0].energy = 0
	battle.hud.set_card_energy(battle.sim.party[0], 0)
	assert_int(_press(battle, "battle_ult_0")).override_failure_message("an ultimate that is not ready is silent").is_equal(1)

extends GdUnitTestSuite
## A hero's whole turn with the gamepad alone, laid out as in Star Rail: X basic, Y light, RB heavy, LB
## signature, d-pad target, A cast, B back, Menu pause, and LT + X / Y / A / B for the front heroes'
## ultimates.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const TIMEOUT_MS := 30000  # tune-ok


func after_test() -> void:
	_trigger(0.0)
	get_tree().paused = false
	Engine.time_scale = 1.0


func _button(index: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _trigger(value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_TRIGGER_LEFT
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _wait_for_choice(battle: Node3D) -> void:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while not battle._choosing and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	assert_bool(battle._choosing).override_failure_message("the player never got a turn").is_true()


func _battle() -> Node3D:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	await _wait_for_choice(battle)
	return battle


func test_a_hero_turn_by_gamepad() -> void:
	var battle: Node3D = await _battle()
	var basic: MoveData = battle._selected_skill
	var first: Combatant = battle._selected_target
	_button(JOY_BUTTON_DPAD_RIGHT)
	assert_object(battle._selected_target).is_not_same(first)
	_button(JOY_BUTTON_DPAD_LEFT)
	assert_object(battle._selected_target).is_same(first)
	_button(JOY_BUTTON_Y)
	assert_int(battle._selected_skill.kind).is_equal(MoveData.Kind.LIGHT)
	_button(JOY_BUTTON_B)
	assert_object(battle._selected_skill).is_same(basic)
	for pair: Array in [[JOY_BUTTON_RIGHT_SHOULDER, MoveData.Kind.HEAVY], [JOY_BUTTON_LEFT_SHOULDER, MoveData.Kind.SIGNATURE]]:
		var move: MoveData = battle.sim.current_actor().move_of_kind(pair[1])
		if move == null or not battle.sim.can_use(move):
			continue
		_button(pair[0])
		assert_object(battle._selected_skill).is_same(move)
		_button(JOY_BUTTON_B)
	_button(JOY_BUTTON_START)
	assert_bool(battle.get_node("%PauseMenu").visible).is_true()
	await get_tree().process_frame
	_button(JOY_BUTTON_B)
	assert_bool(battle.get_node("%PauseMenu").visible).is_false()
	assert_bool(battle._choosing).is_true()
	var turn: int = battle.sim.turn_number
	_button(JOY_BUTTON_X)  # the picked basic again: cast
	assert_int(battle.sim.turn_number).is_greater(turn)
	await _wait_for_choice(battle)
	turn = battle.sim.turn_number
	_button(JOY_BUTTON_A)  # A casts too
	assert_int(battle.sim.turn_number).is_greater(turn)


func test_the_trigger_and_a_face_button_call_each_front_ultimate() -> void:
	var buttons: Array[JoyButton] = [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_A, JOY_BUTTON_B]
	var battle: Node3D = await _battle()
	var called := 0
	for unit: Combatant in battle.sim.party:
		if unit.in_back_row or battle.sim.ultimate_of(unit) == null or unit.is_locked(MoveData.Kind.ULTIMATE):
			continue
		await _wait_for_choice(battle)
		unit.energy = unit.max_energy
		battle.hud.set_card_energy(unit, unit.energy)
		var turn: int = battle.sim.turn_number
		_trigger(1.0)
		_button(buttons[unit.slot])
		_trigger(0.0)
		assert_object(battle._aiming).override_failure_message("LT + button %d" % unit.slot).is_same(unit)
		assert_int(battle.sim.turn_number).is_equal(turn)
		assert_bool(battle.get_node("%PauseMenu").visible).is_false()
		_button(JOY_BUTTON_B)  # back takes it back
		assert_object(battle._aiming).is_null()
		called += 1
	assert_int(called).is_greater(1)
	await _wait_for_choice(battle)
	var hero: Combatant = battle.sim.party[0]
	if battle.sim.ultimate_of(hero) != null:
		hero.energy = hero.max_energy
		battle.hud.set_card_energy(hero, hero.energy)
		_trigger(1.0)
		_button(buttons[hero.slot])
		_trigger(0.0)
		_button(JOY_BUTTON_A)  # and A releases it
		assert_int(hero.energy).is_less(hero.max_energy)

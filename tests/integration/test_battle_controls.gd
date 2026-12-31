extends GdUnitTestSuite
## Controls as in Honkai: Star Rail: pick the move, then the target, then use it.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const TIMEOUT_MS := 30000  # tune-ok


func after_test() -> void:
	Engine.time_scale = 1.0
	RunSetup.squad.clear()
	RunSetup.back_row.clear()
	RunSetup.support.clear()


func _battle() -> Node3D:
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	await _wait_for_choice(battle)
	return battle


func _wait_for_choice(battle: Node3D) -> void:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while not battle._choosing and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	assert_bool(battle._choosing).override_failure_message("the player never got a turn").is_true()


## Sends the event an input map entry holds, as the keyboard would.
func _key(battle: Node3D, code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	battle._unhandled_input(event)


## Kiana is the one run hero whose ultimate asks for a target; the default squad has her in the back row.
func _battle_with_a_picked_ultimate() -> Node3D:
	RunSetup.squad.assign([Content.registry.character(&"kiana"), Content.registry.character(&"welt")])
	return await _battle()


## Fills `unit`'s energy so its ultimate can be called.
func _ready_ult(battle: Node3D, unit: Combatant) -> void:
	unit.energy = unit.max_energy
	battle.hud.set_card_energy(unit, unit.energy)


func _front_hero_with_ult(battle: Node3D, needs_choice: bool) -> Combatant:
	for unit: Combatant in battle.sim.party:
		var ult: MoveData = battle.sim.ultimate_of(unit)
		if not unit.in_back_row and ult != null and ult.needs_target_choice() == needs_choice:
			return unit
	return null


func _number(unit: Combatant) -> Key:
	return (KEY_1 + unit.slot) as Key


func test_a_move_key_selects_and_the_same_key_again_uses_it() -> void:
	var battle: Node3D = await _battle()
	var turn: int = battle.sim.turn_number
	var basic: MoveData = battle._selected_skill
	assert_int(basic.kind).is_equal(MoveData.Kind.BASIC)
	assert_object(battle._selected_target).is_not_null()
	_key(battle, KEY_E)
	assert_int(battle._selected_skill.kind).is_equal(MoveData.Kind.LIGHT)
	assert_int(battle.sim.turn_number).is_equal(turn)
	_key(battle, KEY_ESCAPE)
	assert_object(battle._selected_skill).is_same(basic)
	_key(battle, KEY_E)
	_key(battle, KEY_E)
	assert_int(battle.sim.turn_number).is_greater(turn)


func test_picking_another_attack_changes_the_waiting_pose() -> void:
	RunSetup.squad.assign([Content.registry.character(&"welt"), Content.registry.character(&"archer")])
	var battle: Node3D = await _battle()
	var view: CombatantView = battle.views[battle.sim.current_actor().key]
	view.begin_ready()  # an enemy that went first may still have him flinching
	_key(battle, KEY_E)
	assert_str(view._anim.current_animation).is_equal("imported/Ani_Skill01toSkill02")
	_key(battle, KEY_ESCAPE)
	assert_str(view._anim.current_animation).is_equal("imported/Ani_Skill02toSkill01")


func test_a_and_d_move_the_target_across_the_screen_and_space_uses_the_move() -> void:
	var battle: Node3D = await _battle()
	var first: Combatant = battle._selected_target
	assert_int(battle.sim.valid_targets(battle._selected_skill).size()).is_greater(1)
	_key(battle, KEY_D)
	var second: Combatant = battle._selected_target
	assert_object(second).is_not_same(first)
	_key(battle, KEY_A)
	assert_object(battle._selected_target).is_same(first)
	var turn: int = battle.sim.turn_number
	_key(battle, KEY_SPACE)
	assert_int(battle.sim.turn_number).is_greater(turn)


func test_a_click_picks_a_target_and_a_second_click_uses_the_move() -> void:
	var battle: Node3D = await _battle()
	var first: Combatant = battle._selected_target
	var other: Combatant = battle.sim.valid_targets(battle._selected_skill).filter(
			func(u: Combatant) -> bool: return u != first)[0]
	var turn: int = battle.sim.turn_number
	battle._on_view_clicked(battle.views[other.key])
	assert_object(battle._selected_target).is_same(other)
	assert_int(battle.sim.turn_number).is_equal(turn)
	battle._on_view_clicked(battle.views[other.key])
	assert_int(battle.sim.turn_number).is_greater(turn)


func test_an_ally_move_lights_up_allies_and_starts_on_the_most_hurt() -> void:
	var battle: Node3D = await _battle()
	var heal: MoveData = battle.sim.current_actor().move_of_kind(MoveData.Kind.BASIC).duplicate()
	heal.pick = MoveData.Pick.ALLY
	var hurt: Combatant = battle.sim.party[1]
	hurt.hp = 1
	battle._selected_target = null
	battle._select_skill(heal)
	assert_object(battle._selected_target).is_same(hurt)
	assert_bool(battle._valid_now.all(func(u: Combatant) -> bool: return u.is_party())).is_true()
	_key(battle, KEY_D)
	assert_bool(battle._selected_target.is_party()).is_true()
	assert_object(battle._selected_target).is_not_same(hurt)


func test_an_ultimate_asks_for_its_target_and_can_be_taken_back() -> void:
	var battle: Node3D = await _battle_with_a_picked_ultimate()
	var hero := _front_hero_with_ult(battle, true)
	_ready_ult(battle, hero)
	_key(battle, _number(hero))
	assert_object(battle._aiming).is_same(hero)
	assert_int(hero.energy).is_equal(hero.max_energy)
	_key(battle, KEY_ESCAPE)
	assert_object(battle._aiming).is_null()
	assert_bool(battle.sim.has_queued_actions()).is_false()
	assert_int(hero.energy).is_equal(hero.max_energy)
	await _wait_for_choice(battle)
	assert_int(battle._selected_skill.kind).is_equal(MoveData.Kind.BASIC)


func test_the_numpad_calls_an_ultimate_and_space_fires_it_on_the_picked_target() -> void:
	var battle: Node3D = await _battle_with_a_picked_ultimate()
	var hero := _front_hero_with_ult(battle, true)
	_ready_ult(battle, hero)
	_key(battle, (KEY_KP_1 + hero.slot) as Key)
	assert_object(battle._aiming).is_same(hero)
	_key(battle, KEY_D)
	var picked: Combatant = battle._selected_target
	var before: int = picked.hp + picked.shield_pool()
	_key(battle, KEY_SPACE)
	assert_object(battle._aiming).is_null()
	assert_int(hero.energy).is_less(hero.max_energy)
	assert_int(picked.hp + picked.shield_pool()).is_less(before)


func test_an_ultimate_called_during_a_move_is_aimed_when_the_queue_reaches_it() -> void:
	var battle: Node3D = await _battle_with_a_picked_ultimate()
	var hero := _front_hero_with_ult(battle, true)
	_ready_ult(battle, hero)
	_key(battle, KEY_SPACE)  # the basic starts playing
	_ready_ult(battle, hero)
	_key(battle, _number(hero))
	assert_object(battle._aiming).is_null()
	assert_bool(battle.sim.has_queued_actions()).is_true()
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while battle._aiming == null and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	assert_object(battle._aiming).is_same(hero)

extends GdUnitTestSuite
## A hero whose moves are locked until he changes (Shirou before "Trace On"), in the real battle scene.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const TEST_TIME_SCALE := 60.0  # tune-ok
const TIMEOUT_MS := 60000  # tune-ok
const LIGHT := 1  # places in the action bar
const HEAVY := 2


func after_test() -> void:
	Engine.time_scale = 1.0
	RunSetup.squad = [] as Array[CharacterData]
	RunSetup.back_row = [] as Array[CharacterData]
	RunSetup.support = [] as Array[CharacterData]


func _battle(ids: Array, autoplay := 0) -> Node3D:
	var squad: Array[CharacterData] = []
	for id: String in ids:
		squad.append(Content.registry.character(StringName(id)))
	RunSetup.squad = squad
	RunSetup.back_row = [] as Array[CharacterData]
	RunSetup.support = [] as Array[CharacterData]
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = autoplay
	battle.autoplay_time_scale = TEST_TIME_SCALE
	add_child(battle)
	auto_free(battle)
	return battle


func _wait_until(condition: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await get_tree().process_frame
	return true


## Presses the key of the action button at `place`; returns how many sounds it made.
func _key(battle: Node3D, place: int) -> int:
	var event := InputEventKey.new()
	event.physical_keycode = OS.find_keycode_from_string(Content.registry.presentation().hud.action_hotkeys[place])
	event.pressed = true
	var before := AudioHub.play_count
	battle._unhandled_input(event)
	return AudioHub.play_count - before


func test_locked_before_the_change_and_open_after(timeout := 600000) -> void:  # tune-ok
	var battle := _battle(["shirou"])
	assert_bool(await _wait_until(func() -> bool: return battle._choosing)).is_true()
	var hero: Combatant = battle.sim.current_actor()
	hero.hp = 1000000  # tune-ok: this is about the buttons, he must not fall
	hero.max_hp = hero.hp
	var light: ActionButton = battle.hud._action_buttons[LIGHT]
	assert_bool(light.visible).is_true()
	assert_bool(light.locked).is_true()
	assert_bool(light.disabled).is_true()
	assert_str(light._name.text).is_equal("Locked")

	var selected: MoveData = battle._selected_skill
	await await_millis(200)  # tune-ok: past the sound's cooldown
	assert_int(_key(battle, LIGHT)).is_equal(1)  # the "not allowed" sound
	assert_object(battle._selected_skill).is_same(selected)
	assert_bool(battle._choosing).is_true()

	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	await await_millis(200)  # tune-ok
	var before := AudioHub.play_count
	light._gui_input(click)
	assert_int(AudioHub.play_count - before).is_equal(1)
	assert_bool(battle._choosing).is_true()

	_key(battle, HEAVY)  # pick Trace On
	_key(battle, HEAVY)  # use it
	assert_bool(await _wait_until(func() -> bool: return hero.transformed)).is_true()
	assert_bool(await _wait_until(func() -> bool: return battle._choosing and battle.sim.current_actor() == hero)).is_true()
	assert_bool(light.locked).is_false()
	assert_bool(light.disabled).is_false()
	var data := hero.data as CharacterData
	assert_object(light.skill).is_same(data.changed_light)
	assert_object((battle.hud._action_buttons[HEAVY] as ActionButton).skill).is_same(data.changed_heavy)
	_key(battle, LIGHT)
	assert_object(battle._selected_skill).is_same(data.changed_light)


func test_a_locked_ultimate_fills_but_is_never_ready() -> void:
	var battle := _battle(["shirou"])
	var hero: Combatant = battle.sim.party[0]
	hero.moves = hero.moves.filter(func(m: MoveData) -> bool: return m.kind != MoveData.Kind.ULTIMATE)
	battle.hud.set_card_energy(hero, hero.max_energy)
	hero.energy = hero.max_energy
	assert_bool(hero.is_locked(MoveData.Kind.ULTIMATE)).is_true()
	assert_bool(battle.hud.ult_ready(hero)).is_false()
	assert_bool(battle.sim.can_ultimate(hero)).is_false()
	var before := AudioHub.play_count
	(battle.hud._cards[hero.key] as HeroCard).pressed.emit()
	assert_int(AudioHub.play_count - before).is_equal(1)
	assert_array(battle._unaimed).is_empty()


func test_autoplay_with_the_new_heroes_runs_to_the_end(timeout := 36000000) -> void:  # tune-ok
	var battle := _battle(["shirou", "mash", "welt", "saber"], 1000000)  # tune-ok
	await assert_signal(battle).wait_until(600000).is_emitted("battle_finished", [any()])
	assert_bool(battle.is_end_screen_visible()).is_true()


func test_every_hero_opens_a_battle(timeout := 36000000) -> void:  # tune-ok
	var ids := Content.registry.ids_of(&"CharacterData").map(func(id: StringName) -> String: return String(id))
	for at in range(0, ids.size(), 4):  # tune-ok
		var battle := _battle(ids.slice(at, at + 4))  # tune-ok
		var opened: bool = await _wait_until(func() -> bool: return battle._choosing)
		assert_bool(opened).override_failure_message("no turn with %s" % [ids.slice(at, at + 4)]).is_true()
		assert_int(battle.hud.card_count()).is_equal(mini(4, ids.size() - at))  # tune-ok
		battle.free()

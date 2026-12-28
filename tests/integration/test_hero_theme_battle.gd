extends GdUnitTestSuite
## A changed hero's own music in the real battle scene: it starts with "Trace On", goes quiet while he is swapped
## out or down, carries on from the same place when he is back, and ends with the battle.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const THEME := &"theme_emiya"
const TEST_TIME_SCALE := 60.0  # tune-ok
const TIMEOUT_MS := 60000  # tune-ok
const HUGE_HP := 1000000  # tune-ok: nobody falls unless the test says so
const BASIC := 0  # places in the action bar
const HEAVY := 2

var _scene_before: Node


func before_test() -> void:
	_scene_before = get_tree().current_scene


func after_test() -> void:
	AudioHub.get_hub(get_tree()).clear_hero_themes(0.0)
	get_tree().current_scene = _scene_before
	Engine.time_scale = 1.0
	RunSetup.squad = [] as Array[CharacterData]
	RunSetup.back_row = [] as Array[CharacterData]


func _heroes(ids: Array) -> Array[CharacterData]:
	var out: Array[CharacterData] = []
	for id: String in ids:
		out.append(Content.registry.character(StringName(id)))
	return out


## The battle as the current scene, as in the game: that is how the hub hears the scene's music and the battle's end.
func _battle(front: Array, back: Array = []) -> Node3D:
	RunSetup.squad = _heroes(front)
	RunSetup.back_row = _heroes(back)
	RunSetup.support = [] as Array[CharacterData]
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = 0
	battle.autoplay_time_scale = TEST_TIME_SCALE
	get_tree().root.add_child(battle)
	get_tree().current_scene = battle
	auto_free(battle)
	return battle


func _wait_until(condition: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await get_tree().process_frame
	return true


func _turn_of(battle: Node3D, unit: Combatant) -> bool:
	return await _wait_until(func() -> bool: return battle._choosing and battle.sim.current_actor() == unit)


## Presses the action button's key twice: pick, then use.
func _use(battle: Node3D, place: int) -> void:
	for _i in 2:
		var event := InputEventKey.new()
		event.physical_keycode = OS.find_keycode_from_string(Content.registry.presentation().hud.action_hotkeys[place])
		event.pressed = true
		battle._unhandled_input(event)


func _keep_alive(units: Array[Combatant]) -> void:
	for unit in units:
		unit.max_hp = HUGE_HP
		unit.hp = HUGE_HP


func _base_db() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioHub.MUSIC_BASE_BUS))


func test_the_theme_follows_the_changed_hero(timeout := 600000) -> void:  # tune-ok
	var hub := AudioHub.get_hub(get_tree())
	var battle := _battle(["shirou"], ["saber"])
	assert_bool(await _wait_until(func() -> bool: return battle._choosing)).is_true()
	var shirou: Combatant = battle.sim.party[0]
	var saber: Combatant = battle.sim.back_row[0]
	_keep_alive(battle.sim.party + battle.sim.back_row + battle.sim.enemies)
	assert_object(hub._theme(THEME)).is_null()

	# Trace On: it starts, and takes the battle music's place.
	_use(battle, HEAVY)
	assert_bool(await _wait_until(func() -> bool: return hub._theme(THEME) != null)).is_true()
	var theme: AudioHub.HeroTheme = hub._theme(THEME)
	assert_bool(await _wait_until(func() -> bool: return theme.level >= 1.0)).is_true()
	assert_bool(theme.player.playing).is_true()
	assert_float(_base_db()).is_less(-60.0)  # tune-ok

	# Swapped out: quiet, keeping its place, and the battle music is back.
	assert_bool(await _turn_of(battle, shirou)).is_true()
	battle._do_swap(saber)
	assert_bool(await _wait_until(func() -> bool: return theme.player.stream_paused)).is_true()
	var at := theme.player.get_playback_position()
	assert_float(at).is_greater(0.0)
	assert_float(_base_db()).is_equal_approx(0.0, 0.01)

	# Swapped back in: it carries on from there.
	assert_bool(await _turn_of(battle, saber)).is_true()
	battle._do_swap(shirou)
	assert_bool(await _wait_until(func() -> bool: return theme.level >= 1.0)).is_true()
	assert_object(hub._theme(THEME)).is_same(theme)
	assert_bool(theme.player.stream_paused).is_false()
	assert_float(theme.player.get_playback_position()).is_greater_equal(at)

	# Knocked out: quiet again.
	assert_bool(await _turn_of(battle, shirou)).is_true()
	shirou.hp = 1
	_use(battle, BASIC)
	assert_bool(await _wait_until(func() -> bool: return battle.is_replacement_prompt_visible())).is_true()
	assert_bool(await _wait_until(func() -> bool: return theme.player.stream_paused)).is_true()
	at = theme.player.get_playback_position()
	battle._answer_replacement(saber)

	# Revived and back on the field: it carries on, and he is still changed, with no second Trace On.
	assert_bool(await _turn_of(battle, saber)).is_true()
	shirou.hp = HUGE_HP
	battle._do_swap(shirou)
	assert_bool(await _wait_until(func() -> bool: return theme.level >= 1.0)).is_true()
	assert_object(hub._theme(THEME)).is_same(theme)
	assert_float(theme.player.get_playback_position()).is_greater_equal(at)
	assert_bool(shirou.transformed).is_true()
	assert_int(battle._move_uses.get("%s/shirou_trace_on" % shirou.key, 0)).is_equal(1)

	# A new wave keeps it.
	battle._start_wave()
	assert_object(hub._theme(THEME)).is_same(theme)
	assert_bool(theme.wanted).is_true()

	# The battle ends: the theme goes and the normal music is heard.
	battle._give_up()
	assert_object(hub._theme(THEME)).is_null()
	assert_bool(await _wait_until(func() -> bool: return _base_db() > -0.01 and hub._leaving.is_empty())).is_true()
	assert_str(String(hub._music_key)).is_equal("battle_loop")
	assert_bool(hub._music[hub._active_music].playing).is_true()


func test_a_hero_without_a_theme_changes_nothing() -> void:
	var hub := AudioHub.get_hub(get_tree())
	var battle := _battle(["saber"])
	assert_bool(await _wait_until(func() -> bool: return battle._choosing)).is_true()
	var saber: Combatant = battle.sim.party[0]
	saber.transformed = true  # the worst case: even a changed hero
	battle._theme_on_field(saber, true)
	assert_array(hub._themes).is_empty()
	assert_float(_base_db()).is_equal_approx(0.0, 0.01)

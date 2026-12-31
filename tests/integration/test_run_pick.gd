extends GdUnitTestSuite
## The run's two first screens: the squad can be picked and the run started with keys only, the greyed
## Start cannot take the focus, and the length screen follows the highlighted entry.

const SAVE := "user://test_run_pick_tmp.cfg"

var _entered := 0


func before_test() -> void:
	SaveStore.path_override = SAVE
	SaveStore.delete_profile()
	RunSession.clear()
	RunSession.profile = null
	RunSession.pending_difficulty = &"short"
	_entered = 0


func after_test() -> void:
	RunSession.clear()
	SaveStore.delete_profile()
	RunSession.profile = null
	SaveStore.path_override = ""


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		get_viewport().push_input(event)
	await get_tree().process_frame


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _add(path: String) -> Node:
	var screen: Node = load(path).instantiate()
	add_child(screen)
	auto_free(screen)
	await get_tree().process_frame
	await get_tree().process_frame
	return screen


func test_keys_only_pick_and_start() -> void:
	var screen: RunSquadPickScreen = await _add(RunSession.SQUAD_SCENE)
	screen._enter = func() -> void: _entered += 1
	var heroes: Array[CharacterData] = screen._roster.heroes()
	assert_object(_focus()).is_same(screen._roster.tile(heroes[0].id))
	assert_int(screen._start.focus_mode).is_equal(Control.FOCUS_NONE)
	var size := Content.registry.run_config().starting_squad_size
	for i in size:
		if i > 0:
			await _key(KEY_RIGHT)
		await _key(KEY_SPACE)
	assert_int(screen._picked().size()).is_equal(size)
	assert_object(_focus()).is_same(screen._start)
	await _key(KEY_BACKSPACE)
	assert_int(screen._picked().size()).is_equal(size - 1)
	assert_bool(screen._start.disabled).is_true()
	screen._roster.focus_hero(heroes[size].id)
	await _key(KEY_SPACE)
	assert_object(_focus()).is_same(screen._start)
	await _key(KEY_SPACE)
	assert_int(_entered).is_equal(1)
	assert_int(RunSession.state.owned.size()).is_equal(size)


func test_keys_reach_every_part_and_keep_the_focus() -> void:
	var screen: RunSquadPickScreen = await _add(RunSession.SQUAD_SCENE)
	var seen := {}
	var walk := [KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_RIGHT, KEY_RIGHT, KEY_RIGHT, KEY_UP, KEY_UP, KEY_UP,
			KEY_UP, KEY_UP, KEY_LEFT, KEY_RIGHT, KEY_RIGHT, KEY_DOWN, KEY_LEFT, KEY_DOWN]
	for code: Key in walk:
		await _key(code)
		assert_bool(_focus() != null and screen.is_ancestor_of(_focus())).is_true()
		assert_object(_focus()).is_not_same(screen._start)
		seen[_focus()] = true
	assert_bool(seen.has(screen._places[0]) or seen.has(screen._places[1]) or seen.has(screen._places[2])).is_true()
	assert_bool(seen.has(screen._random_button)).is_true()


func test_random_fills_the_squad_and_stats_are_the_run_ones() -> void:
	var screen: RunSquadPickScreen = await _add(RunSession.SQUAD_SCENE)
	screen._random()
	assert_int(screen._picked().size()).is_equal(screen._size)
	assert_object(_focus()).is_same(screen._start)
	for hero: CharacterData in screen._roster.heroes():
		var row := Content.registry.run_config().row_for(hero.id)
		assert_int(screen._run_view(hero).max_hp).is_equal(row.max_hp)


func test_length_screen_previews_the_highlighted_length() -> void:
	var screen: RunDifficultyScreen = await _add(RunSession.DIFFICULTY_SCENE)
	assert_bool(screen._lock_row.visible).is_false()
	assert_int(screen._map._map.nodes.size()).is_equal(Content.registry.run_config().difficulty(&"short").node_count)
	await _key(KEY_DOWN)
	assert_str(_focus().name).is_equal("Pick_normal")
	assert_bool(screen._lock_row.visible).is_true()
	assert_int(screen._map._map.nodes.size()).is_equal(Content.registry.run_config().difficulty(&"normal").node_count)

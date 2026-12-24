extends "res://tests/integration/cue_battle_suite.gd"
## The set cue in the real battle scene: Alice's storybook stands around the enemies, its states play in their order,
## and the real arena is back exactly as it was, whatever breaks the move off.

const BOOK: Array[String] = ["-71 unfold", "-50 idle", "-13 cracks", "1>34 shatter"]
const PAGES: Array[String] = ["0 burst", "33>63 snow"]

var _before: Dictionary  # mesh of the arena -> was it visible before the move


## The attacker stays where it is: a dash would have to be the last cue of the opening.
func _use(battle: Node3D, which: String, cues: Array[TimelineCue]) -> void:
	super(battle, which, [])
	var tl: MoveTimeline = _skin.timelines[_move(battle, which).id]
	tl.cues.assign(tl.cues.filter(func(c: TimelineCue) -> bool: return c.kind != &"travel"))
	tl.cues.append_array(cues)
	assert_array(Array(tl.validate())).is_empty()


func _scenery(lines: Array[String], set_name: StringName) -> TimelineCue:
	var cue := _cue(&"set", int(lines[0].get_slice(" ", 0)), TimelineCue.Scope.MOVE, set_name)
	cue.path = PackedStringArray(lines)
	return cue


## A battle with the storybook and the pages in the ultimate. One mesh of the arena is hidden already.
func _book_battle() -> Node3D:
	var battle := _battle("ultimate", [_scenery(BOOK, &"storybook"), _scenery(PAGES, &"pages")])
	_arena(battle)[0].visible = false
	_before = {}
	for mesh in _arena(battle):
		_before[mesh] = mesh.visible
	assert_int(_before.values().count(true)).is_greater(0)
	return battle


func _arena(battle: Node3D) -> Array:
	var out: Array = battle._stage_root.find_children("*", "GeometryInstance3D", true, false)
	out.append(battle.get_node("Floor"))
	return out


func _shows(battle: Node3D) -> Array:
	return battle._cues.set_player._live


func _seen_of_arena(battle: Node3D) -> int:
	return _arena(battle).filter(func(mesh: GeometryInstance3D) -> bool: return mesh.visible).size()


func _arena_is_hidden(battle: Node3D) -> bool:
	return await _until(func() -> bool: return not _shows(battle).is_empty() and _seen_of_arena(battle) == 0)


func _check_arena_is_back(battle: Node3D) -> void:
	assert_array(_shows(battle)).is_empty()
	assert_int(battle._cues.set_player.get_child_count()).is_equal(0)
	for mesh: GeometryInstance3D in _before:
		assert_bool(mesh.visible).override_failure_message("%s was %s before" % [mesh.name, _before[mesh]]).is_equal(_before[mesh])


func test_the_states_play_in_order_around_the_enemies_and_the_arena_comes_back(timeout := 600000) -> void:
	var battle := _book_battle()
	var seen := {"storybook": [], "pages": [], "off": 0.0, "early": false}
	var middle := Vector3.ZERO
	for foe: Combatant in battle.sim.enemies:
		middle += battle.views[foe.key].home_position / battle.sim.enemies.size()
	var over := _fire(battle, "ultimate")
	await _until(func() -> bool:
		for show: StageSetPlayer.Show in _shows(battle):
			if show.line < 0:
				continue
			var state: StringName = show.path.states[show.line]
			var states: Array = seen["storybook" if &"unfold" in show.path.states else "pages"]
			if not state in states:
				states.append(state)
			seen.off = maxf(seen.off, show.node.global_position.distance_to(middle))
			if state == &"shatter" and battle._cues._first_blow < 0.0:
				seen.early = true
		return not over.is_empty())
	assert_bool(over.is_empty()).is_false()
	assert_array(seen.storybook).is_equal([&"unfold", &"idle", &"cracks", &"shatter"])
	assert_array(seen.pages).is_equal([&"burst", &"snow"])
	assert_float(seen.off).is_less(HOME)
	assert_bool(seen.early).is_false()
	_check_arena_is_back(battle)
	_check_settled(battle)


func test_a_skip_brings_the_arena_back_at_once(timeout := 600000) -> void:
	var battle := _book_battle()
	var over := _fire(battle, "ultimate")
	assert_bool(await _arena_is_hidden(battle)).is_true()
	battle._pace.skip()
	await get_tree().process_frame
	await get_tree().process_frame
	_check_arena_is_back(battle)
	assert_bool(await _is_over(over)).is_true()
	_check_arena_is_back(battle)
	_check_settled(battle)


func test_a_restart_builds_a_whole_arena_and_leaves_no_book(timeout := 600000) -> void:
	var battle := _book_battle()
	var whole := _before.values().count(true)
	_fire(battle, "ultimate")
	assert_bool(await _arena_is_hidden(battle)).is_true()
	battle.restart()
	for i in 5:
		await get_tree().process_frame
	assert_array(_shows(battle)).is_empty()
	assert_int(battle._cues.set_player.get_child_count()).is_equal(0)
	assert_int(_seen_of_arena(battle)).is_greater_equal(whole)
	_check_settled(battle)


func test_a_battle_that_is_closed_in_the_middle_takes_the_book_along(timeout := 600000) -> void:
	var battle := _book_battle()
	_fire(battle, "ultimate")
	assert_bool(await _arena_is_hidden(battle)).is_true()
	var book: Node = _shows(battle)[0].node
	battle.free()
	await get_tree().process_frame
	assert_bool(is_instance_valid(book)).is_false()


func test_fast_autoplay_and_a_missing_scene_leave_the_arena_alone(timeout := 600000) -> void:
	for fast: bool in [true, false]:
		var battle := _battle("ultimate", [_scenery(BOOK, &"storybook" if fast else &"nobody_made_this")])
		battle.fx.fast = fast
		var there := _seen_of_arena(battle)
		var least := [there]
		var over := _fire(battle, "ultimate")
		await _until(func() -> bool:
			least[0] = mini(least[0], _seen_of_arena(battle))
			return not over.is_empty())
		assert_bool(over.is_empty()).is_false()
		assert_int(least[0]).is_equal(there)
		_check_settled(battle)
		_skin.timelines = _kept
		battle.free()

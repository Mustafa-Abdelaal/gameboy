extends "res://tests/integration/cue_battle_suite.gd"
## The path, speed, hide, show, react and finisher cues in the real battle scene. Whatever happens in the middle
## of a move (a skip, a restart, a death, fast autoplay, the next move), every body ends at home, visible and
## on its feet, and the world runs at its own speed again.


func test_a_heavy_with_every_cue_plays_and_ends_at_home(timeout := 600000) -> void:
	var battle := _battle("heavy", _everything())
	var foe := _foe(battle)
	var over := _fire(battle)
	var seen := {"high": 0.0, "far": 0.0, "hidden": false, "held": false, "slow": false}
	var full: int = battle.sim.enemies[0].max_hp
	await _until(func() -> bool:
		seen.high = maxf(seen.high, foe.path_offset().y)
		seen.far = maxf(seen.far, Vector2(foe.path_offset().x, foe.path_offset().z).length())
		seen.hidden = seen.hidden or _hero(battle).is_cue_hidden()
		seen.held = seen.held or foe.is_reaction_held()
		seen.slow = seen.slow or battle._clock.is_punching()
		return not over.is_empty())
	assert_bool(over.is_empty()).is_false()
	assert_float(seen.high).is_greater(HIGH)
	assert_float(seen.far).is_greater(2.5)
	assert_bool(seen.hidden).is_true()
	assert_bool(seen.held).is_true()
	assert_bool(seen.slow).is_true()
	assert_int(battle.sim.enemies[0].hp).is_less(full)
	_check_settled(battle)


func test_two_moves_back_to_back_both_start_and_end_at_home(timeout := 600000) -> void:
	var battle := _battle("heavy", _everything())
	for i in 2:
		battle.sim.skill_points = 3
		_check_settled(battle)
		var over := _fire(battle)
		assert_bool(await _in_the_air(_foe(battle))).is_true()
		assert_bool(await _is_over(over)).is_true()
		_check_settled(battle)


## The first of two blows is the only one that comes (it killed the last enemy): the target's flight belongs to it, and
## the hero still blinks out and in at the planned second one and comes home.
func test_a_move_that_ends_early_still_ends_strongly_and_at_home(timeout := 600000) -> void:
	var battle := _battle("heavy", _everything())
	var move := _move(battle, "heavy")
	assert_int(move.hit_count()).is_greater(1)
	var foe := _foe(battle)
	var events: Array[BattleEvent] = battle.sim.perform(move, battle.sim.enemies[0]).filter(func(ev: BattleEvent) -> bool:
		return ev.type != BattleEvent.Type.DAMAGE_DEALT or ev.hit_index == 0)
	var over := []
	var run := func() -> void:
		await battle._play(events)
		over.append(true)
	run.call()
	var seen := {"high": 0.0, "hidden": false}
	await _until(func() -> bool:
		seen.high = maxf(seen.high, foe.path_offset().y)
		seen.hidden = seen.hidden or _hero(battle).is_cue_hidden()
		return not over.is_empty())
	assert_bool(over.is_empty()).is_false()
	assert_float(seen.high).is_greater(HIGH)
	assert_bool(seen.hidden).is_true()
	_check_settled(battle)


## The first blow kills, and the drawn body still lands before it falls.
func test_a_target_that_dies_lands_first(timeout := 600000) -> void:
	var first := TimelineCue.Scope.FIRST_HIT
	var battle := _battle("heavy", [_path(FLIGHT, 0, first), _cue(&"react", 0, first, &"launch"), _cue(&"react", 36, first, &"get_up")])
	var foe := _foe(battle)
	battle.sim.enemies[0].hp = 1
	_fire(battle)
	assert_bool(await _in_the_air(foe)).is_true()
	assert_bool(foe._defeated).is_false()
	assert_bool(await _until(func() -> bool: return foe._defeated)).is_true()
	assert_vector(foe.path_offset()).is_equal(Vector3.ZERO)
	assert_bool(foe.is_reaction_held()).is_false()


func test_a_restart_in_the_air_leaves_nothing_behind(timeout := 600000) -> void:
	var battle := _battle("heavy", _everything())
	_fire(battle)
	assert_bool(await _in_the_air(_foe(battle))).is_true()
	battle.restart()
	for i in 5:
		await get_tree().process_frame
	_check_settled(battle)


func test_skipping_an_ultimate_in_the_air_ends_at_home(timeout := 600000) -> void:
	var battle := _battle("ultimate", _everything())
	var over := _fire(battle, "ultimate")
	assert_bool(await _in_the_air(_foe(battle))).is_true()
	battle._pace.skip()
	assert_bool(await _is_over(over)).is_true()
	_check_settled(battle)


func test_an_ultimate_skipped_early_leaves_the_bodies_alone(timeout := 600000) -> void:
	var battle := _battle("ultimate", _everything())
	var over := _fire(battle, "ultimate")
	battle._pace.skip()
	var highest := [0.0]
	await _until(func() -> bool:
		highest[0] = maxf(highest[0], _foe(battle).path_offset().y)
		return not over.is_empty())
	assert_bool(over.is_empty()).is_false()
	assert_float(highest[0]).is_equal(0.0)
	_check_settled(battle)


func test_fast_autoplay_leaves_the_bodies_alone(timeout := 600000) -> void:
	var battle := _battle("heavy", _everything())
	battle.fx.fast = true
	var over := _fire(battle)
	var highest := [0.0]
	await _until(func() -> bool:
		highest[0] = maxf(highest[0], _foe(battle).path_offset().y)
		return not over.is_empty())
	assert_bool(over.is_empty()).is_false()
	assert_float(highest[0]).is_equal(0.0)
	_check_settled(battle)


## An area move: each blow sends its own target; the attacker, the one world and a MOVE cue are not doubled.
func test_several_targets_each_fly_and_the_attacker_only_once(timeout := 600000) -> void:
	RunSetup.fixed_encounter = &"five_enemies"
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	await get_tree().process_frame
	var hero: Combatant = battle.sim.party[0]
	var each := _path(FLIGHT, 0, TimelineCue.Scope.EACH_HIT)
	var own := _path(["10 up 1", "20 home"], 0, TimelineCue.Scope.EACH_HIT, ACTOR)
	_use(battle, "heavy", [each, own])
	var action := BattleEvent.new(BattleEvent.Type.ACTION_USED)
	action.source = hero
	action.move = _move(battle, "heavy")
	action.targets.assign(battle.sim.enemies.slice(0, 3))
	battle._cues.begin(action, _skin.timelines[action.move.id], &"")
	var paths_before: int = _hero(battle)._path_id
	for unit: Combatant in action.targets:
		var ev := BattleEvent.new(BattleEvent.Type.DAMAGE_DEALT)
		ev.source = hero
		ev.target = unit
		ev.move = action.move
		ev.amount = 1
		ev.value = unit.hp
		battle._cues.hit(ev)
	var all_up := func() -> bool: return range(3).all(func(i: int) -> bool: return _foe(battle, i).path_offset().y > HIGH)
	assert_bool(await _until(all_up)).is_true()
	assert_vector(_foe(battle, 3).path_offset()).is_equal(Vector3.ZERO)  # not a target
	assert_int(_hero(battle)._path_id).is_equal(paths_before + 1)
	await battle._drain_hits()
	battle._cues.settle_bodies()
	for i in 5:
		assert_vector(_foe(battle, i).path_offset()).is_equal(Vector3.ZERO)
	assert_vector(_hero(battle).path_offset()).is_equal(Vector3.ZERO)


## The speed cue slows the whole world, so everything stays on its frame, and never changes the sound's pitch.
func test_a_speed_cue_slows_the_world_and_ends_by_itself(timeout := 600000) -> void:
	var battle := _battle("heavy", [_slow(0.2, 6)])
	var over := _fire(battle)
	assert_bool(await _until(func() -> bool: return battle._clock.is_punching())).is_true()
	assert_float(battle._clock._punch).is_equal_approx(0.2, 0.001)
	assert_float(AudioServer.playback_speed_scale).is_equal_approx(1.0, 0.001)
	assert_bool(await _until(func() -> bool: return not battle._clock.is_punching())).is_true()
	assert_bool(await _is_over(over)).is_true()
	assert_float(battle._clock._punch).is_equal_approx(1.0, 0.001)


## The longest slow motion there is outlasts the blow: it must not reach into the next turn.
func test_a_slow_motion_ends_with_its_move(timeout := 600000) -> void:
	var battle := _battle("heavy", [_slow(0.5, _limits().speed_max_frames)])
	var over := _fire(battle)
	assert_bool(await _until(func() -> bool: return battle._clock.is_punching())).is_true()
	battle._cues.settle_bodies()  # the move is over here
	assert_bool(battle._clock.is_punching()).is_false()
	assert_float(battle._clock._punch).is_equal(1.0)
	assert_bool(await _is_over(over)).is_true()
	_check_settled(battle)


func test_forgetting_the_move_ends_its_slow_motion(timeout := 600000) -> void:
	var battle := _battle("heavy", [_slow(0.5, _limits().speed_max_frames)])
	_fire(battle)
	assert_bool(await _until(func() -> bool: return battle._clock.is_punching())).is_true()
	battle._cues.clear()
	assert_bool(battle._clock.is_punching()).is_false()
	assert_float(battle._cues._speed_left).is_equal(0.0)


## A kill starts its own slow motion while the cue's still runs: the end of the move leaves that one alone.
func test_a_kills_slow_motion_outlives_the_move(timeout := 600000) -> void:
	for forget: bool in [false, true]:
		var battle := _battle("heavy", [_slow(0.5, _limits().speed_max_frames)])
		_fire(battle)
		assert_bool(await _until(func() -> bool: return battle._clock.is_punching())).is_true()
		battle._clock.punch(0.3, 5.0)
		if forget:
			battle._cues.clear()
		else:
			battle._cues.settle_bodies()
		assert_bool(battle._clock.is_punching()).is_true()
		assert_float(battle._clock._punch).is_equal_approx(0.3, 0.001)
		assert_float(battle._cues._speed_left).is_equal(0.0)
		_skin.timelines = _kept
		battle.free()


func _limits() -> BodyCueConfig:
	return load("res://content/presentation/body_cues.tres")


## The name and HP bar would hang over an empty spot.
func test_the_name_tag_hides_and_comes_back_with_its_body(timeout := 600000) -> void:
	var battle := _battle("heavy", [_cue(&"hide", 2), _cue(&"show", 8)])
	var foe := _foe(battle)
	var tag: UnitStatus = battle.statuses[battle.sim.enemies[0].key]
	var over := _fire(battle)
	assert_bool(await _until(foe.is_cue_hidden)).is_true()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(tag.is_cue_hidden()).is_true()
	assert_bool(tag.visible).is_true()  # the stage's own switch is not touched
	assert_bool(await _until(func() -> bool: return not foe.is_cue_hidden())).is_true()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(tag.is_cue_hidden()).is_false()
	assert_bool(await _is_over(over)).is_true()


func test_the_name_tag_comes_back_after_a_skip_and_at_the_end(timeout := 600000) -> void:
	var battle := _battle("ultimate", [_cue(&"hide", 2), _cue(&"show", 60)])
	var foe := _foe(battle)
	var tag: UnitStatus = battle.statuses[battle.sim.enemies[0].key]
	var over := _fire(battle, "ultimate")
	assert_bool(await _until(tag.is_cue_hidden)).is_true()
	battle._pace.skip()
	assert_bool(await _is_over(over)).is_true()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(tag.is_cue_hidden()).is_false()
	foe.set_cue_hidden(true)
	assert_bool(await _until(tag.is_cue_hidden)).is_true()
	battle._cues.settle_bodies()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(tag.is_cue_hidden()).is_false()


# --- The white-gold flash -------------------------------------------------------

func _last_blow(battle: Node3D) -> BattleEvent:
	var ev := BattleEvent.new(BattleEvent.Type.DAMAGE_DEALT)
	ev.source = battle.sim.party[0]
	ev.target = battle.sim.enemies[0]
	ev.move = _move(battle, "ultimate")
	ev.amount = 1
	ev.value = 100
	ev.hit_index = ev.move.hit_count() - 1
	return ev


## The battle at the last blow of an ultimate, with this finisher (empty = no such cue).
func _at_the_last_blow(finisher: StringName) -> Node3D:
	var cues: Array[TimelineCue] = []
	if finisher != &"":
		cues.append(_cue(&"finisher", 0, LAST, finisher))
	var battle := _battle("ultimate", cues)
	battle._impact.stop()  # the warm-up
	battle._impact.set_process(false)
	FlashLimiter.reset_for_test()
	FlashLimiter.keep_room(true)
	var action := _last_blow(battle)
	action.targets.assign([battle.sim.enemies[0]])
	battle._cues.begin(action, _skin.timelines[action.move.id], &"")
	return battle


func _is_white(battle: Node3D) -> bool:
	var color: Color = battle.fx._flash_rect.color
	return color.a > 0.5 and color.r > 0.9


func test_the_white_gold_flash_replaces_the_drawing_only_when_chosen() -> void:
	for case: Array in [[&"white_gold", true, false], [&"impact", false, true], [&"", false, true]]:
		var battle := _at_the_last_blow(case[0])
		battle._impact_frame(_last_blow(battle))
		assert_bool(_is_white(battle)).override_failure_message("white, finisher '%s'" % case[0]).is_equal(case[1])
		assert_bool(battle._impact.is_showing()).override_failure_message("drawing, finisher '%s'" % case[0]).is_equal(case[2])
		battle._impact.stop()
		_skin.timelines = _kept
		battle.free()


func test_the_white_gold_flash_asks_the_flash_limiter() -> void:
	var battle := _at_the_last_blow(&"white_gold")
	assert_bool(FlashLimiter.begin(self, 0.0, true)).is_true()  # someone else's flash is on the screen
	battle._impact_frame(_last_blow(battle))
	assert_bool(_is_white(battle)).is_false()
	assert_bool(battle._impact.is_showing()).is_false()


func test_the_player_can_switch_the_white_gold_flash_off() -> void:
	var battle := _at_the_last_blow(&"white_gold")
	SaveStore.save_flashes(false)
	battle._impact_frame(_last_blow(battle))
	assert_bool(_is_white(battle)).is_false()
	SaveStore.save_flashes(true)


# --- One clip for the whole move, and a kill in the middle of it ------------------

## Alice's light (one enemy, 3 hits, one clip without saved hit times), her timeline changed by `change`.
func _alices_light(change: Callable, foes := 1) -> Node3D:
	var room := Content.registry.encounter(&"rehearsal")
	var before := room.enemies.duplicate()
	_undo.append(func() -> void: room.enemies = before)
	for i in foes - 1:
		room.enemies.append(before[0])
	RunSetup.rehearse_hero = &"alice"
	var battle: Node3D = auto_free(load(BATTLE_SCENE).instantiate())
	add_child(battle)
	_skin = battle.sim.party[0].skin
	_kept = _skin.timelines
	var tl: MoveTimeline = _skin.timeline_for(&"alice_light").duplicate(true)
	change.call(tl)
	assert_array(Array(tl.validate())).is_empty()
	_skin.timelines = _kept.duplicate()
	_skin.timelines[&"alice_light"] = tl
	Engine.time_scale = SPEED
	return battle


func _fire_light(battle: Node3D, events: Array[BattleEvent]) -> Array:
	var over := []
	var run := func() -> void:
		await battle._play(events)
		over.append(true)
	run.call()
	return over


func _light_events(battle: Node3D) -> Array[BattleEvent]:
	return battle.sim.perform(battle.sim.party[0].move_of_kind(MoveData.Kind.LIGHT), battle.sim.enemies[0])


## How often the hero's own light clip jumped back while the move played.
func _jumps_back(battle: Node3D) -> int:
	var hero := _hero(battle)
	var clip := _skin.move_clip(&"alice_light", 0)
	var seen := {"last": 0.0, "back": 0, "played": false}
	var over := _fire_light(battle, _light_events(battle))
	await _until(func() -> bool:
		var now := hero.clip_position(clip)
		if not is_inf(now):
			seen.played = true
			if now < seen.last:
				seen.back += 1
			seen.last = now
		return not over.is_empty())
	assert_bool(over.is_empty()).is_false()
	assert_bool(seen.played).is_true()
	return seen.back


## The timeline as it is shipped: hits 2 and 3 land while the one clip plays on.
func test_later_hits_do_not_restart_a_clip_that_holds_the_whole_move(timeout := 600000) -> void:
	var battle := _alices_light(func(_tl: MoveTimeline) -> void: pass)
	assert_bool(Content.registry.clip_marks(&"alice", _skin.move_clip(&"alice_light", 0)).is_empty()).is_true()
	assert_int(await _jumps_back(battle)).is_equal(0)


func test_without_the_flag_every_later_hit_starts_the_clip_again(timeout := 600000) -> void:
	var battle := _alices_light(func(tl: MoveTimeline) -> void: tl.one_clip = false)
	assert_int(await _jumps_back(battle)).is_equal(2)


## Hit 1 of 3 kills the first of two enemies while the hero is with it. The cuts that are left show on the other enemy,
## on time, while the hero is still out there; the first one falls meanwhile; the answer to the kill waits for the end.
func test_a_kill_in_the_middle_does_not_send_the_hero_home_first(timeout := 600000) -> void:
	var out: Array[String] = ["10 toward 3", "60 toward 3", "80 home"]
	var battle := _alices_light(func(tl: MoveTimeline) -> void: tl.cues.append(_path(out, -10, TimelineCue.Scope.MOVE, ACTOR)), 2)
	var answer := KillCallback.new()
	answer.killer = &"alice"
	answer.clip = _skin.move_clip(&"alice_basic", 0)
	var known := Content.registry.animation_interactions()
	known.kill_callbacks.append(answer)
	_undo.append(func() -> void: known.kill_callbacks.erase(answer))
	battle.sim.enemies[0].hp = 1
	var hero := _hero(battle)
	var events := _light_events(battle)
	var blows := events.filter(func(ev: BattleEvent) -> bool: return ev.type == BattleEvent.Type.DAMAGE_DEALT)
	assert_array(blows.map(func(ev: BattleEvent) -> int: return battle.sim.enemies.find(ev.target))).is_equal([0, 1, 1])
	var total := 0
	for ev: BattleEvent in blows:
		total += ev.amount
	var seen := {"first": -1.0, "last": -1.0, "away": 0.0, "fell_away": 0.0, "answer_away": -1.0}
	var over := _fire_light(battle, events)
	await _until(func() -> bool:
		var away := hero.path_offset().length()
		if seen.first < 0.0 and battle._move_total > 0:
			seen.first = battle._cues._t
		if seen.last < 0.0 and battle._move_total == total:
			seen.last = battle._cues._t
			seen.away = away
		if seen.fell_away == 0.0 and _foe(battle).is_defeated():
			seen.fell_away = away
		if seen.answer_away < 0.0 and not is_inf(hero.clip_position(answer.clip)):
			seen.answer_away = away
		return not over.is_empty())
	assert_bool(over.is_empty()).is_false()
	assert_float(seen.away).override_failure_message("the hero had left before the last number").is_greater(2.5)
	assert_float(seen.last - seen.first).is_less(1.0)  # two gaps of 7 frames, and the hit-stops
	assert_float(seen.fell_away).override_failure_message("the first enemy waited for the hero's way home").is_greater(2.5)
	assert_float(seen.answer_away).override_failure_message("the answer to the kill came in the middle of the move").is_equal(0.0)
	assert_bool(_foe(battle, 1).is_defeated()).is_false()
	assert_array(battle._late_kills).is_empty()
	_check_settled(battle)


func test_a_restart_after_a_kill_in_the_middle_leaves_nothing_behind(timeout := 600000) -> void:
	var out: Array[String] = ["10 toward 3", "60 toward 3", "80 home"]
	var battle := _alices_light(func(tl: MoveTimeline) -> void: tl.cues.append(_path(out, -10, TimelineCue.Scope.MOVE, ACTOR)), 2)
	battle.sim.enemies[0].hp = 1
	_fire_light(battle, _light_events(battle))
	assert_bool(await _until(func() -> bool: return _foe(battle).is_defeated())).is_true()
	battle.restart()
	for i in 5:
		await get_tree().process_frame
	assert_array(battle._late_kills).is_empty()
	_check_settled(battle)


## A move with a repeat look plays it from its second use in a battle on; a restart starts over, and a move
## without one plays the same every time.
func test_a_repeat_look_plays_from_the_second_use_until_a_restart(timeout := 600000) -> void:
	var battle := _battle("heavy", [])
	var move := _move(battle, "heavy")
	var first: MoveTimeline = _skin.timelines[move.id]
	var again := first.duplicate(true) as MoveTimeline
	var skin := _skin  # the clean-up runs after _skin is let go
	var kept := skin.repeat_timelines
	_undo.append(func() -> void: skin.repeat_timelines = kept)
	_skin.repeat_timelines = {move.id: again}
	for expected: MoveTimeline in [first, again, again]:
		battle.sim.skill_points = 3
		battle.sim.enemies[0].hp = battle.sim.enemies[0].max_hp
		var over := _fire(battle)
		await _until(func() -> bool: return battle._cues.active != null)
		assert_object(battle._cues.active).is_same(expected)
		assert_bool(await _is_over(over)).is_true()
		assert_object(battle._cues.timeline_for(battle._cues.action())).is_same(expected)
		battle._cues.clear()
	battle.restart()
	for i in 5:
		await get_tree().process_frame
	var fresh := _fire(battle)
	await _until(func() -> bool: return battle._cues.active != null)
	assert_object(battle._cues.active).is_same(first)
	assert_bool(await _is_over(fresh)).is_true()
	_skin.repeat_timelines = {}
	battle.sim.skill_points = 3
	battle.sim.enemies[0].hp = battle.sim.enemies[0].max_hp
	var plain := _fire(battle)
	await _until(func() -> bool: return battle._cues.active != null)
	assert_object(battle._cues.active).is_same(first)
	assert_bool(await _is_over(plain)).is_true()


## The shipped data: Alice's heavy tells the whole joke once, is the plain big bomb after that, and tells it again
## after a restart.
func test_alices_heavy_tells_the_joke_once_per_battle(timeout := 600000) -> void:
	RunSetup.rehearse_hero = &"alice"
	var battle: Node3D = auto_free(load(BATTLE_SCENE).instantiate())
	add_child(battle)
	Engine.time_scale = SPEED
	var skin: SkinData = battle.sim.party[0].skin
	var joke: MoveTimeline = skin.timeline_for(&"alice_heavy")
	var bomb: MoveTimeline = skin.timeline_for(&"alice_heavy", true)
	assert_object(bomb).is_not_same(joke)
	for expected: MoveTimeline in [joke, bomb, joke]:
		battle.sim.skill_points = 3
		battle.sim.enemies[0].hp = battle.sim.enemies[0].max_hp
		var over := _fire(battle)
		await _until(func() -> bool: return battle._cues.active != null)
		assert_object(battle._cues.active).is_same(expected)
		assert_bool(await _is_over(over)).is_true()
		battle._cues.clear()
		if expected == bomb:
			battle.restart()
			for i in 5:
				await get_tree().process_frame

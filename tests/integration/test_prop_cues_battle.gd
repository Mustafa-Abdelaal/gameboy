extends "res://tests/integration/cue_battle_suite.gd"
## The prop and face cues in the real battle scene: a flight lands on the blow, a held thing freezes with the hand,
## and nothing stays behind whatever breaks the move off.

const SPARK := &"alice_spark"  # as a shared scene: every hero finds <prop>.tscn
const THROW: Array[String] = ["-11.5 appear R_hand 0.03 0.12", "-7 fly low_arc 0.15", "0 burst on_target 0.15 0"]
## Still on the stage long after the blow.
const LONG: Array[String] = ["-11.5 appear R_hand 0.03 0.12", "0 fly high_arc 0.15", "40 hover above_target 0.2", "80 fade above_target 0.2"]
const NEAR := 0.12  # metres
const SAME := 0.01  # metres: one spot


## The ultimate is thrown from where the hero stands: a dash would have to be the last cue of the opening.
func _use(battle: Node3D, which: String, cues: Array[TimelineCue]) -> void:
	super(battle, which, [])
	var tl: MoveTimeline = _skin.timelines[_move(battle, which).id]
	if which == "ultimate":
		tl.cues.assign(tl.cues.filter(func(c: TimelineCue) -> bool: return c.kind != &"travel"))
	tl.cues.append_array(cues)
	assert_array(Array(tl.validate())).is_empty()


func _prop(lines: Array[String], prop := SPARK) -> TimelineCue:
	var cue := _cue(&"prop", int(float(lines[0].get_slice(" ", 0))), TimelineCue.Scope.MOVE, prop)
	cue.path = PackedStringArray(lines)
	return cue


func _things(battle: Node3D) -> Array:
	return battle._cues.prop_player._live


func _check_no_things(battle: Node3D) -> void:
	assert_array(_things(battle)).is_empty()
	assert_int(battle._cues.prop_player.get_child_count()).is_equal(0)
	assert_array(battle._cues.prop_player._skeletons).is_empty()


func _in_flight(battle: Node3D) -> bool:
	return await _until(func() -> bool: return _things(battle).any(func(p: PropPlayer.Prop) -> bool:
		return p.line >= 0 and p.path.verbs[p.line] == PropPath.FLY and p.share > 0.1))


## The spot on the chest that ready-made effects hit.
func _chest(battle: Node3D, view: CombatantView) -> Vector3:
	var share := (load(FxPicks.PATH) as FxPicks).chest_share
	return view.global_position + view.path_offset() + Vector3.UP * battle._cues._height_of(view) * share


## Where the ready-made effect `preset` sits on `target` (for one that flies: where it lands).
func _effect_spot(battle: Node3D, target: CombatantView, preset: StringName) -> Vector3:
	var entry := FxScheduleEntry.new()
	entry.preset = preset
	var schedule := FxSchedule.new()
	schedule.entries = [entry] as Array[FxScheduleEntry]
	var player: FxSchedulePlayer = battle._cues._new_schedule_player()
	player.play(schedule, _hero(battle), target, [target] as Array[Node3D], battle._camera, [] as Array[Node])
	var item: Dictionary = player._live[0]
	var spot: Vector3 = item["flight"]["to"] if item.has("flight") else (item["holder"] as Node3D).global_position
	player.stop()
	player.free()
	return spot


## Follows one throw to its end: where it was on each drawn frame, and whether the blow had landed by then.
func _follow(battle: Node3D, over: Array) -> Dictionary:
	var seen := {"lines": [], "early": false, "land": INF, "hand": INF, "last_flight": INF}
	await _until(func() -> bool:
		for p: PropPlayer.Prop in _things(battle):
			if p.line < 0:
				continue
			if not seen.lines.has(p.line):
				seen.lines.append(p.line)
				if p.line == 0:
					seen.hand = p.node.global_position.distance_to(battle._cues.prop_player._hand(p, p.config.right_hand_bones, p.config.right_finger_bones, p.size))
				if p.line == 2:
					seen.land = p.node.global_position.distance_to(_chest(battle, p.target))
					seen.early = battle._cues._stamps[0] < 0.0 and battle._cues._first_blow < 0.0
			if p.line == 1:
				seen.last_flight = 1.0 - p.share
		return not over.is_empty())
	return seen


func test_a_thrown_thing_leaves_the_hand_and_lands_on_the_blow(timeout := 600000) -> void:
	for which: String in ["heavy", "ultimate"]:  # an ultimate plays its blows in turn, on another clock
		var battle := _battle(which, [_prop(THROW)])
		var full: int = battle.sim.enemies[0].max_hp
		var smooth := [0]  # the first frames of a new battle are long ones: a line could fall between two of them
		await _until(func() -> bool:
			smooth[0] = smooth[0] + 1 if get_process_delta_time() < 0.05 * SPEED else 0
			return smooth[0] >= 20)
		var over := _fire(battle, which)
		var seen := await _follow(battle, over)
		assert_bool(over.is_empty()).is_false()
		assert_array(seen.lines).override_failure_message("%s played %s, contacts %s" % [which, seen.lines, battle._cues._contacts]).is_equal([0, 1, 2])
		assert_float(seen.hand).is_less(NEAR)
		assert_float(seen.land).override_failure_message("%s landed %s m off" % [which, seen.land]).is_less(NEAR)
		assert_float(seen.last_flight).override_failure_message("%s: %s of the flight was left" % [which, seen.last_flight]).is_less(0.35)
		assert_bool(seen.early).is_false()
		assert_int(battle.sim.enemies[0].hp).is_less(full)
		_check_no_things(battle)
		_check_settled(battle)
		_skin.timelines = _kept
		battle.free()


## One projectile, not two: the bolt of the move's effects starts with the star's flight and sits just behind it,
## without a head of its own.
func test_a_ready_made_projectile_rides_on_the_flying_thing(timeout := 600000) -> void:
	var effects := _cue(&"fx_schedule", -14, TimelineCue.Scope.MOVE, &"alice_basic")
	var battle := _battle("heavy", [effects, _prop(THROW)])
	var over := _fire(battle, "heavy")
	var config: PropCueConfig = battle.config.prop_cues
	var seen := {"frames": 0, "far": 0.0, "early": false, "body": false}
	var known := []
	await _until(func() -> bool:
		var bolts: Array = battle._cues.schedule_player._live.filter(func(i: Dictionary) -> bool: return i.has("flight"))
		# In a late frame the cues make the bolt before the star flies, and this look comes before the players' own
		# turn in that frame, which puts it on the star before anything is drawn. So a new bolt gets that turn first.
		if not bolts.is_empty() and not known.has(bolts[0]["holder"]):
			known.append(bolts[0]["holder"])
			battle._cues.schedule_player._process(0.0)
		for p: PropPlayer.Prop in _things(battle):
			if p.line == 0 and not bolts.is_empty() and p.clock.call() < p.path.frames[1] - 2.0:
				seen.early = true
			if p.line == 1 and not bolts.is_empty():
				seen.frames += 1
				seen.far = maxf(seen.far, (bolts[0]["holder"] as Node3D).global_position.distance_to(p.node.global_position))
				var fx := (bolts[0]["holder"] as Node3D).get_child(0) as SceneFx
				seen.body = fx.look.layers.any(func(l: SceneFxLayer) -> bool: return l.name in config.fx_body_layers)
		return not over.is_empty())
	assert_int(seen.frames).is_greater(0)
	assert_float(seen.far).is_less(config.fx_behind + SAME)
	assert_bool(seen.early).is_false()
	assert_bool(seen.body).is_false()


## The star, the small bolt and the hit burst meet in one spot, on a body of any height.
func test_a_flight_ends_where_the_ready_made_effects_hit(timeout := 600000) -> void:
	var battle := _battle("heavy", [])
	var player: PropPlayer = battle._cues.prop_player
	var foe := _foe(battle)
	var heights: Array[float] = []
	for tall: float in [1.0, 1.6]:
		foe._model.scale *= tall
		var spot := _effect_spot(battle, foe, &"hit_burst")
		heights.append(spot.y - foe.global_position.y)
		assert_float(spot.distance_to(_effect_spot(battle, foe, &"bolt_small"))).is_less(SAME)
		assert_float(spot.distance_to(_chest(battle, foe))).is_less(SAME)
		var now := [-0.001]  # the last moment of the flight, then the blow
		player.launch(load(PropCueConfig.scene_path(SPARK, &"")), PropPath.parse(PackedStringArray(THROW)),
				battle.config.prop_cues, func() -> float: return now[0], _hero(battle), foe)
		var star: PropPlayer.Prop = _things(battle).back()
		for frame: float in [-0.001, 0.0]:
			now[0] = frame
			player._advance(star, 0.0)
			assert_float(star.node.global_position.distance_to(spot)).override_failure_message(
					"height x%s, frame %s: the star is %s, the burst %s" % [tall, frame, star.node.global_position, spot]).is_less(SAME)
		player.stop()
	assert_float(heights[1]).is_equal_approx(heights[0] * 1.6, SAME)


func test_a_held_thing_freezes_with_the_hand_and_a_flying_one_goes_on(timeout := 600000) -> void:
	var battle := _battle("heavy", [_prop(["-11.5 appear R_hand 0.03 0.12", "20 held R_hand 0.1 0.2", "60 fade R_hand 0.2"]), _prop(LONG)])
	var over := _fire(battle)
	assert_bool(await _until(func() -> bool: return _things(battle).size() == 2 and _hero(battle)._frozen)).is_true()
	await get_tree().process_frame
	var held: PropPlayer.Prop = _things(battle)[0]
	var flying: PropPlayer.Prop = _things(battle)[1]
	var held_before := [held.size, held.turned, held.share]
	var flown := flying.share
	var frames := 0
	while _hero(battle)._frozen:
		assert_array([held.size, held.turned, held.share]).is_equal(held_before)
		if _hero(battle)._freeze_left < 0.02:
			break
		await get_tree().process_frame
		frames += 1
	assert_int(frames).is_greater(0)
	assert_float(flying.share).is_greater(flown)
	assert_bool(await _is_over(over)).is_true()
	_check_no_things(battle)


func test_nothing_stays_after_a_restart_in_flight(timeout := 600000) -> void:
	var battle := _battle("heavy", [_prop(THROW), _cue(&"face", -11, TimelineCue.Scope.MOVE, &"grin")])
	_fire(battle)
	assert_bool(await _in_flight(battle)).is_true()
	battle.restart()
	for i in 5:
		await get_tree().process_frame
	_check_no_things(battle)
	_check_settled(battle)


func test_nothing_stays_after_a_skip_in_flight(timeout := 600000) -> void:
	var battle := _battle("ultimate", [_prop(THROW)])
	var over := _fire(battle, "ultimate")
	assert_bool(await _in_flight(battle)).is_true()
	battle._pace.skip()
	await get_tree().process_frame
	await get_tree().process_frame
	_check_no_things(battle)
	assert_bool(await _is_over(over)).is_true()
	_check_settled(battle)


func test_nothing_stays_when_the_target_dies_in_flight(timeout := 600000) -> void:
	var battle := _battle("heavy", [_prop(LONG)])
	battle.sim.enemies[0].hp = 1
	var over := _fire(battle)
	assert_bool(await _in_flight(battle)).is_true()
	assert_bool(await _until(func() -> bool: return _foe(battle)._defeated)).is_true()
	assert_bool(await _is_over(over)).is_true()
	_check_no_things(battle)
	assert_int(battle._pending_hits).is_equal(0)


func test_a_thing_whose_target_is_gone_goes_too(timeout := 600000) -> void:
	var battle := _battle("heavy", [])
	var foe: CombatantView = load("res://game/battle/combatant_view.tscn").instantiate()
	battle.add_child(foe)
	var player: PropPlayer = battle._cues.prop_player
	player.launch(load(PropCueConfig.scene_path(SPARK, &"")), PropPath.parse(PackedStringArray(["0 appear R_hand 0.1"])),
			battle.config.prop_cues, func() -> float: return 1.0, _hero(battle), foe)
	assert_array(_things(battle)).has_size(1)
	foe.free()
	await get_tree().process_frame
	await get_tree().process_frame
	_check_no_things(battle)


func test_a_missing_scene_leaves_the_move_as_it_is(timeout := 600000) -> void:
	var battle := _battle("heavy", [_prop(THROW, &"nobody_made_this")])
	var full: int = battle.sim.enemies[0].max_hp
	var over := _fire(battle)
	assert_bool(await _is_over(over)).is_true()
	assert_int(battle.sim.enemies[0].hp).is_less(full)
	assert_int(battle._cues._warned.keys().filter(func(k: String) -> bool: return k.begins_with("prop ")).size()).is_equal(1)
	_check_no_things(battle)
	_check_settled(battle)


func test_fast_autoplay_shows_no_things(timeout := 600000) -> void:
	var battle := _battle("heavy", [_prop(THROW)])
	battle.fx.fast = true
	var over := _fire(battle)
	var most := [0]
	await _until(func() -> bool:
		most[0] = maxi(most[0], _things(battle).size())
		return not over.is_empty())
	assert_int(most[0]).is_equal(0)
	_check_settled(battle)


func test_every_verb_and_place_can_be_shown(timeout := 600000) -> void:
	var battle := _battle("heavy", [])
	var player: PropPlayer = battle._cues.prop_player
	var scene: PackedScene = load(PropCueConfig.scene_path(SPARK, &""))
	for place in PropPath.PLACES:
		for verb in PropPath.VERBS:
			var lines := ["-9 appear %s 0.1" % place, "0 %s %s 0.1 0.2" % [verb, place]]
			if verb == PropPath.FLY:
				lines = ["-9 appear %s 0.1" % place, "-4 fly high_arc 0.1", "4 fade %s 0.1" % place]
			var path := PropPath.parse(PackedStringArray(lines))
			assert_array(path.problems).is_empty()
			player.launch(scene, path, battle.config.prop_cues, func() -> float: return 0.5, _hero(battle), _foe(battle))
			var prop: PropPlayer.Prop = _things(battle).back()
			assert_bool(prop.node.global_transform.is_finite()).override_failure_message("%s %s" % [verb, place]).is_true()
			assert_bool(prop.node.visible).is_true()
	await get_tree().process_frame
	player.stop()
	_check_no_things(battle)


## A thing too big to hold: it grows out of the hands to the far side of the hero, and leaves slowly, then fast.
func test_a_big_thing_floats_beside_the_hero_and_drifts_off(timeout := 600000) -> void:
	var battle := _battle("heavy", [])
	var player: PropPlayer = battle._cues.prop_player
	var path := PropPath.parse(PackedStringArray(["-60 appear between_hands 0.1", "-50 grow beside_hero 0.1 2", "-30 fly drift_off 2", "0 burst on_target 2 0"]))
	assert_array(path.problems).is_empty()
	player.launch(load(PropCueConfig.scene_path(SPARK, &"")), path, battle.config.prop_cues, func() -> float: return 0.0, _hero(battle), _foe(battle))
	var prop: PropPlayer.Prop = _things(battle).back()
	var at := func(line: int, share: float) -> Vector3:
		prop.line = line
		prop.share = share
		return player._where(prop)
	prop.size = 2.0
	prop.from = player._spot(prop, &"between_hands", 0.1)
	assert_vector(at.call(1, 0.0)).is_equal_approx(prop.from, Vector3.ONE * SAME)
	var beside: Vector3 = at.call(1, 1.0)
	var home := _hero(battle).home_position
	var ahead := (_foe(battle).home_position - home).normalized()
	assert_float(absf((beside - home).dot(ahead))).is_less(NEAR)
	assert_float((beside - home).dot(ahead.cross(Vector3.UP))).is_less(-1.0)  # the attack cameras stand on the other side
	assert_float(beside.y - home.y).is_greater(1.0)
	prop.from = beside
	var way := _chest(battle, _foe(battle)).distance_to(beside)
	assert_float((at.call(2, 0.5) as Vector3).distance_to(beside)).is_less(way * 0.3)
	assert_vector(at.call(2, 1.0)).is_equal_approx(_chest(battle, _foe(battle)), Vector3.ONE * NEAR)
	player.stop()
	_check_no_things(battle)


## The look cue: the hero's head follows the camera or a thing, and nothing is left of it after the move or a skip.
func test_a_look_cue_finds_the_camera_and_lets_go(timeout := 600000) -> void:
	for skip: bool in [false, true]:
		var look := _cue(&"look", 0, LAST, TimelineCue.LOOK_AT_CAMERA, ACTOR)
		look.frames = 20
		var battle := _battle("heavy", [look])
		var head := _hero(battle)._head_look
		var over := _fire(battle)
		assert_bool(await _until(func() -> bool: return head.is_following())).is_true()
		assert_vector(battle._cues._seen_by(TimelineCue.LOOK_AT_CAMERA, null)).is_equal(battle.get_viewport().get_camera_3d().global_position)
		assert_that(battle._cues._seen_by(&"no_such_thing", null)).is_null()
		if skip:
			battle._pace.skip()
		assert_bool(await _is_over(over)).is_true()
		assert_bool(head.is_following()).is_false()
		_check_settled(battle)
		_skin.timelines = _kept
		battle.free()


## Alice's own face library, on her own body, in the battle.
func test_a_face_cue_holds_through_the_move_and_a_skip_or_the_end_lets_go(timeout := 600000) -> void:
	for skip: bool in [false, true]:
		RunSetup.rehearse_hero = &"alice"
		var battle: Node3D = load(BATTLE_SCENE).instantiate()
		add_child(battle)
		auto_free(battle)
		var move := TimelineCue.Scope.MOVE
		_use(battle, "ultimate", [_cue(&"face", -40, move, &"wide_smile"), _cue(&"face", -10, move, &"surprised")])
		Engine.time_scale = SPEED
		var face: FacePlayer = _hero(battle)._face
		var over := _fire(battle, "ultimate")
		assert_bool(await _until(func() -> bool: return face.current_expression() == &"delighted")).is_true()
		assert_bool(await _until(func() -> bool: return face.current_expression() == &"surprised")).is_true()
		if skip:
			battle._pace.skip()
			await get_tree().process_frame
			await get_tree().process_frame
			assert_bool(face._held).is_false()
		assert_bool(await _is_over(over)).is_true()
		assert_bool(face._held).is_false()
		assert_str(String(face.current_expression())).is_not_equal("surprised")
		_check_settled(battle)
		_skin.timelines = _kept
		battle.free()

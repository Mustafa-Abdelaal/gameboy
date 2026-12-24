extends "res://tests/integration/cue_battle_suite.gd"
## The impact, light, dim, gust and brace cues in the real battle scene. Whatever happens in the middle of a move (a
## skip, a restart, a death, fast autoplay), the stage, the cloth and the bodies are back to normal after it.

const FIRST := TimelineCue.Scope.FIRST_HIT
const DRAWING := 5  # frames
const TIMES: Array[String] = ["in 3", "hold 4", "out 20"]


func _impact_cue() -> TimelineCue:
	var cue := _cue(&"impact", 0, FIRST)
	cue.frames = DRAWING
	return cue


func _light_cue(kind: StringName, amount: float) -> TimelineCue:
	var cue := _cue(kind, 0, FIRST, &"crimson" if kind == &"light" else &"")
	cue.amount = amount
	cue.path = PackedStringArray(TIMES)
	return cue


func _gust(who := TARGET) -> TimelineCue:
	var cue := _cue(&"gust", 0, FIRST, &"away", who)
	cue.amount = 1.0
	cue.frames = 20
	return cue


func _stage() -> Array[TimelineCue]:
	return [_light_cue(&"light", 1.0), _light_cue(&"dim", 0.5), _gust(ACTOR), _gust(), _cue(&"react", 0, FIRST, &"brace")]


func _lamps(battle: Node3D) -> float:
	var most := 0.0
	for lamp in battle._cues.stage_player.get_children():
		if lamp is OmniLight3D and not lamp.is_queued_for_deletion():
			most = maxf(most, (lamp as OmniLight3D).light_energy)
	return most


func _is_lit(battle: Node3D) -> bool:
	return await _until(func() -> bool: return _lamps(battle) > 0.0 and battle.lighting._dim_arena > 0.0)


func _check_calm(battle: Node3D) -> void:
	assert_float(_lamps(battle)).is_equal(0.0)
	assert_float(battle.lighting._dim_arena).is_equal(0.0)
	assert_float(battle.lighting._dim_bodies).is_equal(0.0)
	for view: CombatantView in battle.views.values():
		assert_array(view._gusts).is_empty()
	assert_bool(battle._impact.is_showing()).is_false()
	_check_settled(battle)


## Plays the heavy to its end: how often the drawing came up, and on which hit's time the first one did.
func _drawings(battle: Node3D, over: Array) -> int:
	var count := [0]
	var was := [false]
	await _until(func() -> bool:
		var now: bool = battle._impact.is_showing()
		if now and not was[0]:
			count[0] += 1
		was[0] = now
		return not over.is_empty() or battle.sim.enemies[0].hp <= 0 and _foe(battle)._defeated and not now)
	return count[0]


func _calm_battle(which: String, cues: Array[TimelineCue]) -> Node3D:
	var battle := _battle(which, cues)
	battle._impact.stop()  # the warm-up
	FlashLimiter.reset_for_test()
	return battle


func test_the_drawing_shows_once_on_the_main_hit(timeout := 600000) -> void:
	var battle := _calm_battle("heavy", [_impact_cue()])
	var over := _fire(battle)
	assert_int(await _drawings(battle, over)).is_equal(1)
	assert_bool(await _is_over(over)).is_true()
	_check_calm(battle)


func test_a_kill_in_the_same_move_shows_no_second_drawing(timeout := 600000) -> void:
	var battle := _calm_battle("heavy", [_impact_cue()])
	battle.sim.enemies[0].hp = 1
	var over := _fire(battle)
	assert_int(await _drawings(battle, over)).is_equal(1)
	var kill := _last_event(battle)
	assert_bool(battle._wants_impact(kill)).is_false()


## A hit of the heavy that would earn a drawing by itself.
func _last_event(battle: Node3D) -> BattleEvent:
	var ev := BattleEvent.new(BattleEvent.Type.DAMAGE_DEALT)
	ev.source = battle.sim.party[0]
	ev.target = battle.sim.enemies[0]
	ev.move = _move(battle, "heavy")
	ev.is_crit = true
	ev.hit_index = ev.move.hit_count() - 1
	return ev


## Somebody else's flash is on the screen: the plain hit plays, and nothing waits for a drawing that never comes.
func test_a_refused_drawing_leaves_the_plain_hit(timeout := 600000) -> void:
	var battle := _calm_battle("heavy", [_impact_cue(), _light_cue(&"light", 1.0)])
	var full: int = battle.sim.enemies[0].max_hp
	assert_bool(FlashLimiter.begin(self, 600.0, true)).is_true()
	var over := _fire(battle)
	assert_bool(await _until(func() -> bool: return _lamps(battle) > 0.0)).is_true()
	assert_int(await _drawings(battle, over)).is_equal(0)
	assert_bool(await _is_over(over)).is_true()
	assert_int(battle.sim.enemies[0].hp).is_less(full)
	_check_calm(battle)


## The explosion and its light start on the first picture after the drawing.
func test_the_light_waits_for_the_drawing(timeout := 600000) -> void:
	var battle := _calm_battle("heavy", [_impact_cue(), _light_cue(&"light", 1.0)])
	var over := _fire(battle)
	var both := [false]
	var drawn := [false]
	assert_bool(await _until(func() -> bool:
		drawn[0] = drawn[0] or battle._impact.is_showing()
		both[0] = both[0] or (battle._impact.is_showing() and _lamps(battle) > 0.0)
		return _lamps(battle) > 0.0)).is_true()
	assert_bool(drawn[0]).is_true()
	assert_bool(both[0]).is_false()
	assert_bool(await _is_over(over)).is_true()
	_check_calm(battle)


## With the drawing on the last hit: the first hit's light comes at once, the last hit's light after the drawing.
func test_a_drawing_on_the_last_hit_holds_back_only_that_hit(timeout := 600000) -> void:
	for on_last: bool in [false, true]:
		var drawing := _impact_cue()
		drawing.scope = LAST
		var light := _light_cue(&"light", 1.0)
		light.scope = LAST if on_last else FIRST
		var battle := _calm_battle("heavy", [drawing, light])
		var over := _fire(battle)
		var seen := {"drawings": 0, "showing": false, "lit_first": false, "both": false}
		await _until(func() -> bool:
			var showing: bool = battle._impact.is_showing()
			var lit := _lamps(battle) > 0.0
			seen.drawings += 1 if showing and not seen.showing else 0
			seen.showing = showing
			seen.lit_first = seen.lit_first or (lit and seen.drawings == 0)
			seen.both = seen.both or (lit and showing)
			return not over.is_empty())
		assert_bool(over.is_empty()).is_false()
		assert_int(seen.drawings).is_equal(1)
		assert_bool(seen.lit_first).is_equal(not on_last)
		if on_last:
			assert_bool(seen.both).is_false()
		_check_calm(battle)
		_skin.timelines = _kept
		battle.queue_free()
		await get_tree().process_frame


func test_light_dim_gust_and_brace_play_and_go(timeout := 600000) -> void:
	var battle := _calm_battle("heavy", _stage())
	var over := _fire(battle)
	assert_bool(await _is_lit(battle)).is_true()
	assert_bool(_hero(battle)._gusts.is_empty() and _hero(battle)._cloth_sim != null).is_false()
	assert_bool(await _is_over(over)).is_true()
	_check_calm(battle)


func test_a_skip_puts_the_stage_back(timeout := 600000) -> void:
	var battle := _calm_battle("ultimate", _stage())
	var over := _fire(battle, "ultimate")
	assert_bool(await _is_lit(battle)).is_true()
	battle._pace.skip()
	assert_bool(await _until(func() -> bool: return _lamps(battle) == 0.0)).is_true()
	assert_bool(await _is_over(over)).is_true()
	_check_calm(battle)


func test_a_restart_puts_the_stage_back(timeout := 600000) -> void:
	var battle := _calm_battle("heavy", _stage())
	_fire(battle)
	assert_bool(await _is_lit(battle)).is_true()
	battle.restart()
	for i in 5:
		await get_tree().process_frame
	_check_calm(battle)


func test_a_restart_during_the_drawing(timeout := 600000) -> void:
	var battle := _calm_battle("heavy", _stage() + ([_impact_cue()] as Array[TimelineCue]))
	_fire(battle)
	assert_bool(await _until(func() -> bool: return battle._impact.is_showing())).is_true()
	battle.restart()
	for i in 5:
		await get_tree().process_frame
	_check_calm(battle)


func test_a_dying_target_leaves_a_calm_stage(timeout := 600000) -> void:
	var battle := _calm_battle("heavy", _stage())
	battle.sim.enemies[0].hp = 1
	_fire(battle)
	assert_bool(await _is_lit(battle)).is_true()
	assert_bool(await _until(func() -> bool: return _foe(battle)._defeated and _lamps(battle) == 0.0 and battle.lighting._dim_arena == 0.0)).is_true()
	assert_bool(await _until(func() -> bool: return _foe(battle)._brace == 0.0)).is_true()


func test_fast_autoplay_plays_none_of_them(timeout := 600000) -> void:
	var battle := _calm_battle("heavy", _stage() + ([_impact_cue()] as Array[TimelineCue]))
	battle.fx.fast = true
	var over := _fire(battle)
	var seen := [false]
	await _until(func() -> bool:
		seen[0] = seen[0] or _lamps(battle) > 0.0 or battle._impact.is_showing() or not _hero(battle)._gusts.is_empty()
		return not over.is_empty())
	assert_bool(over.is_empty()).is_false()
	assert_bool(seen[0]).is_false()
	_check_calm(battle)


## The fighters keep their own colours: only the weak lamp reaches them, and the arena's lamp never does.
func test_the_strong_lamp_does_not_touch_a_fighter(timeout := 600000) -> void:
	var battle := _calm_battle("heavy", [_light_cue(&"light", 1.0)])
	_fire(battle)
	assert_bool(await _until(func() -> bool: return _lamps(battle) > 0.0)).is_true()
	var strongest: OmniLight3D
	for lamp: OmniLight3D in battle._cues.stage_player.find_children("*", "OmniLight3D", true, false):
		if strongest == null or lamp.light_energy > strongest.light_energy:
			strongest = lamp
	for view: CombatantView in battle.views.values():
		for mesh in view.body_meshes():
			assert_int(mesh.layers & strongest.light_cull_mask).is_equal(0)


## Alice's own heavy as it is wired: one drawing, the enemy is thrown far away and comes home, and all is calm after it.
func test_alices_heavy_throws_the_enemy_far_and_home(timeout := 600000) -> void:
	RunSetup.rehearse_hero = &"alice"
	var battle: Node3D = auto_free(load(BATTLE_SCENE).instantiate())
	add_child(battle)
	Engine.time_scale = SPEED
	battle._impact.stop()
	FlashLimiter.reset_for_test()
	var seen := {"far": 0.0}
	var foe := _foe(battle)
	var watch := func() -> void: seen.far = maxf(seen.far, foe.path_offset().length())
	get_tree().process_frame.connect(watch)
	var over := _fire(battle)
	assert_int(await _drawings(battle, over)).is_equal(1)
	assert_bool(await _is_over(over)).is_true()
	get_tree().process_frame.disconnect(watch)
	assert_float(seen.far).is_between(15.0, 19.0)
	_check_calm(battle)


func test_wrong_stage_cues_are_reported() -> void:
	var good := MoveTimeline.new()
	good.cues = [_impact_cue(), _light_cue(&"light", 1.0), _light_cue(&"dim", 0.5), _gust()]
	assert_str("\n".join(good.validate())).not_contains("impact").not_contains("amount").not_contains("scope")
	var late := _impact_cue()
	late.frame = 4
	var nowhere := _gust()
	nowhere.name = &"sideways"
	var colourless := _light_cue(&"light", 1.0)
	colourless.name = &""
	var bad := MoveTimeline.new()
	bad.cues = [_impact_cue(), late, nowhere, colourless]
	var said := "\n".join(bad.validate())
	assert_str(said).contains("normal move's first or last hit").contains("2 impact cues").contains("away or toward or up").contains("the colour")

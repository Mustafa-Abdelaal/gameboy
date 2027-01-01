extends GdUnitTestSuite
## Hit reaction (B12): while a hit-stop holds the target it jitters along the blow, an imported
## model squashes and is knocked back, and everything returns exactly to rest. The real Welt view
## with a model, its clock driven by hand (auto_tick off). Tweens (squash, knockback) run on real
## frame time, so those checks wait for real frames and use loose limits.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const STEP := 1.0 / 60.0
## Test limits, not game numbers.
const SAME := 0.0001
const WAIT_LIMIT_MS := 8000
const WARM_UP_FRAMES := 10
const BLOW := Vector3(1, 0, 0)


func _make_view() -> CombatantView:
	var welt := load("res://content/characters/welt.tres") as CharacterData
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	view.setup(Combatant.from_character(welt, 0), load(CONFIG_PATH) as BattlePresentationConfig)
	auto_free(view)
	assert_object(view._model).is_not_null()
	return view


func _lib() -> FeedbackLibrary:
	return (load(CONFIG_PATH) as BattlePresentationConfig).feedback


func _hit(view: CombatantView, tier: int, frames: int) -> void:
	view.freeze_body(frames * STEP)
	view.react(_lib(), tier, BLOW, frames * STEP)


func _offset(view: CombatantView) -> Vector3:
	return view._reaction.position


## Ticks `n` frames; returns the offsets seen after each.
func _run(view: CombatantView, n: int) -> Array[Vector3]:
	var seen: Array[Vector3] = []
	for f in n:
		view.tick(STEP)
		await get_tree().process_frame
		seen.append(_offset(view))
	return seen


## True when no freeze holds the view and its squash and push-back tweens have finished.
func _settled(view: CombatantView) -> bool:
	return not view._frozen and view._react_tweens.all(func(t: Tween) -> bool: return not t.is_valid())


## Real frames (with the clock ticking) until `done` is true; returns the milliseconds it took.
func _until(view: CombatantView, done: Callable) -> int:
	var start := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - start < WAIT_LIMIT_MS:
		view.tick(STEP)
		await get_tree().process_frame
	return Time.get_ticks_msec() - start


func test_target_shakes_during_the_freeze_and_is_still_after() -> void:
	var view := _make_view()
	var attacker := _make_view()
	var frames := 12
	_hit(view, FeedbackLibrary.Tier.HEAVY, frames)
	var moved := 0
	var peak := 0.0
	for f in frames - 1:
		view.tick(STEP)
		attacker.tick(STEP)
		await get_tree().process_frame
		var off := _offset(view)
		# The squash and the push-back hold during the freeze; the jitter is what changes.
		var jitter := (off - view._knock).length()
		peak = maxf(peak, jitter)
		if jitter > SAME:
			moved += 1
		assert_vector(_offset(attacker)).is_equal(Vector3.ZERO)
	assert_int(moved).is_greater(frames / 2)
	assert_float(peak).is_less_equal(_lib().victim_shake(FeedbackLibrary.Tier.HEAVY) + SAME)
	view.tick(STEP)  # the frame the count runs out
	assert_vector(view._shake_offset).is_equal(Vector3.ZERO)
	assert_vector(_offset(view)).is_equal(view._knock)
	# The shake runs along the blow only.
	assert_float(absf(view._shake_dir.dot(BLOW))).is_equal_approx(1.0, 0.001)


func test_knockback_waits_for_the_freeze_then_reaches_the_distance_and_returns() -> void:
	var view := _make_view()
	var lib := _lib()
	var tier := FeedbackLibrary.Tier.HEAVY
	var frames := 20
	_hit(view, tier, frames)
	for f in frames - 2:
		view.tick(STEP)
		await get_tree().process_frame
		assert_vector(view._knock).is_equal(Vector3.ZERO)
	var reach := lib.knockback_metres(tier)
	var peak := [0.0]
	var track := func() -> bool:
		peak[0] = maxf(peak[0], view._knock.length())
		return view._knock.length() >= reach * 0.999 and not view._frozen
	await _until(view, track)
	assert_float(peak[0]).is_equal_approx(reach, 0.01)
	await _until(view, _settled.bind(view))
	assert_vector(_offset(view)).is_equal(Vector3.ZERO)
	assert_vector(view._reaction.scale).is_equal(Vector3.ONE)


func test_squash_is_full_in_the_freeze_and_gone_after_the_recover() -> void:
	var view := _make_view()
	var lib := _lib()
	var tier := FeedbackLibrary.Tier.HEAVY
	var model_rest := view._model.scale
	_hit(view, tier, 6)
	var full := lib.squash_amount(tier)
	await _run(view, 3)
	assert_float(view._reaction.scale.y).is_equal_approx(1.0 - full, 0.0001)
	assert_float(view._reaction.scale.x).is_equal_approx(1.0 + full * 0.5, 0.0001)
	await _until(view, _settled.bind(view))
	assert_vector(view._reaction.scale).is_equal(Vector3.ONE)
	assert_vector(view._model.scale).is_equal(model_rest)  # the model's own scale was never touched


func test_slow_time_stretches_the_knockback() -> void:
	var tier := FeedbackLibrary.Tier.LIGHT
	var reach := _lib().knockback_metres(tier)
	var fast := _make_view()
	var slow := _make_view()
	slow.set_time_factor(0.2)
	for i in WARM_UP_FRAMES:  # loading the models makes a few long frames: let them pass first
		await get_tree().process_frame
	_hit(fast, tier, 1)
	_hit(slow, tier, 1)
	fast.tick(STEP)  # the freezes end
	slow.tick(STEP)
	# Both run side by side, so they share every frame's real time: count the frames each needs.
	var fast_frames := 0
	var slow_frames := 0
	var guard := 0
	while slow_frames == 0 and guard < 2000:
		guard += 1
		await get_tree().process_frame
		if fast_frames == 0 and fast._knock.length() >= reach * 0.999:
			fast_frames = guard
		if slow._knock.length() >= reach * 0.999:
			slow_frames = guard
	var ratio := float(slow_frames) / float(maxi(fast_frames, 1))
	print("B12 knockback to the distance: %d frames normal, %d frames at 0.2 (x%.1f)" % [fast_frames, slow_frames, ratio])
	assert_int(fast_frames).is_greater(0)
	assert_float(ratio).is_between(3.5, 7.0)


func test_no_drift_after_three_hits_in_a_row() -> void:
	var view := _make_view()
	var rest_pos := view._model.position
	var rest_scale := view._model.scale
	var body_pos := view._body.position
	_hit(view, FeedbackLibrary.Tier.HEAVY, 6)
	await _run(view, 3)
	_hit(view, FeedbackLibrary.Tier.CRIT, 8)  # lands during the previous reaction
	await _run(view, 12)
	_hit(view, FeedbackLibrary.Tier.LIGHT, 3)
	await _run(view, 5)
	await _until(view, _settled.bind(view))
	assert_vector(_offset(view)).is_equal(Vector3.ZERO)
	assert_vector(view._reaction.scale).is_equal(Vector3.ONE)
	assert_vector(view._model.position).is_equal(rest_pos)
	assert_vector(view._model.scale).is_equal(rest_scale)
	assert_vector(view._body.position).is_equal(body_pos)


## The reaction plays beside the battle: react() answers at once (it is no coroutine, so a battle cannot wait on it),
## and the body travels, leans away from the blow and ends exactly at its place.
func test_a_heavy_blow_drives_the_body_off_and_ends_at_home_without_a_wait() -> void:
	var view := _make_view()
	view.position = Vector3(2, 0, 1)
	var tier := FeedbackLibrary.Tier.HEAVY
	view.freeze_body(3 * STEP)
	var answer: Variant = view.call(&"react", _lib(), tier, BLOW, 3 * STEP, 1.0)
	assert_that(answer).is_null()
	assert_bool(_settled(view)).is_false()  # it has the whole reaction still before it
	var far := [0.0, 0.0, 0.0]  # the furthest along the blow, the furthest past home, the most lean along the blow
	var watch := func() -> bool:
		var along := (view.global_transform.basis * view._knock).dot(BLOW)
		far[0] = maxf(far[0], along)
		far[1] = minf(far[1], along)
		far[2] = maxf(far[2], view._reaction.global_transform.basis.y.normalized().dot(BLOW))
		return _settled(view)
	await _until(view, watch)
	assert_float(far[0]).is_equal_approx(_lib().knockback_metres(tier), 0.01)
	assert_float(far[1]).is_less(0.0)  # the spring carried it past its place
	assert_float(far[2]).is_greater(sin(deg_to_rad(_lib().lean_degrees(tier))) * 0.8)
	assert_vector(_offset(view)).is_equal(Vector3.ZERO)
	assert_bool(view._reaction.transform.is_equal_approx(Transform3D.IDENTITY)).is_true()
	assert_vector(view.global_position).is_equal(Vector3(2, 0, 1))


func test_the_push_grows_with_the_weight_of_the_blow() -> void:
	var lib := _lib()
	var light := lib.knockback_metres(FeedbackLibrary.Tier.LIGHT)
	var heavy := lib.knockback_metres(FeedbackLibrary.Tier.HEAVY)
	var ultimate := lib.knockback_metres(FeedbackLibrary.Tier.ULTIMATE)
	assert_float(light * lib.blow_share(FeedbackLibrary.Tier.LIGHT, true, true)).is_less(light)
	assert_float(light).is_less(heavy)
	assert_float(heavy).is_less(ultimate)
	assert_float(ultimate).is_less(lib.knockback_metres(FeedbackLibrary.Tier.KILL))
	assert_float(lib.blow_share(FeedbackLibrary.Tier.HEAVY, false, false)).is_less(1.0)  # a blow with others after it
	assert_float(lib.blow_share(FeedbackLibrary.Tier.HEAVY, false, true)).is_equal(1.0)
	assert_float(lib.blow_share(FeedbackLibrary.Tier.KILL, true, false)).is_equal(1.0)


func test_the_slide_starts_fast_and_the_spring_swings_past_home_and_stops_there() -> void:
	var lib := _lib()
	assert_float(FeedbackLibrary.slide_share(0.0, lib.push_drag)).is_equal(0.0)
	assert_float(FeedbackLibrary.slide_share(0.25, lib.push_drag)).is_greater(0.5)
	assert_float(FeedbackLibrary.slide_share(1.0, lib.push_drag)).is_equal(1.0)
	assert_float(FeedbackLibrary.spring_back(0.0, lib.push_overshoot, lib.spring_swings)).is_equal(1.0)
	assert_float(FeedbackLibrary.spring_back(1.0 / lib.spring_swings, lib.push_overshoot, lib.spring_swings)).is_equal_approx(-lib.push_overshoot, 0.001)
	assert_float(absf(FeedbackLibrary.spring_back(0.999, lib.push_overshoot, lib.spring_swings))).is_less(0.02)
	assert_float(FeedbackLibrary.spring_back(1.0, lib.push_overshoot, lib.spring_swings)).is_equal(0.0)


## Blow after blow kicks the loose parts once each: the pushes replace each other, and the wind is calm at the end.
func test_a_blow_kicks_the_cloth_and_a_flurry_never_adds_up() -> void:
	var view := _make_view()
	assert_object(view._cloth_sim).is_not_null()
	var calm := view._cloth_sim.external_force
	for i in 4:
		_hit(view, FeedbackLibrary.Tier.HEAVY, 1)
	assert_int(view._gusts.size()).is_equal(1)
	var most := [0.0]
	var blown := func() -> bool:
		most[0] = maxf(most[0], (view._cloth_sim.external_force - calm).length())
		return view._gusts.is_empty() and most[0] > 0.0
	await _until(view, blown)
	assert_float(most[0]).is_between(0.1, _lib().cloth_kick(FeedbackLibrary.Tier.HEAVY) * 1.5)
	assert_vector(view._cloth_sim.external_force).is_equal_approx(calm, Vector3.ONE * SAME)


func test_the_attacker_goes_on_into_the_blow_and_settles_at_home() -> void:
	var view := _make_view()
	var tier := FeedbackLibrary.Tier.HEAVY
	assert_that(view.call(&"follow_through", _lib(), tier, BLOW, 1.0)).is_null()
	# Stepped by hand: on a busy PC one long frame jumps over the furthest point, which lasts a single frame.
	view._follow_tween.pause()
	var far := 0.0
	while view._follow_tween.custom_step(STEP):
		far = maxf(far, (view.global_transform.basis * view._follow).dot(BLOW))
	assert_float(far).is_equal_approx(_lib().follow_through(tier), 0.01)
	assert_vector(_offset(view)).is_equal(Vector3.ZERO)


func _puffs(tier: int, strength: float, has_ring := false) -> int:
	var view := _make_view()
	var player: EffectsPlayer = auto_free(EffectsPlayer.new())
	add_child(player)
	view.fx = player
	view.react(_lib(), tier, BLOW, 0.0, strength, false, has_ring)
	var seen := [0]
	player.child_entered_tree.connect(func(child: Node) -> void: seen[0] += 1 if child is SceneFx else 0)
	await _until(view, _settled.bind(view))
	return seen[0]


func test_dust_rises_under_a_heavy_slide_only() -> void:
	assert_int(await _puffs(FeedbackLibrary.Tier.LIGHT, 1.0)).is_equal(0)
	assert_int(await _puffs(FeedbackLibrary.Tier.HEAVY, 1.0)).is_equal(2)  # where it stood and on its way
	assert_int(await _puffs(FeedbackLibrary.Tier.HEAVY, 0.5)).is_equal(0)  # a blow with others after it


func test_a_move_with_its_own_ring_raises_dust_without_a_second_one() -> void:
	var tier := FeedbackLibrary.Tier.ULTIMATE
	assert_float(_lib().ring_size(tier)).is_greater(0.0)
	assert_int(await _puffs(tier, 1.0, true)).is_equal(await _puffs(tier, 1.0) - 1)


## The cue of `kind` at the first hit of a move, done to the enemy.
func _cue(tl: MoveTimeline, kind: StringName) -> TimelineCue:
	for cue in tl.cues:
		if cue.kind == kind and cue.scope == TimelineCue.Scope.FIRST_HIT:
			return cue
	return null


## Archer's heavy: its hit-stop and the flight of the enemy start on one frame, the hit-stop first. The blow then adds
## only its small share on top of the flight.
func test_a_blow_takes_its_small_share_when_the_flight_starts_right_after_it() -> void:
	var tl := load("res://content/presentation/timelines/archer_heavy.tres") as MoveTimeline
	var stop := _cue(tl, &"hitstop")
	var flight := _cue(tl, &"path")
	assert_int(tl.cues.find(stop)).is_less(tl.cues.find(flight))
	assert_int(stop.frame).is_equal(flight.frame)
	var view := _make_view()
	var lib := _lib()
	var tier := FeedbackLibrary.Tier.HEAVY
	_hit(view, tier, 3)
	view.follow_path(BodyPath.parse(flight.path), -BLOW, tl.fps)
	var most := [0.0, 0.0]
	var watch := func() -> bool:
		most[0] = maxf(most[0], view._knock.length())
		most[1] = maxf(most[1], view._tilt.length())
		return _settled(view)
	await _until(view, watch)
	assert_float(most[0]).is_equal_approx(lib.knockback_metres(tier) * lib.on_path_share, 0.01)
	assert_float(most[1]).is_less_equal(deg_to_rad(lib.lean_degrees(tier)) * lib.on_path_share + SAME)
	assert_vector(view._knock).is_equal(Vector3.ZERO)
	view.end_body_cues()
	assert_vector(_offset(view)).is_equal(Vector3.ZERO)


## A blow that kills leaves the body where it was pushed, whatever tier the move names; the name "kill" alone does not.
func test_only_a_blow_that_kills_leaves_the_body_where_it_was_pushed() -> void:
	var lib := _lib()
	var heavy := FeedbackLibrary.Tier.HEAVY
	var dead := _make_view()
	dead.react(lib, heavy, BLOW, 0.0, 1.0, true)
	await _until(dead, _settled.bind(dead))
	assert_float(dead._knock.length()).is_equal_approx(lib.knockback_metres(heavy), 0.001)
	var alive := _make_view()
	alive.react(lib, FeedbackLibrary.Tier.KILL, BLOW, 0.0)
	await _until(alive, _settled.bind(alive))
	assert_vector(alive._knock).is_equal(Vector3.ZERO)


## A view with its shadow, turned and standing away from the middle, and a shield's mark at its feet.
func _make_shadowed_view() -> CombatantView:
	var view := _make_view()
	view.position = Vector3(2, 0, 1)
	view.rotation.y = 0.7
	var player: EffectsPlayer = auto_free(EffectsPlayer.new())
	player._vfx = view._config.vfx
	player.add_blob_shadow(view)
	var mark := MeshInstance3D.new()
	mark.set_meta(&"mark", true)
	view.add_child(mark)
	return view


## How far the worst of the floor parts lies from the point on the floor under the body.
func _floor_gap(view: CombatantView) -> float:
	var feet := view._reaction.global_position - view.global_transform.basis * (view._shake_offset + view._follow)
	var gap := 0.0
	var parts: Array = [view._blob_shadow(), view._ring]
	parts.append_array(view.get_children().filter(func(c: Node) -> bool: return c.has_meta(&"mark")))
	assert_int(parts.size()).is_equal(3)
	for part: Node3D in parts:
		gap = maxf(gap, Vector2(part.global_position.x - feet.x, part.global_position.z - feet.z).length())
	return gap


func test_the_shadow_and_the_rings_slide_with_the_body_and_come_home() -> void:
	var view := _make_shadowed_view()
	var lib := _lib()
	var shadow := view._blob_shadow()
	var home := shadow.position
	var seen := [0.0, 0.0]  # the widest gap, the furthest push
	var watch := func() -> bool:
		seen[0] = maxf(seen[0], _floor_gap(view))
		seen[1] = maxf(seen[1], Vector2(shadow.position.x, shadow.position.z).length())
		return _settled(view)
	view.react(lib, FeedbackLibrary.Tier.HEAVY, BLOW, 0.0)
	await _until(view, func() -> bool: return watch.call() or seen[1] > lib.knockback_metres(FeedbackLibrary.Tier.HEAVY) * 0.5)
	view.react(lib, FeedbackLibrary.Tier.CRIT, BLOW, 0.0)  # a new blow in the middle of the push
	await _until(view, watch)
	assert_float(seen[0]).is_less(SAME)
	assert_float(seen[1]).is_greater(lib.knockback_metres(FeedbackLibrary.Tier.HEAVY) * 0.5)
	assert_vector(shadow.position).is_equal(home)
	assert_vector(shadow.scale).is_equal(Vector3.ONE)  # only height makes it smaller
	assert_vector(view._ring.position * Vector3(1, 0, 1)).is_equal(Vector3.ZERO)


func test_the_shadow_stays_with_a_killed_body_until_it_is_restored() -> void:
	var view := _make_shadowed_view()
	var home := view._blob_shadow().position
	view.react(_lib(), FeedbackLibrary.Tier.KILL, BLOW, 0.0, 1.0, true)
	await _until(view, _settled.bind(view))
	assert_float(view._knock.length()).is_greater(0.5)
	assert_float(_floor_gap(view)).is_less(SAME)
	assert_vector(view._blob_shadow().position).is_not_equal(home)
	view.restore_body()
	assert_vector(view._blob_shadow().position).is_equal(home)
	view.react(_lib(), FeedbackLibrary.Tier.KILL, BLOW, 0.0, 1.0, true)
	await _until(view, _settled.bind(view))
	view.place(Vector3.ZERO, Vector3.FORWARD)
	assert_vector(view._blob_shadow().position).is_equal(home)
	assert_float(_floor_gap(view)).is_less(SAME)


func test_feedback_library_reaction_numbers_are_valid() -> void:
	assert_array(_lib().validate()).is_empty()

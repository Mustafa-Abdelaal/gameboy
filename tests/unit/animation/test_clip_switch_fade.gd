extends GdUnitTestSuite
## The clip switch fade (PoseInertializer, numbers in content/animation_map/motion_smoothing.tres).
## Plays every battle move of the four model heroes on the real view, idle -> move -> idle, its
## clock driven by hand at 1/60 s, and reads hands, elbows and head after the bone helpers ran.
##
## What is measured: how far a switch moves a point in one frame beyond the clip's own motion.
## Each move is also played as a hard cut (no fade, no cross-fade) for reference. From the frame
## the new pose appears, for SWITCH_WINDOW frames, a point's one-frame move counts only where it
## is longer than the hard cut's move on the same frame (same clip, same clip time), so a clip
## that swings fast by itself is not blamed on the switch. On the switch frame itself the whole
## move counts (the hard cut's move there IS the teleport). The worst must stay under
## `switch_jump_limit`.
## The clip clock (which decides the hit-mark frames) must be the same frame by frame in both runs.
## Prints per move: hard cut -> old cross-fade -> fade, so the before and after can be read off.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const PoseLib := preload("res://tools/anim/pose_lib.gd")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const SMOOTHING_PATH := "res://content/animation_map/motion_smoothing.tres"
const STEP := 1.0 / 60.0
const HEROES: Array[StringName] = [&"welt", &"archer", &"mydei", &"saber"]
const MOVES: Array[StringName] = [&"basic", &"light", &"heavy", &"ultimate"]
const POINTS: Array[String] = ["LeftHand", "RightHand", "LeftLowerArm", "RightLowerArm", "Head"]
enum Mode { FADE, CUT, CROSS_FADE }
## Test settings, not game numbers: idle frames before the move, frames after a switch that
## count as that switch, and a cap on frames per move.
const IDLE_FRAMES := 20
const SWITCH_WINDOW := 6
const MAX_FRAMES := 900
## Clip seconds may differ by float rounding only.
const SAME_SECONDS := 0.0001

var _now: Array[Vector3] = []  # the tracked points, captured when the skeleton finished its pose


func _make_view(hero: StringName, mode: Mode) -> CombatantView:
	var data := load("res://content/characters/%s.tres" % hero) as CharacterData
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	view.setup(Combatant.from_character(data, 0), load(CONFIG_PATH) as BattlePresentationConfig)
	auto_free(view)
	assert_object(view._skeleton).is_not_null()
	assert_object(view._inertia).override_failure_message("the clip switch fade is off in motion_smoothing.tres").is_not_null()
	if mode != Mode.FADE:
		view._inertia.active = false
		view._inertia = null
		if mode == Mode.CUT:
			view._smooth = view._smooth.duplicate() as MotionSmoothing  # a private copy: the shared file stays as is
			for field in [&"blend_default", &"blend_to_attack", &"blend_to_hit", &"blend_to_idle", &"blend_to_defeat"]:
				view._smooth.set(field, 0.0)
		view._set_blend(&"")
	return view


## Plays `move_kind` once: {track: points per frame, clips: clip name per frame, clock: clip seconds
## per frame from the move's start, clip, gaps: [metres], fades: [seconds]}.
func _run(hero: StringName, move_kind: StringName, mode: Mode) -> Dictionary:
	var view := _make_view(hero, mode)
	var sk := view._skeleton
	var rig := PoseLib.new()
	assert_str(rig.setup(sk, "")).is_empty()
	var bones: Array[int] = []
	for p in POINTS:
		bones.append(rig.hmap[p])
	sk.skeleton_updated.connect(_capture.bind(sk, bones))
	var data := load("res://content/characters/%s.tres" % hero) as CharacterData
	var move := data.get(move_kind) as MoveData
	var idle := String(view._clips[&"idle"])
	var track: Array = []
	var clips: Array[String] = []
	var clock: Array[float] = []
	var clip := &""
	var gaps: Array[float] = []
	var fades: Array[float] = []
	for f in MAX_FRAMES:
		if f == IDLE_FRAMES:
			clip = view.play_attack(move.kind == MoveData.Kind.ULTIMATE, move.id, 0, move)
			assert_str(String(clip)).override_failure_message("%s %s has no clip" % [hero, move_kind]).is_not_empty()
		_now.clear()  # filled again by skeleton_updated; an empty list means nothing was measured
		view.tick(STEP)
		await get_tree().process_frame
		assert_int(_now.size()).override_failure_message(
			"%s %s: skeleton_updated gave no pose on frame %d" % [hero, move_kind, f]).is_equal(POINTS.size())
		track.append(_now.duplicate())
		clips.append(view._anim.current_animation)
		if f >= IDLE_FRAMES:
			clock.append(view.clip_position(clip))
		if view._inertia != null and view._inertia.is_fading() and view._inertia.last_gap > 0.0 \
				and (gaps.is_empty() or not is_equal_approx(view._inertia.last_gap, gaps[-1])):
			gaps.append(view._inertia.last_gap)
			fades.append(view._inertia.last_fade_time)
		if f > IDLE_FRAMES and clips[-1] == idle and clips.size() - clips.rfind(String(clip)) > SWITCH_WINDOW + 2:
			break
	assert_int(clips.rfind(String(clip)) + SWITCH_WINDOW + 2).override_failure_message("%s %s never went back to idle" % [hero, move_kind]).is_less(clips.size())
	return {"track": track, "clips": clips, "clock": clock, "clip": clip, "gaps": gaps, "fades": fades}


func _capture(sk: Skeleton3D, bones: Array[int]) -> void:
	_now.clear()
	for b in bones:
		_now.append(sk.global_transform * sk.get_bone_global_pose(b).origin)


func _step(track: Array, f: int, i: int) -> Vector3:
	return (track[f][i] as Vector3) - (track[f - 1][i] as Vector3)


## The most any point moves in one frame beyond the clip's own motion (see the top), over the
## SWITCH_WINDOW frames from `start`, the frame the new pose appears.
func _switch_jump(run: Array, cut: Array, start: int) -> float:
	var worst := 0.0
	for f in range(start, mini(start + SWITCH_WINDOW, run.size())):
		for i in POINTS.size():
			var own := 0.0 if f == start else _step(cut, f, i).length()
			worst = maxf(worst, _step(run, f, i).length() - own)
	return worst


## The two frames the new pose appears: into the move, and back on idle. Godot names the queued
## idle one frame before its pose arrives, so the hard cut's bigger step of those two frames wins.
func _switch_frames(cut: Dictionary) -> Array[int]:
	var clips: Array[String] = cut["clips"]
	var named := clips.rfind(String(cut["clip"])) + 1
	var track: Array = cut["track"]
	var back := named
	var a := 0.0
	var b := 0.0
	for i in POINTS.size():
		a = maxf(a, _step(track, named, i).length())
		b = maxf(b, _step(track, named + 1, i).length())
	if b > a:
		back = named + 1
	return [IDLE_FRAMES, back]


func test_switches_stay_under_the_jump_limit_and_hit_marks_keep_their_frames() -> void:
	var limit := (load(SMOOTHING_PATH) as MotionSmoothing).switch_jump_limit
	var worst := {Mode.FADE: 0.0, Mode.CUT: 0.0, Mode.CROSS_FADE: 0.0}
	for hero in HEROES:
		for kind in MOVES:
			var runs := {}
			for mode in [Mode.FADE, Mode.CUT, Mode.CROSS_FADE]:
				runs[mode] = await _run(hero, kind, mode)
			var cut: Dictionary = runs[Mode.CUT]
			var at := _switch_frames(cut)
			var jumps := {}
			for mode in runs:
				var r: Dictionary = runs[mode]
				assert_str(String(r["clip"])).is_equal(String(cut["clip"]))
				jumps[mode] = [_switch_jump(r["track"], cut["track"], at[0]), _switch_jump(r["track"], cut["track"], at[1])]
				worst[mode] = maxf(worst[mode], maxf(jumps[mode][0], jumps[mode][1]))
			var fade: Dictionary = runs[Mode.FADE]
			var clip: StringName = fade["clip"]
			var marks := Content.registry.clip_marks(hero, clip)
			print("switch fade %s %s (%s): idle->move %.3f / %.3f / %.3f m, move->idle %.3f / %.3f / %.3f m (hard cut / old cross-fade / fade); gaps %s m, fades %s s; hit-mark frames %s" % [
					hero, kind, clip, jumps[Mode.CUT][0], jumps[Mode.CROSS_FADE][0], jumps[Mode.FADE][0],
					jumps[Mode.CUT][1], jumps[Mode.CROSS_FADE][1], jumps[Mode.FADE][1],
					_fmt(fade["gaps"]), _fmt(fade["fades"]), _mark_frames(fade["clock"], marks)])
			# Hit marks: the clip runs on the same clock frame by frame, so every mark lands on the same frame.
			assert_array(_mark_frames(fade["clock"], marks)).is_equal(_mark_frames(cut["clock"], marks))
			var ca: Array = fade["clock"]
			var cb: Array = cut["clock"]
			assert_int(ca.size()).is_equal(cb.size())
			for f in mini(ca.size(), cb.size()):
				assert_bool(is_finite(ca[f])).is_equal(is_finite(cb[f]))
				if is_finite(ca[f]) and is_finite(cb[f]):
					assert_float(ca[f]).is_equal_approx(cb[f], SAME_SECONDS)
			for side in 2:
				assert_float(jumps[Mode.FADE][side]).override_failure_message("%s %s %s jumps %.3f m in one frame (limit %.3f)" % [
						hero, kind, ["idle->move", "move->idle"][side], jumps[Mode.FADE][side], limit]).is_less(limit)
	print("switch fade: worst one-frame jump of hands, elbows, head on top of the clip's own motion: hard cut %.3f m, old cross-fade %.3f m, fade %.3f m, limit %.3f m" % [
			worst[Mode.CUT], worst[Mode.CROSS_FADE], worst[Mode.FADE], limit])


## Frame (from the move's start) on which each hit mark is first reached.
func _mark_frames(clock: Array, marks: PackedFloat32Array) -> Array[int]:
	var out: Array[int] = []
	for m in marks:
		var at := -1
		for f in clock.size():
			if is_finite(clock[f]) and clock[f] >= m:
				at = f
				break
		out.append(at)
	return out


func _fmt(values: Array) -> String:
	var parts := PackedStringArray()
	for v in values:
		parts.append("%.2f" % v)
	return "[" + ", ".join(parts) + "]"


func test_fade_numbers_behave() -> void:
	var s := (load(SMOOTHING_PATH) as MotionSmoothing).duplicate() as MotionSmoothing
	assert_bool(s.inertialize).is_true()
	assert_array(s.validate()).is_empty()
	assert_float(s.inertia_weight(0.0, s.inertia_fade_time(0.0))).is_equal(1.0)
	assert_float(s.inertia_weight(s.inertia_fade_max, s.inertia_fade_max)).is_equal(0.0)
	assert_float(s.inertia_fade_time(0.0)).is_equal(s.inertia_fade_min)
	assert_float(s.inertia_fade_time(1000.0)).is_equal(s.inertia_fade_max)
	assert_float(s.inertia_fade_time(0.0, true)).is_equal(maxf(s.inertia_fade_min, s.inertia_settle_min))
	s.inertia_fade_power = 0.0
	assert_array(s.validate()).is_not_empty()


## A Star Rail ultimate ends where the skin says (SkinData.clip_ends), not after seconds of standing
## still: the idle takes over on that frame, through the clip switch fade.
func test_an_ultimate_hands_over_at_its_end_in_the_skin() -> void:
	for hero in HEROES:
		var view := _make_view(hero, Mode.FADE)
		var data := load("res://content/characters/%s.tres" % hero) as CharacterData
		var clip := view.play_attack(true, data.ultimate.id, 0, data.ultimate)
		var end := view.clip_end(clip)
		assert_float(end).override_failure_message("%s: the ultimate clip has no end in its skin" % hero).is_less(view.clip_length(clip))
		var frames := 0
		while view.clip_position(clip) != INF and frames < MAX_FRAMES:
			view.tick(STEP)
			frames += 1
		assert_float(frames * STEP).override_failure_message("%s: handed over at %.3f s, the skin says %.3f s" % [hero, frames * STEP, end]) \
			.is_between(end, end + 2.0 * STEP)
		assert_bool(view._queued_switch).override_failure_message("%s: the handover skipped the settle fade" % hero).is_true()

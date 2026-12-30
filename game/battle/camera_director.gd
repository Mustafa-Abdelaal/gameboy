class_name CameraDirector
extends Node
## The only code that sets the battle camera's transform and field of view (spec 07 job 4).
##
## A base shot (a CameraShot from the CameraRig, blended eased from the previous one) with layers
## on top, combined again every frame so a shake never fights a blend:
##   1. breathing sway (slow, small drift and rock)
##   2. trauma shake: ONE value (0..1, capped, drains by itself); the picture turns (pitch, yaw, roll)
##      by trauma squared, plus one tiny sideways kick so a blow still reads as coming from a side
##   3. field-of-view kick (a tightening or widening that settles back) and the ultimate's zoom
## A CameraMove (play_move) replaces the blend as the base: its keys are resolved from the live
## unit positions when it starts, then sampled on game time; the layers stay on top.
## The final roll (shot + sway + shake) is capped at rig.max_total_roll_degrees.
## It runs on game time (the delta of _process), so BattleClock slow motion and pause apply.
## The maths is in static functions so a headless test can check it.

## What a shot is aimed at: the unit the camera stands behind, what it faces, and a target in view.
class Context extends RefCounted:
	var anchor := Vector3.ZERO
	var toward := Vector3.RIGHT
	var focus := Vector3.ZERO
	var has_focus := false
	var size := 1.0
	## The unit keys the three points belong to ("" = a group or a fixed spot), for live tracking.
	var anchor_key := ""
	var toward_key := ""
	var focus_key := ""

	static func make(anchor_at: Vector3, toward_at: Vector3, focus_at := Vector3.ZERO, with_focus := false) -> Context:
		var c := Context.new()
		c.anchor = anchor_at
		c.toward = toward_at
		c.focus = focus_at
		c.has_focus = with_focus
		return c

var camera: Camera3D
var rig: CameraRig
## The battle's simulation and its unit views (key -> CombatantView), for the show_* helpers.
var sim: BattleSim
## The hero whose ultimate has the view, else null: picking frames from behind him, not the current actor.
var ult_focus: Combatant
var views: Dictionary = {}
## Unit key -> body height in metres (BodyMeasure), for shots and keys that scale by size.
var body_heights: Dictionary = {}
## True = the whole party is on screen on an enemy's turn, so the camera stays behind all of it
## (BattlePresentationConfig.team_visible_outside_hero_turns).
var team_on_enemy_turns := false
## False = the old fixed camera (BattlePresentationConfig.only_actor_visible off): no shot is aimed.
var staged := true
## Autoplay's fast mode: every blend becomes a cut.
var fast := false
## Share (0..1) of the field of view the ultimate cinematic has zoomed in; EffectsPlayer tweens it.
var zoom := 0.0
## Metres the camera stands further back from what it looks at (the squad fell).
var stand_back := 0.0

var _from: CameraPose = CameraPose.new()
var _to: CameraPose = CameraPose.new()
var _base: CameraPose = CameraPose.new()
var _shot: CameraShot
var _aim: Context  # what _shot frames (null for a fixed placement)
var _speed: CameraPose = _still()  # how fast the base pose moves, per second (roll and fov too)
var _blend_age := 0.0
var _blend_time := 0.0
var _sway_on := true
var _clock := 0.0
var _trauma := 0.0
var _nudge_dir := Vector2.ZERO
var _nudge_age := 0.0
var _kick_from := 0.0
var _kick_to := 0.0
var _kick_age := 0.0
var _kick_time := 0.0
## The camera move being played (null = none), its keys' resolved poses and orbit pivots, the pose
## the camera had when it began, the seconds since, and what to blend back to afterwards.
var _move: CameraMove
var _move_poses: Array[CameraPose] = []
var _move_pivots: Array[Vector3] = []
var _move_start: CameraPose
var _move_age := 0.0
var _move_done := false
var _move_actor: Combatant
var _move_action: BattleEvent
var _move_focus: Combatant
var _move_pull := 1.0  # how much further back the move's keys stand (a tall target)
var _move_facing := Vector3.RIGHT
## The shot asked for while a holds_camera move was running (empty = none); the latest one wins.
var _waiting := Callable()
## (name) -> Vector3 of the thing a `prop` cue shows, or null when it is not on the stage. Set by the CuePlayer.
var thing_spot := Callable()
## Set by the CuePlayer: a camera view of the set that stands now (StageSetPlayer.view), or null.
var set_view := Callable()
var _followed := {}  # the last place of each thing a key of this move followed
# A recorded camera track playing (play_track): the camera follows a clip frame by frame.
var _track: CameraTrack
var _track_frame := Transform3D.IDENTITY  # the hero model's transform when the track began
var _track_clock := Callable()  # () -> seconds into the clip, INF once the clip is over or replaced
var _track_body := Callable()  # (Vector3) -> moves the hero's body by the track's body offset
var _track_enemies := Vector3.ZERO


func setup(cam: Camera3D, camera_rig: CameraRig) -> void:
	camera = cam
	rig = camera_rig
	body_heights.clear()
	reset()


## Drops every layer and any blend in progress (a new battle, a hot reload). The base stays.
func reset() -> void:
	_trauma = 0.0
	_nudge_dir = Vector2.ZERO
	_nudge_age = 0.0
	_kick_from = 0.0
	_kick_to = 0.0
	_kick_age = 0.0
	_kick_time = 0.0
	zoom = 0.0
	stand_back = 0.0
	_stop_track()
	_move = null
	_waiting = Callable()
	_aim = null
	_speed = _still()
	_blend_age = _blend_time
	_from = _to.copy()
	_base = _to.copy()


# --- Shots -------------------------------------------------------------------

## The pose a shot gives for a context.
static func pose_for(shot: CameraShot, ctx: Context) -> CameraPose:
	var framing := BattleCamera.frame(ctx.anchor, ctx.toward, ctx.focus, ctx.has_focus, shot, ctx.size)
	return CameraPose.make(framing[0], framing[1], shot.roll_degrees, shot.fov)


## Jumps to a shot with no blend.
func cut_to(shot: CameraShot, ctx: Context) -> void:
	_start(shot, ctx, true)


## Eases to a shot over its blend_time, from wherever the base is now.
func blend_to(shot: CameraShot, ctx: Context) -> void:
	_start(shot, ctx, false)


## A fixed placement (the old camera when only_actor_visible is off). Cuts.
func place_fixed(pos: Vector3, look: Vector3, field_of_view: float) -> void:
	_stop_track()
	_move = null
	_waiting = Callable()
	_shot = null
	_aim = null
	_jump(CameraPose.make(pos, look, 0.0, field_of_view))
	_apply()


func _start(shot: CameraShot, ctx: Context, cut: bool) -> void:
	_stop_track()
	_move = null  # a new shot cancels a move in progress; the blend starts from where the move got to
	_waiting = Callable()
	_shot = shot
	_aim = ctx
	# The glide limit is judged on home spots, so a hero still walking back is not a cut.
	var target := pose_for(shot, ctx)
	cut = cut or fast or shot.blend_time <= 0.0 or _too_far(_base, target)
	if shot.track_live:
		target = pose_for(shot, _live(ctx))
	if cut:
		_jump(target)
	else:
		_from = _base.copy()
		_to = target
		_blend_time = shot.blend_time
		_blend_age = 0.0
	_apply()


func _jump(target: CameraPose) -> void:
	_to = target
	_from = target.copy()
	_base = target.copy()
	_speed = _still()
	_blend_time = 0.0
	_blend_age = 0.0


func _too_far(from: CameraPose, to: CameraPose) -> bool:
	if rig == null or rig.glide_max_metres <= 0.0:
		return false
	if from.position.distance_to(to.position) > rig.glide_max_metres:
		return true
	var turn := (from.look - from.position).angle_to(to.look - to.position)
	return rad_to_deg(turn) > rig.glide_max_degrees


## The context with every unit's point read from where its view stands now.
func _live(ctx: Context) -> Context:
	var c := Context.make(_live_point(ctx.anchor_key, ctx.anchor), _live_point(ctx.toward_key, ctx.toward),
			_live_point(ctx.focus_key, ctx.focus), ctx.has_focus)
	c.size = ctx.size
	return c


func _live_point(key: String, home: Vector3) -> Vector3:
	var view: Variant = views.get(key)
	if view is Node3D and is_instance_valid(view) and (view as Node3D).is_inside_tree():
		return (view as Node3D).global_position
	return home


static func _still() -> CameraPose:
	return CameraPose.make(Vector3.ZERO, Vector3.ZERO, 0.0, 0.0)


## One step of a critically damped spring toward `goal`: moves `pose` and `speed` on by `delta`.
static func spring_step(pose: CameraPose, speed: CameraPose, goal: CameraPose, omega: float, delta: float) -> void:
	var fade := exp(-omega * delta)
	var x := pose.position - goal.position
	var push := (speed.position + x * omega) * delta
	pose.position = goal.position + (x + push) * fade
	speed.position = (speed.position - push * omega) * fade
	x = pose.look - goal.look
	push = (speed.look + x * omega) * delta
	pose.look = goal.look + (x + push) * fade
	speed.look = (speed.look - push * omega) * fade
	var r := pose.roll - goal.roll
	var r_push := (speed.roll + r * omega) * delta
	pose.roll = goal.roll + (r + r_push) * fade
	speed.roll = (speed.roll - r_push * omega) * fade
	var f := pose.fov - goal.fov
	var f_push := (speed.fov + f * omega) * delta
	pose.fov = goal.fov + (f + f_push) * fade
	speed.fov = (speed.fov - f_push * omega) * fade


## The base pose after `age` of a blend of `time` seconds (no layers). t = 0 gives the start, 1 the end.
static func blended(from: CameraPose, to: CameraPose, shot: CameraShot, age: float, time: float) -> CameraPose:
	if time <= 0.0:
		return to.copy()
	var t := clampf(age / time, 0.0, 1.0)
	var k := shot.eased(t) if shot != null else t
	return CameraPose.mix(from, to, k)


## The shot the base is heading for (null for a fixed placement).
func current_shot() -> CameraShot:
	return _shot


func base_pose() -> CameraPose:
	return _base


## True while the camera is on a move that wants the name tags out of the picture (CameraMove.hides_tags).
func hides_tags() -> bool:
	return _move != null and _move.hides_tags


## True while the camera is on a move that cuts under its damage numbers (CameraMove.numbers_follow).
func numbers_follow() -> bool:
	return _move != null and _move.numbers_follow


func is_blending() -> bool:
	return _blend_age < _blend_time


## True while a camera move is still running its keys (not after the last key), or a track plays.
func is_moving() -> bool:
	return _track != null or (_move != null and not _move_done)


## True while the running move keeps the camera: camera_shot cues and turn shots wait for its end.
## A recorded track always keeps it.
func is_holding() -> bool:
	return _track != null or (is_moving() and _move.holds_camera)


## True while a recorded camera track (play_track) drives the camera.
func is_tracking() -> bool:
	return _track != null


# --- Layers ------------------------------------------------------------------

func set_sway(on: bool) -> void:
	_sway_on = on


## Breathing sway at game time `t` seconds: x and y drift (metres, camera axes) and roll (degrees).
static func sway(t: float, distance: float, roll_degrees: float, speed: float) -> Vector3:
	var a := TAU * speed * t
	return Vector3(sin(a) * distance, sin(a * 1.37 + 1.3) * distance * 0.6, sin(a * 0.83 + 2.1) * roll_degrees)  # tune-ok


## Adds shake trauma (capped at rig.trauma_max). `direction` is in camera axes (x right, y up);
## it sets the one sideways kick (the latest one wins); zero = no kick. Does nothing in fast mode.
func add_trauma(amount: float, direction := Vector2.ZERO) -> void:
	if amount <= 0.0 or fast or rig == null:
		return
	_trauma = minf(_trauma + amount, rig.trauma_max)
	if direction != Vector2.ZERO:
		_nudge_dir = direction.normalized()
		_nudge_age = 0.0


## A shake that lasts (a `jolt` cue): the trauma does not drop below `least` this frame. Does nothing in fast mode.
func keep_trauma(least: float) -> void:
	if not fast and rig != null:
		_trauma = maxf(_trauma, minf(least, rig.trauma_max))


## The trauma now (0..rig.trauma_max).
func trauma() -> float:
	return _trauma


## The trauma of a feedback tier (FeedbackLibrary) for a blow along `world_dir` (zero = every way).
func shake_tier(lib: FeedbackLibrary, tier: FeedbackLibrary.Tier, world_dir := Vector3.ZERO, multiplier := 1.0) -> void:
	add_trauma(lib.trauma_add(tier) * multiplier, to_camera_dir(world_dir))


## A world direction as camera axes (x right, y up), normalised; zero when it points at or away from the lens.
func to_camera_dir(world_dir: Vector3) -> Vector2:
	if camera == null or world_dir == Vector3.ZERO:
		return Vector2.ZERO
	var v := Vector2(world_dir.dot(camera.global_basis.x), world_dir.dot(camera.global_basis.y))
	return v.normalized() if v.length() >= 0.2 else Vector2.ZERO  # tune-ok


## The shake's turn in degrees (x pitch, y yaw, z roll) at `clock` seconds of game time: smooth
## noise (different phase per axis) times trauma ^ power. Never random.
static func shake_rotation(trauma_now: float, clock: float, rig: CameraRig) -> Vector3:
	if trauma_now <= 0.0:
		return Vector3.ZERO
	var size := pow(trauma_now, rig.trauma_power)
	var x := clock * rig.trauma_frequency
	return Vector3(
		_noise(x) * rig.shake_max_pitch,
		_noise(x + 11.7) * rig.shake_max_yaw,  # tune-ok
		_noise(x + 23.1) * rig.shake_max_roll) * size  # tune-ok


## The sideways kick (camera axes, metres) `age` seconds after the hit: full at 0, gone at `time`.
static func nudge_offset(age: float, time: float, direction: Vector2, metres: float) -> Vector2:
	if time <= 0.0 or age >= time:
		return Vector2.ZERO
	return direction * metres * (1.0 - age / time)


static func _noise(x: float) -> float:
	return sin(TAU * x) * 0.6 + sin(TAU * x * 2.3 + 1.7) * 0.4  # tune-ok


## Field of view jolt: `amount` degrees (negative = tighter) right now, settling back to 0 over `time`.
func fov_kick(amount: float, time: float) -> void:
	if fast:
		return
	_kick_from = amount
	_kick_to = 0.0
	_kick_age = 0.0
	_kick_time = maxf(time, 0.0)


## Field of view eases from where it is now to `amount` degrees off the shot's, over `time`, and stays.
func fov_to(amount: float, time: float) -> void:
	_kick_from = kick_value()
	_kick_to = amount
	_kick_age = 0.0
	_kick_time = maxf(time, 0.0)


func kick_value() -> float:
	return fov_kick_value(_kick_from, _kick_to, _kick_age, _kick_time)


## The kick's field-of-view offset `age` seconds in: from `from_value` to `to_value`, fast then slow.
static func fov_kick_value(from_value: float, to_value: float, age: float, time: float) -> float:
	if time <= 0.0 or age >= time:
		return to_value
	var k := 1.0 - pow(1.0 - age / time, 2.0)  # tune-ok
	return lerpf(from_value, to_value, k)


## Adds the layers to a base pose; returns the final pose. Pure, for tests and for _apply.
## `shake_move` = the kick (metres, camera axes), `shake_turn` = pitch, yaw, roll in degrees.
## The final roll is clamped to +-`max_roll`.
static func compose(base: CameraPose, sway_value: Vector3, shake_move: Vector2, shake_turn: Vector3, fov_offset: float, zoom_share: float, max_roll: float) -> CameraPose:
	var t := BattleCamera.transform_for(base.position, base.look, 0.0)
	var off := t.basis.x * (sway_value.x + shake_move.x) + t.basis.y * (sway_value.y + shake_move.y)
	var pos := base.position + off
	var view := base.look + off - pos
	if shake_turn.x != 0.0 or shake_turn.y != 0.0:
		view = view.rotated(t.basis.y, deg_to_rad(shake_turn.y))
		var right := t.basis.x.rotated(t.basis.y, deg_to_rad(shake_turn.y))
		view = view.rotated(right, deg_to_rad(shake_turn.x))
	var roll := clampf(base.roll + sway_value.z + shake_turn.z, -max_roll, max_roll)
	return CameraPose.make(pos, pos + view, roll, base.fov * (1.0 - zoom_share) + fov_offset)


# --- Every frame -------------------------------------------------------------

func _process(delta: float) -> void:
	advance(delta)


## Moves the blend and the layers on by `delta` seconds of game time and sets the camera.
func advance(delta: float) -> void:
	_clock += delta
	if _track != null:
		_advance_track()
	elif _move != null:
		_advance_move(delta)
	else:
		_advance_shot(delta)
	if _kick_age < _kick_time:
		_kick_age = minf(_kick_age + delta, _kick_time)
	if rig != null:
		_trauma = maxf(_trauma - rig.trauma_drain * delta, 0.0)
		_nudge_age += delta
	_apply()


## Moves the base toward the current shot. A spring keeps going after blend_time, so a live target
## stays followed; the other eases run from _from to _to. Either way the speed is remembered.
func _advance_shot(delta: float) -> void:
	if _shot != null and _aim != null and _shot.track_live:
		_to = pose_for(_shot, _live(_aim))
	_blend_age = minf(_blend_age + delta, _blend_time)
	if _shot != null and _shot.ease == CameraShot.Ease.SPRING and _shot.blend_time > 0.0 and not fast:
		spring_step(_base, _speed, _to, CameraShot.SPRING_SETTLE / _shot.blend_time, delta)
		return
	var before := _base
	_base = blended(_from, _to, _shot, _blend_age, _blend_time)
	_keep_speed(before, delta)


func _keep_speed(before: CameraPose, delta: float) -> void:
	if delta <= 0.0:
		return
	_speed = CameraPose.make((_base.position - before.position) / delta, (_base.look - before.look) / delta,
			(_base.roll - before.roll) / delta, (_base.fov - before.fov) / delta)


## Moves the running camera move on and sets the base from it. After the last key it blends to the
## return shot (or holds the last key when there is none).
func _advance_move(delta: float) -> void:
	if _move_done:
		return
	var was := _move_age
	_move_age += delta
	for i in _move.keys.size():
		if _move.keys[i].from_head or _move.keys[i].follow != &"" or _move.keys[i].set_view != &"":
			_resolve_key(_move.keys[i], i)
	var before := _base
	_base = CameraMove.sample(_move.keys, _move_poses, _move_pivots, _move_start, _move_age, _move.fps, _move.flows)
	if _crosses_cut(_move, was, _move_age):
		_speed = _still()
	else:
		_keep_speed(before, delta)
	if _move_age >= _move.duration():
		_finish_move()


func _finish_move() -> void:
	var return_name := _move.return_shot
	var waiting := _waiting
	_waiting = Callable()
	_base = _move_poses[_move_poses.size() - 1].copy()
	if return_name == &"" and not waiting.is_valid():
		_move_done = true  # holds the last key until something else takes the camera
		_speed = _still()
		return
	# Hold the last key as the resting pose first, in case there is no shot to blend to.
	_move = null
	_shot = null
	_to = _base.copy()
	_from = _base.copy()
	_blend_time = 0.0
	_blend_age = 0.0
	if waiting.is_valid():
		waiting.call()  # what was asked for meanwhile replaces the return shot
	else:
		show_actor(_move_actor, return_name, not fast, _move_action, _move_focus)


## Whether a cut key (two keys on one frame) lies in the seconds (from, to] of the move.
static func _crosses_cut(move: CameraMove, from: float, to: float) -> bool:
	for i in range(1, move.keys.size()):
		var at := float(move.keys[i].frame) / move.fps
		if move.keys[i].frame == move.keys[i - 1].frame and at > from and at <= to:
			return true
	return false


## The pose now: base plus layers.
func final_pose() -> CameraPose:
	var sw := Vector3.ZERO
	if _sway_on and rig != null:
		if _shot != null and _shot.drift_period > 0.0:
			sw = sway(_clock, _shot.drift_distance, _shot.drift_roll, 1.0 / _shot.drift_period)
		else:
			sw = sway(_clock, rig.sway_distance, rig.sway_roll, rig.sway_speed)
	var move := Vector2.ZERO
	var turn := Vector3.ZERO
	var max_roll := 90.0  # tune-ok
	if rig != null:
		turn = shake_rotation(_trauma, _clock, rig)
		move = nudge_offset(_nudge_age, rig.shake_kick_time, _nudge_dir, rig.shake_kick_metres)
		max_roll = rig.max_total_roll_degrees
	# A move's keys set their own lens, so the ultimate's zoom waits while one is the base. A recorded
	# track is the whole camera: no zoom and no drift on top (shake and kicks still land).
	if _track != null:
		sw = Vector3.ZERO
	return compose(_base, sw, move, turn, kick_value(), 0.0 if (_move != null or _track != null) else zoom, max_roll)


func _apply() -> void:
	if camera == null or not is_instance_valid(camera):
		return
	var p := final_pose()
	camera.global_transform = BattleCamera.transform_for(
			p.position + (p.position - p.look).normalized() * stand_back, p.look, p.roll)
	camera.fov = p.fov


# --- Recorded tracks ---------------------------------------------------------

## Plays a recorded camera (a Star Rail ultimate camera) in sync with a clip: every frame the camera
## takes the track's pose at `clock`'s time (seconds into the clip; INF = the clip is over), placed by
## `frame` (the hero model's global transform when the clip starts). Cuts in the track stay cuts.
## `body` (optional) gets the track's body offset each frame and Vector3.ZERO at the end. When the
## clip ends the camera holds the last pose, or takes what was asked for meanwhile (show_actor waits).
## Any cut_to, blend_to, place_fixed, reset or play_move stops it. Returns false when it cannot play
## (no rig, not staged, fast mode, an empty track): the caller keeps its own camera then.
## `to_enemies`: the middle of the enemies in the model's space, for a track that is measured from them later on.
func play_track(track: CameraTrack, frame: Transform3D, clock: Callable, body := Callable(), to_enemies := Vector3.ZERO) -> bool:
	if rig == null or not staged or fast or track == null or track.frame_count() < 2 or not clock.is_valid():  # tune-ok
		return false
	_stop_track()
	_move = null
	_waiting = Callable()
	_shot = null
	_aim = null
	_track = track
	_track_frame = frame
	_track_clock = clock
	_track_body = body
	_track_enemies = to_enemies
	_jump(track.world_pose(frame, maxf(_clock_time(), 0.0), to_enemies))
	_speed = _still()
	_apply()
	return true


func _clock_time() -> float:
	var t: Variant = _track_clock.call() if _track_clock.is_valid() else INF
	return float(t) if t is float or t is int else INF


func _advance_track() -> void:
	var t := _clock_time()
	if is_inf(t) or t >= _track.duration():
		_finish_track()
		return
	_base = _track.world_pose(_track_frame, t, _track_enemies)
	_to = _base.copy()
	_from = _base.copy()
	if _track_body.is_valid():
		_track_body.call(_track.body_offset_at(t) + _track.shift_at(t, _track_enemies))


## The clip is over: hold the track's last pose and hand the camera to whatever waited for it.
func _finish_track() -> void:
	var last := _track.world_pose(_track_frame, _track.duration(), _track_enemies)
	_stop_track()
	_shot = null
	_jump(last)
	_speed = _still()
	var waiting := _waiting
	_waiting = Callable()
	if waiting.is_valid():
		waiting.call()


## Runs `call` once the recorded track is over (the latest call wins, like a shot that waits), or now when
## no track plays.
func after_track(call: Callable) -> void:
	if _track == null:
		call.call()
	else:
		_waiting = call


## Drops a playing track without moving the camera; the body goes back to where it stands.
func _stop_track() -> void:
	if _track == null:
		return
	var body := _track_body
	_track = null
	_track_clock = Callable()
	_track_body = Callable()
	if body.is_valid():
		body.call(Vector3.ZERO)


# --- Aiming from the battle --------------------------------------------------

func _homes(units: Array[Combatant]) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for unit in units:
		if unit.is_alive() and views.has(unit.key):
			points.append(views[unit.key].home_position)
	return points


## Aims shot `shot_name` for `actor` (null = the whole party). A hero actor: behind it, looking
## at the enemy group. An enemy actor: looking at that enemy from behind the party (or, when only
## the hit heroes are on screen, behind the one it hits once the action is known). `focus_unit` is
## the target kept in view. While a holds_camera move runs, the request waits for its end.
func show_actor(actor: Combatant, shot_name: StringName, animate: bool, action: BattleEvent = null, focus_unit: Combatant = null) -> void:
	if rig == null or sim == null or not staged:
		return
	if is_holding():
		_waiting = show_actor.bind(actor, shot_name, animate, action, focus_unit)
		return
	var shot := rig.shot(shot_name)
	if shot == null:
		return
	var ctx := Context.make(BattleCamera.centroid(_homes(sim.party)), _enemy_centre())
	if actor != null and actor.is_party() and (not actor.in_back_row or actor == ult_focus) and views.has(actor.key):
		ctx.anchor = views[actor.key].home_position
		ctx.anchor_key = actor.key
	elif actor != null and not actor.is_party() and views.has(actor.key):
		ctx.toward = views[actor.key].home_position
		ctx.toward_key = actor.key
		if action != null and not team_on_enemy_turns:
			var hit: Array[Vector3] = []
			for target in action.targets:
				if target.is_party() and not target.in_back_row and views.has(target.key):
					hit.append(views[target.key].home_position)
			if not hit.is_empty():
				ctx.anchor = BattleCamera.centroid(hit)
	if focus_unit != null and focus_unit != actor and views.has(focus_unit.key):
		ctx.focus = views[focus_unit.key].home_position
		ctx.focus_key = focus_unit.key
		ctx.has_focus = true
	ctx.size = _size_of(shot.size_from, actor, action, focus_unit)
	if animate:
		blend_to(shot, ctx)
	else:
		cut_to(shot, ctx)


## The enemies' centre (where they stood, once the last one has fallen).
func _enemy_centre() -> Vector3:
	var points := _homes(sim.enemies)
	if points.is_empty():
		for unit in sim.enemies:
			if views.has(unit.key):
				points.append(views[unit.key].home_position)
	return BattleCamera.centroid(points)


## The framing scale for a shot or key that takes its size from `from`.
func _size_of(from: CameraShot.SizeFrom, actor: Combatant, action: BattleEvent, focus_unit: Combatant) -> float:
	var framed := focus_unit
	if framed == null and action != null and not action.targets.is_empty():
		framed = action.targets[0]
	var units: Array[Combatant] = []
	match from:
		CameraShot.SizeFrom.ACTOR:
			units = [actor]
		CameraShot.SizeFrom.FOCUS:
			units = [framed]
		CameraShot.SizeFrom.TALLEST:
			units = [actor, framed]
			if action != null:
				units.append_array(action.targets)
			if actor == null and framed == null:  # a moment about nobody: the tallest on the field
				units = sim.living(sim.party) + sim.living(sim.enemies)
	var tallest := 0.0
	for unit in units:
		if unit != null:
			tallest = maxf(tallest, body_heights.get(unit.key, 0.0))
	return rig.size_scale(tallest)


## The shot a hero's idle turn uses: the rig's `idle_shot`, else `actor_idle`.
func idle_shot_name() -> StringName:
	if rig != null and rig.idle_shot != &"" and rig.shot(rig.idle_shot) != null:
		return rig.idle_shot
	return &"actor_idle"


## A turn starts (or a pick is cancelled): `actor_idle` behind a hero, `enemy_turn` for an enemy,
## `overview` of the whole party for null.
func show_turn(actor: Combatant, animate: bool) -> void:
	var shot_name := &"overview"
	if actor != null:
		shot_name = idle_shot_name() if actor.is_party() else &"enemy_turn"
	show_actor(actor, shot_name, animate)


## Target picking: the view stays behind the actor but leans toward the aimed `selected` unit.
func show_pick(selected: Combatant) -> void:
	if rig == null or sim == null or not staged or selected == null or not views.has(selected.key):
		return
	var actor := ult_focus if ult_focus != null else sim.current_actor()
	if actor == null or not actor.is_party() or (actor.in_back_row and actor != ult_focus) or not views.has(actor.key):
		return
	show_actor(actor, &"target_pick", true, null, selected)


# --- Camera moves ------------------------------------------------------------

## Plays `move`: every key is resolved once from the units' home positions (alive ones), the
## camera leaves its current base pose, and `advance` samples the move on game time. TARGET is
## `focus_unit` (else the action's first target, else the enemies' centre). Shake, sway and the
## field-of-view kick still land on top. Any cut_to, blend_to, place_fixed, reset or new move
## cancels it. In fast mode the move jumps to its end.
func play_move(move: CameraMove, actor: Combatant, action: BattleEvent = null, focus_unit: Combatant = null) -> void:
	if rig == null or sim == null or not staged or move == null or move.keys.is_empty():
		return
	for key in move.keys:
		if key == null:
			push_warning("camera move: a key is empty, the move is skipped")
			return
	_stop_track()
	_move = null  # a move that is running is replaced
	_waiting = Callable()
	_move_actor = actor
	_move_action = action
	_move_focus = focus_unit
	_move_pull = 1.0
	if move.fits_tall_targets:
		var framed := focus_unit if focus_unit != null or action == null or action.targets.is_empty() else action.targets[0]
		_move_pull = rig.tall_pull(body_heights.get(framed.key, 0.0)) if framed != null else 1.0
	_move_facing = _body_facing(actor) if move.along_body else _facing(actor)
	var poses: Array[CameraPose] = []
	var pivots: Array[Vector3] = []
	for key in move.keys:
		poses.append(null)
		pivots.append(Vector3.ZERO)
	_move_poses = poses
	_move_pivots = pivots
	_followed.clear()
	for i in move.keys.size():
		_resolve_key(move.keys[i], i)
	_move_start = _base.copy()
	_move_age = 0.0
	_move_done = false
	_move = move
	if fast:
		_base = poses[poses.size() - 1].copy()
		_finish_move()
	else:
		_base = CameraMove.sample(move.keys, poses, pivots, _move_start, 0.0, move.fps, move.flows)
	_apply()


## Turns key `i` of a move into its pose and pivot from where the units are now.
func _resolve_key(key: CameraKey, i: int) -> void:
	if key.set_view != &"":
		var seen: CameraPose = set_view.call(key.set_view) if set_view.is_valid() else null
		if seen != null:
			_followed[key.set_view] = seen
		if _followed.get(key.set_view) is CameraPose:  # a set that is gone leaves the camera where it was
			_move_poses[i] = _followed[key.set_view].copy()
			_move_poses[i].roll = key.roll_degrees
			_move_pivots[i] = _move_poses[i].look
			return
	var size := _size_of(key.size_from, _move_actor, _move_action, _move_focus)
	var anchor_point := _anchor_point(key.anchor, _move_actor, _move_action, _move_focus)
	var look_point := _anchor_point(key.look_at, _move_actor, _move_action, _move_focus)
	var key_facing := _move_facing
	# A key about the target alone looks along the blow, from the actor to that target.
	if key.anchor == CameraKey.Anchor.TARGET and key.look_at == CameraKey.Anchor.TARGET and _move_actor != null and views.has(_move_actor.key):
		key_facing = _flat_direction(views[_move_actor.key].home_position, anchor_point, _move_facing)
	if key.from_head:
		anchor_point = _head_point(key.anchor, anchor_point, size)
		look_point = _head_point(key.look_at, look_point, size)
	elif key.follow != &"" and not key.follow_look_only:
		look_point = _followed_point(key.follow, key.look_at, look_point)
		anchor_point = _followed_point(key.follow, key.anchor, anchor_point)
	_move_poses[i] = key.pose_for(anchor_point, look_point, key_facing, size)
	if _move_pull > 1.0:  # a tall target: further back along the same line, so the picture stays composed
		_move_poses[i].position = _move_poses[i].look + (_move_poses[i].position - _move_poses[i].look) * _move_pull
	if key.follow_look_only:  # the camera keeps its place and only turns
		var aim := _followed_point(key.follow, key.look_at, look_point) + Vector3.UP * key.look_height * size
		_move_poses[i].look = CameraKey.placed(_move_poses[i].position, aim, key.screen_place, key.fov)
	_move_pivots[i] = anchor_point


## Where what a key follows is now: a body, a part of it, or a thing of a `prop` cue. A thing that is not on the
## stage yet leaves `point` as it is, one that is gone stays where it was last, so the picture never jumps back.
func _followed_point(what: StringName, kind: CameraKey.Anchor, point: Vector3) -> Vector3:
	if not CameraKey.FOLLOW_PARTS.has(what):
		var spot: Variant = thing_spot.call(what) if thing_spot.is_valid() else null
		if spot != null:
			_followed[what] = spot
		return _followed.get(what, point)
	var units: Array[Combatant] = []
	match kind:
		CameraKey.Anchor.ACTOR:
			units = [_move_actor]
		CameraKey.Anchor.TARGET:
			units = [_move_focus if _move_focus != null or _move_action == null or _move_action.targets.is_empty() else _move_action.targets[0]]
		CameraKey.Anchor.TARGETS_CENTRE, CameraKey.Anchor.ENEMIES_CENTRE:
			units.assign(_move_action.targets if _move_action != null else [])
	units = units.filter(func(unit: Combatant) -> bool: return unit != null and views.has(unit.key) and views[unit.key].has_method("follow_point"))
	if units.is_empty():
		return point
	var sum := Vector3.ZERO
	for unit in units:
		sum += views[unit.key].follow_point(what) / units.size()
	return sum


## The head of the unit an ACTOR or TARGET anchor names; other anchors keep `point`.
func _head_point(kind: CameraKey.Anchor, point: Vector3, size: float) -> Vector3:
	var unit: Combatant = null
	if kind == CameraKey.Anchor.ACTOR:
		unit = _move_actor
	elif kind == CameraKey.Anchor.TARGET:
		unit = _move_focus
		if unit == null and _move_action != null and not _move_action.targets.is_empty():
			unit = _move_action.targets[0]
	if unit == null or not views.has(unit.key):
		return point
	var fallback := point + Vector3.UP * rig.head_fallback_height * size
	var view: Variant = views[unit.key]
	return view.head_position(fallback) if view.has_method("head_position") else fallback


## Plays the rig's move called `move_name` for one of the battle's own moments (stagger, kill, wave,
## victory). No move of that name = nothing.
func play_named(move_name: StringName, actor: Combatant, focus_unit: Combatant = null) -> void:
	if rig != null:
		play_move(rig.move(move_name), actor, null, focus_unit)


## Puts a move that is under way on its last key at once (a skipped opening).
func skip_move() -> void:
	if _track != null:
		_finish_track()
		_apply()
		return
	if not is_moving() or _move == null:
		return
	_move_age = _move.duration()
	_finish_move()
	_apply()


## The point a key's anchor or look_at names, from the live home positions.
func _anchor_point(kind: CameraKey.Anchor, actor: Combatant, action: BattleEvent, focus_unit: Combatant) -> Vector3:
	match kind:
		CameraKey.Anchor.ACTOR:
			if actor != null and views.has(actor.key):
				return views[actor.key].home_position
			return BattleCamera.centroid(_homes(sim.party))
		CameraKey.Anchor.TARGET:
			if focus_unit != null and views.has(focus_unit.key):
				return views[focus_unit.key].home_position
			if action != null and not action.targets.is_empty() and views.has(action.targets[0].key):
				return views[action.targets[0].key].home_position
			return _enemy_centre()
		CameraKey.Anchor.TARGETS_CENTRE:
			if action != null:
				var points := _homes(action.targets)
				if points.is_empty():  # the blow may already have defeated them
					for target in action.targets:
						if views.has(target.key):
							points.append(views[target.key].home_position)
				if not points.is_empty():
					return BattleCamera.centroid(points)
			return _enemy_centre()
		CameraKey.Anchor.PARTY_CENTRE:
			return BattleCamera.centroid(_homes(sim.party))
	return _enemy_centre()


## The way `actor` faces: toward the enemies' centre for a hero, toward the party's centre for an enemy.
func _facing(actor: Combatant) -> Vector3:
	var from := BattleCamera.centroid(_homes(sim.party))
	var to := _enemy_centre()
	if actor != null and views.has(actor.key):
		from = views[actor.key].home_position
		if not actor.is_party():
			to = BattleCamera.centroid(_homes(sim.party))
		# else: a hero looks at the enemies
	return _flat_direction(from, to, Vector3.RIGHT)


## Where the actor's own body looks (Godot's forward is -Z).
func _body_facing(actor: Combatant) -> Vector3:
	if actor == null or not views.has(actor.key):
		return _facing(actor)
	return _flat_direction(Vector3.ZERO, -(views[actor.key] as Node3D).global_basis.z, _facing(actor))


## The level direction from `from` to `to`; `fallback` when they stand on the same spot.
static func _flat_direction(from: Vector3, to: Vector3, fallback: Vector3) -> Vector3:
	var d := to - from
	d.y = 0.0
	return d.normalized() if d.length() > 0.001 else fallback  # tune-ok

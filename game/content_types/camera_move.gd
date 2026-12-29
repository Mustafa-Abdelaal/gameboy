class_name CameraMove
extends Resource
## A short camera path (a whip-pan, an orbit, a face cut) played by a `camera_move` cue: files in
## content/presentation/camera/moves/, listed by name in the CameraRig. The CameraDirector turns
## each key into a pose from the live unit positions, then samples this move every frame; shake,
## sway and field-of-view kick still add on top. The sampling maths is static so a test can run it.

## The moments a move can mark, in the order they happen: the camera has arrived (0 = a cut), the shot leaves the hand (or the dash starts), the
## main hit lands, the camera is asked home.
const MARKS: Array[StringName] = [&"there", &"release", &"hit", &"home"]

## Key frames per second (a move timeline's fps; 30 is the usual).
@export var fps: int
@export var keys: Array[CameraKey]
## A named shot of the rig to blend back to after the last key (its own blend_time). Empty = hold the last key.
@export var return_shot: StringName
## On: a camera_move cue skips this move when an enemy attacks (the timelines are shared by both
## sides, and a hero's framing from the far side would swap left and right).
@export var heroes_only := false
## On: the name tags and health bars over the fighters are hidden while this move has the camera (a close-up
## of a face, where the enemy's tag would float beside the head). They come back with the next view.
@export var hides_tags := false
## On: "in front of the actor" is where the body itself looks. Off: toward the middle of the enemies, which can be a few
## degrees beside it. For a move that films scenery standing on the actor (an fx_schedule with `upright`).
@export var along_body := false
## On: damage numbers that appear during this move stay with the fighter they belong to when the picture changes. Off:
## they stay where they appeared on the screen, which is fine while the camera stands still, but not over a cut.
@export var numbers_follow := false
## On: camera_shot cues and turn shots wait until this move has run its keys (another move still replaces it).
@export var holds_camera := false
## On: with a target taller than CameraRig.tall_target_height every key stands further back from its look point, so
## a side view keeps both fighters in (a run up to a giant).
@export var fits_tall_targets := false
## On: the camera passes its keys without stopping, on one smooth curve (FlowCurve) from cut to cut that comes to rest at
## the last key. The keys' own eases, orbits and even turns do not count. Off: each leg eases by itself, and the camera
## stops at every key.
@export var flows := false
## The key frame each moment of MARKS falls on. A camera_move cue that says when they happen in its own move
## (its `path`: "release 14", "hit 21") gets the keys stretched to fit, see `timed`. Empty = fixed times.
@export var marks: Dictionary[StringName, int] = {}


## Seconds from the cue to the last key.
func duration() -> float:
	if keys.is_empty() or keys[keys.size() - 1] == null:
		return 0.0
	return float(keys[keys.size() - 1].frame) / float(maxi(fps, 1))


## Reads a cue's lines ("release 14" = 14 frames after the cue) -> {mark: frame}. Problems go into `problems`.
static func times_of(lines: PackedStringArray, problems := PackedStringArray()) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for line in lines:
		var words := line.split(" ", false)
		if words.size() != 2 or not MARKS.has(StringName(words[0])) or not words[1].is_valid_int():  # tune-ok
			problems.append("'%s' is not a camera time: use one of %s and a frame, like 'hit 21'" % [line, ", ".join(MARKS)])
			continue
		out[StringName(words[0])] = words[1].to_int()
	problems.append_array(_order_problems(out))
	return out


static func _order_problems(times: Dictionary[StringName, int]) -> PackedStringArray:
	var out := PackedStringArray()
	var last := 0
	for mark in MARKS:
		if times.has(mark):
			if times[mark] <= last and not (mark == &"there" and times[mark] == 0):
				out.append("%s at frame %d must come after frame %d" % [mark, times[mark], last])
			last = maxi(last, times[mark])
	return out


## This move with its keys stretched so each marked moment falls on the frame `times` gives it. Between two
## moments the keys keep their share of the way, after the last one they keep their distance in frames. Two keys
## on one frame (a cut) stay together, all others stay apart. "there 0" drops the way in, so the first
## key is a cut. Without times or marks: this move, unchanged.
func timed(times: Dictionary[StringName, int]) -> CameraMove:
	var from: Array[int] = [0]
	var to: Array[int] = [0]
	for mark in MARKS:
		if marks.has(mark) and times.has(mark) and marks[mark] > from.back() and (times[mark] > to.back() or mark == &"there"):
			from.append(marks[mark])
			to.append(times[mark])
	if from.size() == 1:
		return self
	var out := duplicate() as CameraMove
	out.marks = marks.duplicate()
	var fitted: Array[CameraKey] = []
	for i in keys.size():
		var key := keys[i].duplicate() as CameraKey
		var n := 1
		while n < from.size() - 1 and key.frame > from[n]:
			n += 1
		if key.frame > from[n]:
			key.frame += to[n] - from[n]
		else:
			key.frame = roundi(remap(key.frame, from[n - 1], from[n], to[n - 1], to[n]))
		if i > 0:
			var before := fitted[i - 1].frame
			key.frame = before if keys[i].frame == keys[i - 1].frame else maxi(key.frame, before + 1)
		fitted.append(key)
	out.keys = fitted
	for n in range(1, from.size()):
		out.marks[marks.find_key(from[n])] = to[n]
	return out


## The base pose `t` seconds after the move started. `poses[i]` is key i already resolved from the
## live positions, `pivots[i]` the point an ORBIT leg into key i turns around, `start` the pose the
## camera had when the move began, `frames_per_second` the move's `fps`.
## Before the first key (when its frame is above 0) the camera travels from `start` to key 0 with
## key 0's path and ease. Two keys on one frame are a cut. After the last key: the last pose.
## `on_one_curve` is the move's `flows`.
static func sample(keys: Array[CameraKey], poses: Array[CameraPose], pivots: Array[Vector3], start: CameraPose, t: float, frames_per_second: int, on_one_curve := false) -> CameraPose:
	if keys.is_empty():
		return start.copy()
	var f := t * float(maxi(frames_per_second, 1))
	var i := -1
	for n in keys.size():
		if keys[n].frame <= f:
			i = n
	if on_one_curve and i < keys.size() - 1:
		return _flowing(keys, poses, start, f, i)
	if i < 0:
		var span := float(keys[0].frame)
		return leg(start, poses[0], pivots[0], keys[0].path, keys[0].ease, f / span, keys[0].even_turn)
	if i >= keys.size() - 1:
		return poses[i].copy()
	var next := keys[i + 1]
	var w := (f - float(keys[i].frame)) / float(next.frame - keys[i].frame)
	return leg(poses[i], poses[i + 1], pivots[i + 1], next.path, next.ease, w, next.even_turn)


## The pose at frame `f`, between key i and the next one, on the curve of a move that `flows`. i = -1 is the way in from
## `start`. After a cut the camera is under way at once, and it goes into a cut without slowing down.
static func _flowing(keys: Array[CameraKey], poses: Array[CameraPose], start: CameraPose, f: float, i: int) -> CameraPose:
	var frame_of := func(n: int) -> int: return 0 if n < 0 else keys[n].frame
	var pose_of := func(n: int) -> CameraPose: return start if n < 0 else poses[n]
	var first := -1 if keys[0].frame > 0 else 0
	var a: CameraPose = pose_of.call(i)
	var b: CameraPose = pose_of.call(i + 1)
	var time := float(frame_of.call(i + 1) - frame_of.call(i))
	var here := _speed_between(a, b, time)
	var leaving := CameraPose.make(Vector3.ZERO, Vector3.ZERO, 0.0, 0.0)
	var arriving := leaving.copy()
	var before := 0.0 if i <= first else float(frame_of.call(i) - frame_of.call(i - 1))
	if before > 0.0:
		leaving = _speed_at(_speed_between(pose_of.call(i - 1), a, before), here, before, time)
	elif i >= 0:
		leaving = here
	if i + 2 < keys.size():  # tune-ok
		var after := float(frame_of.call(i + 2) - frame_of.call(i + 1))  # tune-ok
		arriving = here if after <= 0.0 else _speed_at(here, _speed_between(b, pose_of.call(i + 2), after), time, after)  # tune-ok
	var k: float = (f - float(frame_of.call(i))) / time
	return CameraPose.make(FlowCurve.between3(a.position, b.position, leaving.position, arriving.position, time, k),
			FlowCurve.between3(a.look, b.look, leaving.look, arriving.look, time, k),
			FlowCurve.between(a.roll, b.roll, leaving.roll, arriving.roll, time, k),
			FlowCurve.between(a.fov, b.fov, leaving.fov, arriving.fov, time, k))


static func _speed_between(a: CameraPose, b: CameraPose, time: float) -> CameraPose:
	return CameraPose.make((b.position - a.position) / time, (b.look - a.look) / time, (b.roll - a.roll) / time, (b.fov - a.fov) / time)


static func _speed_at(before: CameraPose, after: CameraPose, time_before: float, time_after: float) -> CameraPose:
	return CameraPose.make(FlowCurve.speed3(before.position, after.position, time_before, time_after),
			FlowCurve.speed3(before.look, after.look, time_before, time_after),
			FlowCurve.speed(before.roll, after.roll, time_before, time_after),
			FlowCurve.speed(before.fov, after.fov, time_before, time_after))


## One leg `w` (0..1, before easing) of the way from pose a to pose b. LINE lerps the position.
## ORBIT turns the camera around `pivot`: the angle (the short way round) and the flat distance
## are interpolated and the height is linear, so it stays on its circle. The look point, roll and
## field of view lerp either way; with `even_turn` the view's direction and reach turn evenly instead.
static func leg(a: CameraPose, b: CameraPose, pivot: Vector3, path: CameraKey.Path, ease_kind: CameraShot.Ease, w: float, even_turn := false) -> CameraPose:
	var k := CameraShot.ease_value(ease_kind, w)
	var pos: Vector3
	if path == CameraKey.Path.ORBIT:
		var ra := a.position - pivot
		var rb := b.position - pivot
		var yaw := lerp_angle(atan2(ra.x, ra.z), atan2(rb.x, rb.z), k)
		var r := lerpf(Vector2(ra.x, ra.z).length(), Vector2(rb.x, rb.z).length(), k)
		pos = pivot + Vector3(sin(yaw) * r, lerpf(ra.y, rb.y, k), cos(yaw) * r)
	else:
		pos = a.position.lerp(b.position, k)
	var look := a.look.lerp(b.look, k)
	if even_turn:
		var va := a.look - a.position
		var vb := b.look - b.position
		var yaw_now := lerp_angle(atan2(va.x, va.z), atan2(vb.x, vb.z), k)
		var pitch := lerpf(atan2(va.y, Vector2(va.x, va.z).length()), atan2(vb.y, Vector2(vb.x, vb.z).length()), k)
		look = pos + Vector3(sin(yaw_now) * cos(pitch), sin(pitch), cos(yaw_now) * cos(pitch)) * lerpf(va.length(), vb.length(), k)
	return CameraPose.make(pos, look, lerpf(a.roll, b.roll, k), lerpf(a.fov, b.fov, k))


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if fps <= 0:
		out.append("camera move: fps must be above 0")
	if keys.is_empty():
		out.append("camera move: needs at least one key")
		return out
	var last := 0
	for i in keys.size():
		var key := keys[i]
		if key == null:
			out.append("camera move: key %d is empty" % i)
			continue
		for p in key.validate():
			out.append("camera move key %d: %s" % [i, p])
		if flows and (key.path == CameraKey.Path.ORBIT or key.even_turn):
			out.append("camera move key %d: a move that flows cannot orbit or turn evenly, add keys instead" % i)
		if key.frame < last:
			out.append("camera move: key %d is on frame %d, before the key ahead of it (frame %d)" % [i, key.frame, last])
		last = maxi(last, key.frame)
	for mark: StringName in marks:
		if not MARKS.has(mark):
			out.append("camera move: unknown mark '%s' (known: %s)" % [mark, ", ".join(MARKS)])
	for problem in _order_problems(marks):
		out.append("camera move marks: %s" % problem)
	return out

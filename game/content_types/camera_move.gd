class_name CameraMove
extends Resource
## A short camera path (a whip-pan, an orbit, a face cut) played by a `camera_move` cue: files in
## content/presentation/camera/moves/, listed by name in the CameraRig. The CameraDirector turns
## each key into a pose from the live unit positions, then samples this move every frame; shake,
## sway and field-of-view kick still add on top. The sampling maths is static so a test can run it.

## Key frames per second (a move timeline's fps; 30 is the usual).
@export var fps: int
@export var keys: Array[CameraKey]
## A named shot of the rig to blend back to after the last key (its own blend_time). Empty = hold the last key.
@export var return_shot: StringName
## On: a camera_move cue skips this move when an enemy attacks (the timelines are shared by both
## sides, and a hero's framing from the far side would swap left and right).
@export var heroes_only := false
## On: camera_shot cues and turn shots wait until this move has run its keys (another move still replaces it).
@export var holds_camera := false


## Seconds from the cue to the last key.
func duration() -> float:
	if keys.is_empty() or keys[keys.size() - 1] == null:
		return 0.0
	return float(keys[keys.size() - 1].frame) / float(maxi(fps, 1))


## The base pose `t` seconds after the move started. `poses[i]` is key i already resolved from the
## live positions, `pivots[i]` the point an ORBIT leg into key i turns around, `start` the pose the
## camera had when the move began, `frames_per_second` the move's `fps`.
## Before the first key (when its frame is above 0) the camera travels from `start` to key 0 with
## key 0's path and ease. Two keys on one frame are a cut. After the last key: the last pose.
static func sample(keys: Array[CameraKey], poses: Array[CameraPose], pivots: Array[Vector3], start: CameraPose, t: float, frames_per_second: int) -> CameraPose:
	if keys.is_empty():
		return start.copy()
	var f := t * float(maxi(frames_per_second, 1))
	var i := -1
	for n in keys.size():
		if keys[n].frame <= f:
			i = n
	if i < 0:
		var span := float(keys[0].frame)
		return leg(start, poses[0], pivots[0], keys[0].path, keys[0].ease, f / span)
	if i >= keys.size() - 1:
		return poses[i].copy()
	var next := keys[i + 1]
	var w := (f - float(keys[i].frame)) / float(next.frame - keys[i].frame)
	return leg(poses[i], poses[i + 1], pivots[i + 1], next.path, next.ease, w)


## One leg `w` (0..1, before easing) of the way from pose a to pose b. LINE lerps the position.
## ORBIT turns the camera around `pivot`: the angle (the short way round) and the flat distance
## are interpolated and the height is linear, so it stays on its circle. The look point, roll and
## field of view lerp either way.
static func leg(a: CameraPose, b: CameraPose, pivot: Vector3, path: CameraKey.Path, ease_kind: CameraShot.Ease, w: float) -> CameraPose:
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
	return CameraPose.make(pos, a.look.lerp(b.look, k), lerpf(a.roll, b.roll, k), lerpf(a.fov, b.fov, k))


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
		if key.frame < last:
			out.append("camera move: key %d is on frame %d, before the key ahead of it (frame %d)" % [i, key.frame, last])
		last = maxi(last, key.frame)
	return out

class_name CameraTrack
extends Resource
## A camera recorded frame by frame in one character's own space: a Star Rail ultimate camera, baked by
## tools/anim/hsr_camera_bake.py from its *_Skill03_Camera.anim. The space is the character model's (its feet
## at the origin, +Z the way it faces, +Y up, in the model's own units), so the battle can play it from
## wherever the hero stands (CameraDirector.play_track). One entry per frame at `fps`.
## A skin links a track to the clip it was made for (SkinData.clip_cameras); a timeline `clip` cue plays both.

@export var id: StringName
## The file it was baked from (for people; nothing reads it).
@export var source: String
@export var fps := 60  # tune-ok
## The last frame that plays (0 = the track's own last frame). Star Rail's later shots often show its own
## scenery, enemies or effects that our arena lacks (empty, dark screen): stop there, and the timeline's
## camera cues take over.
@export var end_frame := 0
## Stretches to leave out, as frame pairs [from, to): while the clock is in one the camera already shows
## frame `to`, the next shot starting early and holding its first frame. For a Star Rail shot that frames
## only scenery or effects our arena lacks, in the middle of shots worth keeping. `to` must be a cut.
@export var skips := PackedInt32Array()
## Camera position per frame.
@export var positions := PackedVector3Array()
## The direction the camera looks per frame (unit length).
@export var looks := PackedVector3Array()
## Roll per frame, degrees, in the same sense as CameraPose.roll.
@export var rolls := PackedFloat32Array()
## Vertical field of view per frame, degrees.
@export var fovs := PackedFloat32Array()
## Frames that start a new shot: the camera jumps there, never blends in from the frame before.
@export var cuts := PackedInt32Array()
## Where the source clip's top bone puts the body per frame (Star Rail hides or moves the whole body with it,
## and our clips drop that bone). Empty = the body stays where it stands.
@export var body_offsets := PackedVector3Array()
## From this frame on camera and body are measured from the middle of the enemies instead of from the hero (0 = never).
## Star Rail records its later shots round the enemies; the way to them is longer in our arena.
@export var at_enemies_from := 0
## The body takes the clip's first pose at once, as the camera cuts too. False = it glides there from its last pose.
@export var body_cuts := false


func frame_count() -> int:
	return positions.size()


## The last frame that plays (see `end_frame`).
func last_frame() -> int:
	var last := maxi(frame_count() - 1, 0)
	return mini(end_frame, last) if end_frame > 0 else last


## Seconds from the first frame to the last one that plays.
func duration() -> float:
	return float(last_frame()) / float(maxi(fps, 1))


## The pose `t` seconds in, in the character's space (look = a point one unit along the view). Between two
## frames it blends, except across a cut: there it holds the frame before until the cut frame.
func pose_at(t: float) -> CameraPose:
	var n := frame_count()
	if n == 0:
		return CameraPose.new()
	var f := _skipped(clampf(t * float(maxi(fps, 1)), 0.0, float(n - 1)))
	var i := mini(int(floor(f)), n - 1)
	var j := mini(i + 1, n - 1)
	var w := f - float(i)
	if j != i and (cuts.has(j) or _skip_starts(j)):
		w = 0.0
	var dir := looks[i].lerp(looks[j], w) if looks.size() == n else Vector3.FORWARD
	if dir.length_squared() < 0.000001:  # tune-ok
		dir = looks[i] if looks.size() == n else Vector3.FORWARD
	var pos := positions[i].lerp(positions[j], w)
	var roll := lerpf(rolls[i], rolls[j], w) if rolls.size() == n else 0.0
	var fov := lerpf(fovs[i], fovs[j], w) if fovs.size() == n else 45.0  # a broken track only  # tune-ok
	return CameraPose.make(pos, pos + dir.normalized(), roll, fov)


## Frame `f` with the `skips` applied: inside a skipped stretch, its end frame.
func _skipped(f: float) -> float:
	for k in range(0, skips.size() - 1, 2):  # tune-ok
		if f >= float(skips[k]) and f < float(skips[k + 1]):
			return float(skips[k + 1])
	return f


## True when a skipped stretch starts at frame `f` (the pose jumps there, like a cut).
func _skip_starts(f: int) -> bool:
	for k in range(0, skips.size() - 1, 2):  # tune-ok
		if skips[k] == f:
			return true
	return false


## The body offset `t` seconds in (zero when the track has none). Never blends across a cut.
func body_offset_at(t: float) -> Vector3:
	var n := body_offsets.size()
	if n == 0:
		return Vector3.ZERO
	var f := clampf(t * float(maxi(fps, 1)), 0.0, float(n - 1))
	var i := mini(int(floor(f)), n - 1)
	var j := mini(i + 1, n - 1)
	var w := 0.0 if (j != i and cuts.has(j)) else f - float(i)
	return body_offsets[i].lerp(body_offsets[j], w)


## What is added to the camera's and the body's place `t` seconds in: `to_enemies` (the middle of the enemies in the
## character's space) once the shots are measured from them (see `at_enemies_from`).
func shift_at(t: float, to_enemies: Vector3) -> Vector3:
	var f := int(floor(_skipped(clampf(t * float(maxi(fps, 1)), 0.0, float(maxi(frame_count() - 1, 0))))))
	return to_enemies if at_enemies_from > 0 and f >= at_enemies_from else Vector3.ZERO


## The pose `t` seconds in, placed in the world by `frame` (the character model's global transform).
func world_pose(frame: Transform3D, t: float, to_enemies := Vector3.ZERO) -> CameraPose:
	var local := pose_at(t)
	var pos := frame * (local.position + shift_at(t, to_enemies))
	var dir := (frame.basis.orthonormalized() * (local.look - local.position)).normalized()
	return CameraPose.make(pos, pos + dir, local.roll, local.fov)


## Problems for the content validator: arrays of different lengths, no frames, a cut outside the track.
func problems() -> Array[String]:
	var out: Array[String] = []
	var n := frame_count()
	if n < 2:  # tune-ok
		out.append("camera track %s: fewer than 2 frames" % id)
	if fps <= 0:
		out.append("camera track %s: fps must be above 0" % id)
	if looks.size() != n or rolls.size() != n or fovs.size() != n:
		out.append("camera track %s: positions, looks, rolls and fovs must have one entry per frame" % id)
	if not body_offsets.is_empty() and body_offsets.size() != n:
		out.append("camera track %s: body_offsets must be empty or have one entry per frame" % id)
	if end_frame < 0 or (end_frame > 0 and end_frame >= n):
		out.append("camera track %s: end_frame %d is outside the track" % [id, end_frame])
	if at_enemies_from != 0 and not cuts.has(at_enemies_from):
		out.append("camera track %s: at_enemies_from %d must be a cut" % [id, at_enemies_from])
	for c in cuts:
		if c <= 0 or c >= n:
			out.append("camera track %s: cut at frame %d is outside the track" % [id, c])
	if skips.size() % 2 != 0:  # tune-ok
		out.append("camera track %s: skips must be frame pairs (from, to)" % id)
	for k in range(0, skips.size() - 1, 2):  # tune-ok
		if skips[k] <= 0 or skips[k] >= skips[k + 1] or skips[k + 1] > last_frame():
			out.append("camera track %s: skip %d-%d is not inside the track in order" % [id, skips[k], skips[k + 1]])
		elif not cuts.has(skips[k + 1]):
			out.append("camera track %s: skip %d-%d must end on a cut" % [id, skips[k], skips[k + 1]])
	for f in fovs:
		if f <= 0.0 or f >= 180.0:  # tune-ok
			out.append("camera track %s: a field of view is outside 0-180 degrees" % id)
			break
	return out

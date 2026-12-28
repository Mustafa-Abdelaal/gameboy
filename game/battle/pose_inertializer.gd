class_name PoseInertializer
extends SkeletonModifier3D
## The clip switch fade (inertialization). When the clip changes, the AnimationPlayer switches at
## once (no cross-fade), so the new clip moves from its first frame and its hit marks keep their
## timing. This bone helper remembers the pose it showed last frame; on the first frame after a
## switch it takes the difference between that pose and the new clip's pose, adds it back on top
## of the new clip, and fades it to nothing over a fade time that grows with how far apart the
## two poses were. Hands therefore glide from where they were instead of teleporting.
##
## Runs first among the bone helpers (CombatantView._add_bone_helper, kind "inertialization"), so
## look-at, squash and the cloth springs all work on the smoothed pose. It advances only when the
## skeleton does (the fighter's own clock), so a hit-stop holds the fade too.
## Numbers: MotionSmoothing (inertia_*), content/animation_map/motion_smoothing.tres.

var settings: MotionSmoothing
## The gap of the last switch: the farthest any bone was between the old and the new pose, in metres.
var last_gap := 0.0
## The fade time picked for the last switch, in seconds.
var last_fade_time := 0.0

var _pending := false  # a switch happened; take the offset on the next pass
var _pending_settle := false  # that switch is a move settling back into idle
var _fading := false
var _elapsed := 0.0
var _last_rot: Array[Quaternion] = []  # the pose shown last pass (this helper's output)
var _last_pos := PackedVector3Array()
var _off_rot: Array[Quaternion] = []  # old pose relative to the new one, per bone, fading away
var _off_pos := PackedVector3Array()


## Call right after the AnimationPlayer switched clips (play, a restart, or a queued clip starting).
## `settle` = a move is settling back into idle (MotionSmoothing.inertia_settle_min applies).
func switch_started(settle := false) -> void:
	_pending = true
	_pending_settle = settle


## The new clip shows its own pose at once: for a switch that the camera cuts on, where nobody saw the old pose.
func cut() -> void:
	_pending = false
	_fading = false


## True while an old-pose difference is still being faded out.
func is_fading() -> bool:
	return _fading


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or settings == null:
		return
	var n := sk.get_bone_count()
	if _pending:
		_pending = false
		if _last_rot.size() == n:
			_take_offset(sk, n)
	if _fading:
		_elapsed += delta
		var w := settings.inertia_weight(_elapsed, last_fade_time)
		if w <= 0.0:
			_fading = false
		else:
			for i in n:
				sk.set_bone_pose_rotation(i, (Quaternion.IDENTITY.slerp(_off_rot[i], w) * sk.get_bone_pose_rotation(i)).normalized())
				sk.set_bone_pose_position(i, sk.get_bone_pose_position(i) + _off_pos[i] * w)
	_remember(sk, n)


## Offset per bone = last shown pose relative to the new clip's pose. A switch during a fade
## starts from what was on screen, so fades chain without a jump.
func _take_offset(sk: Skeleton3D, n: int) -> void:
	_off_rot.resize(n)
	_off_pos.resize(n)
	for i in n:
		var off := _last_rot[i] * sk.get_bone_pose_rotation(i).inverse()
		if off.w < 0.0:
			off = -off  # the short way round
		_off_rot[i] = off.normalized()
		_off_pos[i] = _last_pos[i] - sk.get_bone_pose_position(i)
	last_gap = _gap(sk, n)
	last_fade_time = settings.inertia_fade_time(last_gap, _pending_settle)
	_elapsed = 0.0
	_fading = true


## The farthest any bone is between the last shown pose and the new clip's pose, in world metres.
func _gap(sk: Skeleton3D, n: int) -> float:
	var old: Array[Transform3D] = []
	old.resize(n)
	var done := PackedByteArray()
	done.resize(n)
	var world := sk.global_transform.basis
	var worst := 0.0
	for i in n:
		var at := _old_global(sk, i, old, done)
		worst = maxf(worst, (world * (at.origin - sk.get_bone_global_pose(i).origin)).length())
	return worst


## Global (skeleton space) transform of bone `i` in the last shown pose, built down the parent chain.
func _old_global(sk: Skeleton3D, i: int, old: Array[Transform3D], done: PackedByteArray) -> Transform3D:
	if done[i] == 0:
		var local := Transform3D(Basis(_last_rot[i]) * Basis.from_scale(sk.get_bone_pose_scale(i)), _last_pos[i])
		var parent := sk.get_bone_parent(i)
		old[i] = _old_global(sk, parent, old, done) * local if parent >= 0 else local
		done[i] = 1
	return old[i]


func _remember(sk: Skeleton3D, n: int) -> void:
	_last_rot.resize(n)
	_last_pos.resize(n)
	for i in n:
		_last_rot[i] = sk.get_bone_pose_rotation(i)
		_last_pos[i] = sk.get_bone_pose_position(i)

class_name HeadLook
extends SkeletonModifier3D
## Turns the head toward a point (who the fighter is hitting, or who is hitting it), then eases
## back. The turn is added on top of the clip's own head pose, so a clip's nod or bow stays.
## Runs after the clip switch fade and before the cloth springs (CombatantView._add_bone_helper,
## kind "look_at"). It advances only when the skeleton does (the fighter's own clock), so a
## hit-stop holds the turn too. While a face is held (`living`) the head also turns, nods and tilts a little on
## three slow waves, on top of the aim. Numbers: HeadLookConfig, content/presentation/head_look.tres.

var settings: HeadLookConfig
var view: CombatantView  # whose forward and chest the angles are measured from
var bone := -1
var living := false  # a face is held: the slow life of the head

var _life_seconds := 0.0  # into the waves
var _life_share := 0.0  # 0 to 1, fading in and out
var _life := Vector3.ZERO  # yaw, pitch, roll now, radians

var _point := Vector3.ZERO  # world
var _looking := false
var _t := 0.0  # seconds since the last look() or release()
var _from := Vector2.ZERO  # the angles at that moment (yaw, pitch), radians
var _angles := Vector2.ZERO  # the angles now
var _thing := Callable()  # follow(): gives the world point of what the head follows, or null while there is none
var _left := 0.0  # follow(): seconds still to go


## Index of the first of `cfg.head_bones` the skeleton has, or -1.
static func head_bone_in(skeleton: Skeleton3D, cfg: HeadLookConfig) -> int:
	for bone_name in cfg.head_bones:
		var i := skeleton.find_bone(bone_name)
		if i >= 0:
			return i
	return -1


## Yaw (positive = to the left) and pitch (positive = up) in radians from the body's `forward` to
## `to` (both world), inside the limits. Zero when the target is too far behind.
static func wanted_angles(forward: Vector3, to: Vector3, cfg: HeadLookConfig, notice := false) -> Vector2:
	var ahead := Vector3(forward.x, 0.0, forward.z)
	var flat := Vector3(to.x, 0.0, to.z)
	if ahead.is_zero_approx() or flat.is_zero_approx():
		return Vector2.ZERO
	var yaw := ahead.signed_angle_to(flat, Vector3.UP)
	if absf(yaw) > deg_to_rad(cfg.give_up_degrees):
		return Vector2.ZERO
	var max_yaw := deg_to_rad(cfg.notice_yaw_degrees if notice else cfg.max_yaw_degrees)
	var max_pitch := deg_to_rad(cfg.notice_pitch_degrees if notice else cfg.max_pitch_degrees)
	return Vector2(clampf(yaw, -max_yaw, max_yaw), clampf(atan2(to.y, flat.length()), -max_pitch, max_pitch))


## Start turning toward the world point `point`, from wherever the head is now.
func look(point: Vector3) -> void:
	_thing = Callable()
	_point = point
	_looking = true
	_from = _angles
	_t = 0.0


## Turn toward what `thing` gives (a world point, or null while there is none) and follow it for `seconds`.
func follow(thing: Callable, seconds: float) -> void:
	_thing = thing
	_left = seconds
	_looking = false
	_from = _angles
	_t = 0.0


func is_following() -> bool:
	return _thing.is_valid()


## Ease back to the clip's own pose.
func release() -> void:
	_thing = Callable()
	if not _looking:
		return
	_looking = false
	_from = _angles
	_t = 0.0


## Drop the turn at once (a teleport).
func reset() -> void:
	_thing = Callable()
	_looking = false
	_angles = Vector2.ZERO
	_from = Vector2.ZERO
	living = false
	_life_share = 0.0
	_life_seconds = 0.0
	_life = Vector3.ZERO


## The life of a held face now as (yaw, pitch, roll) radians.
func life() -> Vector3:
	return _life


## Moves the life of a held face `delta` seconds on.
func advance_life(delta: float) -> void:
	if delta <= 0.0 or settings.life_fade_seconds <= 0.0:
		return
	_life_share = move_toward(_life_share, 1.0 if living else 0.0, delta / settings.life_fade_seconds)
	if _life_share <= 0.0:
		_life_seconds = 0.0
		_life = Vector3.ZERO
		return
	_life_seconds += delta
	var turns := _life_seconds * 60.0 * TAU  # tune-ok
	_life = Vector3(
			deg_to_rad(settings.life_turn_degrees) * sin(turns / settings.life_turn_frames),
			deg_to_rad(settings.life_nod_degrees) * sin(turns / settings.life_nod_frames),
			deg_to_rad(settings.life_tilt_degrees) * sin(turns / settings.life_tilt_frames)) * smoothstep(0.0, 1.0, _life_share)


## The turn now as (yaw, pitch) radians.
func angles() -> Vector2:
	return _angles


## Moves the turn `delta` seconds on. `wanted` = wanted_angles() toward the point.
func advance(delta: float, wanted: Vector2) -> void:
	_t += delta
	if is_following():
		_left -= delta
		if _left <= 0.0:
			release()
	elif _looking and _t >= settings.blend_in + settings.hold:
		release()
	var goal := wanted * settings.weight if _looking else Vector2.ZERO
	var time := settings.blend_in if _looking else settings.blend_out
	_angles = _from.lerp(goal, smoothstep(0.0, 1.0, _t / time) if time > 0.0 else 1.0)


func _see() -> void:
	var at: Variant = _thing.call()
	if at == null:
		return  # not there yet, or gone: the head stays where it is
	_point = at
	if not _looking:
		_looking = true
		_from = _angles
		_t = 0.0


## The world rotation the turn adds (identity when not turned), for anything that follows the head.
func world_turn() -> Basis:
	if view == null or (_angles.is_zero_approx() and _life.is_zero_approx()):
		return Basis.IDENTITY
	var forward := _forward()
	var right := forward.cross(Vector3.UP).normalized()
	return Basis(Vector3.UP, _angles.x + _life.x) * Basis(right, _angles.y + _life.y) * Basis(forward, _life.z)


func _forward() -> Vector3:
	var back := view.global_transform.basis.z
	return -Vector3(back.x, 0.0, back.z).normalized()


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or settings == null or view == null or bone < 0:
		return
	if is_following():
		_see()
	var from := sk.global_transform * sk.get_bone_global_pose(bone).origin if is_following() else view.chest_position()  # near things: from the eyes
	var wanted := wanted_angles(_forward(), _point - from, settings, is_following()) if _looking else Vector2.ZERO
	advance(delta, wanted)
	advance_life(delta)
	if _angles.is_zero_approx() and _life.is_zero_approx():
		return
	var space := sk.global_transform.basis.orthonormalized()
	var turn := (space.inverse() * world_turn() * space).get_rotation_quaternion()
	var parent := sk.get_bone_parent(bone)
	var up_chain := sk.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(bone, (up_chain.inverse() * turn * up_chain * sk.get_bone_pose_rotation(bone)).normalized())

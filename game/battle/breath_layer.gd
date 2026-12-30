class_name BreathLayer
extends SkeletonModifier3D
## Breath and posture on top of the clip a fighter plays (docs/plans/motion-layers.md, layer 2): chest, shoulders and upper
## back move together after a small hand-made clip, the arms and the head keep their direction, the hips and legs are never
## touched. Runs after the clip switch fade and before the head turn, the grip and the cloth (CombatantView._add_bone_helper,
## kind "breath"), and advances only when the skeleton does (the fighter's own clock): a hit-stop holds it, slow motion slows it.
##
## Over a loop he waits in, it plays the calm clip and the posture clip. In a move it waits until the clip holds a pose
## (chest and arms nearly still) and then breathes in; as soon as the body acts it is gone. Which clips get it, how
## strongly and all other numbers: BreathData, content/presentation/breath.tres.

var data: BreathData
var skin_ids: Array[StringName] = []
## False while the body must not breathe at all (defeated).
var alive := true

var _spine := -1
var _chest := -1
var _neck := -1  # -1 = no bone between chest and head
var _head := -1  # -1 = no head bone by a known name
var _collars := PackedInt32Array()  # left, right
var _arms := PackedInt32Array()
var _to_body := {}  # bone -> its rest rotation seen from the body's own directions (x = left, y = up, z = ahead)
var _chains := {}  # arm or head bone -> the bones from the spine down to its parent

var _clip := ""
var _clip_loops := false
var _clip_at := 0.0
var _wanted := 0.0  # the strength over the clip now
var _pauses := PackedFloat32Array()
var _pace := 1.0
var _begin := 0.0  # where in the calm clips this fighter starts, as a share
var _loop_share := 0.0  # how far the calm clips are faded in, 0 to 1
var _loop_strength := 0.0
var _loop_time := 0.0
var _held_share := 0.0
var _held_strength := 0.0
var _held_time := 0.0
var _was: Array[Quaternion] = []  # chest and arms at the last step


## The layer for `skeleton`, or null when it lacks the bones. `who` = the fighter's key: it sets his own pace.
static func create(skeleton: Skeleton3D, settings: BreathData, ids: Array[StringName], who: StringName) -> BreathLayer:
	var layer := BreathLayer.new()
	layer.name = "Breath"
	layer.data = settings
	layer.skin_ids = ids
	if not layer._find_bones(skeleton):
		layer.free()
		return null
	var luck := RandomNumberGenerator.new()
	luck.seed = String(who).hash()  # the same fighter always gets the same
	layer._pace = 1.0 + luck.randf_range(-settings.spread, settings.spread)
	layer._begin = luck.randf()
	return layer


static func _first(skeleton: Skeleton3D, names: Array[StringName]) -> int:
	for bone_name in names:
		var bone := skeleton.find_bone(bone_name)
		if bone >= 0:
			return bone
	return -1


func _find_bones(sk: Skeleton3D) -> bool:
	_collars = [_first(sk, data.collar_left), _first(sk, data.collar_right)]
	_arms = [_first(sk, data.arm_left), _first(sk, data.arm_right)]
	if _collars.has(-1) or _arms.has(-1):
		return false
	_chest = sk.get_bone_parent(_collars[0])
	if _chest < 0 or sk.get_bone_parent(_collars[1]) != _chest:
		return false
	_spine = sk.get_bone_parent(_chest)
	if _spine < 0 or sk.get_bone_parent(_spine) < 0:
		return false
	for arm in _arms:
		if not _add_chain(sk, arm):
			return false
	_head = _first(sk, data.head)
	if _head >= 0 and _add_chain(sk, _head):
		var above: Array = _chains[_head]
		# The neck is the one after spine and chest.
		_neck = above[2] if above.size() > 2 else -1  # tune-ok
	else:
		_head = -1
	# The body's own directions, from where the bones are in the model's rest pose.
	var left := sk.get_bone_global_rest(_arms[0]).origin - sk.get_bone_global_rest(_arms[1]).origin
	var up := sk.get_bone_global_rest(_chest).origin - sk.get_bone_global_rest(sk.get_bone_parent(_spine)).origin
	var ahead := left.cross(up)
	if ahead.is_zero_approx():
		return false
	left = left.normalized()
	ahead = ahead.normalized()
	var from_body := Basis(left, ahead.cross(left), ahead).get_rotation_quaternion()
	for bone: int in [_spine, _chest, _collars[0], _collars[1], _neck, _head]:
		if bone >= 0:
			_to_body[bone] = from_body.inverse() * sk.get_bone_global_rest(bone).basis.get_rotation_quaternion()
	return true


func _add_chain(sk: Skeleton3D, to: int) -> bool:
	var chain: Array[int] = []
	var bone := sk.get_bone_parent(to)
	while bone >= 0 and bone != _spine:
		chain.push_front(bone)
		bone = sk.get_bone_parent(bone)
	chain.push_front(_spine)
	_chains[to] = chain
	return bone == _spine and chain.has(_chest)


## What the fighter plays now; called at every step before the skeleton advances. `loops` = he waits in it.
func plays(clip: String, at: float, loops: bool) -> void:
	_clip_at = at
	if clip == _clip and loops == _clip_loops:
		return
	_clip = clip
	_clip_loops = loops
	_wanted = data.strength_for(skin_ids, clip, loops) if not clip.is_empty() else 0.0
	_pauses = data.pauses_for(skin_ids, clip)


## How much of the layer is there now, 0 to 1 times the clip's strength.
func amount() -> float:
	return maxf(_loop_strength * _eased(_loop_share), _held_strength * _eased(_held_share))


func _eased(share: float) -> float:
	return smoothstep(0.0, 1.0, share)


func _is_paused() -> bool:
	for i in range(0, _pauses.size(), 2):  # tune-ok
		if _clip_at >= _pauses[i] and _clip_at < _pauses[i + 1]:
			return true
	return false


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if delta > 0.0:
		_advance(sk, delta)
	var calm := _loop_strength * _eased(_loop_share)
	var held := _held_strength * _eased(_held_share)
	if calm > 0.0 or held > 0.0:
		_lay_over(sk, calm, held)


func _advance(sk: Skeleton3D, delta: float) -> void:
	var on := _wanted if alive and not _is_paused() else 0.0
	var still := 0.0
	if on > 0.0 and not _clip_loops:
		still = 1.0 - smoothstep(data.still_speed, data.moving_speed, _speed(sk, delta))
	else:
		_was.clear()
	if on > 0.0 and _clip_loops:
		_loop_strength = on if _loop_share == 0.0 else move_toward(_loop_strength, on, delta / data.fade_in)
	elif on > 0.0:
		_held_strength = on if _held_share == 0.0 else move_toward(_held_strength, on, delta / data.fade_in)
	_loop_share = _toward(_loop_share, 1.0 if on > 0.0 and _clip_loops else 0.0, delta)
	_held_share = _toward(_held_share, still, delta)
	_loop_time = _loop_time + delta * _pace if _loop_share > 0.0 else _begin * data.calm.length
	_held_time = _held_time + delta * _pace if _held_share > 0.0 else 0.0


func _toward(share: float, goal: float, delta: float) -> float:
	return move_toward(share, goal, delta / (data.fade_in if goal > share else data.fade_out))


## The fastest turn of chest and arms since the last step, in degrees a second. The first step of a clip counts as fast.
func _speed(sk: Skeleton3D, delta: float) -> float:
	var now: Array[Quaternion] = []
	for bone: int in [_chest, _arms[0], _arms[1]]:
		now.append(sk.get_bone_global_pose(bone).basis.get_rotation_quaternion())
	var fastest := INF if _was.is_empty() else 0.0
	for i in _was.size():
		fastest = maxf(fastest, rad_to_deg(_was[i].angle_to(now[i])) / delta)
	_was = now
	return fastest


## The degrees the layer adds to `part` now (see BreathData for what they mean).
func _degrees(part: StringName, calm: float, held: float) -> Vector3:
	var out := Vector3.ZERO
	if calm > 0.0:
		out += calm * (_read(data.calm, part, _loop_time) + _read(data.posture, part, _loop_time))
	if held > 0.0:
		out += held * _read(data.held, part, _held_time)
	return out


static func _read(clip: Animation, part: StringName, at: float) -> Vector3:
	var track := clip.find_track(NodePath(BreathData.TRACK % part), Animation.TYPE_VALUE)
	return clip.value_track_interpolate(track, fposmod(at, clip.length)) if track >= 0 else Vector3.ZERO


func _lay_over(sk: Skeleton3D, calm: float, held: float) -> void:
	var before := {}
	for bone: int in _chains:
		before[bone] = _down(sk, _chains[bone])
	_turn(sk, _spine, _lean(_degrees(&"spine", calm, held)))
	_turn(sk, _chest, _lean(_degrees(&"chest", calm, held)))
	if _neck >= 0:
		_turn(sk, _neck, _lean(_degrees(&"neck", calm, held)))
	var lift := _degrees(&"shoulders", calm, held)
	for side in _collars.size():
		var way := 1.0 if side == 0 else -1.0
		_turn(sk, _collars[side], Quaternion.from_euler(Vector3(0.0, deg_to_rad(lift.y) * way, deg_to_rad(lift.x) * way)))
	for bone: int in _chains:
		sk.set_bone_pose_rotation(bone, (_down(sk, _chains[bone]).inverse() * before[bone] * sk.get_bone_pose_rotation(bone)).normalized())
	if _head >= 0:
		_turn(sk, _head, _lean(_degrees(&"head", calm, held)))


## (leaning back, turning left, tilting left) in degrees as a turn in the body's own directions.
static func _lean(degrees: Vector3) -> Quaternion:
	return Quaternion.from_euler(Vector3(-deg_to_rad(degrees.x), deg_to_rad(degrees.y), -deg_to_rad(degrees.z)))


## Turns a bone by `turn`, given in the directions the body has at this bone: a hero lying down breathes up, not along the floor.
func _turn(sk: Skeleton3D, bone: int, turn: Quaternion) -> void:
	var rest: Quaternion = _to_body[bone]
	sk.set_bone_pose_rotation(bone, (sk.get_bone_pose_rotation(bone) * rest.inverse() * turn * rest).normalized())


static func _down(sk: Skeleton3D, chain: Array) -> Quaternion:
	var out := Quaternion.IDENTITY
	for bone: int in chain:
		out *= sk.get_bone_pose_rotation(bone)
	return out

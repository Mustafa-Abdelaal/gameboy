class_name EyeGaze
extends SkeletonModifier3D
## Turns a fighter's eyes (FaceGaze): at the target, the camera, away, down or straight ahead, as the face's
## `face` cue or expression asks, inside the hero's limits, measured from the head as it is after the head turn.
## Also sizes the iris per expression, lets the lids follow (through FacePlayer.follow_lids) and makes the small
## glance that keeps a held face alive. A bone helper of kind "eyes", after "look_at": it moves on the fighter's
## own clock, so a hit-stop holds it. Angles in degrees: x = to her own left, y = up.

const FPS := 60.0  # tune-ok

var face: FacePlayer
var set_of: FaceSet
var data: FaceGaze
var head := -1
var eyes := PackedInt32Array()
var irises := PackedInt32Array()
## Gives the world point of who the look `target` means, or null.
var target := Callable()

var _side := Vector3.RIGHT  # the skeleton's own "her left"
var _ahead := Vector3.BACK
var _now := Vector2.ZERO
var _from := Vector2.ZERO
var _t := 0.0  # frames into the move
var _length := 0.0  # frames the move takes
var _wanted_before := Vector2.ZERO
var _look_before: StringName = &""
var _glance := Vector2.ZERO
var _glance_left := 0.0
var _glance_wait := 0.0
var _change := -1  # FacePlayer.change_count() the iris and glance know of
var _iris := 1.0
var _iris_from := 1.0
var _lid_share := 0.0
var _rng := RandomNumberGenerator.new()


## The helper for this face on this skeleton, or null when the face has no gaze data or the model lacks
## the bones. The caller adds it under the skeleton, after the head turn.
static func create(player: FacePlayer, skeleton: Skeleton3D) -> EyeGaze:
	var gaze_data := player.face_set().gaze
	if gaze_data == null or gaze_data.eye_bones.size() != 2:  # tune-ok
		return null
	var head_index := skeleton.find_bone(gaze_data.head_bone)
	var found := PackedInt32Array()
	for bone_name in gaze_data.eye_bones:
		var i := skeleton.find_bone(bone_name)
		if i >= 0:
			found.append(i)
	if head_index < 0 or found.size() != 2:  # tune-ok
		return null
	var out := EyeGaze.new()
	out.name = "EyeGaze"
	out.face = player
	out.set_of = player.face_set()
	out.data = gaze_data
	out.head = head_index
	out.eyes = found
	for bone_name in gaze_data.iris_bones:
		var i := skeleton.find_bone(bone_name)
		if i >= 0:
			out.irises.append(i)
	var side := skeleton.get_bone_global_rest(found[0]).origin - skeleton.get_bone_global_rest(found[1]).origin
	side.y = 0.0
	if not side.is_zero_approx():
		out._side = side.normalized()
		out._ahead = out._side.cross(Vector3.UP)
	out._rng.randomize()
	return out


## Glances come from this seed on, for tests.
func seed_glances(value: int) -> void:
	_rng.seed = value


## The common direction of both eyes now, before each eye's own limit.
func angles() -> Vector2:
	return _now


## The direction of one eye now (0 = her left), inside that eye's limits.
func eye_angles(eye: int) -> Vector2:
	var yaw := clampf(_now.x, -data.inward_degrees, data.outward_degrees) if eye == 0 \
			else clampf(_now.x, -data.outward_degrees, data.inward_degrees)
	return Vector2(yaw, clampf(_now.y, -data.down_degrees, data.up_degrees))


func iris_size() -> float:
	return _iris


func is_glancing() -> bool:
	return _glance_left > 0.0


## The face's height on screen as a share of the picture's height; 0 without a camera or out of view.
func face_share() -> float:
	var sk := get_skeleton()
	if sk == null or not is_inside_tree():
		return 0.0
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return 0.0
	var middle := sk.global_transform * sk.get_bone_global_pose(head).origin
	if not camera.is_position_in_frustum(middle):
		return 0.0
	var half := camera.global_basis.y.normalized() * data.face_metres * 0.5 * sk.global_basis.get_scale().y  # tune-ok
	var tall := camera.unproject_position(middle + half).distance_to(camera.unproject_position(middle - half))
	return tall / get_viewport().get_visible_rect().size.y


## Moves the eyes `delta` seconds of the fighter's clock on. 0 (a hit-stop) changes nothing.
func advance(delta: float) -> void:
	if delta <= 0.0 or get_skeleton() == null:
		return
	var frames := delta * FPS
	var expression := face.current_expression()
	if face.change_count() != _change:
		_change = face.change_count()
		_iris_from = _iris
		_glance_left = 0.0
		_glance_wait = 0.0
	var iris_goal := lerpf(1.0, set_of.iris_sizes.get(expression, 1.0), face.strength())
	_iris = lerpf(_iris_from, iris_goal, face.part_weight(&"gaze"))

	var look := face.look_wanted()
	var active := not data.cue_only or look != &""
	if look == &"" and not data.cue_only:
		look = set_of.looks.get(expression, &"")
	var base := _direction(look) if active else Vector2.ZERO
	var glance_before := _glance
	_tick_glance(frames, active, expression, base)
	var wanted := _limited(base + _glance)
	if look != _look_before or _glance != glance_before or wanted.distance_to(_wanted_before) > data.jump_degrees:
		_from = _now
		_t = 0.0
		var far := wanted.distance_to(_now)
		var cut := face.was_cut() and face.since_change() <= delta * 1.5  # tune-ok
		_length = 0.0 if cut else data.move_frames(far)
		if not cut and far >= data.blink_from_degrees:
			face.blink_now()
	_look_before = look
	_wanted_before = wanted
	_t += frames
	_now = _from.lerp(wanted, smoothstep(0.0, 1.0, _t / _length)) if _length > 0.0 else wanted

	if not data.lid_follow.is_empty():
		_lid_share = move_toward(_lid_share, 0.0 if set_of.eyes_shut.has(expression) else 1.0, frames / data.lid_follow_frames)
		face.follow_lids(eye_angles(0).y * _lid_share, data.lid_follow)


## Where a look points, inside what either eye may do.
func _direction(look: StringName) -> Vector2:
	match look:
		&"away":
			return _limited(data.away_degrees)
		&"down":
			return Vector2(0.0, -data.down_degrees)
		&"camera":
			var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
			return _toward(camera.global_position) if camera != null else Vector2.ZERO
		&"target":
			var point: Variant = target.call() if target.is_valid() else null
			return _toward(point) if point != null else Vector2.ZERO
	return Vector2.ZERO


func _limited(wanted: Vector2) -> Vector2:
	var side := maxf(data.inward_degrees, data.outward_degrees)  # one eye may go farther than the other
	return Vector2(clampf(wanted.x, -side, side), clampf(wanted.y, -data.down_degrees, data.up_degrees))


## From the head as it is turned now to a world point. Behind her: straight ahead.
func _toward(point: Vector3) -> Vector2:
	var sk := get_skeleton()
	var middle := (sk.get_bone_global_pose(eyes[0]).origin + sk.get_bone_global_pose(eyes[1]).origin) * 0.5  # tune-ok
	var d := _head_turn(sk).inverse() * (sk.global_transform.affine_inverse() * point - middle)
	var front := d.dot(_ahead)
	if front <= 0.0:
		return Vector2.ZERO
	var side := d.dot(_side)
	return _limited(Vector2(rad_to_deg(atan2(side, front)), rad_to_deg(atan2(d.y, Vector2(side, front).length()))))


## How far the head is turned from its rest, in the skeleton's space.
func _head_turn(sk: Skeleton3D) -> Basis:
	return sk.get_bone_global_pose(head).basis.orthonormalized() * sk.get_bone_global_rest(head).basis.orthonormalized().inverse()


func _tick_glance(frames: float, active: bool, expression: StringName, base: Vector2) -> void:
	_glance_wait -= frames
	var may := active and data.glance_degrees > 0.0 and face.is_held() \
			and face.since_change() * FPS >= data.glance_after_frames \
			and not set_of.eyes_shut.has(expression) and not set_of.stare.has(expression)
	if _glance_left > 0.0:
		_glance_left -= frames
		if _glance_left <= 0.0 or not may or face.near_contact(0.0) or face_share() < data.glance_face_share:
			_glance_left = 0.0
			_glance = Vector2.ZERO
		return
	_glance = Vector2.ZERO
	if not may or _glance_wait > 0.0 or face.is_swinging() or face_share() < data.glance_face_share:
		return
	var length := _rng.randf_range(data.glance_min_frames, data.glance_max_frames)
	if face.near_contact(length / FPS):
		return
	_glance_left = length
	_glance_wait = _rng.randf_range(data.glance_wait_min_frames, data.glance_wait_max_frames)
	# toward the side with room; either one from the middle
	var way := -signf(base.x) if not is_zero_approx(base.x) else (1.0 if _rng.randf() < 0.5 else -1.0)  # tune-ok
	_glance = Vector2(way * data.glance_degrees, 0.0)


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or face == null:
		return
	advance(delta)
	for bone in irises:
		if not is_equal_approx(_iris, 1.0):
			sk.set_bone_pose_scale(bone, sk.get_bone_pose_scale(bone) * _iris)
	if _now.is_zero_approx():
		return
	var turned := _head_turn(sk)
	var back := turned.inverse()
	for i in eyes.size():
		var at := eye_angles(i)
		var turn := (turned * Basis(Vector3.UP, deg_to_rad(at.x)) * Basis(_side, -deg_to_rad(at.y)) * back).get_rotation_quaternion()
		var parent := sk.get_bone_parent(eyes[i])
		var up_chain := sk.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
		sk.set_bone_pose_rotation(eyes[i], (up_chain.inverse() * turn * up_chain * sk.get_bone_pose_rotation(eyes[i])).normalized())

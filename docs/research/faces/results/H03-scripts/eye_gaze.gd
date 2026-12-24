class_name EyeGaze
extends SkeletonModifier3D
## Plays an eye track (example_thinks_then_sees.json): where the eyes look, lids that follow them, chosen blinks, iris
## size and eye-light size. NOT YET RUN IN GODOT: only its arithmetic was checked (recipe_check.py, check_gaze.py).
## Add it right AFTER HeadLook: put &"eyes" after &"look_at" in CombatantView.BONE_HELPER_ORDER, then
##   _add_bone_helper(_skeleton, eyes, &"eyes")
## It runs inside _skeleton.advance(step), which comes after _face.tick(step), so this frame's expression is already on
## the shapes and the lid follow is laid over it. A hit-stop holds the eyes with the rest of the body.
## Angles in degrees, from straight ahead of the face: yaw + = her own left, pitch + = up. Frames are 1/60 s.

const FPS := 60.0
## close, shut, open (frames), depth. The same table as check_gaze.py.
const BLINKS := {"normal": [3, 1, 4, 1.0], "snap": [2, 1, 3, 1.0], "half": [3, 2, 4, 0.5], "slow": [8, 6, 12, 1.0],
		"long": [8, 16, 12, 1.0], "double": [3, 1, 3, 1.0]}
const LET_GO_FRAMES := 8.0

@export var turn_bones: Array[StringName] = [&"+EyeBone L A01", &"+EyeBone R A01"]  # her left eye first
@export var iris_bones: Array[StringName] = [&"+EyeBone L A02", &"+EyeBone R A02"]  # empty: this face has no iris scaling
@export var head_bone := &"Head"
@export var inward := 6.0   # toward the nose
@export var outward := 10.0 # toward the ear
@export var up := 5.0
@export var down := 8.0
@export var light_shape := &"Star_Small"  # made by add_star_shape.py; size of the light = 1 - weight

var lids: MeshInstance3D   # Alice: Face_Eye
var light: MeshInstance3D  # Alice: EyeStar, may be null
var target := Callable()   # returns the world point she looks at (the enemy's face), or null

var _track := {}
var _frame := 0.0
var _key := -1
var _from := Vector2.ZERO
var _now := Vector2.ZERO
var _blinks: Array[Array] = []  # [start frame, kind]


func play(track: Dictionary) -> void:
	_track = track
	_frame = 0.0
	_key = -1
	_blinks.clear()
	for g: Dictionary in track.get("gaze", []):
		if g.get("blink", false):
			_add_blink(float(g["at"]) - 1.0, str(g["blink"]))
	for b: Dictionary in track.get("blinks", []):
		_add_blink(float(b["at"]), String(b.get("kind", "normal")))


func stop() -> void:
	_track = {}
	_now = Vector2.ZERO


func _add_blink(at: float, kind: String) -> void:
	_blinks.append([at, kind])
	if kind == "double":
		_blinks.append([at + 10.0, kind])  # 3 + 1 + 3 frames, then 3 open


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or _track.is_empty():
		return
	_frame += delta * FPS
	var length := float(_track.get("length", 60))
	var share := 1.0 - smoothstep(0.0, 1.0, (_frame - length) / LET_GO_FRAMES)  # the track ended: ease back to the clip
	if share <= 0.0:
		stop()
		return
	_move_eyes(sk)
	var iris := lerpf(1.0, _value(_track.get("pupil_scale", []), _frame, 1.0), share)
	var pitch := clampf(_now.y * share, -down, up)
	var most_inward := minf(12.0, inward + 18.0 * (1.0 - iris)) if not iris_bones.is_empty() else inward
	for i in turn_bones.size():
		var yaw := _now.x * share
		yaw = clampf(yaw, -most_inward, outward) if i == 0 else clampf(yaw, -outward, most_inward)
		_turn(sk, turn_bones[i], yaw, pitch)
	for bone_name in iris_bones:
		var b := sk.find_bone(bone_name)
		if b >= 0:
			sk.set_bone_pose_scale(b, Vector3.ONE * iris)
	if light != null:
		_set_shape(light, light_shape, 1.0 - lerpf(1.0, _value(_track.get("highlight_scale", []), _frame, 1.0), share))
	if lids != null:
		_move_lids(pitch, share)


## Each key eases from where the eyes are to its goal. The goal is read again every frame, so while the head turns
## toward the target the eyes slide back to the middle by the same amount.
func _move_eyes(sk: Skeleton3D) -> void:
	var keys: Array = _track.get("gaze", [])
	while _key + 1 < keys.size() and _frame >= float(keys[_key + 1]["at"]):
		_key += 1
		_from = _now
	if _key < 0:
		return
	var key: Dictionary = keys[_key]
	var part := smoothstep(0.0, 1.0, (_frame - float(key["at"])) / maxf(1.0, float(key["frames"])))
	_now = _from.lerp(_goal(sk, key), part)


func _goal(sk: Skeleton3D, key: Dictionary) -> Vector2:
	var wanted := Vector2(float(key.get("yaw", 0.0)), float(key.get("pitch", 0.0)))
	if key.has("look"):
		wanted = Vector2.ZERO
		var point: Variant = null
		if key["look"] == "camera" and get_viewport().get_camera_3d() != null:
			point = get_viewport().get_camera_3d().global_position
		elif key["look"] == "target" and target.is_valid():
			point = target.call()
		if point != null:
			wanted = _angles_to(sk, point)
	return Vector2(clampf(wanted.x, -outward, outward), clampf(wanted.y, -down, up))


## Angles from the face, as it is turned now, to a world point. Behind her: straight ahead.
func _angles_to(sk: Skeleton3D, point: Vector3) -> Vector2:
	var h := sk.find_bone(head_bone)
	if h < 0:
		return Vector2.ZERO
	var middle := Vector3.ZERO
	for bone_name in turn_bones:
		middle += sk.get_bone_global_pose(sk.find_bone(bone_name)).origin / turn_bones.size()
	var turned := sk.get_bone_global_pose(h).basis.orthonormalized() * sk.get_bone_global_rest(h).basis.orthonormalized().inverse()
	var d := turned.inverse() * (sk.global_transform.affine_inverse() * point - middle)  # +Z = straight ahead, +X = her left
	if d.z <= 0.0:
		return Vector2.ZERO
	return Vector2(rad_to_deg(atan2(d.x, d.z)), rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())))


## Turns about the model's own up and side axes, whatever way the bone's own axes point.
func _turn(sk: Skeleton3D, bone_name: StringName, yaw: float, pitch: float) -> void:
	var b := sk.find_bone(bone_name)
	if b < 0:
		return
	var turn := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(-pitch))
	var parent := sk.get_bone_global_rest(sk.get_bone_parent(b)).basis.orthonormalized()
	var pose := parent.inverse() * turn * parent * sk.get_bone_rest(b).basis.orthonormalized()
	sk.set_bone_pose_rotation(b, pose.get_rotation_quaternion())


## The face player wrote this frame's expression just before: read it, lay the follow and the blink over it.
func _move_lids(pitch: float, share: float) -> void:
	var shut := 0.0
	for b in _blinks:
		var k: Array = BLINKS.get(b[1], BLINKS["normal"])
		var t: float = _frame - float(b[0])
		if t >= 0.0 and t < float(k[0] + k[1] + k[2]):
			var amount := smoothstep(0.0, 1.0, t / float(k[0])) if t < float(k[0]) else 1.0 - smoothstep(0.0, 1.0, (t - float(k[0] + k[1])) / float(k[2]))
			shut = maxf(shut, amount * float(k[3]))
	var open := 1.0 - shut
	for i in lids.get_blend_shape_count():
		var shape := String((lids.mesh as ArrayMesh).get_blend_shape_name(i))
		var value := lids.get_blend_shape_value(i)
		value += _value(_track.get("lid_shapes", {}).get(shape, []), _frame, 0.0) * share
		if shape.begins_with("Eye_WinkB"):
			lids.set_blend_shape_value(i, maxf(value, shut))
			continue
		if not _face_shuts_eyes():
			match shape:
				"Eye_Tired":
					value += maxf(0.0, -0.1 * pitch)
				"Eye_Lowereyelid":
					value += 0.1 * pitch
				"Eye_Ha":
					value = minf(maxf(value, 0.35), value + maxf(0.0, 0.09 * pitch))
		lids.set_blend_shape_value(i, value if shape.begins_with("Eye_Wink") else value * open)
	if shut > 0.95:  # Alice's eye hole must be filled while the eye is shut
		lids.set_instance_shader_parameter(&"eye_shut_l", 1.0)
		lids.set_instance_shader_parameter(&"eye_shut_r", 1.0)


func _face_shuts_eyes() -> bool:
	for shape: StringName in [&"Eye_WinkA_L", &"Eye_WinkB_L", &"Eye_WinkC_L"]:
		var i := lids.find_blend_shape_by_name(shape)
		if i >= 0 and lids.get_blend_shape_value(i) > 0.5:
			return true
	return false


func _set_shape(mesh: MeshInstance3D, shape: StringName, value: float) -> void:
	var i := mesh.find_blend_shape_by_name(shape)
	if i >= 0:
		mesh.set_blend_shape_value(i, value)


## A line of [frame, value] keys, slow in and slow out between them.
static func _value(keys: Array, frame: float, otherwise: float) -> float:
	if keys.is_empty():
		return otherwise
	if frame <= float(keys[0][0]):
		return float(keys[0][1])
	for i in range(1, keys.size()):
		if frame < float(keys[i][0]):
			var t := (frame - float(keys[i - 1][0])) / (float(keys[i][0]) - float(keys[i - 1][0]))
			return lerpf(float(keys[i - 1][1]), float(keys[i][1]), smoothstep(0.0, 1.0, t))
	return float(keys[-1][1])

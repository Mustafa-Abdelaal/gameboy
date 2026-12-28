extends SceneTree
## Builds his own entrance, hit reactions, defeat and victory into madara_anims.res, on top of his own idle: the first frame
## of a hit is the idle itself, so nothing pops. Each clip is a table of key poses; hips, back and head are turned on top
## of the idle, feet and wrists are placed by two-bone IK, and the right hand is turned so that the gunbai in it points
## where the table says. Animation, not gameplay.
## Run after import:  tools/heavy.sh tools/godot.sh headless --script res://pipeline/madara/make_reactions.gd
## With `-- --dump` it only prints where the idle has his joints.

const DIR := "res://assets/characters/madara/"
const SKIN := "res://content/skins/madara_default.tres"
const FPS := 30.0
const SIDES := ["Left", "Right"]
## The idle stands turned this far from the enemies (degrees, to his right is negative): his own front, side and back.
const FACING := -35.0

## The tables are in reactions.json. Keys: [seconds, value, ease of the way there], metres and degrees. x left, y up, z ahead:
## of the enemies for hips and feet, of his own chest for turns and arms.
## hips: move on top of the idle. turn: degrees (pitch forward, yaw to his left, roll) of the hips; back, head: the same,
## spread over the spine and over neck and head. lfoot, rfoot: move of that foot from where the idle has it, then its yaw.
## lhand, rhand: {"at": wrist from the floor under him (turns with the hips),
## "elbow": way the elbow points; lhand_w / rhand_w: how much of the arm is ours, 0 = the idle}; rhand "fan": way the gunbai points from the fist, "face": way its flat side looks;
## lhand "fingers", "palm": way they point.

## A clip with a "flow" passes its keys on one curve (a key with a named ease still stops), moves the parts one after the
## other and never stands still. flow: {"later": {part: seconds behind the hips}, "breath": [degrees, seconds a breath],
## "sway": [degrees of the hips, seconds there and back], "from": second the breath starts, "home": it ends in the idle}.
## larm, rarm: degrees that arm swings on top of the idle (pitch, yaw, roll); the forearm does it again, later.
const FLOW_FPS := 60.0
const HOME := 0.28  # seconds before the end in which the late parts catch up
const RISE := 0.35  # seconds in which the breath comes up

var _skeleton: Skeleton3D
var _idle: Animation
var _fan_axis := Vector3.UP
var _fan_face := Vector3.BACK
## The points of the gunbai in the right hand bone, to say how low it gets.
var _fan_corners: Array[Vector3] = []
var _fan_low := 0.0
var _fan_low_at := 0.0


func _initialize() -> void:
	var model := (load(DIR + "madara_model.tscn") as PackedScene).instantiate()
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	_idle = (load(DIR + "madara_imported.res") as AnimationLibrary).get_animation(&"Shared_mydei_idle")
	var skin: Resource = load(SKIN)
	var held := Basis.from_euler(skin.weapon_rotation_degrees * (PI / 180.0))
	_fan_axis = held * Vector3.UP
	_fan_face = held * Vector3.BACK
	_measure_fan(skin, held)
	if OS.get_cmdline_user_args().has("--dump"):
		_dump()
		model.free()
		quit()
		return
	var made := load(DIR + "madara_anims.res") as AnimationLibrary
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pipeline/madara/reactions.json"))
	for clip: String in spec:
		if made.has_animation(clip):
			made.remove_animation(clip)
		_fan_low = INF
		made.add_animation(clip, _build(spec[clip]))
		print("make_reactions: ", clip, " ", spec[clip].length, " s, gunbai lowest ", snappedf(_fan_low, 0.01), " m at ", snappedf(_fan_low_at, 0.01), " s")
	var saved := ResourceSaver.save(made, DIR + "madara_anims.res")
	print("make_reactions: ", made.get_animation_list().size(), " clips, saved ", saved == OK)
	model.free()
	quit(0 if saved == OK else 1)


func _dump() -> void:
	_pose_idle(0.0)
	for bone: String in ["Hips", "Head", "LeftUpperArm", "RightUpperArm", "LeftHand", "RightHand", "LeftLowerLeg",
			"RightLowerLeg", "LeftFoot", "RightFoot"]:
		print(bone, " ", _at(_skeleton.find_bone(bone)).origin)


func _measure_fan(skin: Resource, held: Basis) -> void:
	var weapon: Node3D = skin.weapon_scene.instantiate()
	for mesh: MeshInstance3D in weapon.find_children("*", "MeshInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var node: Node3D = mesh
		while node != weapon:
			at = node.transform * at
			node = node.get_parent()
		var seen := {}  # the real outline, not the box round it: the fan is waisted and its box reaches lower
		for vertex: Vector3 in mesh.mesh.get_faces():
			seen[vertex] = true
		for vertex: Vector3 in seen:
			_fan_corners.append(skin.weapon_offset + held * (at * vertex))
	weapon.free()


func _pose_idle(time: float) -> void:
	_skeleton.reset_bone_poses()
	for i in _idle.get_track_count():
		var bone := _skeleton.find_bone(_idle.track_get_path(i).get_subname(0))
		if bone < 0:
			continue
		if _idle.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			_skeleton.set_bone_pose_rotation(bone, _idle.rotation_track_interpolate(i, fmod(time, _idle.length)))
		elif _idle.track_get_type(i) == Animation.TYPE_POSITION_3D:
			_skeleton.set_bone_pose_position(bone, _idle.position_track_interpolate(i, fmod(time, _idle.length)))


func _build(spec: Dictionary) -> Animation:
	var anim := Animation.new()
	anim.length = spec.length
	var tracks := []  # [track, bone, is position]
	var base := ""
	for i in _idle.get_track_count():
		var type := _idle.track_get_type(i)
		if type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_POSITION_3D:
			continue
		var bone := _skeleton.find_bone(_idle.track_get_path(i).get_subname(0))
		if bone < 0:
			continue
		base = String(_idle.track_get_path(i).get_concatenated_names())
		var track := anim.add_track(type)
		anim.track_set_path(track, _idle.track_get_path(i))
		tracks.append([track, bone, type == Animation.TYPE_POSITION_3D])
	# the legs, arms and body we turn must have a track even where the idle has none
	for side: String in SIDES:
		for part: String in ["UpperLeg", "LowerLeg", "Foot", "Shoulder", "UpperArm", "LowerArm", "Hand"]:
			var bone := _skeleton.find_bone(side + part)
			if bone >= 0 and not tracks.any(func(row: Array) -> bool: return row[1] == bone and not row[2]):
				var track := anim.add_track(Animation.TYPE_ROTATION_3D)
				anim.track_set_path(track, NodePath("%s:%s" % [base, side + part]))
				tracks.append([track, bone, false])
	var fps := FLOW_FPS if spec.has("flow") else FPS
	var last := int(roundf(anim.length * fps))
	for frame in last + 1:
		var at := minf(frame / fps, anim.length)
		_pose_idle(at)
		_act(spec, at)
		var hand := _at(_skeleton.find_bone("RightHand"))
		for corner: Vector3 in _fan_corners:
			if (hand * corner).y < _fan_low:
				_fan_low = (hand * corner).y
				_fan_low_at = at
		for row: Array in tracks:
			if row[2]:
				anim.position_track_insert_key(row[0], at, _skeleton.get_bone_pose_position(row[1]))
			else:
				anim.rotation_track_insert_key(row[0], at, _skeleton.get_bone_pose_rotation(row[1]))
	return anim


## The value of a channel at a time. A missing channel is all zeros.
func _value(spec: Dictionary, channel: String, t: float, size: int) -> Array:
	var keys: Array = spec.get(channel, [])
	var zero := []
	zero.resize(size)
	zero.fill(0.0)
	if keys.is_empty():
		return zero
	if t <= keys[0][0]:
		return keys[0][1]
	for i in range(1, keys.size()):
		if t <= keys[i][0]:
			var out := []
			var along: float = (t - keys[i - 1][0]) / (keys[i][0] - keys[i - 1][0])
			if spec.has("flow") and keys[i].size() < 3 and not channel.contains("foot"):
				for j in keys[i][1].size():
					out.append(FlowCurve.between(keys[i - 1][1][j], keys[i][1][j], _speed(keys, i - 1, j), _speed(keys, i, j), keys[i][0] - keys[i - 1][0], along))
				return out
			var k := _eased(along, keys[i][2] if keys[i].size() > 2 else "inout")
			for j in keys[i][1].size():
				out.append(lerpf(keys[i - 1][1][j], keys[i][1][j], k))
			return out
	return keys[-1][1]


## How fast a flowing channel goes through key n: 0 at both ends and at a key with a named ease before or after it.
static func _speed(keys: Array, n: int, j: int) -> float:
	if n == 0 or n == keys.size() - 1 or keys[n].size() > 2 or keys[n + 1].size() > 2:
		return 0.0
	var before: float = keys[n][0] - keys[n - 1][0]
	var after: float = keys[n + 1][0] - keys[n][0]
	return FlowCurve.speed((keys[n][1][j] - keys[n - 1][1][j]) / before, (keys[n + 1][1][j] - keys[n][1][j]) / after, before, after)


## 1, going to 0 at the end of a clip that ends in the idle.
static func _still_out(spec: Dictionary, t: float) -> float:
	return 1.0 - smoothstep(spec.length - HOME, spec.length, t) if spec.flow.get("home", false) else 1.0


## The moment this part is at: a little behind the hips in a clip with a flow.
static func _late(spec: Dictionary, part: String, t: float) -> float:
	return t - float(spec.flow.later.get(part, 0.0)) * _still_out(spec, t) if spec.has("flow") else t


## A slow wave that starts from nothing: `kind` is "breath" or "sway", `behind` the part of a round it comes later.
static func _wave(spec: Dictionary, kind: String, t: float, behind: float) -> float:
	if not spec.has("flow"):
		return 0.0
	var from: float = spec.flow.get("from", 0.0)
	return spec.flow[kind][0] * sin(TAU * ((t - from) / spec.flow[kind][1] - behind)) * smoothstep(from, from + RISE, t) * _still_out(spec, t)


static func _eased(k: float, ease_name: String) -> float:
	match ease_name:
		"linear": return k
		"in": return k * k
		"out": return 1.0 - (1.0 - k) * (1.0 - k)
		"snap": return 1.0 - pow(1.0 - k, 4.0)
	return smoothstep(0.0, 1.0, k)


static func _v(a: Array, from := 0) -> Vector3:
	return Vector3(a[from], a[from + 1], a[from + 2])


static func _euler(degrees: Vector3) -> Quaternion:
	return Quaternion(Vector3.UP, deg_to_rad(degrees.y)) * Quaternion(Vector3.RIGHT, deg_to_rad(degrees.x)) \
			* Quaternion(Vector3.BACK, deg_to_rad(degrees.z))


func _act(spec: Dictionary, t: float) -> void:
	# where the idle has the legs, before anything moves
	var legs := {}
	for side: String in SIDES:
		var foot := _at(_skeleton.find_bone(side + "Foot"))
		legs[side] = {"foot": foot, "knee": _at(_skeleton.find_bone(side + "LowerLeg")).origin,
				"up": _at(_skeleton.find_bone(side + "UpperLeg")).origin}
	var hips := _skeleton.find_bone("Hips")
	var move := _v(_value(spec, "hips", t, 3))
	var turn := _value(spec, "turn", t, 3)
	var sway := _wave(spec, "sway", t, 0.0)
	var breath := _wave(spec, "breath", t, 0.0)
	move += Vector3(0.003 * sway, 0.002 * breath, 0.0)
	var front := Quaternion(Vector3.UP, deg_to_rad(FACING))
	var turned := front * _euler(_v(turn) + Vector3(0.4 * _wave(spec, "sway", t, 0.25), sway, 0.0)) * front.inverse()
	var pose := _at(hips)
	var above := _at(_skeleton.get_bone_parent(hips)) if _skeleton.get_bone_parent(hips) >= 0 else Transform3D.IDENTITY
	var yawed := Quaternion(Vector3.UP, deg_to_rad(turn[1]))
	var middle := Vector3(0.0, pose.origin.y, 0.0)
	_skeleton.set_bone_pose_position(hips, above.affine_inverse() * (middle + yawed * (pose.origin - middle) + move))
	_set_global(hips, turned * pose.basis.get_rotation_quaternion())
	var back := _v(_value(spec, "back", t, 3))
	for part: Array in [["Spine", 0.35], ["Chest", 0.35], ["UpperChest", 0.3]]:
		var bent := _v(_value(spec, "back", _late(spec, part[0], t), 3))
		bent += Vector3(-breath, 0.0, 0.5 * _wave(spec, "sway", t, 0.15))
		_turn(part[0], yawed * front * _euler(bent * part[1]) * front.inverse() * yawed.inverse())
	var head := _v(_value(spec, "head", t, 3))
	var faced := yawed * front * Quaternion(Vector3.UP, deg_to_rad(back.y))
	var nod := Vector3(0.9 * _wave(spec, "breath", t, 0.2), -0.6 * _wave(spec, "sway", t, 0.2), 0.0)
	if spec.has("flow"):
		head = _v(_value(spec, "head", _late(spec, "Neck", t), 3)) + nod
	_turn("Neck", faced * _euler(head * 0.45) * faced.inverse())
	if spec.has("flow"):
		head = _v(_value(spec, "head", _late(spec, "Head", t), 3)) + nod
	_turn("Head", faced * _euler(head * 0.55) * faced.inverse())
	for side: String in SIDES:
		_leg(spec, side, t, legs[side], yawed, middle)
	for side: String in SIDES:
		_arm(spec, side, t, turn[1])


func _leg(spec: Dictionary, side: String, t: float, was: Dictionary, yawed: Quaternion, middle: Vector3) -> void:
	var key := side.left(1).to_lower() + "foot"
	var value := _value(spec, key, t, 4)
	var foot: Transform3D = was.foot
	var goal := foot.origin + _v(value)
	var turn := Quaternion(Vector3.UP, deg_to_rad(value[3]))
	# the knee keeps to the side of the leg it is on in the idle, turned with the foot
	var line: Vector3 = (foot.origin - (was.up as Vector3)).normalized()
	var pole: Vector3 = (was.knee as Vector3) - (was.up as Vector3)
	pole = turn * (pole - line * pole.dot(line)).normalized()
	var bones := ["UpperLeg", "LowerLeg", "Foot"].map(func(part: String) -> int: return _skeleton.find_bone(side + part))
	_two_bone(bones, goal, pole)
	var flat := turn * foot.basis.get_rotation_quaternion()
	var tip := _value(spec, key + "_tip", t, 1)[0] as float
	_set_global(bones[2], Quaternion((turn * Vector3.RIGHT).normalized(), deg_to_rad(tip)) * flat)


func _arm(spec: Dictionary, side: String, t: float, yaw: float) -> void:
	var swing := side.left(1).to_lower() + "arm"
	if spec.has(swing):
		var body := Quaternion(Vector3.UP, deg_to_rad(yaw + FACING))
		for part: String in ["UpperArm", "LowerArm"]:
			_turn(side + part, body * _euler(_v(_value(spec, swing, _late(spec, part, t), 3))) * body.inverse())
	var key := side.left(1).to_lower() + "hand"
	var keys: Array = spec.get(key, [])
	if keys.is_empty():
		return
	t = _late(spec, side + "Hand", t)
	var weight: float = _value(spec, key + "_w", t, 1)[0]
	if weight <= 0.0:
		return
	var bones := ["UpperArm", "LowerArm", "Hand"].map(func(part: String) -> int: return _skeleton.find_bone(side + part))
	var idle := bones.map(func(bone: int) -> Quaternion: return _skeleton.get_bone_pose_rotation(bone))
	var value := _value(spec, key, t, 12)
	var yawed := Quaternion(Vector3.UP, deg_to_rad(yaw + FACING))
	var goal := yawed * (_v(value) + Vector3(0.004 * _wave(spec, "sway", t, 0.1), 0.003 * _wave(spec, "breath", t, 0.1), 0.0) * float(spec.get("flow", {}).get("hands", 0.0)))
	_two_bone(bones, goal, yawed * _v(value, 3).normalized())
	var first := (yawed * _v(value, 6)).normalized()
	var second := yawed * _v(value, 9)
	var want := _frame(first, second)
	var have: Basis
	if side == "Right":
		have = _frame(_fan_axis.normalized(), _fan_face)
	else:
		var hand := _skeleton.get_bone_global_rest(bones[2])
		var finger := _skeleton.get_bone_global_rest(_skeleton.find_bone(side + "MiddleProximal")).origin
		have = hand.basis.orthonormalized().transposed() * _frame((finger - hand.origin).normalized(), Vector3.DOWN)
	var turn := (want * have.transposed()).get_rotation_quaternion()
	# half of the hand's twist goes to the forearm
	var lower := _at(bones[1])
	var axis := (_at(bones[2]).origin - lower.origin).normalized()
	var off := (turn * _at(bones[2]).basis.get_rotation_quaternion().inverse()).normalized()
	var twist := wrapf(2.0 * atan2(Vector3(off.x, off.y, off.z).dot(axis), off.w), -PI, PI)
	_set_global(bones[1], Quaternion(axis, twist * 0.5) * lower.basis.get_rotation_quaternion())
	_set_global(bones[2], turn)
	for i in bones.size():
		_skeleton.set_bone_pose_rotation(bones[i], (idle[i] as Quaternion).slerp(_skeleton.get_bone_pose_rotation(bones[i]), weight))


static func _frame(along: Vector3, side: Vector3) -> Basis:
	var flat := (side - along * side.dot(along)).normalized()
	return Basis(along, flat, along.cross(flat))


## Bends a limb so that its end is at `goal`, the middle joint toward `pole`.
func _two_bone(bones: Array, goal: Vector3, pole: Vector3) -> void:
	var root := _at(bones[0]).origin
	var a := root.distance_to(_at(bones[1]).origin)
	var b := _at(bones[1]).origin.distance_to(_at(bones[2]).origin)
	var way := goal - root
	var far := clampf(way.length(), absf(a - b) * 1.05, (a + b) * 0.999)
	var line := way.normalized()
	var along := (far * far + a * a - b * b) / (2.0 * far)
	var out := (pole - line * pole.dot(line)).normalized()
	_aim(bones[0], bones[1], root + line * along + out * sqrt(maxf(a * a - along * along, 0.0)))
	_aim(bones[1], bones[2], root + line * far)


## Where a bone is in its pose. Worked out here: a skeleton that no frame has drawn yet still answers with its rest.
func _at(bone: int) -> Transform3D:
	var at := _skeleton.get_bone_pose(bone)
	var up := _skeleton.get_bone_parent(bone)
	while up >= 0:
		at = _skeleton.get_bone_pose(up) * at
		up = _skeleton.get_bone_parent(up)
	return at


## Turns a bone the shortest way so that its child lies toward `goal`.
func _aim(bone: int, child: int, goal: Vector3) -> void:
	var pose := _at(bone)
	var is_now := (_at(child).origin - pose.origin).normalized()
	_set_global(bone, Quaternion(is_now, (goal - pose.origin).normalized()) * pose.basis.get_rotation_quaternion())


func _set_global(bone: int, turn: Quaternion) -> void:
	var up := _skeleton.get_bone_parent(bone)
	var parent := _at(up).basis.get_rotation_quaternion() if up >= 0 else Quaternion.IDENTITY
	_skeleton.set_bone_pose_rotation(bone, (parent.inverse() * turn).normalized())


## Turns a bone on top of its pose.
func _turn(bone_name: String, turn: Quaternion) -> void:
	var bone := _skeleton.find_bone(bone_name)
	if bone >= 0:
		_set_global(bone, turn * _at(bone).basis.get_rotation_quaternion())

extends SceneTree
## Builds Madara_Light_GreatFire into madara_anims.res: his light "Great Fire Annihilation", exactly to the frames of the
## table in docs/plans/madara-moves.md (60 a second; its frame 0 is frame 130 of the move, where the fire reached the enemies before 29 December). It starts and ends in his idle, so
## nothing pops; for the blow he sinks into his knees with his feet where they stood. Three signs with both hands (the fan stands beside him by itself, a `steer` cue), the last one before
## his mouth; the head goes far back for the breath, snaps forward, he blows, straightens and takes the fan again.
## Animation, not gameplay. It writes the finger bones itself; grip_fingers.gd leaves this clip alone.
## Run after import:  tools/heavy.sh tools/godot.sh headless --script res://pipeline/madara/make_light.gd

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const DIR := "res://assets/characters/madara/"
const CLIP := &"Madara_Light_GreatFire"
const FPS := 60.0
const START := -130.0
const END := 182.0
const FINGERS := ["Thumb", "Index", "Middle", "Ring", "Little"]
## The right hand round the fan, as grip_fingers.gd closes it.
const GRIP := [0.7, 0.85, 0.85, 0.85, 0.85]

## What both hands do. from, to: the frames it takes to get there. at: the left wrist in metres (x his left, y up, z ahead) from the middle
## between the shoulders ("chest") or from the mouth; or tip: where the tip of the index finger is. The right hand mirrors it. fingers, palm: the way they point.
## curl: thumb to little finger, 0 straight, 1 fist. The first row leaves the idle, `free` goes back to it.
const HANDS := [
	{"from": -130, "to": -112, "by": "chest", "at": Vector3(0.05, -0.16, 0.27), "fingers": Vector3(-0.45, 0.62, 0.64), "palm": Vector3(-0.9, -0.3, -0.3), "curl": [0.1, 0.72, 0.72, 0.72, 0.72]},
	{"from": -117, "to": -101, "by": "chest", "at": Vector3(0.035, -0.09, 0.25), "fingers": Vector3(-0.08, 1.0, 0.1), "palm": Vector3(-1.0, 0.0, 0.0), "curl": [0.1, 0.0, 0.0, 0.95, 0.95]},
	{"from": -104, "to": -88, "by": "mouth", "tip": Vector3(0.006, 0.07, 0.07), "fingers": Vector3(-0.62, 0.76, -0.12), "palm": Vector3(-0.15, -0.15, -1.0), "curl": [0.6, 0.0, 0.32, 0.5, 0.58]},
	{"from": -83, "to": -62, "by": "chest", "at": Vector3(0.08, -0.24, 0.2), "fingers": Vector3(-0.6, 0.62, 0.5), "palm": Vector3(-0.7, -0.3, -0.6), "curl": [0.0, 0.05, 0.15, 0.3, 0.35]},
	# On his knees, the elbows out: he braces his weight on them against the force of the breath.
	{"from": -58, "to": -36, "by": "knee", "at": Vector3(0.0, 0.11, 0.0), "fingers": Vector3(-0.35, -0.35, 0.85), "palm": Vector3(0.0, -1.0, -0.3), "curl": [0.2, 0.35, 0.38, 0.42, 0.45], "elbow": Vector3(1.0, 0.15, -0.35)},
	# Hands hang low while he shows his smirk (the idle holds one up in front of the mouth); the idle takes over last.
	{"from": 100, "to": 132, "by": "chest", "at": Vector3(0.25, -0.5, 0.02), "fingers": Vector3(0.05, -1.0, 0.1), "palm": Vector3(-1.0, 0.0, 0.0), "curl": [0.2, 0.3, 0.35, 0.4, 0.45]},
	{"from": 128, "to": 168, "free": true},
]
## Where the elbow points unless a row says so: out and down.
const ELBOW := Vector3(0.75, -0.62, -0.25)
## Degrees forward (+) or back (-) of the back and of neck and head together, at frames; the way between two rows is eased.
const BACK := [[-130, 0], [-114, 4], [-98, 1], [-82, 11], [-66, -29], [-57, -34], [-46, 24], [-27, 42], [-20, -12], [-13, -6], [-1, 50], [11, 38], [22, 46], [35, 37], [52, 48], [66, 36], [82, 42], [98, 29], [118, 14], [138, -4], [160, 2], [182, 0]]
const HEAD := [[-130, 0], [-116, 6], [-100, 2], [-88, 12], [-81, 9], [-67, -38], [-57, -46], [-49, 8], [-40, -12], [-27, -26], [-19, 10], [-13, 4], [0, -29], [12, -18], [22, -27], [37, -17], [53, -28], [68, -16], [84, -24], [98, -18], [116, -5], [138, 4], [160, -3], [182, 0]]
## The head turned to his left (+) or right (-): it looks at the fan as he takes it, then back at the enemies.
const LOOK := [[-130, 0], [-122, -9], [-108, 2], [-92, -2], [-70, 0], [-40, 0], [-24, 5], [-6, -5], [12, 5], [30, -5], [48, 4], [66, -5], [84, 4], [104, 0], [132, -9], [158, 4], [182, 0]]
## The chest turned to his left (+) or right (-): he rocks in the blow, and is never quite still between two signs.
const TWIST := [[-130, 0], [-118, -5], [-101, 5], [-82, -4], [-62, 3], [-46, -3], [-28, 6], [-10, -6], [8, 6], [26, -5], [46, 5], [64, -6], [82, 6], [100, -5], [120, 3], [142, -4], [164, 3], [182, 0]]
## How far the hands float (metres), and how many times a second: a hand held out is never still.
const FLOAT := [0.009, 0.75]
## How far the hips sink (metres) and how far they go back, while the feet stay: he braces himself behind the blow.
const SINK := [[-130, 0.0], [-114, 0.012], [-98, 0.0], [-82, 0.025], [-68, -0.012], [-57, -0.018], [-46, 0.14], [-27, 0.25], [-20, 0.2], [-13, 0.23], [-1, 0.36], [10, 0.26], [20, 0.31], [35, 0.25], [52, 0.33], [66, 0.24], [82, 0.28], [98, 0.22], [142, 0.0], [182, 0.0]]
const SHIFT := [[-130, 0.0], [-112, 0.012], [-92, -0.006], [-78, 0.012], [-57, -0.06], [-46, 0.0], [-27, 0.04], [-20, -0.32], [-13, -0.3], [-1, 0.12], [10, -0.02], [20, 0.05], [35, -0.03], [52, 0.07], [66, -0.05], [82, 0.03], [98, -0.03], [142, 0.0], [182, 0.0]]
## His stance for the breath: how far each foot goes to its side and ahead (metres). He steps into it and out of it while the picture shows only his face or the enemies.
const STANCE := {"Left": Vector3(0.2, 0.0, 0.24), "Right": Vector3(-0.2, 0.0, -0.26)}
const STANCE_AT := [-52, -34, 112, 144]
## Frames each part comes after the one below it: the move runs up through him like a wave instead of all at once.
const LATE := {"Spine": -2.0, "Chest": 0.0, "UpperChest": 1.5, "Neck": 1.0, "Head": 3.0}

var _skeleton: Skeleton3D
var _pose: RefCounted
var _size := 1.0


func _initialize() -> void:
	var model := (load(DIR + "madara_model.tscn") as PackedScene).instantiate()
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	_pose = PoseLib.new()
	var wrong: String = _pose.setup(_skeleton, "")
	if wrong != "":
		printerr("make_light: ", wrong)
		quit(1)
		return
	_size = _skeleton.get_bone_global_rest(_skeleton.find_bone("Head")).origin.y / 1.6
	var idle := (load(DIR + "madara_imported.res") as AnimationLibrary).get_animation(&"Shared_mydei_idle")
	var made := load(DIR + "madara_anims.res") as AnimationLibrary
	if made.has_animation(CLIP):
		made.remove_animation(CLIP)
	made.add_animation(CLIP, _build(idle))
	var saved := ResourceSaver.save(made, DIR + "madara_anims.res")
	print("make_light: ", made.get_animation(CLIP).length, " s, size ", _size, ", saved ", saved == OK)
	model.free()
	quit(0 if saved == OK else 1)


func _build(idle: Animation) -> Animation:
	var anim := Animation.new()
	anim.length = (END - START) / 60.0
	var tracks := {}  # bone -> [track of the clip, track of the idle or -1]
	var base := ""
	var last := int(roundf(anim.length * FPS))
	for i in idle.get_track_count():
		var type := idle.track_get_type(i)
		if type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_POSITION_3D:
			continue
		var track := anim.add_track(type)
		anim.track_set_path(track, idle.track_get_path(i))
		base = String(idle.track_get_path(i).get_concatenated_names())
		if type == Animation.TYPE_ROTATION_3D:
			tracks[_skeleton.find_bone(idle.track_get_path(i).get_subname(0))] = [track, i]
			continue
		var hips := String(idle.track_get_path(i).get_subname(0)) == "Hips"
		for frame in last + 1:
			var moved := _sunk(START + frame / FPS * 60.0) if hips else Vector3.ZERO
			anim.position_track_insert_key(track, frame / FPS, idle.position_track_interpolate(i, fmod(frame / FPS, idle.length)) + moved)
	for bone in _finger_bones():
		if not tracks.has(bone):
			var track := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(track, NodePath("%s:%s" % [base, _skeleton.get_bone_name(bone)]))
			tracks[bone] = [track, -1]
	for frame in last + 1:
		var at := frame / FPS
		_skeleton.reset_bone_poses()
		for bone: int in tracks:
			if tracks[bone][1] >= 0:
				_skeleton.set_bone_pose_rotation(bone, idle.rotation_track_interpolate(tracks[bone][1], fmod(at, idle.length)))
		_act(START + at * 60.0)
		for bone: int in tracks:
			anim.rotation_track_insert_key(tracks[bone][0], at, _skeleton.get_bone_pose_rotation(bone))
	return anim


func _act(frame: float) -> void:
	_legs(frame)
	for part: Array in [["Spine", 0.35], ["Chest", 0.35], ["UpperChest", 0.3]]:
		_turn(part[0], Vector3.RIGHT, _row(BACK, _late(part[0], frame)) * part[1])
		_turn(part[0], Vector3.UP, _row(TWIST, _late(part[0], frame)) * part[1])
	_turn("Neck", Vector3.RIGHT, _row(HEAD, _late("Neck", frame)) * 0.45)
	_turn("Head", Vector3.RIGHT, _row(HEAD, _late("Head", frame)) * 0.55)
	_turn("Head", Vector3.UP, _row(LOOK, frame))
	# the shoulders rise with the breath
	var breath := smoothstep(-80.0, -60.0, frame) * (1.0 - smoothstep(-55.0, -44.0, frame))
	_turn("LeftShoulder", Vector3.BACK, 16.0 * breath)
	_turn("RightShoulder", Vector3.BACK, -16.0 * breath)
	for side: float in [1.0, -1.0]:
		_hand(side, frame)


## The frame a part is at: a little behind the others, and together again at the end of the clip.
static func _late(part: String, frame: float) -> float:
	return frame - LATE[part] * (1.0 - smoothstep(150.0, END, frame))


## A smooth curve through the rows: it slows only where the move turns round, and never swings past a row.
static func _row(rows: Array, frame: float) -> float:
	if frame <= rows[0][0]:
		return rows[0][1]
	for i in range(1, rows.size()):
		if frame <= rows[i][0]:
			var wide: float = rows[i][0] - rows[i - 1][0]
			return _curve(rows[i - 1][1], rows[i][1], _slope(rows, i - 1) * wide, _slope(rows, i) * wide, (frame - rows[i - 1][0]) / wide)
	return rows[-1][1]


static func _curve(a: float, b: float, leave: float, come: float, t: float) -> float:
	return (2.0 * t * t * t - 3.0 * t * t + 1.0) * a + (t * t * t - 2.0 * t * t + t) * leave \
			+ (3.0 * t * t - 2.0 * t * t * t) * b + (t * t * t - t * t) * come


## How steep the curve is at a row: flat at the ends and where it turns, else the harmonic mean of both sides.
static func _slope(rows: Array, i: int) -> float:
	if i == 0 or i == rows.size() - 1:
		return 0.0
	var before: float = float(rows[i][1] - rows[i - 1][1]) / (rows[i][0] - rows[i - 1][0])
	var after: float = float(rows[i + 1][1] - rows[i][1]) / (rows[i + 1][0] - rows[i][0])
	return 0.0 if before * after <= 0.0 else 2.0 * before * after / (before + after)


# --- The legs --------------------------------------------------------------------

func _sunk(frame: float) -> Vector3:
	return Vector3(0.0, -_row(SINK, frame), _row(SHIFT, frame)) * _size


## Lowers the hips and bends the knees so that both feet stay where the idle has them.
func _legs(frame: float) -> void:
	var moved := _sunk(frame)
	var wide := smoothstep(float(STANCE_AT[0]), float(STANCE_AT[1]), frame) * (1.0 - smoothstep(float(STANCE_AT[2]), float(STANCE_AT[3]), frame))
	if moved.is_zero_approx() and wide <= 0.0:
		return
	var feet := {}
	for word: String in ["Left", "Right"]:
		feet[word] = _at(_skeleton.find_bone(word + "Foot"))
		feet[word].origin += (STANCE[word] as Vector3) * wide * _size
	var hips := _skeleton.find_bone("Hips")
	_skeleton.set_bone_pose_position(hips, _skeleton.get_bone_pose_position(hips) + moved)
	for word: String in feet:
		var bones := [word + "UpperLeg", word + "LowerLeg", word + "Foot"].map(_skeleton.find_bone)
		var top := _at(bones[0]).origin
		var knee := _at(bones[1]).origin
		var a := top.distance_to(knee)
		var b := knee.distance_to(_at(bones[2]).origin)
		var foot: Transform3D = feet[word]
		var way := (foot.origin - top).limit_length((a + b) * 0.998)
		var line := way.normalized()
		var along := (way.length_squared() + a * a - b * b) / (2.0 * way.length())
		var out := (knee - top) * 0.5 + Vector3(signf((STANCE[word] as Vector3).x) * 0.3 * wide, 0.0, 0.3) * _size  # the way the knee already points, ahead, and out in the wide stance
		out = (out - line * out.dot(line)).normalized()
		_aim(bones[0], bones[1], top + line * along + out * sqrt(maxf(a * a - along * along, 0.0)))
		_aim(bones[1], bones[2], top + way)
		_set_global(bones[2], foot.basis.get_rotation_quaternion())


# --- The hands -------------------------------------------------------------------

func _hand(side: float, frame: float) -> void:
	var word := "Left" if side > 0.0 else "Right"
	var bones := [word + "UpperArm", word + "LowerArm", word + "Hand"].map(_skeleton.find_bone)
	var idle := bones.map(func(bone: int) -> Quaternion: return _skeleton.get_bone_pose_rotation(bone))
	var relaxed: Array = GRIP if side < 0.0 else [0.15, 0.2, 0.25, 0.3, 0.32]
	var now := {}
	var ours := 0.0
	for i in HANDS.size():
		var row: Dictionary = HANDS[i]
		var k := smoothstep(float(row.from), float(row.to), frame)
		if k <= 0.0:
			break
		if row.has("free"):
			ours *= 1.0 - k
			continue
		var there := _place(row, side)
		if i == 0:
			now = there
			ours = k
			continue
		# from one sign to the next the hands part a little, so each is read by itself
		var part := sin(k * PI) * (0.06 if i < 3 else 0.13 if i == 3 else 0.0) * side * _size
		now.at = (now.at as Vector3).lerp(there.at, k) + Vector3(part, 0.0, 0.0)
		now.turn = (now.turn as Quaternion).slerp(there.turn, k)
		now.elbow = (now.elbow as Vector3).lerp(there.elbow, k)
		var curl := []
		for f in FINGERS.size():
			curl.append(lerpf(now.curl[f], there.curl[f], k))
		now.curl = curl
	var curls := relaxed
	if ours > 0.0:
		var turn := frame / 60.0 * TAU * FLOAT[1]
		now.at += Vector3(sin(turn) * 0.6, cos(turn * 1.3), sin(turn * 0.8 + 1.0)) * FLOAT[0] * _size  # both alike, so a sign stays closed
	if ours > 0.0:
		_reach(bones, now.at, now.turn, side, now.elbow)
		for i in bones.size():
			_skeleton.set_bone_pose_rotation(bones[i], idle[i].slerp(_skeleton.get_bone_pose_rotation(bones[i]), ours))
		curls = []
		for f in FINGERS.size():
			curls.append(lerpf(relaxed[f], now.curl[f], ours))
	for f in FINGERS.size():
		for bone in _segments(word, FINGERS[f]):
			_skeleton.set_bone_pose_rotation(bone, _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
					* _pose._finger_curl(bone, _skeleton.get_bone_name(bone), curls[f], side > 0.0))


## Where a row puts the wrist and how it turns the hand, for this side.
func _place(row: Dictionary, side: float) -> Dictionary:
	var word := "Left" if side > 0.0 else "Right"
	var mirror := Vector3(side, 1.0, 1.0)
	var from: Vector3
	var turned := Basis.IDENTITY
	if row.by == "mouth":
		var head := _skeleton.find_bone("Head")
		var pose := _at(head)
		turned = pose.basis.orthonormalized() * _skeleton.get_bone_global_rest(head).basis.orthonormalized().transposed()
		from = pose.origin + turned * Vector3(0.0, 0.03, 0.1) * _size
	elif row.by == "knee":
		from = _at(_skeleton.find_bone(word + "LowerLeg")).origin
	else:
		from = _at(_skeleton.find_bone("LeftUpperArm")).origin \
				.lerp(_at(_skeleton.find_bone("RightUpperArm")).origin, 0.5)
		var chest := _skeleton.find_bone("Chest")
		turned = _at(chest).basis.orthonormalized() * _skeleton.get_bone_global_rest(chest).basis.orthonormalized().transposed()
	var hand := _skeleton.get_bone_global_rest(_skeleton.find_bone(word + "Hand"))
	var tip := _skeleton.get_bone_global_rest(_skeleton.find_bone(word + "MiddleProximal")).origin
	var rest := _frame((tip - hand.origin).normalized(), Vector3.DOWN)  # at rest the arms are out to the sides, palms down
	var want := _frame(turned * (row.fingers as Vector3 * mirror).normalized(), turned * (row.palm as Vector3 * mirror))
	var at := from + turned * (row.get("at", row.get("tip")) as Vector3 * mirror) * _size
	if row.has("tip"):  # the straight index finger ends there
		var last := _skeleton.get_bone_global_rest(_skeleton.find_bone(word + "IndexDistal")).origin
		var before := _skeleton.get_bone_global_rest(_skeleton.find_bone(word + "IndexIntermediate")).origin
		at -= want * rest.transposed() * (last + (last - before) * 0.8 - hand.origin)
	return {"at": at, "curl": row.curl, "elbow": row.get("elbow", ELBOW) as Vector3, "turn": (want * rest.transposed() * hand.basis.orthonormalized()).get_rotation_quaternion()}


static func _frame(along: Vector3, palm: Vector3) -> Basis:
	var flat := (palm - along * palm.dot(along)).normalized()
	return Basis(along, flat, along.cross(flat))


## Bends the arm so that the wrist is at `at`, the elbow out to the side and down; the forearm takes half of the hand's twist.
func _reach(bones: Array, at: Vector3, turn: Quaternion, side: float, elbow_out: Vector3) -> void:
	var shoulder := _at(bones[0]).origin
	var a := _skeleton.get_bone_global_rest(bones[0]).origin.distance_to(_skeleton.get_bone_global_rest(bones[1]).origin)
	var b := _skeleton.get_bone_global_rest(bones[1]).origin.distance_to(_skeleton.get_bone_global_rest(bones[2]).origin)
	var way := (at - shoulder).limit_length((a + b) * 0.98)
	var far := maxf(way.length(), absf(a - b) * 1.05)
	var line := way.normalized()
	var along := (far * far + a * a - b * b) / (2.0 * far)
	var out := elbow_out * Vector3(side, 1.0, 1.0)
	out = (out - line * out.dot(line)).normalized()
	var elbow := shoulder + line * along + out * sqrt(maxf(a * a - along * along, 0.0))
	_aim(bones[0], bones[1], elbow)
	_aim(bones[1], bones[2], shoulder + line * far)
	# the twist of the hand about the forearm, half of it given to the forearm
	var lower := _at(bones[1])
	var axis := (shoulder + line * far - elbow).normalized()
	var straight := _at(bones[2]).basis.get_rotation_quaternion()
	var off := (turn * straight.inverse()).normalized()
	var twist := wrapf(2.0 * atan2(Vector3(off.x, off.y, off.z).dot(axis), off.w), -PI, PI)
	_set_global(bones[1], Quaternion(axis, twist * 0.5) * lower.basis.get_rotation_quaternion())
	_set_global(bones[2], turn)


## Where a bone is in its pose. Worked out here: a skeleton that no frame has drawn yet still answers with its rest.
func _at(bone: int) -> Transform3D:
	var at := _skeleton.get_bone_pose(bone)
	var parent := _skeleton.get_bone_parent(bone)
	while parent >= 0:
		at = _skeleton.get_bone_pose(parent) * at
		parent = _skeleton.get_bone_parent(parent)
	return at


## Turns a bone the shortest way so that its child lies toward `goal`.
func _aim(bone: int, child: int, goal: Vector3) -> void:
	var pose := _at(bone)
	var is_now := (_at(child).origin - pose.origin).normalized()
	_set_global(bone, Quaternion(is_now, (goal - pose.origin).normalized()) * pose.basis.get_rotation_quaternion())


func _set_global(bone: int, turn: Quaternion) -> void:
	var parent := _at(_skeleton.get_bone_parent(bone)).basis.get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(bone, (parent.inverse() * turn).normalized())


## Turns a bone about an axis of the body (x his left, y up, z forward), on top of its pose.
func _turn(bone_name: String, axis: Vector3, degrees: float) -> void:
	var bone := _skeleton.find_bone(bone_name)
	if bone >= 0 and not is_zero_approx(degrees):
		_set_global(bone, Quaternion(axis, deg_to_rad(degrees)) * _at(bone).basis.get_rotation_quaternion())


func _segments(word: String, finger: String) -> Array[int]:
	var out: Array[int] = []
	for part: String in (["Metacarpal", "Proximal", "Distal"] if finger == "Thumb" else ["Proximal", "Intermediate", "Distal"]):
		var bone := _skeleton.find_bone(word + finger + part)
		if bone >= 0:
			out.append(bone)
	return out


func _finger_bones() -> Array[int]:
	var out: Array[int] = []
	for word: String in ["Left", "Right"]:
		for finger: String in FINGERS:
			out.append_array(_segments(word, finger))
	return out

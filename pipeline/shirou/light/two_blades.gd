extends SceneTree
## Makes Shirou's light: both short swords, his trunk and his feet, from the keys below; the traced idle shows only before the
## first key and after he is home. Frames are 30 a second and count on the BODY's clock (it stands still in a freeze).
## Places are the hero's own: x to his left, y up, z to the enemy.
## The swords are keyed, not the hands: each row says where the hand is from its shoulder and where the blade points. The
## hands' turn round the grip is then searched over the whole move: least bent wrists, and the edge first in a cut.
## After a change of the keys here or of the path in build.py; then import:
##   timeout 900 tools/heavy.sh tools/godot.sh headless --script res://pipeline/shirou/light/two_blades.gd [-- wrists]

const LIBRARY := "res://assets/characters/shirou/shirou_anims.res"
const IDLE := &"Shirou_Idle_Traced"
const PAIR := "res://content/presentation/traced/shirou_twin_blades.tres"
const TIMELINE := "res://content/presentation/timelines/shirou_light.tres"
const CLIP := &"Shirou_Light_KanshouBakuya"
const FPS := 60.0
## The keys come in over the first pair and give way to the idle over the last one (he is home again, same picture).
const COME := Vector2(0, 3)
const LEAVE := Vector2(75, 84)
const HOME := 75.0

## frame, hips x y z (from standing), hips yaw, lean to the enemy, lean to his right, chest yaw, lean, side, head yaw, lean
const TRUNK: Array = [
	[0, 0.0, -0.06, 0.0, -8, 0, 0, -6, -4, 0, 0, 0],
	[4, 0.0, -0.10, -0.03, -8, -3, 0, -6, -10, 0, 0, -2],
	[8, 0.0, -0.38, 0.02, -12, 16, 0, -10, 34, 0, 0, 16],
	[11, 0.0, -0.44, 0.0, -14, 18, 0, -14, 38, 0, 0, 18],
	[13.5, 0.0, -0.36, 0.0, -16, 10, 0, -16, 12, 0, 0, 5],
	[16, 0.0, -0.43, -0.10, -24, 12, 0, -34, 20, 0, -3, 9],
	[18.5, 0.0, -0.50, -0.14, -30, 17, 0, -48, 31, 0, -4, 12],
	[20, 0.0, -0.36, 0.06, -24, 28, 0, -40, 42, 0, 0, 14],
	[21.5, 0.0, -0.26, 0.14, -20, 32, 0, -34, 48, 0, 0, 16],
	[24.5, 0.0, -0.36, 0.10, -22, 28, 0, -28, 45, 0, 0, 15],
	[27, 0.0, -0.24, 0.14, 14, 28, 0, -26, 42, 0, 0, 14],
	[29.7, 0.0, -0.33, 0.08, 18, 22, 0, -34, 34, 0, -2, 11],
	[32, 0.0, -0.20, 0.08, -14, 16, 0, -52, 22, 2, -4, 8],
	[35.5, 0.0, -0.27, -0.02, -38, 4, 0, -70, -2, 5, -7, 3],
	[37.5, 0.0, -0.37, -0.02, -40, 3, 0, -74, -6, 6, -8, 2],
	[39, 0.0, -0.37, 0.06, -10, 12, 0, -44, 10, 2, -4, 9],
	[40, 0.0, -0.38, 0.13, 18, 19, 0, 10, 26, -4, 0, 13],
	[41.5, 0.0, -0.39, 0.16, 30, 21, 0, 48, 31, -7, 3, 13],
	[43.5, 0.0, -0.36, 0.14, 36, 18, 0, 64, 28, -7, 3, 11],
	[46, 0.0, -0.42, 0.08, 30, 15, 0, 58, 24, -4, 2, 10],
	[48, 0.0, -0.36, 0.09, 6, 11, 0, 34, 14, 0, 0, 7],
	[50, 0.0, -0.24, 0.12, -22, 8, 0, -14, 3, 4, 0, 4],
	[51.7, 0.0, -0.14, 0.12, -28, 3, 0, -38, -8, 6, 0, 0],
	[54, 0.0, -0.10, 0.08, -20, -3, 0, -28, -16, 4, 0, -2],
	[56.5, 0.0, -0.08, 0.04, -10, -8, 0, -10, -25, 0, 0, -2],
	[58, 0.0, -0.12, 0.08, -6, -3, 0, -4, -18, 0, 0, 0],
	[60, 0.0, -0.34, 0.20, -4, 22, 0, 0, 30, 0, 0, 12],
	[61, 0.0, -0.36, 0.21, -4, 23, 0, 0, 32, 0, 0, 12],
	[63, 0.0, -0.50, 0.24, 0, 30, 0, 0, 46, 0, 0, 14],
	[66, 0.0, -0.47, 0.22, 0, 26, 0, 0, 40, 0, 0, 9],
	[75, 0.0, -0.42, 0.16, 0, 19, 0, 0, 30, 0, 0, 4],
	[84, 0.0, -0.06, 0.0, 0, 2, 0, 0, 3, 0, 0, 0]]
## frame, the way from the shoulder to the hand (left, up, to the enemy), how far the arm is stretched, the way the blade points
const WHITE: Array = [
	[0, -0.60, -0.45, 0.35, 0.92, -0.4, 0.1, 0.9],
	[4, -0.93, 0.10, 0.25, 0.97, 0.25, 0.10, 0.95],
	[8, -0.45, -0.85, 0.35, 0.80, -0.1, 0.42, 0.9],
	[11, -0.30, -0.88, 0.42, 0.72, -0.3, 0.35, 0.88],
	[13.5, -0.92, -0.30, 0.20, 0.97, -0.75, 0.25, 0.60],
	[15.5, -0.88, -0.25, 0.02, 0.90, -0.55, 0.60, 0.50],
	[18.5, -0.74, -0.10, -0.25, 0.66, -0.15, 0.90, -0.40],
	[21.5, -0.72, 0.0, -0.55, 0.80, -0.25, 0.45, -0.85],
	[24.5, -0.66, -0.10, -0.65, 0.82, -0.20, 0.35, -0.90],
	[28, -0.70, 0.12, -0.55, 0.78, -0.20, 0.50, -0.85],
	[32, -0.66, 0.50, -0.25, 0.76, -0.10, 0.75, -0.65],
	[35.5, -0.52, 0.78, -0.10, 0.80, 0.0, 0.70, -0.70],
	[37.5, -0.44, 0.84, -0.08, 0.82, 0.08, 0.60, -0.80],
	[38.8, -0.42, 0.74, 0.45, 0.88, -0.30, 0.94, 0.05],
	[40, 0.08, 0.10, 0.98, 0.97, -0.22, 0.62, 0.75],
	[41, 0.48, -0.30, 0.80, 0.95, 0.40, 0.12, 0.90],
	[42, 0.70, -0.55, 0.45, 0.88, 0.84, -0.30, 0.45],
	[44, 0.74, -0.58, 0.32, 0.82, 0.90, -0.42, 0.05],
	[46.5, 0.60, -0.62, 0.50, 0.76, 0.85, -0.35, 0.35],
	[50, -0.30, -0.60, 0.70, 0.72, 0.40, -0.30, 0.85],
	[51.5, -0.65, -0.20, 0.70, 0.74, -0.10, 0.40, 0.90],
	[53.7, -0.40, 0.55, 0.70, 0.78, 0.15, 0.90, 0.35],
	[56.5, 0.36, 0.86, 0.36, 0.84, 0.62, 0.70, -0.35],
	[58, 0.38, 0.86, 0.30, 0.86, 0.60, 0.60, -0.50],
	[59, 0.32, 0.80, 0.50, 0.92, 0.58, 0.78, -0.10],
	[60, 0.10, 0.50, 0.86, 0.94, 0.66, 0.70, 0.22],
	[61, 0.08, 0.44, 0.90, 0.95, 0.68, 0.66, 0.26],
	[62, -0.50, -0.10, 0.85, 0.97, 0.0, 0.30, 0.95],
	[63.2, -0.86, -0.45, 0.20, 0.95, -0.72, -0.25, 0.60],
	[66, -0.84, -0.54, 0.0, 0.92, -0.70, -0.30, 0.64],
	[75, -0.80, -0.60, 0.05, 0.92, -0.62, -0.28, 0.72],
	[84, -0.45, -0.88, 0.12, 0.94, -0.4, -0.5, 0.7]]
const BLACK: Array = [
	[0, 0.60, -0.45, 0.35, 0.92, 0.4, 0.1, 0.9],
	[4, 0.93, 0.10, 0.25, 0.97, -0.25, 0.10, 0.95],
	[8, 0.45, -0.85, 0.35, 0.80, 0.1, 0.42, 0.9],
	[11, 0.30, -0.88, 0.42, 0.72, 0.3, 0.35, 0.88],
	[13.5, 0.92, -0.30, 0.20, 0.97, 0.75, 0.25, 0.60],
	[15.5, 0.80, -0.30, 0.35, 0.85, 0.30, 0.20, 0.93],
	[18.5, -0.18, -0.42, 0.88, 0.60, -0.88, 0.24, 0.38],
	[21.5, 0.15, -0.55, 0.80, 0.70, -0.45, 0.25, 0.85],
	[24.5, 0.35, -0.80, 0.25, 0.70, 0.0, 0.10, 1.0],
	[27.5, 0.05, -0.50, 0.86, 0.68, -0.60, 0.30, 0.70],
	[31, -0.10, -0.38, 0.92, 0.70, -0.84, 0.32, 0.42],
	[35.5, -0.08, -0.36, 0.92, 0.70, -0.82, 0.28, 0.48],
	[37.5, -0.02, -0.42, 0.90, 0.72, -0.70, 0.10, 0.70],
	[39.2, 0.40, -0.72, 0.50, 0.74, 0.35, -0.42, 0.83],
	[41, 0.62, -0.75, 0.02, 0.82, 0.86, -0.45, 0.22],
	[43.5, 0.60, -0.70, -0.36, 0.88, 0.90, -0.36, -0.22],
	[46.5, 0.58, -0.72, -0.40, 0.93, 0.88, -0.38, -0.28],
	[48.6, 0.46, -0.80, 0.28, 0.95, 0.84, -0.50, 0.22],
	[50, 0.0, -0.12, 0.98, 0.97, 0.58, -0.38, 0.72],
	[50.9, -0.38, 0.45, 0.80, 0.96, -0.05, 0.42, 0.90],
	[52, -0.50, 0.80, 0.34, 0.90, -0.50, 0.80, 0.33],
	[54, -0.44, 0.86, 0.26, 0.84, -0.60, 0.68, -0.30],
	[56.5, -0.36, 0.86, 0.36, 0.84, -0.62, 0.70, -0.35],
	[58, -0.38, 0.86, 0.30, 0.86, -0.60, 0.60, -0.50],
	[59, -0.32, 0.80, 0.50, 0.92, -0.58, 0.78, -0.10],
	[60, -0.10, 0.50, 0.86, 0.94, -0.66, 0.70, 0.22],
	[61, -0.08, 0.44, 0.90, 0.95, -0.68, 0.66, 0.26],
	[62, 0.50, -0.10, 0.85, 0.97, 0.0, 0.30, 0.95],
	[63.2, 0.86, -0.45, 0.20, 0.95, 0.72, -0.25, 0.60],
	[66, 0.84, -0.54, 0.0, 0.92, 0.70, -0.30, 0.64],
	[75, 0.80, -0.60, 0.05, 0.92, 0.62, -0.28, 0.72],
	[84, 0.45, -0.88, 0.12, 0.94, 0.4, -0.5, 0.7]]
## On the ground: frame, side, ankle over its standing height, metres from his own place (as the path), turned out, heel lifted
const FRONT_FOOT: Array = [
	[0, 0.17, 0.0, 0.20, 6, 0],
	[4, 0.21, 0.0, 0.34, 8, 0],
	[18.5, 0.21, 0.0, 0.34, 8, 0],
	[35.5, 0.16, 0.0, 10.82, 4, -8],
	[36.5, 0.16, 0.0, 10.82, 5, 0],
	[47, 0.16, 0.0, 10.82, 5, 0],
	[50, 0.16, 0.06, 10.80, 2, 22],
	[52, 0.16, 0.10, 10.84, 2, 35],
	[54.5, 0.15, 0.22, 11.10, 2, 15],
	[57.5, 0.16, 0.20, 11.50, 3, -10],
	[59.2, 0.17, 0.02, 11.74, 5, -6],
	[60, 0.17, 0.0, 11.76, 6, 0],
	[75, 0.17, 0.0, 11.76, 6, 0]]
const REAR_FOOT: Array = [
	[0, -0.17, 0.0, -0.20, -20, 0],
	[4, -0.22, 0.0, -0.32, -42, 0],
	[18.5, -0.21, 0.0, -0.32, -40, 0],
	[36, -0.18, 0.04, 9.90, -30, 20],
	[37.5, -0.19, 0.0, 9.92, -46, 0],
	[39, -0.19, 0.03, 9.93, -34, 20],
	[41, -0.18, 0.10, 10.02, -12, 42],
	[42.7, -0.16, 0.16, 10.42, -4, 30],
	[44.5, -0.15, 0.10, 10.86, -4, -6],
	[46, -0.16, 0.0, 10.94, -14, 0],
	[54, -0.17, 0.0, 10.94, -18, 0],
	[56.5, -0.17, 0.04, 10.94, -20, 14],
	[60, -0.18, 0.08, 10.92, -20, 34],
	[63, -0.18, 0.09, 10.92, -18, 40],
	[66, -0.19, 0.05, 10.92, -26, 26],
	[75, -0.19, 0.04, 10.92, -30, 20]]
## In the rush (push off the rear foot, then left, right, left): the same, but the metres are from his body
const FRONT_AIR: Array = [
	[18.5, 0.20, 0.02, 0.34, 8, 0],
	[20, 0.16, 0.16, 0.30, 4, 15],
	[21.8, 0.13, 0.34, 0.50, 0, 5],
	[23.5, 0.13, 0.16, 0.62, 0, -12],
	[24.5, 0.13, 0.0, 0.48, 0, -6],
	[26, 0.13, 0.0, -0.25, 0, 8],
	[27.2, 0.13, 0.10, -0.66, -4, 50],
	[28.6, 0.13, 0.38, -0.56, -4, 80],
	[30.3, 0.13, 0.42, 0.0, 0, 35],
	[32, 0.13, 0.34, 0.48, 0, 8],
	[34, 0.14, 0.16, 0.70, 2, -14],
	[35.5, 0.15, 0.0, 0.62, 4, -8]]
const REAR_AIR: Array = [
	[18.5, -0.21, 0.0, -0.32, -36, 8],
	[20, -0.19, 0.03, -0.52, -28, 34],
	[21.3, -0.17, 0.08, -0.66, -18, 58],
	[23, -0.14, 0.32, -0.64, -8, 85],
	[25, -0.13, 0.44, -0.10, 0, 45],
	[27, -0.13, 0.34, 0.46, 0, 8],
	[28.8, -0.13, 0.10, 0.60, 0, -12],
	[29.7, -0.13, 0.0, 0.46, 0, -4],
	[31, -0.13, 0.0, -0.22, 0, 10],
	[32.2, -0.14, 0.09, -0.64, -8, 52],
	[33.8, -0.15, 0.22, -0.60, -16, 62],
	[36, -0.18, 0.05, -0.42, -30, 26]]
const FRONT_FLIES := Vector4(18.8, 20.0, 34.8, 35.8)  # off the ground over the first two frames, on it again over the last two
const REAR_FLIES := Vector4(19.6, 20.6, 35.0, 36.4)
const TRUNK_CHAIN: Array = [["Spine", 0.35], ["Chest", 0.7], ["UpperChest", 1.0]]
const ROLLS := 48
const SWINGS := 9
const SWING_STEP := 0.3
const WRIST_MOST := 0.95  # a wrist bends no further (radians): what is left of the way, the blade stays behind
const FINGERS: PackedStringArray = ["Thumb", "Index", "Middle", "Ring", "Little"]
const OPEN := 0.85  # how far the fingers go from the idle's fist to straight
const EDGE_WEIGHT := 1.2  # how much an edge that does not lead costs against a bent wrist (radians squared)

var skel: Skeleton3D
var rest: Array[Transform3D] = []  # each bone's place at rest, in the model
var loc_rot: Array[Quaternion] = []
var loc_pos: Array[Vector3] = []
var hold := {}  # each sword in its hand
var walk: BodyPath
var walk_from := 0.0
var worst := {}


func _init() -> void:
	skel = ((load("res://assets/characters/shirou/shirou_model.tscn") as PackedScene).instantiate()).find_children("*", "Skeleton3D", true, false)[0]
	for i in skel.get_bone_count():
		rest.append(skel.get_bone_global_rest(i))
	var pair: TracedPair = load(PAIR)
	hold["Right"] = Transform3D(Basis.from_euler(pair.right_rotation_degrees * PI / 180.0), pair.right_offset)
	hold["Left"] = Transform3D(Basis.from_euler(pair.left_rotation_degrees * PI / 180.0), pair.left_offset)
	var timeline: MoveTimeline = load(TIMELINE)
	for cue in timeline.cues:
		if cue.kind == &"path" and cue.who == TimelineCue.Who.ACTOR:
			walk = BodyPath.parse(cue.path)
			walk_from = timeline.contact_frame + cue.frame
	var lib: AnimationLibrary = load(LIBRARY)
	if walk == null or not lib.has_animation(IDLE):
		printerr("STOP: no path cue of the actor in %s, or no clip %s in %s" % [TIMELINE, IDLE, LIBRARY])
		quit(1)
		return
	var made := _made(_idle_for(lib.get_animation(IDLE)))
	if lib.has_animation(CLIP):
		lib.remove_animation(CLIP)
	lib.add_animation(CLIP, made)
	print("saved: ", error_string(ResourceSaver.save(lib, LIBRARY)))
	print("furthest out of reach (m), wrists (degrees): ", worst)
	quit()


## The traced idle, as long as the move: what stands before the first key and after he is home.
func _idle_for(idle: Animation) -> Animation:
	var out: Animation = idle.duplicate(true)
	out.length = LEAVE.y / 30.0
	out.loop_mode = Animation.LOOP_NONE
	for i in out.get_track_count():
		var kind := out.track_get_type(i)
		if kind != Animation.TYPE_ROTATION_3D and kind != Animation.TYPE_POSITION_3D:
			continue
		while out.track_get_key_count(i) > 0:
			out.track_remove_key(i, 0)
		for k in int(floor(out.length * FPS)) + 1:
			var t := fmod(k / FPS, idle.length)
			if kind == Animation.TYPE_ROTATION_3D:
				out.rotation_track_insert_key(i, k / FPS, idle.rotation_track_interpolate(i, t))
			else:
				out.position_track_insert_key(i, k / FPS, idle.position_track_interpolate(i, t))
	return out


func _made(from: Animation) -> Animation:
	var out: Animation = from.duplicate(true)
	var count := int(floor(from.length * FPS)) + 1
	var rots := {}
	var hips: Array[Vector3] = []
	var turns := {}
	for side: String in ["Right", "Left"]:
		turns[side] = _smooth(_best_turns(side, from, count))
	for k in count:
		var f := k / FPS * 30.0
		_pose(from, k / FPS)
		var plain_rot := loc_rot.duplicate()
		var plain_hip := loc_pos[_b("Hips")]
		var w := smoothstep(COME.x, COME.y, f) * (1.0 - smoothstep(LEAVE.x, LEAVE.y, f))
		if w > 0.0:
			_trunk(f)
			for side: String in ["Right", "Left"]:
				_arm(side, f, turns[side][k])
				_leg(side, f)
				_open_hand(side)
			for i in loc_rot.size():
				loc_rot[i] = (plain_rot[i] as Quaternion).slerp(loc_rot[i], w)
			loc_pos[_b("Hips")] = plain_hip.lerp(loc_pos[_b("Hips")], w)
		for i in loc_rot.size():
			(rots.get_or_add(i, []) as Array).append(loc_rot[i])
		hips.append(loc_pos[_b("Hips")])
	for i in out.get_track_count():
		var b := skel.find_bone(out.track_get_path(i).get_concatenated_subnames())
		if b < 0:
			continue
		var spin := out.track_get_type(i) == Animation.TYPE_ROTATION_3D
		if not spin and (out.track_get_type(i) != Animation.TYPE_POSITION_3D or b != _b("Hips")):
			continue
		while out.track_get_key_count(i) > 0:
			out.track_remove_key(i, 0)
		for k in count:
			if spin:
				out.rotation_track_insert_key(i, k / FPS, rots[b][k])
			else:
				out.position_track_insert_key(i, k / FPS, hips[k] / skel.motion_scale)
		rots.erase(b) if spin else null
	for b: int in rots:
		var moved := false
		for q: Quaternion in rots[b]:
			moved = moved or q.angle_to(rots[b][0]) > 0.001
		if moved:
			var t := out.add_track(Animation.TYPE_ROTATION_3D)
			out.track_set_path(t, "%GeneralSkeleton:" + skel.get_bone_name(b))
			for k in count:
				out.rotation_track_insert_key(t, k / FPS, rots[b][k])
	return out


func _b(bone: String) -> int:
	return skel.find_bone(bone)


func _pose(a: Animation, t: float) -> void:
	loc_rot.clear()
	loc_pos.clear()
	for i in skel.get_bone_count():
		loc_rot.append(skel.get_bone_rest(i).basis.get_rotation_quaternion())
		loc_pos.append(skel.get_bone_rest(i).origin)
	for i in a.get_track_count():
		var b := skel.find_bone(a.track_get_path(i).get_concatenated_subnames())
		if b >= 0 and a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			loc_rot[b] = a.rotation_track_interpolate(i, t)
		elif b >= 0 and a.track_get_type(i) == Animation.TYPE_POSITION_3D:
			loc_pos[b] = a.position_track_interpolate(i, t) * skel.motion_scale


func _at(b: int) -> Transform3D:
	var here := Transform3D(Basis(loc_rot[b]), loc_pos[b])
	var up := skel.get_bone_parent(b)
	return here if up < 0 else _at(up) * here


## Turns a bone to a rotation counted from its place at rest.
func _set_turn(bone: String, turn: Basis) -> void:
	var b := _b(bone)
	var want := (turn * rest[b].basis).orthonormalized()
	var up := skel.get_bone_parent(b)
	var parent := _at(up).basis.orthonormalized() if up >= 0 else Basis.IDENTITY
	loc_rot[b] = (parent.inverse() * want).get_rotation_quaternion()


## A smooth curve through the keys (each row starts with its frame).
func _key(rows: Array, f: float) -> Array:
	if f <= rows[0][0]:
		return rows[0].slice(1)
	for i in range(1, rows.size()):
		if f <= rows[i][0]:
			var a: Array = rows[i - 1]
			var b: Array = rows[i]
			var before: Array = rows[maxi(i - 2, 0)]
			var after: Array = rows[mini(i + 1, rows.size() - 1)]
			var span: float = b[0] - a[0]
			var s: float = (f - a[0]) / span
			var out := []
			for j in range(1, a.size()):
				var m0: float = (b[j] - before[j]) / maxf(b[0] - before[0], 0.001) * span
				var m1: float = (after[j] - a[j]) / maxf(after[0] - a[0], 0.001) * span
				if (b[j] - a[j]) * (a[j] - before[j]) <= 0.0:
					m0 = 0.0
				if (after[j] - b[j]) * (b[j] - a[j]) <= 0.0:
					m1 = 0.0
				out.append((2 * s ** 3 - 3 * s ** 2 + 1) * a[j] + (s ** 3 - 2 * s ** 2 + s) * m0 + (3 * s ** 2 - 2 * s ** 3) * b[j] + (s ** 3 - s ** 2) * m1)
			return out
	return rows[-1].slice(1)


## Where the path cue has him: metres from his own place. Home again he stands in the picture he left with.
func _walked(f: float) -> float:
	return walk.at(clampf(f, walk_from, HOME - 0.01) - walk_from, Vector3.ZERO).z


func _lean(yaw: float, forward: float, side: float) -> Basis:
	return Basis(Vector3.RIGHT, deg_to_rad(forward)) * Basis(Vector3.BACK, deg_to_rad(side)) * Basis(Vector3.UP, deg_to_rad(yaw))


func _trunk(f: float) -> void:
	var k := _key(TRUNK, f)
	loc_pos[_b("Hips")] = rest[_b("Hips")].origin + Vector3(k[0], k[1], k[2])
	var low := _lean(k[3], k[4], k[5])
	var high := _lean(k[6], k[7], k[8])
	_set_turn("Hips", low)
	for part: Array in TRUNK_CHAIN:
		_set_turn(part[0], Basis(low.get_rotation_quaternion().slerp(high.get_rotation_quaternion(), part[1])))
	var look := _lean(k[9], k[10], 0)
	_set_turn("Neck", Basis(high.get_rotation_quaternion().slerp(look.get_rotation_quaternion(), 0.5)))
	_set_turn("Head", look)


## The sword in the model: where the hand holds it, and the way it points. Needs the trunk of that frame.
func _sword(side: String, f: float) -> Array:
	var k := _key(WHITE if side == "Right" else BLACK, f)
	_set_turn(side + "Shoulder", _at(_b("UpperChest")).basis.orthonormalized() * rest[_b("UpperChest")].basis.orthonormalized().inverse())
	var from := _at(_b(side + "UpperArm")).origin
	var arm := rest[_b(side + "UpperArm")].origin.distance_to(rest[_b(side + "LowerArm")].origin) + rest[_b(side + "LowerArm")].origin.distance_to(rest[_b(side + "Hand")].origin)
	return [from + Vector3(k[0], k[1], k[2]).normalized() * (k[3] * arm), Vector3(k[4], k[5], k[6]).normalized()]


## The hand that holds the sword, turned round the grip. `across` is the sword's own X; its edge is Z.
func _hand_on(side: String, place: Vector3, way: Vector3, across: Vector3) -> Transform3D:
	return Transform3D(Basis(across, way, across.cross(way)), place) * (hold[side] as Transform3D).affine_inverse()


## The roll round the grip and the swing of the elbow for every picture of the move: the cheapest way through all of them.
func _best_turns(side: String, from: Animation, count: int) -> Array:
	var spots: Array[Vector3] = []
	var ways: Array[Vector3] = []
	var steady: Array[Vector3] = []  # the X every roll is counted from, carried along without turning by itself
	for k in count:
		_pose(from, k / FPS)
		_trunk(k / FPS * 30.0)
		var s := _sword(side, k / FPS * 30.0)
		spots.append(s[0])
		ways.append(s[1])
		if k == 0:
			steady.append(Vector3.RIGHT.slide(ways[0]).normalized())
		else:
			steady.append((Quaternion(ways[k - 1], ways[k]) * steady[k - 1]).slide(ways[k]).normalized())
	var total: Array[PackedFloat32Array] = []
	var came: Array[PackedInt32Array] = []
	for k in count:
		_pose(from, k / FPS)
		_trunk(k / FPS * 30.0)
		var a := maxi(k - 1, 0)
		var b := mini(k + 1, count - 1)
		var speed := ((spots[b] + ways[b] * 0.4) - (spots[a] + ways[a] * 0.4)) * FPS / maxf(b - a, 1)
		var lead := EDGE_WEIGHT * smoothstep(2.5, 8.0, speed.length())
		var cost := PackedFloat32Array()
		var back := PackedInt32Array()
		for roll in ROLLS:
			var across := steady[k].rotated(ways[k], roll * TAU / ROLLS)
			var hand := _hand_on(side, spots[k], ways[k], across)
			var edge := lead * (1.0 - across.cross(ways[k]).dot(speed.normalized()))
			_shoulder(side, hand.origin)
			for s in SWINGS:
				var swing := (s - SWINGS / 2) * SWING_STEP
				var bent := _wrist(_reach(side, hand.origin, swing)[1], hand, side)
				var here := bent.x * bent.x + 0.35 * bent.y * bent.y + 3.0 * maxf(absf(bent.y) - 1.5, 0.0) ** 2 + 0.15 * swing * swing + edge
				var least := 0.0
				var which := 0
				if k > 0:
					least = INF
					for dr in range(-5, 6):
						for ds in range(-1, 2):
							if s + ds < 0 or s + ds >= SWINGS:
								continue
							var was := posmod(roll + dr, ROLLS) * SWINGS + s + ds
							var c := total[k - 1][was] + 0.06 * dr * dr + 0.25 * ds * ds
							if c < least:
								least = c
								which = was
				cost.append(here + least)
				back.append(which)
		total.append(cost)
		came.append(back)
	var at := 0
	for i in total[-1].size():
		if total[-1][i] < total[-1][at]:
			at = i
	var picks: Array[int] = []
	for k in range(count - 1, -1, -1):
		picks.push_front(at)
		at = came[k][at]
	var out := []
	var roll_before := 0.0
	for k in count:
		var roll := (picks[k] / SWINGS) * TAU / ROLLS
		if k > 0:
			roll = roll_before + wrapf(roll - roll_before, -PI, PI)
		roll_before = roll
		out.append({"turn": Vector2(roll, (picks[k] % SWINGS - SWINGS / 2) * SWING_STEP), "steady": steady[k]})
	return out


func _frame(way: Vector3, side: Vector3) -> Basis:
	var y := way.normalized()
	var x := side.slide(y).normalized()
	return Basis(x, y, x.cross(y))


## Two bones to a point: the turns (from rest) of the upper and the lower one.
func _two(upper: String, lower: String, end: String, to: Vector3, pole: Vector3, rest_pole: Vector3) -> Array:
	var root := _at(_b(upper)).origin
	var a := rest[_b(upper)].origin.distance_to(rest[_b(lower)].origin)
	var c := rest[_b(lower)].origin.distance_to(rest[_b(end)].origin)
	var line := to - root
	var far := clampf(line.length(), absf(a - c) + 0.02, (a + c) * 0.995)
	worst[end] = maxf(worst.get(end, 0.0), line.length() - far)
	var way := line.normalized()
	var out := pole.slide(way).normalized()
	var along := (a * a - c * c + far * far) / (2.0 * far)
	var knee := root + way * along + out * sqrt(maxf(a * a - along * along, 0.0))
	var tip := root + way * far
	var up0 := rest[_b(lower)].origin - rest[_b(upper)].origin
	var low0 := rest[_b(end)].origin - rest[_b(lower)].origin
	return [_frame(knee - root, pole) * _frame(up0, rest_pole).transposed(), _frame(tip - knee, pole) * _frame(low0, rest_pole).transposed()]


func _elbow(side: String) -> Vector3:
	var out := Vector3(-0.75, -0.65, -0.25)
	return _at(_b("UpperChest")).basis * (out if side == "Right" else out * Vector3(-1, 1, 1))


## How far the wrist is bent and twisted for a roll. x = bent, y = twisted.
func _wrist(low: Basis, hand: Transform3D, side: String) -> Vector2:
	var turn := low.inverse() * (hand.basis * rest[_b(side + "Hand")].basis.inverse())
	var q := turn.orthonormalized().get_rotation_quaternion()
	var way := (rest[_b(side + "Hand")].origin - rest[_b(side + "LowerArm")].origin).normalized()
	var twist := 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(way), q.w)
	twist = wrapf(twist, -PI, PI)
	return Vector2(q.angle_to(Quaternion(way, twist)), twist)


func _shoulder(side: String, to: Vector3) -> void:
	var high := _at(_b("UpperChest")).basis.orthonormalized()
	var b := _b(side + "Shoulder")
	_set_turn(side + "Shoulder", high)
	var from := _at(b).origin
	var was := (high * (rest[_b(side + "UpperArm")].origin - rest[b].origin)).normalized()
	var way := was.slerp((to - from).normalized(), 0.25)
	_set_turn(side + "Shoulder", Basis(Quaternion(was, way)) * high)


## The arm's two turns for a hand at a point, the elbow swung round the line from shoulder to hand.
func _reach(side: String, to: Vector3, swing: float) -> Array:
	var line := (to - _at(_b(side + "UpperArm")).origin).normalized()
	return _two(side + "UpperArm", side + "LowerArm", side + "Hand", to, _elbow(side).rotated(line, swing), Vector3.FORWARD)


func _smooth(list: Array) -> Array:
	var out := []
	for i in list.size():
		var sum := Vector2.ZERO
		var share := 0.0
		for j in range(-4, 5):
			var g := exp(-j * j / 5.0)
			sum += g * (list[clampi(i + j, 0, list.size() - 1)]["turn"] as Vector2)
			share += g
		out.append({"turn": sum / share, "steady": list[i]["steady"]})
	return out


func _arm(side: String, f: float, pick: Dictionary) -> void:
	var s := _sword(side, f)
	var turn: Vector2 = pick["turn"]
	var hand := _hand_on(side, s[0], s[1], (pick["steady"] as Vector3).rotated(s[1], turn.x))
	_shoulder(side, hand.origin)
	var two := _reach(side, hand.origin, turn.y)
	_set_turn(side + "UpperArm", two[0])
	var bent := _wrist(two[1], hand, side)
	worst[side + " wrist"] = maxf(worst.get(side + " wrist", 0.0), rad_to_deg(bent.x))
	worst[side + " twist"] = maxf(worst.get(side + " twist", 0.0), rad_to_deg(absf(bent.y)))
	if OS.get_cmdline_user_args().has("wrists") and is_zero_approx(fposmod(f, 2.0)):
		print("%s frame %d: wrist bent %d, twisted %d, edge %s" % [side, f, rad_to_deg(bent.x), rad_to_deg(bent.y), (hand * (hold[side] as Transform3D)).basis.z.snappedf(0.1)])
	var way := (rest[_b(side + "Hand")].origin - rest[_b(side + "LowerArm")].origin).normalized()
	_set_turn(side + "LowerArm", two[1] * Basis(way, bent.y * 0.6))
	var turned := hand.basis * rest[_b(side + "Hand")].basis.inverse()
	if bent.x > WRIST_MOST:
		var straight: Basis = two[1] * Basis(way, bent.y)
		turned = Basis(straight.get_rotation_quaternion().slerp(turned.get_rotation_quaternion(), WRIST_MOST / bent.x))
	_set_turn(side + "Hand", turned)


## The clip's own fingers are open: the game closes them while a traced sword is in the hand (GripHands), and only then.
func _open_hand(side: String) -> void:
	for finger: String in FINGERS:
		for joint: String in ["Proximal", "Intermediate", "Distal"]:
			var b := skel.find_bone(side + finger + joint)
			if b >= 0:
				loc_rot[b] = (loc_rot[b] as Quaternion).slerp(skel.get_bone_rest(b).basis.get_rotation_quaternion(), OPEN)


## A foot's side, height, metres from his body, turn and heel: on the ground it stays where it stands, in the leap it goes along.
func _foot(side: String, f: float) -> Array:
	var ground := _key(FRONT_FOOT if side == "Left" else REAR_FOOT, f)
	ground[2] -= _walked(f)
	var flies := FRONT_FLIES if side == "Left" else REAR_FLIES
	var w := smoothstep(flies.x, flies.y, f) * (1.0 - smoothstep(flies.z, flies.w, f))
	var air := _key(FRONT_AIR if side == "Left" else REAR_AIR, f)
	for i in ground.size():
		ground[i] = lerpf(ground[i], air[i], w)
	return ground


func _leg(side: String, f: float) -> void:
	var k := _foot(side, f)
	var foot := side + "Foot"
	var to := Vector3(k[0], rest[_b(foot)].origin.y + k[1], k[2])
	var out := Basis(Vector3.UP, deg_to_rad(k[3]))
	var hips := _at(_b("Hips")).basis
	var two := _two(side + "UpperLeg", side + "LowerLeg", foot, to, (out * Vector3.BACK) * 0.7 + (hips * Vector3.BACK) * 0.3, Vector3.BACK)
	_set_turn(side + "UpperLeg", two[0])
	_set_turn(side + "LowerLeg", two[1])
	_set_turn(foot, out * Basis(Vector3.RIGHT, deg_to_rad(k[4])))

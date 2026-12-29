extends SceneTree
## Writes the swing of Shirou's basic with both hands on the pipe, over the clip that `move.sh shirou keep` made.
## The run and the waiting pose stay from the recipe; from the skid to the catch every pose comes from the keys below.
## The pipe is keyed first, then the right hand is put where the skin's own weapon offset holds it, and the left hand
## 10 cm lower on the same pipe, so both palms touch it in every picture. Run after `keep`, then import:
##   tools/heavy.sh tools/godot.sh headless --script res://pipeline/shirou/basic/two_hands.gd [-- fresh]
## `fresh` takes the clips now in the library as the new starting point (needed once after each `keep`).

const LIBRARY := "res://assets/characters/shirou/shirou_anims.res"
const START := "res://pipeline/shirou/basic/start_clips.res"
const SKIN := "res://content/skins/shirou_default.tres"
const CLIPS: Array[StringName] = [&"Shirou_Basic_PipeStrike", &"Shirou_Basic_ReinforcedPipe"]
const FPS := 60.0
const LOWER_HAND := -0.105  # the left hand on the pipe, metres from the right one
## Frames of 30 a second: the keyed body comes in over these two, and is gone after the last.
const COME := Vector2(38, 45)
const GONE := 80.0

## Where the path cue has him, in frames of the clip: metres from his own place. The same numbers as the timelines' `path`.
const WALK: Array = [[40, 9.2], [43, 9.55], [47, 9.7], [59, 9.62], [62, 9.76], [66, 10.02], [70, 10.2], [73, 10.24],
	[76, 10.1], [80, 9.98]]
## frame, hips x y z (from standing), hips yaw, lean to the enemy, lean to his right, chest yaw, lean, side, head yaw, lean
const TRUNK: Array = [
	[38, 0.0, -0.08, -0.03, -8, 6, 0, -8, 12, 0, 0, 6],
	[42, 0.0, -0.13, -0.12, -15, -3, 0, -18, 0, 0, 0, 4],
	[46, 0.0, -0.18, -0.13, -30, -5, 0, -45, -2, 2, -5, 4],
	[52, 0.0, -0.13, -0.12, -46, -2, 0, -70, 2, 2, -6, 3],
	[57, 0.0, -0.31, -0.20, -56, -3, 0, -86, -6, 6, -8, 6],
	[61.5, 0.0, -0.13, -0.21, -62, -12, 0, -97, -19, 7, -10, -2],
	[64, 0.0, -0.17, -0.06, -40, 0, 0, -90, -5, 6, -8, 6],
	[66, 0.0, -0.24, 0.06, -4, 8, 0, -60, 9, 2, -4, 10],
	[68, 0.0, -0.28, 0.13, 20, 14, 0, -8, 24, 0, 0, 14],
	[70, 0.0, -0.30, 0.16, 32, 18, 0, 28, 33, -5, 2, 17],
	[72, 0.0, -0.31, 0.18, 36, 20, 0, 38, 37, -6, 2, 18],
	[74, 0.0, -0.20, 0.08, 28, 2, 0, 14, 4, 2, -4, 0],
	[76, 0.0, -0.14, -0.06, 20, -13, 0, -6, -26, 7, -6, -14],
	[78, 0.0, -0.25, -0.08, 14, -2, 0, -12, 0, 6, -4, 2],
	[81, 0.0, -0.32, -0.02, 12, 12, 0, -8, 27, 2, 0, 12]]
## frame, the right hand's place on the pipe seen from the chest (left, up, forward), the way the pipe points from it
const PIPE: Array = [
	[38, -0.17, -0.16, 0.30, 0.1, 0.85, 0.5],
	[43, -0.18, -0.12, 0.30, 0.0, 0.95, 0.3],
	[47, -0.20, 0.02, 0.28, 0.1, 0.98, 0.1],
	[52, -0.22, 0.10, 0.24, -0.35, 0.9, -0.15],
	[57, -0.23, 0.08, 0.21, -0.78, 0.6, -0.25],
	[61.5, -0.24, 0.12, 0.18, -0.95, 0.12, -0.35],
	[64, -0.25, 0.11, 0.18, -0.88, 0.14, -0.5],
	[66, -0.24, 0.07, 0.24, -0.86, 0.26, -0.42],
	[68, -0.14, 0.06, 0.35, -0.93, 0.38, 0.1],
	[70, -0.03, 0.09, 0.39, -0.45, 0.48, 0.75],
	[72, 0.0, 0.09, 0.40, -0.31, 0.5, 0.8],
	[74, -0.08, 0.03, 0.35, -0.75, 0.45, 0.5],
	[76, -0.13, 0.08, 0.31, -0.68, 0.72, 0.15],
	[78, -0.11, -0.10, 0.32, -0.5, 0.45, 0.7],
	[81, -0.07, -0.16, 0.33, -0.3, 0.3, 0.9]]
## frame, side, ankle over its standing height, metres from his own place (as WALK), turned out, heel lifted
const FRONT_FOOT: Array = [[38, 0.10, 0.10, 9.45, 0, -15], [44, 0.11, 0.0, 9.98, -8, 0], [57, 0.11, 0.0, 9.98, -10, 0],
	[60, 0.09, 0.20, 9.99, -18, 18], [63, 0.10, 0.17, 10.22, -10, 0], [65.5, 0.13, 0.02, 10.5, 5, -12],
	[66.5, 0.13, 0.0, 10.52, 5, 0], [73, 0.13, 0.0, 10.52, 5, 0], [76, 0.13, 0.05, 10.50, 5, -14], [78, 0.13, 0.0, 10.44, 5, 0],
	[81, 0.13, 0.0, 10.44, 5, 0]]
const REAR_FOOT: Array = [[38, -0.10, 0.12, 9.0, -10, 25], [43, -0.12, 0.05, 9.28, -40, 10], [47, -0.14, 0.0, 9.38, -65, 0],
	[62, -0.14, 0.0, 9.38, -70, 0], [66, -0.14, 0.05, 9.42, -45, 22], [70, -0.13, 0.11, 9.68, -20, 42],
	[73, -0.13, 0.12, 9.74, -15, 45], [75, -0.16, 0.12, 9.58, -25, 15], [77, -0.18, 0.0, 9.42, -40, 0], [81, -0.18, 0.0, 9.42, -42, 0]]
const TRUNK_CHAIN: Array = [["Spine", 0.35], ["Chest", 0.7], ["UpperChest", 1.0]]
const FINGERS: PackedStringArray = ["Thumb", "Index", "Middle", "Ring", "Little"]

var skel: Skeleton3D
var rest: Array[Transform3D] = []  # each bone's place at rest, in the model
var loc_rot: Array[Quaternion] = []
var loc_pos: Array[Vector3] = []
var hold: Transform3D  # the pipe in the right hand
var worst := {}


func _init() -> void:
	var skin: Resource = load(SKIN)
	skel = ((load("res://assets/characters/shirou/shirou_model.tscn") as PackedScene).instantiate()).find_children("*", "Skeleton3D", true, false)[0]
	for i in skel.get_bone_count():
		rest.append(skel.get_bone_global_rest(i))
	var turn: Vector3 = skin.get("weapon_rotation_degrees")
	hold = Transform3D(Basis.from_euler(turn * PI / 180.0), skin.get("weapon_offset"))
	var lib: AnimationLibrary = load(LIBRARY)
	if OS.get_cmdline_user_args().has("fresh") or not ResourceLoader.exists(START):
		var keep := AnimationLibrary.new()
		for c in CLIPS:
			keep.add_animation(c, lib.get_animation(c).duplicate(true))
		ResourceSaver.save(keep, START)
	var start: AnimationLibrary = ResourceLoader.load(START, "", ResourceLoader.CACHE_MODE_IGNORE)
	for c in CLIPS:
		var made := _made(start.get_animation(c))
		lib.remove_animation(c)
		lib.add_animation(c, made)
	print("saved: ", error_string(ResourceSaver.save(lib, LIBRARY)))
	print("furthest out of reach (m): ", worst)
	quit()


func _made(from: Animation) -> Animation:
	var out: Animation = from.duplicate(true)
	var count := int(floor(from.length * FPS)) + 1
	var rots := {}
	var hips: Array[Vector3] = []
	var turns := {"Right": [], "Left": []}
	for k in count:  # first the roll of each hand round the pipe, so it can be smoothed over the pictures
		_pose(from, k / FPS)
		_trunk(k / FPS * 30.0, 1.0)
		for side: String in turns:
			var before: Vector2 = turns[side][-1] if not turns[side].is_empty() else Vector2(INF, 0)
			turns[side].append(_best_turn(side, k / FPS * 30.0, before))
	for side: String in turns:
		turns[side] = _smooth(turns[side])
	for k in count:
		var f := k / FPS * 30.0
		# home again: the last of the waiting pose, not the way back into it
		_pose(from, k / FPS if f <= GONE else remap(f, GONE, from.length * 30.0, from.length - 0.15, from.length))
		var plain_rot := loc_rot.duplicate()
		var plain_hip := loc_pos[_b("Hips")]
		var w := smoothstep(COME.x, COME.y, f) if f <= GONE else 0.0
		if w > 0.0:
			_trunk(f, 1.0)
			for side: String in ["Right", "Left"]:
				_arm(side, f, turns[side][k])
				_leg(side, f)
			_left_fingers()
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


func _walked(f: float) -> float:
	for i in range(1, WALK.size()):
		if f <= WALK[i][0]:
			return lerpf(WALK[i - 1][1], WALK[i][1], clampf(inverse_lerp(WALK[i - 1][0], WALK[i][0], f), 0.0, 1.0))
	return WALK[-1][1]


func _lean(yaw: float, forward: float, side: float) -> Basis:
	return Basis(Vector3.RIGHT, deg_to_rad(forward)) * Basis(Vector3.BACK, deg_to_rad(side)) * Basis(Vector3.UP, deg_to_rad(yaw))


func _trunk(f: float, _w: float) -> void:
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


## The pipe in the model: where the hand holds it, and the way it points.
func _pipe(f: float) -> Array:
	var k := _key(PIPE, f)
	var chest := _at(_b("UpperChest"))
	return [chest * Vector3(k[0], k[1], k[2]), (chest.basis * Vector3(k[3], k[4], k[5])).normalized()]


## The hand that holds the pipe, turned by `roll` round it.
func _hand_on(side: String, f: float, roll: float) -> Transform3D:
	var p := _pipe(f)
	var way: Vector3 = p[1]
	var across := way.cross(Vector3.FORWARD if absf(way.z) < 0.8 else Vector3.UP).normalized()
	# a steady start for the roll: carried along with the chest
	var chest := _at(_b("UpperChest")).basis
	across = (chest * Vector3.RIGHT + chest * Vector3(0, 0, 0.3)).slide(way)
	if across.length() < 0.05:
		across = (chest * Vector3.UP).slide(way)
	across = across.normalized().rotated(way, roll)
	var pipe := Transform3D(Basis(across, way, across.cross(way)), p[0])
	if side == "Right":
		return pipe * hold.affine_inverse()
	var flip := Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
	pipe.origin += way * LOWER_HAND
	return pipe * (flip * hold * flip).affine_inverse()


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
	var chest := _at(_b("UpperChest")).basis
	return chest * (Vector3(-0.75, -0.65, -0.25) if side == "Right" else Vector3(0.35, -0.9, 0.1))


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
	var way := was.slerp((to - from).normalized(), 0.22 if side == "Right" else 0.38)
	_set_turn(side + "Shoulder", Basis(Quaternion(was, way)) * high)


## The roll of the hand round the pipe (x) and how far the elbow swings out from its usual place (y) that bend the wrist least.
func _best_turn(side: String, f: float, before: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var least := INF
	for i in 90:
		var roll := i * TAU / 90.0 - PI
		if is_finite(before.x):
			roll = before.x + wrapf(roll - before.x, -PI, PI)
		var hand := _hand_on(side, f, roll)
		_shoulder(side, hand.origin)
		for swing: float in [-0.9, -0.6, -0.3, 0.0, 0.3, 0.6, 0.9]:
			var bent := _wrist(_reach(side, hand.origin, swing)[1], hand, side)
			var cost := bent.x * bent.x + 0.35 * bent.y * bent.y + 0.15 * swing * swing
			if is_finite(before.x):
				cost += 0.25 * (roll - before.x) ** 2 + 0.5 * (swing - before.y) ** 2
			if cost < least:
				least = cost
				best = Vector2(roll, swing)
	return best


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
			var g := exp(-j * j / 6.0)
			sum += g * list[clampi(i + j, 0, list.size() - 1)]
			share += g
		out.append(sum / share)
	return out


func _arm(side: String, f: float, turn: Vector2) -> void:
	var hand := _hand_on(side, f, turn.x)
	_shoulder(side, hand.origin)
	var two := _reach(side, hand.origin, turn.y)
	_set_turn(side + "UpperArm", two[0])
	var bent := _wrist(two[1], hand, side)
	worst[side + " wrist"] = maxf(worst.get(side + " wrist", 0.0), rad_to_deg(bent.x))
	worst[side + " twist"] = maxf(worst.get(side + " twist", 0.0), rad_to_deg(absf(bent.y)))
	if OS.get_cmdline_user_args().has("wrists") and is_zero_approx(fposmod(f, 2.0)):
		print("%s frame %d: wrist bent %d, twisted %d" % [side, f, rad_to_deg(bent.x), rad_to_deg(bent.y)])
	var way := (rest[_b(side + "Hand")].origin - rest[_b(side + "LowerArm")].origin).normalized()
	_set_turn(side + "LowerArm", two[1] * Basis(way, bent.y * 0.6))
	_set_turn(side + "Hand", hand.basis * rest[_b(side + "Hand")].basis.inverse())


func _leg(side: String, f: float) -> void:
	var k := _key(FRONT_FOOT if side == "Left" else REAR_FOOT, f)
	var foot := side + "Foot"
	var to := Vector3(k[0], rest[_b(foot)].origin.y + k[1], k[2] - _walked(f))
	var out := Basis(Vector3.UP, deg_to_rad(k[3]))
	var hips := _at(_b("Hips")).basis
	var two := _two(side + "UpperLeg", side + "LowerLeg", foot, to, (out * Vector3.BACK) * 0.7 + (hips * Vector3.BACK) * 0.3, Vector3.BACK)
	_set_turn(side + "UpperLeg", two[0])
	_set_turn(side + "LowerLeg", two[1])
	_set_turn(foot, out * Basis(Vector3.RIGHT, deg_to_rad(k[4])))


func _left_fingers() -> void:
	for finger in FINGERS:
		for joint: String in ["Metacarpal", "Proximal", "Intermediate", "Distal"]:
			var from := _b("Right" + finger + joint)
			var to := _b("Left" + finger + joint)
			if from >= 0 and to >= 0:
				var q := loc_rot[from]
				loc_rot[to] = Quaternion(q.x, -q.y, -q.z, q.w)

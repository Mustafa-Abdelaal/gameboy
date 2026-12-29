extends SceneTree
## Lets Mash take her step in the heavy, over the clip that `move.sh mash keep` made (its feet never move). The body itself is
## carried by the timeline's `path` cue; this script bends the legs so that each foot stands still on the floor until it is
## lifted. The feet are in feet.json (written by build.py). Run after `keep`, then import:
##   tools/heavy.sh tools/godot.sh headless --script res://pipeline/mash/heavy/step.gd [-- fresh]
## `fresh` takes the clip now in the library as the new starting point (needed once after each `keep`).

const LIBRARY := "res://assets/characters/mash/mash_anims.res"
const START := "res://pipeline/mash/heavy/start_clip.res"
const TIMELINE := "res://content/presentation/timelines/mash_heavy.tres"
const CLIP := &"Mash_Heavy_GuardiansProtection"
const FPS := 60.0

var skel: Skeleton3D
var rot: Array[Quaternion] = []
var pos: Array[Vector3] = []
var way: BodyPath
var feet: Dictionary
var worst := 0.0


func _init() -> void:
	skel = ((load("res://assets/characters/mash/mash_model.tscn") as PackedScene).instantiate()).find_children("*", "Skeleton3D", true, false)[0]
	var lib: AnimationLibrary = load(LIBRARY)
	if OS.get_cmdline_user_args().has("fresh") or not ResourceLoader.exists(START):
		ResourceSaver.save(lib.get_animation(CLIP).duplicate(true), START)
	var from: Animation = ResourceLoader.load(START, "", ResourceLoader.CACHE_MODE_IGNORE)
	for cue in (load(TIMELINE) as MoveTimeline).cues:
		if cue.kind == &"path":
			way = BodyPath.parse(cue.path)
	feet = JSON.parse_string(FileAccess.get_file_as_string("res://pipeline/mash/heavy/feet.json"))
	lib.remove_animation(CLIP)
	lib.add_animation(CLIP, _stepped(from))
	print("saved: ", error_string(ResourceSaver.save(lib, LIBRARY)), ", furthest out of reach (m): ", worst)
	quit()


func _stepped(from: Animation) -> Animation:
	var out: Animation = from.duplicate(true)
	var count := int(floor(from.length * FPS)) + 1
	var made := {}
	for k in count:
		_pose(from, k / FPS)
		if k == 0:
			for side: String in feet:
				print(side, " foot in her idle: ", _at(_b(side + "Foot")).origin)
		for side: String in feet:
			_leg(side, k / FPS)
			for part: String in ["UpperLeg", "LowerLeg", "Foot"]:
				(made.get_or_add(_b(side + part), []) as Array).append(rot[_b(side + part)])
	for i in out.get_track_count():
		var b := skel.find_bone(out.track_get_path(i).get_concatenated_subnames())
		if not made.has(b) or out.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		while out.track_get_key_count(i) > 0:
			out.track_remove_key(i, 0)
		for k in count:
			out.rotation_track_insert_key(i, k / FPS, made[b][k])
		made.erase(b)
	if not made.is_empty():
		push_error("no track for %s" % [made.keys()])
	return out


func _b(bone: String) -> int:
	return skel.find_bone(bone)


func _pose(a: Animation, t: float) -> void:
	rot.clear()
	pos.clear()
	for i in skel.get_bone_count():
		rot.append(skel.get_bone_rest(i).basis.get_rotation_quaternion())
		pos.append(skel.get_bone_rest(i).origin)
	for i in a.get_track_count():
		var b := skel.find_bone(a.track_get_path(i).get_concatenated_subnames())
		if b >= 0 and a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			rot[b] = a.rotation_track_interpolate(i, t)
		elif b >= 0 and a.track_get_type(i) == Animation.TYPE_POSITION_3D:
			pos[b] = a.position_track_interpolate(i, t) * skel.motion_scale


func _at(b: int) -> Transform3D:
	var here := Transform3D(Basis(rot[b]), pos[b])
	var up := skel.get_bone_parent(b)
	return here if up < 0 else _at(up) * here


## Turns a bone by `turn` (in the model), its children come along.
func _turn(b: int, turn: Quaternion) -> void:
	var parent := _at(skel.get_bone_parent(b)).basis.get_rotation_quaternion()
	rot[b] = (parent.inverse() * turn * parent * rot[b]).normalized()


## [ahead, up, heel lifted in degrees] of a foot at second `t`: rows of [second, ahead, up, heel], eased both ways.
func _foot(rows: Array, t: float) -> Vector3:
	var before: Array = rows[0]
	for row: Array in rows:
		if t < row[0]:
			var k := smoothstep(before[0], row[0], t)
			return Vector3(before[1], before[2], before[3]).lerp(Vector3(row[1], row[2], row[3]), k)
		before = row
	return Vector3(before[1], before[2], before[3])


func _leg(side: String, t: float) -> void:
	var want := _foot(feet[side], t)
	var thigh := _b(side + "UpperLeg")
	var shin := _b(side + "LowerLeg")
	var foot := _b(side + "Foot")
	var sole := _at(foot)
	var toes := _at(_b(side + "Toes")).origin
	var tilt := Quaternion(Vector3.RIGHT, deg_to_rad(want.z))
	var shift := Vector3(0, want.y, want.x - way.at(t * FPS, Vector3.ZERO).z)
	# the heel comes up over the toes, so they stay where they are
	var to := toes + tilt * (sole.origin - toes) + shift
	var hip := _at(thigh).origin
	var knee := _at(shin).origin
	var a := hip.distance_to(knee)
	var c := knee.distance_to(sole.origin)
	var far := minf(hip.distance_to(to), (a + c) * 0.998)
	worst = maxf(worst, hip.distance_to(to) - far)
	var line := (to - hip).normalized()
	var pole := (knee - hip.lerp(sole.origin, 0.5)).slide(line) + Vector3.BACK * 0.05
	pole = pole.slide(line).normalized()
	var along := (a * a - c * c + far * far) / (2.0 * far)
	var bent := hip + line * along + pole * sqrt(maxf(a * a - along * along, 0.0))
	_turn(thigh, Quaternion((knee - hip).normalized(), (bent - hip).normalized()))
	knee = _at(shin).origin
	_turn(shin, Quaternion((_at(foot).origin - knee).normalized(), (hip + line * far - knee).normalized()))
	var parent := _at(shin).basis.get_rotation_quaternion()
	rot[foot] = (parent.inverse() * tilt * sole.basis.get_rotation_quaternion()).normalized()

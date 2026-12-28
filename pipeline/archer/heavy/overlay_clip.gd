extends "res://tools/anim/move_clip.gd"
## Lays Archer's draw, tremble, recoil and brace over Star Rail's own clip and keeps the result as a clip of its own.
## The keys come from body.json (written by build.py): `time` = move seconds -> clip seconds; the other lists are what is
## added on top, in his own space (x = his left, y = up, z = the way he faces): metres for Hips_pos, the hands and the
## feet, degrees for Hips_turn, Trunk and Head; Tremble = metres the hands shake.
## Run: tools/heavy.sh tools/godot.sh headless --script res://pipeline/archer/heavy/overlay_clip.gd

const JSON_AT := "res://pipeline/archer/heavy/body.json"
const TRUNK: Array[String] = ["Spine", "Chest", "UpperChest"]

var _src: Animation
var _now := {}  # bone -> its new place in its parent, for the picture being made
var _at := 0.0  # the clip second of this picture
var _bones := {}


func _initialize() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(JSON_AT))
	var model := _rig(plan["model"])
	var rig := PoseLib.new()
	rig.setup(skel, "")
	_bones = rig.hmap
	_src = (ResourceLoader.load(plan["from"]) as AnimationLibrary).get_animation(plan["clip"])
	var out := _laid_over(plan["keys"], float(plan["seconds"]))
	model.free()
	var tried := "user://archer_heavy_try.res"
	var lib := AnimationLibrary.new()
	lib.add_animation(plan["name"], out)
	ResourceSaver.save(lib, tried)
	args = {"clip": plan["name"], "into": plan["into"], "from": tried}
	quit(_keep())


func _laid_over(keys: Dictionary, length: float) -> Animation:
	var out := Animation.new()
	out.length = length
	var tracks := {}  # source track -> new track
	for i in _src.get_track_count():
		var type := _src.track_get_type(i)
		if type in [Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D, Animation.TYPE_SCALE_3D]:
			tracks[i] = out.add_track(type)
			out.track_set_path(tracks[i], _src.track_get_path(i))
	var own := {}  # bone -> [turn track, place track]
	for f in int(round(length / STEP)) + 1:
		var t := minf(f * STEP, length)
		_at = _one(keys["time"], t)
		_now.clear()
		_pose(keys, t)
		for bone: int in _now:
			if not own.has(bone):
				own[bone] = [_fresh(out, tracks, bone, Animation.TYPE_ROTATION_3D), -1]
				if bone == hips:
					own[bone][1] = _fresh(out, tracks, bone, Animation.TYPE_POSITION_3D)
			var place: Transform3D = _now[bone]
			out.rotation_track_insert_key(own[bone][0], t, place.basis.get_rotation_quaternion())
			if own[bone][1] >= 0:
				out.position_track_insert_key(own[bone][1], t, place.origin)
		for i: int in tracks:
			_put(out, tracks[i], _src.track_get_type(i), t, _value(_src, i, _src.track_get_type(i), _at, _src.track_get_path(i)))
	return out


## The new clip's track for a bone this script moves; the plain copy of the old track is dropped.
func _fresh(out: Animation, tracks: Dictionary, bone: int, type: int) -> int:
	for i: int in tracks.keys():
		if _src.track_get_type(i) == type and _src.track_get_path(i) == _path(bone):
			var made: int = tracks[i]
			tracks.erase(i)
			return made
	var track := out.add_track(type)
	out.track_set_path(track, _path(bone))
	return track


func _pose(keys: Dictionary, t: float) -> void:
	var old := {}
	for h: String in ["LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperArm", "LeftLowerArm",
			"LeftHand", "RightUpperArm", "RightLowerArm", "RightHand", "Hips", "Head", "LeftShoulder", "RightShoulder"]:
		old[h] = _place_of(_bones[h])
	var shake := _one(keys["Tremble"], t)
	var jerk := Vector3(sin(t * 71.0) + 0.6 * sin(t * 113.0 + 1.0), sin(t * 83.0 + 2.0) + 0.6 * sin(t * 127.0), 0.5 * sin(t * 97.0)) * shake

	var hip: Transform3D = old["Hips"]
	hip.origin += _three(keys["Hips_pos"], t) + jerk * 0.15
	hip.basis = _turn(_three(keys["Hips_turn"], t)) * hip.basis
	_set_place(hips, hip)
	var lean := _three(keys["Trunk"], t) + Vector3(jerk.y, jerk.x, 0.0) * 40.0
	var there := TRUNK.filter(func(h: String) -> bool: return _bones.has(h))
	for h: String in there:
		var g := _place_of(_bones[h])
		_set_place(_bones[h], Transform3D(_turn(lean / there.size()) * g.basis, g.origin))
	var head := _place_of(_bones["Head"])
	# The eyes stay on the enemy: the head gives back most of what the trunk leans.
	_set_place(_bones["Head"], Transform3D(_turn(_three(keys["Head"], t) - lean * 0.7) * head.basis, head.origin))

	for side: String in ["Left", "Right"]:
		_limb(old, side + "UpperLeg", side + "LowerLeg", side + "Foot", (old[side + "Foot"] as Transform3D).origin + _three(keys[side + "Foot"], t), Quaternion.IDENTITY)
		var shoulder := _place_of(_bones[side + "Shoulder"])
		var carried := shoulder * (old[side + "Shoulder"] as Transform3D).affine_inverse()
		var hand := carried * (old[side + "Hand"] as Transform3D).origin
		_limb(old, side + "UpperArm", side + "LowerArm", side + "Hand", hand + _three(keys[side + "Hand"], t) + jerk, carried.basis.get_rotation_quaternion())


## Bends a limb so that its end is at `to`; the end keeps its own turn, turned along with what it hangs on.
func _limb(old: Dictionary, up: String, low: String, end: String, to: Vector3, along: Quaternion) -> void:
	var body_at := _place_of(skel.get_bone_parent(_bones[up]))
	var body_was := _old_place(skel.get_bone_parent(_bones[up]))
	var last: Transform3D = old[end]
	var turned := _reach(body_at, {"up": old[up], "low": old[low], "foot": last, "joint": body_was.affine_inverse() * (old[up] as Transform3D).origin,
		"ankle": to, "sole": along * last.basis.get_rotation_quaternion()}, along)
	for i in 3:
		var bone: int = _bones[[up, low, end][i]]
		var place := _local(bone)
		place.basis = Basis(turned[i])
		_now[bone] = place


## Where a bone is in this picture, with what was already laid over it.
func _place_of(bone: int) -> Transform3D:
	var at := Transform3D.IDENTITY
	while bone >= 0:
		at = (_now[bone] if _now.has(bone) else _local(bone)) * at
		bone = skel.get_bone_parent(bone)
	return at


func _old_place(bone: int) -> Transform3D:
	return _global(_src, bone, _at)


func _set_place(bone: int, want: Transform3D) -> void:
	_now[bone] = (_place_of(skel.get_bone_parent(bone)).affine_inverse() * want).orthonormalized()


## A bone's place in its parent in Star Rail's clip.
func _local(bone: int) -> Transform3D:
	var local := skel.get_bone_rest(bone)
	var r := _src.find_track(_path(bone), Animation.TYPE_ROTATION_3D)
	if r >= 0:
		local.basis = Basis(_src.rotation_track_interpolate(r, _at))
	var p := _src.find_track(_path(bone), Animation.TYPE_POSITION_3D)
	if p >= 0:
		local.origin = _src.position_track_interpolate(p, _at)
	return local


func _turn(degrees: Vector3) -> Basis:
	return Basis.from_euler(degrees * PI / 180.0)


func _one(keys: Array, t: float) -> float:
	return _between(keys, t)[0]


func _three(keys: Array, t: float) -> Vector3:
	var v := _between(keys, t)
	return Vector3(v[0], v[1], v[2])


## Keys are [second, value(s) ..., ease]; the ease says how it gets to this key from the one before.
func _between(keys: Array, t: float) -> Array:
	var last: Array = keys[0]
	for key: Array in keys:
		if t <= float(key[0]):
			var span := float(key[0]) - float(last[0])
			var x := clampf((t - float(last[0])) / span, 0.0, 1.0) if span > 0.0 else 1.0
			match String(key[-1]):
				"out": x = 1.0 - pow(1.0 - x, 3.0)
				"in": x = x * x
				"in_out": x = smoothstep(0.0, 1.0, x)
			var v := []
			for i in range(1, key.size() - 1):
				v.append(lerpf(float(last[i]), float(key[i]), x))
			return v
		last = key
	return last.slice(1, last.size() - 1)

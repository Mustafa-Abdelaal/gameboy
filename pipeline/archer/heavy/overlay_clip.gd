extends "res://tools/anim/move_clip.gd"
## Joins Star Rail's own clips of Archer into the clip of his heavy and keeps the result. Nothing is posed by hand: the
## body is theirs, only its pace changes, and a breath of about one degree keeps a held pose alive.
## The plan comes from body.json (written by build.py): `parts` = one clip each, the move second it starts at (a camera
## cut) and its `time` keys, move second -> clip second; `breath` = degrees the trunk opens, per move second.
## The version that posed hands, feet and hips on top (recoil, trembling) is in git: b0a56861, this same file.
## Run: tools/heavy.sh tools/godot.sh headless --script res://pipeline/archer/heavy/overlay_clip.gd

const JSON_AT := "res://pipeline/archer/heavy/body.json"
const HAIR := 0.0005  # seconds between the last key of one part and the first of the next
const TRUNK: Array[String] = ["Spine", "Chest", "UpperChest"]
const KINDS: Array[int] = [Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D, Animation.TYPE_SCALE_3D]


func _initialize() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(JSON_AT))
	var model := _rig(plan["model"])
	var out := _joined(plan, ResourceLoader.load(plan["from"]) as AnimationLibrary)
	model.free()
	var tried := "user://archer_heavy_try.res"
	var lib := AnimationLibrary.new()
	lib.add_animation(plan["name"], out)
	ResourceSaver.save(lib, tried)
	args = {"clip": plan["name"], "into": plan["into"], "from": tried}
	quit(_keep())


func _joined(plan: Dictionary, lib: AnimationLibrary) -> Animation:
	var out := Animation.new()
	out.length = plan["seconds"]
	var tracks := {}  # [path, kind] -> new track
	for moment: Array in _moments(plan["parts"], out.length):
		var t: float = moment[0]
		var part: Dictionary = moment[1]
		var src := lib.get_animation(part["clip"])
		var at := _one(part["time"], t)
		var breath := _breath(src, at, _one(plan["breath"], t))
		for i in src.get_track_count():
			var kind := src.track_get_type(i)
			if kind not in KINDS:
				continue
			var path := src.track_get_path(i)
			var key := [path, kind]
			if not tracks.has(key):
				tracks[key] = out.add_track(kind)
				out.track_set_path(tracks[key], path)
			var value: Variant = _value(src, i, kind, at, path)
			if kind == Animation.TYPE_ROTATION_3D and breath.has(path):
				value = breath[path]
			_put(out, tracks[key], kind, t, value)
	return out


## Every key to write, as [second, part]: one per picture, and at each change of part the old pose up to a hair before it
## and the new pose at it. Without those two he would slide from one clip into the other during the picture before the cut.
func _moments(parts: Array, length: float) -> Array:
	var out := []
	for f in int(round(length / STEP)) + 1:
		var t := minf(f * STEP, length)
		var part: Dictionary = parts[0]
		for p: Dictionary in parts:
			if t >= float(p["at"]):
				part = p
		out.append([t, part])
	for n in range(1, parts.size()):
		out.append([float(parts[n]["at"]) - HAIR, parts[n - 1]])
		out.append([float(parts[n]["at"]), parts[n]])
	return out


## The trunk opens by `degrees`; the head gives it back, so his eyes stay on the enemy.
func _breath(src: Animation, at: float, degrees: float) -> Dictionary:
	var out := {}  # path -> turn in the bone's parent
	var there := TRUNK.filter(func(h: String) -> bool: return dumped.has(h))
	var turned := 0.0
	for h: String in there + ["Head"]:
		var share := -degrees / there.size() if h != "Head" else -turned
		var parent := _global(src, skel.get_bone_parent(dumped[h]), at).basis.get_rotation_quaternion()
		var own := _global(src, dumped[h], at).basis.get_rotation_quaternion()
		turned += share
		out[_path(dumped[h])] = (parent.inverse() * Quaternion(Vector3.RIGHT, deg_to_rad(share)) * own).normalized()
	return out


## Keys are [second, value, ease]; the ease says how it gets to this key from the one before.
func _one(keys: Array, t: float) -> float:
	var last: Array = keys[0]
	for key: Array in keys:
		if t <= float(key[0]):
			var span := float(key[0]) - float(last[0])
			var x := clampf((t - float(last[0])) / span, 0.0, 1.0) if span > 0.0 else 1.0
			return lerpf(float(last[1]), float(key[1]), smoothstep(0.0, 1.0, x) if String(key[2]) == "in_out" else x)
		last = key
	return float(last[1])

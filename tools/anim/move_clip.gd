extends SceneTree
## The Godot half of tools/anim/move.sh (don't run it by hand).
## --mode=make: builds one move clip from parts into a SCRATCH library and measures it.
##   --model=res://x.tscn --spec=res://<scratch>/spec.json --out=res://<scratch>/x.res
##   spec: {"name", "loop"?, "blend", "parts": [{"clip", "lib", "from"?, "to"?, "speed"?, "hold"?, "blend"?, "swap"?}]}
##   One part with no from/to/speed/hold is copied as it is. Otherwise the parts are played one after
##   another, "blend" seconds of smooth cross-fade between them, sword states taken from every part.
##   Prints "PROBLEM FAIL|WARN <text>", "FASTEST <seconds>" and "LENGTH <seconds>".
## --mode=keep: --from=res://scratch.res --into=res://assets/.../x_anims.res --clip=<name>
##   Adds or replaces that one clip; every other clip stays. Exit 1 (file untouched or restored) if not.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const WeaponTracks := preload("res://tools/anim/weapon_tracks.gd")
const STEP := 1.0 / 60.0
const LIMITS := "res://content/clip_marks/motion_limits.tres"
const BODY := ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head", "Shoulder", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot"]

var args := {}
var rest := {}    # bone name -> rest Transform3D
var body := {}    # bone name -> true for the main body bones
var feet: Array = []    # foot bone indexes
var hips := -1
var skel: Skeleton3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			args[p[0]] = p[1]
	quit(_keep() if args.get("mode") == "keep" else _make())


func _keep() -> int:
	var clip := String(args["clip"])
	var into := String(args["into"])
	var src := ResourceLoader.load(String(args["from"])) as AnimationLibrary
	if src == null or not src.has_animation(clip):
		printerr("move_clip: the tried clip is gone; run try again")
		return 1
	var existed := FileAccess.file_exists(into)
	var lib: AnimationLibrary = ResourceLoader.load(into) if existed else AnimationLibrary.new()
	if lib == null:
		printerr("move_clip: cannot read ", into, "; nothing was written")
		return 1
	var before := Array(lib.get_animation_list())
	var old := FileAccess.get_file_as_bytes(into) if existed else PackedByteArray()
	var replaced := lib.has_animation(clip)
	if replaced:
		lib.remove_animation(clip)
	lib.add_animation(clip, src.get_animation(clip).duplicate(true))
	var err := ResourceSaver.save(lib, into)
	var check := ResourceLoader.load(into, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as AnimationLibrary
	var lost := before.filter(func(n: StringName) -> bool: return check == null or not check.has_animation(n))
	if err != OK or check == null or not check.has_animation(clip) or not lost.is_empty():
		if existed:
			FileAccess.open(into, FileAccess.WRITE).store_buffer(old)
		printerr("move_clip: saving failed (err %d, lost %s); the old file was put back" % [err, lost])
		return 1
	print("KEPT %s %s (%d clips before, %d now)" % ["replaced" if replaced else "added", clip, before.size(), check.get_animation_list().size()])
	return 0


func _make() -> int:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(args["spec"])))
	var model_path := String(args["model"])
	var model: Node = (load(model_path) as PackedScene).instantiate()
	skel = PoseLib.find_skeleton(model)
	var rig := PoseLib.new()
	var err := rig.setup(skel, "")
	if err != "":
		printerr("move_clip: ", err)
		return 2
	for i in skel.get_bone_count():
		rest[skel.get_bone_name(i)] = skel.get_bone_rest(i)
	feet = [rig.hmap["LeftFoot"], rig.hmap["RightFoot"]]
	hips = rig.hmap["Hips"]
	for h in rig.hmap:
		for b in BODY:
			if String(h).ends_with(b):
				body[skel.get_bone_name(rig.hmap[h])] = true
	var parts: Array = []
	for p: Dictionary in spec["parts"]:
		var lib := load(String(p["lib"])) as AnimationLibrary
		if lib == null or not lib.has_animation(String(p["clip"])):
			print("PROBLEM FAIL there is no clip '%s' in %s. Fix: check the spelling of that part. Clips there: %s" % [
				p["clip"], p["lib"], ", ".join(lib.get_animation_list()) if lib else "(no such file)"])
			return 1
		var anim: Animation = lib.get_animation(String(p["clip"])).duplicate(true)
		WeaponTracks.add(anim, model_path)    # only adds the sword tracks a part does not have
		var a := float(p.get("from", 0.0))
		var b := minf(float(p.get("to", anim.length)), anim.length)
		if a < 0.0 or b - a < STEP or float(p.get("speed", 1.0)) <= 0.0:
			print("PROBLEM FAIL part '%s': from %.2f to %.2f is empty (the clip is %.2f s). Fix: from must be smaller than to, speed above 0." % [p["clip"], a, b, anim.length])
			return 1
		parts.append({"real": String(p["lib"]).ends_with("_imported.res"), "anim": anim, "name": String(p["clip"]), "a": a, "b": b, "speed": float(p.get("speed", 1.0)),
			"hold": float(p.get("hold", 0.0)), "blend": float(p.get("blend", spec.get("blend", 0.15))), "swap": bool(p.get("swap", false))})
	var out: Animation
	var spans: Array = []    # [start, end of the part, end of the blend after it] per part, seconds of the new clip
	var plain: bool = parts.size() == 1 and not ["from", "to", "speed", "hold"].any(func(k: String) -> bool: return spec["parts"][0].has(k))
	if plain:
		out = parts[0]["anim"]
		spans = [[0.0, out.length, out.length]]
	else:
		out = _join(parts, spans)
		if bool(spec.get("loop", false)):
			out.loop_mode = Animation.LOOP_LINEAR
	for pi in parts.size():
		print("SPAN %.3f %.3f %.3f %d %s" % [spans[pi][0], spans[pi][1], spans[pi][2], int(parts[pi]["real"]), parts[pi]["name"]])
	_measure(out, parts, spans)
	var lib_out := AnimationLibrary.new()
	lib_out.add_animation(String(spec["name"]), out)
	var save := ResourceSaver.save(lib_out, String(args["out"]))
	print("LENGTH %.3f" % out.length)
	model.free()
	return 0 if save == OK else 2


func _join(parts: Array, spans: Array) -> Animation:
	var out := Animation.new()
	var tracks := {}    # "path|type" -> [path, type, first source part, its track]
	for p: Dictionary in parts:
		var src: Animation = p["anim"]
		for i in src.get_track_count():
			var key := "%s|%d" % [src.track_get_path(i), src.track_get_type(i)]
			if not tracks.has(key):
				tracks[key] = [src.track_get_path(i), src.track_get_type(i), src, i]
	var at := 0.0
	for pi in parts.size():
		var p: Dictionary = parts[pi]
		var end: float = at + (p["b"] - p["a"]) / p["speed"] + p["hold"]
		var blend: float = maxf(p["blend"], STEP) if pi < parts.size() - 1 else 0.0
		spans.append([at, end, end + blend])
		at = end + blend
	out.length = at
	for key in tracks:
		var path: NodePath = tracks[key][0]
		var type: int = tracks[key][1]
		var t := out.add_track(type)
		out.track_set_path(t, path)
		if type == Animation.TYPE_VALUE:
			var first: Animation = tracks[key][2]
			out.value_track_set_update_mode(t, first.value_track_get_update_mode(tracks[key][3]))
			out.track_set_interpolation_type(t, first.track_get_interpolation_type(tracks[key][3]))
		var ids: Array = parts.map(func(p: Dictionary) -> int: return (p["anim"] as Animation).find_track(path, type))
		for pi in parts.size():
			var p: Dictionary = parts[pi]
			var span: Array = spans[pi]
			if type == Animation.TYPE_VALUE:    # switches happen at their exact source times
				_put(out, t, type, span[0], _value(p["anim"], ids[pi], type, p["a"], path))
				var src: Animation = p["anim"]
				for k in (src.track_get_key_count(ids[pi]) if ids[pi] >= 0 else 0):
					var kt := src.track_get_key_time(ids[pi], k)
					if kt > p["a"] and kt <= p["b"]:
						_put(out, t, type, span[0] + (kt - p["a"]) / p["speed"], src.track_get_key_value(ids[pi], k))
				continue
			var time: float = span[0]
			while time < span[1] - 0.0005:
				_put(out, t, type, time, _value(p["anim"], ids[pi], type, minf(p["a"] + (time - span[0]) * p["speed"], p["b"]), path))
				time += STEP
			var last: Variant = _value(p["anim"], ids[pi], type, p["b"], path)
			_put(out, t, type, span[1], last)
			if pi < parts.size() - 1:
				var next: Variant = _value(parts[pi + 1]["anim"], ids[pi + 1], type, parts[pi + 1]["a"], path)
				time = span[1] + STEP
				while time < span[2] - 0.0005:
					var u := smoothstep(0.0, 1.0, (time - span[1]) / (span[2] - span[1]))
					var v: Variant = (last as Quaternion).slerp(next, u) if type == Animation.TYPE_ROTATION_3D else (last as Vector3).lerp(next, u)
					_put(out, t, type, time, v)
					time += STEP
	_plant(out, spans)
	return out


## Cross-fading bent and straight legs can push the feet through the floor: lift the hips that much in blends.
func _plant(anim: Animation, spans: Array) -> void:
	var track := anim.find_track(NodePath("%%GeneralSkeleton:%s" % skel.get_bone_name(hips)), Animation.TYPE_POSITION_3D)
	if track < 0:
		return
	var up := Basis.IDENTITY    # skeleton space -> the hips' parent space
	var parent := skel.get_bone_parent(hips)
	while parent >= 0:
		up = up * skel.get_bone_rest(parent).basis.inverse()
		parent = skel.get_bone_parent(parent)
	for span: Array in spans:
		if span[2] <= span[1]:
			continue
		var from := _floor(anim, span[1])
		var to := _floor(anim, span[2])
		for k in anim.track_get_key_count(track):
			var time := anim.track_get_key_time(track, k)
			if time <= span[1] + 0.0005 or time >= span[2] - 0.0005:
				continue
			var low := lerpf(from, to, smoothstep(0.0, 1.0, (time - span[1]) / (span[2] - span[1]))) - _floor(anim, time)
			if low > 0.0:
				anim.track_set_key_value(track, k, (anim.track_get_key_value(track, k) as Vector3) + up * Vector3(0, low, 0))


## Height of the lowest foot at a time of the new clip.
func _floor(anim: Animation, time: float) -> float:
	var low := INF
	for foot: int in feet:
		var at := Transform3D.IDENTITY
		var i := foot
		while i >= 0:
			var path := NodePath("%%GeneralSkeleton:%s" % skel.get_bone_name(i))
			var local := skel.get_bone_rest(i)
			var r := anim.find_track(path, Animation.TYPE_ROTATION_3D)
			if r >= 0:
				local.basis = Basis(anim.rotation_track_interpolate(r, time))
			var p := anim.find_track(path, Animation.TYPE_POSITION_3D)
			if p >= 0:
				local.origin = anim.position_track_interpolate(p, time)
			at = local * at
			i = skel.get_bone_parent(i)
		low = minf(low, at.origin.y)
	return low


func _put(anim: Animation, t: int, type: int, time: float, v: Variant) -> void:
	match type:
		Animation.TYPE_ROTATION_3D: anim.rotation_track_insert_key(t, time, v)
		Animation.TYPE_POSITION_3D: anim.position_track_insert_key(t, time, v)
		Animation.TYPE_SCALE_3D: anim.scale_track_insert_key(t, time, v)
		_: anim.track_insert_key(t, time, v)


## The value of one track of a part at a time; a bone the part does not move stays at its rest pose.
func _value(src: Animation, i: int, type: int, time: float, path: NodePath) -> Variant:
	if i >= 0:
		match type:
			Animation.TYPE_ROTATION_3D: return src.rotation_track_interpolate(i, time)
			Animation.TYPE_POSITION_3D: return src.position_track_interpolate(i, time)
			Animation.TYPE_SCALE_3D: return src.scale_track_interpolate(i, time)
			_: return src.track_get_key_value(i, maxi(src.track_find_key(i, time + 0.0001), 0))
	var bone := String(path.get_concatenated_subnames())
	var r: Transform3D = rest.get(bone, Transform3D.IDENTITY)
	match type:
		Animation.TYPE_ROTATION_3D: return r.basis.get_rotation_quaternion()
		Animation.TYPE_POSITION_3D: return r.origin
		Animation.TYPE_SCALE_3D: return Vector3.ONE
	return false


## Sword jumps at seams, one-frame body pops (the motion meter's limit and frame rate), fastest moment.
func _measure(anim: Animation, parts: Array, spans: Array) -> void:
	var limit: float = load(LIMITS).max_bone_jump_degrees
	var dt: float = 1.0 / float(load(LIMITS).fps)
	for pi in parts.size() - 1:
		var moved := {}    # sword -> [shown at before, shown at after]
		var a: Animation = parts[pi]["anim"]
		var b: Animation = parts[pi + 1]["anim"]
		for i in a.get_track_count():
			var path := a.track_get_path(i)
			if a.track_get_type(i) != Animation.TYPE_VALUE or not String(path).contains("/WeaponAt_"):
				continue
			var j := b.find_track(path, Animation.TYPE_VALUE)
			var was: bool = _value(a, i, Animation.TYPE_VALUE, parts[pi]["b"], path)
			var now: bool = j >= 0 and _value(b, j, Animation.TYPE_VALUE, parts[pi + 1]["a"], path)
			if was != now:
				var bits := String(path).get_slice("/WeaponAt_", 1).split("/")    # place/sword/part
				var m: Array = moved.get(bits[1], ["not shown", "not shown"])
				m[0 if was else 1] = bits[0]
				moved[bits[1]] = m
		for sword in moved:
			if parts[pi]["swap"]:    # the part says the swords are put away (or taken out) during this blend
				print("PROBLEM WARN the %s changes from %s to %s after part %d (%s), as \"swap\" asks. Look: it must not pop far from the hand." % [
					sword, moved[sword][0], moved[sword][1], pi + 1, parts[pi]["name"]])
				continue
			print("PROBLEM FAIL the %s jumps from %s to %s between part %d (%s) and part %d (%s). Fix: change 'to' of part %d or 'from' of part %d so both hold the sword in the same place, or set \"swap\": true on part %d if he is putting it away." % [
				sword, moved[sword][0], moved[sword][1], pi + 1, parts[pi]["name"], pi + 2, parts[pi + 1]["name"], pi + 1, pi + 2, pi + 1])
	var tracks: Array = range(anim.get_track_count()).filter(func(i: int) -> bool:
		return anim.track_get_type(i) == Animation.TYPE_ROTATION_3D and body.has(String(anim.track_get_path(i).get_concatenated_subnames())))
	var worst := {}    # where (part number or seam) -> [degrees, bone, time]
	var fastest := [0.0, 0.0]
	var time := dt
	while time <= anim.length + 0.0005:    # a 1/30 s window slid in small steps, so no turn is missed
		var where := ""
		for pi in spans.size():
			if time <= spans[pi][1] + 0.001:
				where = "part %d" % pi
				break
			if time <= spans[pi][2] + dt:
				where = "seam %d" % pi
				break
		for i in tracks:
			var deg := rad_to_deg(anim.rotation_track_interpolate(i, time - dt).angle_to(anim.rotation_track_interpolate(i, time)))
			if deg > fastest[0]:
				fastest = [deg, time]
			if deg > limit and deg > worst.get(where, [0.0])[0]:
				worst[where] = [deg, String(anim.track_get_path(i).get_concatenated_subnames()), time]
		time += dt / 4.0
	for where: String in worst:
		var w: Array = worst[where]
		var pi := int(where.get_slice(" ", 1))
		var level := "FAIL"    # only a blend is this tool's own doing; a part's own speed is judged by eye
		var fix := ""
		if where.begins_with("seam"):
			fix = "set \"blend\": %.2f on part %d in the .move.json, or pick 'to'/'from' where the two poses are closer." % [
				(spans[pi][2] - spans[pi][1]) * w[0] / limit + 0.05, pi + 1]
		else:
			level = "WARN"    # lint and the QA step already fail a real pop inside a part
			fix = "a fast turn inside %s%s. Only if the zoomed picture jumps: %s" % ["the real clip " if parts[pi]["real"] else "", parts[pi]["name"],
				"cut it with 'from'/'to' or lower \"speed\"." if parts[pi]["real"] else "put the keys around %.2f s of that recipe further apart." % ((w[2] - spans[pi][0]) * parts[pi]["speed"] + parts[pi]["a"])]
		print("PROBLEM %s pop: %s turns %.0f degrees in one frame (limit %.0f) at %.2f s of the move. Fix: %s" % [level, w[1], w[0], limit, w[2], fix])
	print("FASTEST %.3f" % fastest[1])

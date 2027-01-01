extends SceneTree
## The Godot half of tools/anim/move.sh (don't run it by hand).
## --mode=make: builds one move clip from parts into a SCRATCH library and measures it.
##   --model=res://x.tscn --spec=res://<scratch>/spec.json --out=res://<scratch>/x.res
##   spec: {"name", "loop"?, "blend", "parts": [{"clip", "lib", "from"?, "to"?, "speed"?, "hold"?, "blend"?, "swap"?, "drift"?, "real"?, "legs"?, "legs_lib"?, "arms"?, "arms_lib"?, "arms_sway"?, "arms_keys"?, "wave"?, "weapons"?, "at_home"?}], "drift_speed", "flow"?, "over"?, "over_lib"?, "over_keys"?}
##   One part with no from/to/speed/hold is copied as it is. Otherwise the parts are played one after
##   another, "blend" seconds of smooth cross-fade between them, sword states taken from every part.
##   drift: during "hold" the clip goes on very slowly instead of standing dead still.
##   legs: the part stands on the feet of that clip (the idle). The hips are that clip's hips plus the shift and turn the
##   recipe gives them (Hips_pos, Hips); the knees bend so that both feet stay where they are.
##   arms: the arms and hands are held as in that recipe (a run with both arms streaming back); arms_sway = how much of the clip's own swing stays.
##   floor: true = the lower foot stays on the floor (a step that is cut from a jump).
##   weapons: {"katana": "hip"}: that weapon is there for the whole part, whatever the clip says.
##   at_home: true = a clip that walks or flies away is brought back: the part starts over the hero's own spot with its lowest foot on the floor,
##   and more than "home_most" metres of travel is taken out; if it climbs more than "home_lift" metres the lower foot stays on the floor. How far and how high the hero goes in the fight comes from his path.
##   flow: {"order": {bone: 0 to 1}, "spread", "over", "arrive"}: in a change between two parts on the same feet the hips go first and the hand
##   last, and in the change into the last part the body swings a little past its place and comes back.
##   wave: {"hand": "R", "times": 2, "deg": 12}: the hand waves that often during the change after the part.
##   over: a hand-keyed clip (breath, a slow shift of weight) laid on top of the finished move, in seconds of the finished move. Only what
##   it changes from its own first key counts, only in the trunk, and both feet stay where they were.
##   Prints "PROBLEM FAIL|WARN <text>", "FASTEST <seconds>" and "LENGTH <seconds>".
##   --dump=res://<scratch>/x.json: writes where every main bone is, 60 times a second, for move_checks.py.
## --mode=probe: --model= --lib=res://x.res --dump=res://<scratch>/x.json: the same numbers for every clip of a library.
## --mode=keep: --from=res://scratch.res --into=res://assets/.../x_anims.res --clip=<name>
##   Adds or replaces that one clip; every other clip stays. Exit 1 (file untouched or restored) if not.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const WeaponTracks := preload("res://tools/anim/weapon_tracks.gd")
const Motion := preload("res://tools/anim/motion.gd")
const STEP := 1.0 / 60.0
const LIMITS := "res://content/clip_marks/motion_limits.tres"
const BODY := ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head", "Shoulder", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot"]
const DUMPED := ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head", "Shoulder", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot", "Toes"]

var args := {}
var rest := {}    # bone name -> rest Transform3D
var body := {}    # bone name -> true for the main body bones
var feet: Array = []    # foot bone indexes
var hips := -1
var skel: Skeleton3D
var dumped := {}    # humanoid name -> bone index
var tips := {}    # "Left"/"Right" -> [middle finger middle bone, its end bone], for the finger tips


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			args[p[0]] = p[1]
	match args.get("mode"):
		"keep": quit(_keep())
		"probe": quit(_probe())
		_: quit(_make())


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


func _probe() -> int:
	var model := _rig(String(args["model"]))
	var lib := load(String(args["lib"])) as AnimationLibrary
	if model == null or lib == null:
		printerr("move_clip: cannot read the model or ", args["lib"])
		return 2
	var out := {}
	for clip in lib.get_animation_list():
		out[String(clip)] = _motion(lib.get_animation(clip))
	model.free()
	return 0 if _write_json(out) else 2


func _write_json(what: Dictionary) -> bool:
	var f := FileAccess.open(String(args["dump"]), FileAccess.WRITE)
	if f == null:
		printerr("move_clip: cannot write ", args["dump"])
		return false
	f.store_string(JSON.stringify(what))
	f.close()
	return true


## Where the main bones are in the skeleton's own space, and their own turns, 60 times a second.
func _motion(anim: Animation) -> Dictionary:
	var need := {}
	for h in dumped:
		var i: int = dumped[h]
		while i >= 0:
			need[i] = true
			i = skel.get_bone_parent(i)
	for side: String in tips:
		var i: int = tips[side][1]
		while i >= 0:
			need[i] = true
			i = skel.get_bone_parent(i)
	var order: Array = need.keys()
	order.sort()    # a parent always has the lower number
	var turns := {}
	var moves := {}
	for i: int in order:
		var path := NodePath("%%GeneralSkeleton:%s" % skel.get_bone_name(i))
		turns[i] = anim.find_track(path, Animation.TYPE_ROTATION_3D)
		moves[i] = anim.find_track(path, Animation.TYPE_POSITION_3D)
	var bones := {}
	for h in dumped:
		bones[h] = {"pos": [], "rot": []}
	var ends := {}
	for side: String in tips:
		ends[side] = []
	var n := int(round(anim.length / STEP)) + 1
	for f in n:
		var t := minf(f * STEP, anim.length)
		var at := {}
		var own := {}
		for i: int in order:
			var local := skel.get_bone_rest(i)
			own[i] = local.basis.get_rotation_quaternion() if turns[i] < 0 else anim.rotation_track_interpolate(turns[i], t)
			if turns[i] >= 0:
				local.basis = Basis(own[i])
			if moves[i] >= 0:
				local.origin = anim.position_track_interpolate(moves[i], t)
			var p := skel.get_bone_parent(i)
			at[i] = local if p < 0 else at[p] * local
		for h in dumped:
			var o: Vector3 = at[dumped[h]].origin
			var q: Quaternion = own[dumped[h]]
			bones[h]["pos"].append([snappedf(o.x, 0.00001), snappedf(o.y, 0.00001), snappedf(o.z, 0.00001)])
			bones[h]["rot"].append([q.x, q.y, q.z, q.w])
		for side: String in tips:
			# one finger bone length past the end bone's start: about where the nail is
			var e: Vector3 = at[tips[side][1]].origin * 2.0 - at[tips[side][0]].origin
			ends[side].append([snappedf(e.x, 0.00001), snappedf(e.y, 0.00001), snappedf(e.z, 0.00001)])
	var toe := INF
	for h in ["LeftToes", "RightToes", "LeftFoot", "RightFoot"]:
		if dumped.has(h):
			toe = minf(toe, skel.get_bone_global_rest(dumped[h]).origin.y)
	return {"fps": 60, "hip": skel.get_bone_global_rest(hips).origin.y, "toe": toe, "bones": bones, "tips": ends}


## Loads the model and notes its bones. Null when the skeleton is no use.
func _rig(model_path: String) -> Node:
	var model: Node = (load(model_path) as PackedScene).instantiate()
	skel = PoseLib.find_skeleton(model)
	var rig := PoseLib.new()
	var err := rig.setup(skel, "")
	if err != "":
		printerr("move_clip: ", err)
		model.free()
		return null
	for i in skel.get_bone_count():
		rest[skel.get_bone_name(i)] = skel.get_bone_rest(i)
	feet = [rig.hmap["LeftFoot"], rig.hmap["RightFoot"]]
	hips = rig.hmap["Hips"]
	for side in ["Left", "Right"]:
		if rig.hmap.has(side + "MiddleIntermediate") and rig.hmap.has(side + "MiddleDistal"):
			tips[side] = [rig.hmap[side + "MiddleIntermediate"], rig.hmap[side + "MiddleDistal"]]
	for h in rig.hmap:
		for b in BODY:
			if String(h).ends_with(b):
				body[skel.get_bone_name(rig.hmap[h])] = true
		for b in DUMPED:
			if String(h).trim_prefix("Left").trim_prefix("Right") == b:
				dumped[String(h)] = rig.hmap[h]
	return model


func _make() -> int:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(args["spec"])))
	var model_path := String(args["model"])
	var model := _rig(model_path)
	if model == null:
		return 2
	var motion: Dictionary = Motion.load_data(spec["motion"]) if spec.get("motion") else {}
	var on_time := Motion.on_time_problem(motion)
	if on_time != "":
		print("PROBLEM FAIL %s" % on_time)
		return 1
	var parts: Array = []
	for p: Dictionary in spec["parts"]:
		var lib := load(String(p["lib"])) as AnimationLibrary
		if lib == null or not lib.has_animation(String(p["clip"])):
			print("PROBLEM FAIL there is no clip '%s' in %s. Fix: check the spelling of that part. Clips there: %s" % [
				p["clip"], p["lib"], ", ".join(lib.get_animation_list()) if lib else "(no such file)"])
			return 1
		var anim: Animation = lib.get_animation(String(p["clip"])).duplicate(true)
		if p.has("legs"):
			var stance := load(String(p["legs_lib"])) as AnimationLibrary
			if stance == null or not stance.has_animation(String(p["legs"])):
				print("PROBLEM FAIL part '%s': there is no clip '%s' for \"legs\". Fix: write the idle clip there." % [p["clip"], p["legs"]])
				return 1
			_stand_like(anim, stance.get_animation(String(p["legs"])))
		if p.has("arms"):
			_arms_of(anim, (load(String(p["arms_lib"])) as AnimationLibrary).get_animation(String(p["arms"])), float(p.get("arms_sway", 0.0)), p.get("arms_keys", []))
		if bool(p.get("floor", false)):
			_ground(anim)
		var stands := String(p.get("legs", p["clip"]))    # parts with the same name here share their footprints
		_hold_weapons(anim, model_path, p.get("weapons", {}))
		WeaponTracks.add(anim, model_path)    # only adds the sword tracks a part does not have
		var a := float(p.get("from", 0.0))
		var b := minf(float(p.get("to", anim.length)), anim.length)
		var pace := float(p.get("speed", 1.0))
		if a < 0.0 or pace <= 0.0 or b - a < 0.001 or b - a < STEP and (b - a) / pace < STEP:    # a pose that is held plays a very short piece very slowly
			print("PROBLEM FAIL part '%s': from %.2f to %.2f is empty (the clip is %.2f s). Fix: from must be smaller than to, speed above 0." % [p["clip"], a, b, anim.length])
			return 1
		if bool(p.get("at_home", false)):
			var piece := _same_piece(spec["parts"], parts.size(), anim.length)
			_come_home(anim, piece[0], piece[1], float(spec.get("home_most", INF)), float(spec.get("home_lift", INF)))
		parts.append({"stands": stands, "legs": p.has("legs"), "wave": p.get("wave", {}), "real": bool(p.get("real", false)), "anim": anim, "name": String(p["clip"]), "a": a, "b": b, "speed": float(p.get("speed", 1.0)),
			"hold": float(p.get("hold", 0.0)), "blend": float(p.get("blend", spec.get("blend", 0.15))), "swap": bool(p.get("swap", false)),
			"drift": float(spec.get("drift_speed", 0.0)) if bool(p.get("drift", false)) else 0.0})
		if bool(p.get("drift", false)) and float(p.get("hold", 0.0)) > 0.0 and anim.length - b < STEP:
			print("PROBLEM WARN part %d (%s) ends with its clip, so \"drift\" has nothing left to play and it stands still. Fix: 'to' a little earlier." % [parts.size(), p["clip"]])
	var out: Animation
	var spans: Array = []    # [start, end of the part, end of the blend after it] per part, seconds of the new clip
	var plain: bool = parts.size() == 1 and not ["from", "to", "speed", "hold"].any(func(k: String) -> bool: return spec["parts"][0].has(k))
	if plain:
		out = parts[0]["anim"]
		spans = [[0.0, out.length, out.length]]
	else:
		out = _join(parts, spans, spec.get("flow", {}), motion)
		if bool(spec.get("loop", false)):
			out.loop_mode = Animation.LOOP_LINEAR
	if spec.has("over"):
		_lay_over(out, (load(String(spec["over_lib"])) as AnimationLibrary).get_animation(String(spec["over"])), spec["over_keys"])
	for pi in parts.size():
		print("SPAN %.3f %.3f %.3f %d %s" % [spans[pi][0], spans[pi][1], spans[pi][2], int(parts[pi]["real"]), parts[pi]["name"]])
	_measure(out, parts, spans)
	if args.has("dump") and not _write_json(_motion(out)):
		return 2
	var lib_out := AnimationLibrary.new()
	lib_out.add_animation(String(spec["name"]), out)
	var save := ResourceSaver.save(lib_out, String(args["out"]))
	print("LENGTH %.3f" % out.length)
	model.free()
	return 0 if save == OK else 2


## The arms and fingers of `pose` on the body of `anim`, with `sway` (0 to 1) of the swing the clip gave them. `keys`: what the recipe
## writes ("R_UpperArm", "R_hand_shape"); an arm or a hand it does not write goes on as the clip moves it.
func _arms_of(anim: Animation, pose: Animation, sway: float, keys: Array) -> void:
	var rot := Animation.TYPE_ROTATION_3D
	var steps := int(round(anim.length / STEP)) + 1
	for i in skel.get_bone_count():
		var above := i
		while above >= 0 and above != dumped["LeftUpperArm"] and above != dumped["RightUpperArm"]:
			above = skel.get_bone_parent(above)
		var path := _path(i)
		var track := pose.find_track(path, rot)
		if above < 0 or track < 0:
			continue
		var side := "R" if above == dumped["RightUpperArm"] else "L"
		var hand: int = dumped["RightHand" if side == "R" else "LeftHand"]
		var finger := skel.get_bone_parent(i)
		while finger >= 0 and finger != hand:
			finger = skel.get_bone_parent(finger)
		if not keys.has(side + ("_hand_shape" if finger >= 0 else "_UpperArm")):
			continue
		var own := anim.find_track(path, rot)
		var turns: Array[Quaternion] = []
		for f in steps:
			var t := minf(f * STEP, anim.length)
			var q := pose.rotation_track_interpolate(track, minf(t, pose.length))
			turns.append(q.slerp(anim.rotation_track_interpolate(own, t), sway) if own >= 0 else q)
		var fresh := _fresh_track(anim, path, rot)
		for f in steps:
			_put(anim, fresh, rot, minf(f * STEP, anim.length), turns[f])


## Lays what `breath` changes from its first moment on top of `anim`, for the trunk bones in `keys`. Both feet stay where they were.
func _lay_over(anim: Animation, breath: Animation, keys: Array) -> void:
	var rot := Animation.TYPE_ROTATION_3D
	var steps := int(round(anim.length / STEP)) + 1
	var above := skel.get_bone_global_rest(skel.get_bone_parent(hips)) if skel.get_bone_parent(hips) >= 0 else Transform3D.IDENTITY
	var from := _global(breath, hips, 0.0).origin
	var turns := {}    # humanoid name -> [turn per frame]
	var places: Array[Vector3] = []
	for f in steps:    # all of it worked out first, written after, so no frame reads a changed one
		var t := minf(f * STEP, anim.length)
		var at := minf(t, breath.length)
		for h: String in ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head"]:
			if not keys.has(h) and h != "Hips" or not dumped.has(h):
				continue
			var path := _path(dumped[h])
			var track := breath.find_track(path, rot)
			var q: Quaternion = _value(anim, anim.find_track(path, rot), rot, t, path)
			if keys.has(h) and track >= 0:
				q = (q * breath.rotation_track_interpolate(track, 0.0).inverse() * breath.rotation_track_interpolate(track, at)).normalized()
			if not turns.has(h):
				turns[h] = []
			turns[h].append(q)
		var legs := {"Left": _leg_of(anim, "Left", t), "Right": _leg_of(anim, "Right", t)}
		var body_at := Transform3D(above.basis * Basis(turns["Hips"][f]), _global(anim, hips, t).origin + _global(breath, hips, at).origin - from)
		body_at.origin.y -= _drop(body_at, legs)
		places.append(above.affine_inverse() * body_at.origin)
		for side: String in legs:
			var q := _reach(body_at, legs[side], Quaternion.IDENTITY)
			for i in 3:
				var bone: String = side + ["UpperLeg", "LowerLeg", "Foot"][i]
				if not turns.has(bone):
					turns[bone] = []
				turns[bone].append(q[i])
	for h: String in turns:
		var track := _fresh_track(anim, _path(dumped[h]), rot)
		for f in steps:
			_put(anim, track, rot, minf(f * STEP, anim.length), turns[h][f])
	var moved := _fresh_track(anim, _path(hips), Animation.TYPE_POSITION_3D)
	for f in steps:
		_put(anim, moved, Animation.TYPE_POSITION_3D, minf(f * STEP, anim.length), places[f])


## The part stands on the feet of `stance`: hips = the stance's hips plus the recipe's own shift and turn, legs bent to reach the
## stance's feet. The spine is turned back by the same amount, so the upper body stays as the recipe made it.
func _stand_like(anim: Animation, stance: Animation) -> void:
	var rot := Animation.TYPE_ROTATION_3D
	var spine_path := _path(dumped["Spine"])
	var home := skel.get_bone_global_rest(hips)
	var keys := {}    # humanoid name -> [turn per frame]
	for h: String in ["Hips", "Spine", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot", "LeftToes", "RightToes"]:
		if dumped.has(h):
			keys[h] = []
	var places: Array[Vector3] = []
	var above := skel.get_bone_global_rest(skel.get_bone_parent(hips)) if skel.get_bone_parent(hips) >= 0 else Transform3D.IDENTITY
	var steps := int(round(anim.length / STEP)) + 1
	for f in steps:
		var t := minf(f * STEP, anim.length)
		var st := fposmod(t, stance.length)
		var own := _global(anim, hips, t)
		var at := _global(stance, hips, st)
		var turn := (own.basis * home.basis.inverse()).get_rotation_quaternion()
		var body_at := Transform3D(Basis(turn) * at.basis, at.origin + own.origin - home.origin)
		var legs := {}
		for side: String in ["Left", "Right"]:
			legs[side] = _leg_of(stance, side, st)
		body_at.origin.y -= _drop(body_at, legs)
		places.append(above.affine_inverse() * body_at.origin)
		keys["Hips"].append((above.basis.inverse() * body_at.basis).get_rotation_quaternion())
		var spine: Quaternion = _value(anim, anim.find_track(spine_path, rot), rot, t, spine_path)
		keys["Spine"].append((body_at.basis.get_rotation_quaternion().inverse() * own.basis.get_rotation_quaternion() * spine).normalized())
		for side: String in legs:
			var q := _reach(body_at, legs[side], Quaternion.IDENTITY.slerp(turn, 0.5))
			for i in 3:
				keys[side + ["UpperLeg", "LowerLeg", "Foot"][i]].append(q[i])
			if keys.has(side + "Toes"):
				var toes := _path(dumped[side + "Toes"])
				keys[side + "Toes"].append(_value(stance, stance.find_track(toes, rot), rot, st, toes))
	for h: String in keys:
		var track := _fresh_track(anim, _path(dumped[h]), rot)
		for f in steps:
			_put(anim, track, rot, minf(f * STEP, anim.length), keys[h][f])
	var moved := _fresh_track(anim, _path(hips), Animation.TYPE_POSITION_3D)
	for f in steps:
		_put(anim, moved, Animation.TYPE_POSITION_3D, minf(f * STEP, anim.length), places[f])


func _path(bone: int) -> NodePath:
	return NodePath("%%GeneralSkeleton:%s" % skel.get_bone_name(bone))


func _fresh_track(anim: Animation, path: NodePath, type: int) -> int:
	var old := anim.find_track(path, type)
	if old >= 0:
		anim.remove_track(old)
	var track := anim.add_track(type)
	anim.track_set_path(track, path)
	return track


## Where a bone is in the skeleton's own space at a time of a clip.
func _global(anim: Animation, bone: int, time: float) -> Transform3D:
	var at := Transform3D.IDENTITY
	while bone >= 0:
		var path := _path(bone)
		var local := skel.get_bone_rest(bone)
		var r := anim.find_track(path, Animation.TYPE_ROTATION_3D)
		if r >= 0:
			local.basis = Basis(anim.rotation_track_interpolate(r, time))
		var p := anim.find_track(path, Animation.TYPE_POSITION_3D)
		if p >= 0:
			local.origin = anim.position_track_interpolate(p, time)
		at = local * at
		bone = skel.get_bone_parent(bone)
	return at


## One leg of a clip: thigh, shin and foot in skeleton space, and the thigh's place in the hips.
func _leg_of(anim: Animation, side: String, time: float) -> Dictionary:
	var up := _global(anim, dumped[side + "UpperLeg"], time)
	return {"up": up, "low": _global(anim, dumped[side + "LowerLeg"], time), "foot": _global(anim, dumped[side + "Foot"], time),
		"joint": _global(anim, hips, time).affine_inverse() * up.origin}


## How far the hips must sink so that neither leg has to be straighter than it was.
func _drop(body_at: Transform3D, legs: Dictionary) -> float:
	var drop := 0.0
	for side: String in legs:
		var leg: Dictionary = legs[side]
		var ankle: Vector3 = leg["ankle"] if leg.has("ankle") else leg["foot"].origin
		var joint: Vector3 = body_at * (leg["joint"] as Vector3)
		var far: float = leg.get("reach", leg["up"].origin.distance_to(leg["foot"].origin))
		var flat := Vector2(joint.x - ankle.x, joint.z - ankle.z).length()
		drop = maxf(drop, joint.y - ankle.y - sqrt(maxf(far * far - flat * flat, 0.0)))
	return drop


## Thigh, shin and foot turns that put the foot where the leg says ("ankle", "sole", or where it was), from the moved hips.
func _reach(body_at: Transform3D, leg: Dictionary, knee_turn: Quaternion) -> Array[Quaternion]:
	var up: Transform3D = leg["up"]
	var low: Transform3D = leg["low"]
	var foot: Transform3D = leg["foot"]
	var l1 := up.origin.distance_to(low.origin)
	var l2 := low.origin.distance_to(foot.origin)
	var joint: Vector3 = body_at * (leg["joint"] as Vector3)
	var to: Vector3 = (leg["ankle"] if leg.has("ankle") else foot.origin) - joint
	var dist := minf(to.length(), (l1 + l2) * 0.9999)
	var dir := to.normalized()
	var old := (foot.origin - up.origin).normalized()
	var knee := low.origin - up.origin
	knee = knee_turn * (knee - old * old.dot(knee))    # the way the knee points
	if knee.length() < 0.005:
		knee = Vector3(0, 0, 1)
	knee = (knee - dir * dir.dot(knee)).normalized()
	var along := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var bend := dir * along + knee * sqrt(maxf(l1 * l1 - along * along, 0.0))
	var up_q := Quaternion((low.origin - up.origin).normalized(), bend.normalized()) * up.basis.get_rotation_quaternion()
	var low_q := Quaternion((foot.origin - low.origin).normalized(), (dir * dist - bend).normalized()) * low.basis.get_rotation_quaternion()
	var foot_q: Quaternion = leg["sole"] if leg.has("sole") else foot.basis.get_rotation_quaternion()
	return [(body_at.basis.get_rotation_quaternion().inverse() * up_q).normalized(), (up_q.inverse() * low_q).normalized(), (low_q.inverse() * foot_q).normalized()]


## In a change between two parts that stand on the same feet, the feet stay there while the hips go over.
func _keep_feet(anim: Animation, span: Array) -> void:
	var above := skel.get_bone_global_rest(skel.get_bone_parent(hips)) if skel.get_bone_parent(hips) >= 0 else Transform3D.IDENTITY
	var place := anim.find_track(_path(hips), Animation.TYPE_POSITION_3D)
	var ends := {}
	for side: String in ["Left", "Right"]:
		ends[side] = [_leg_of(anim, side, span[1]), _leg_of(anim, side, span[2])]
	var todo: Array = []    # worked out first, written after, so no frame reads a changed one
	for k in anim.track_get_key_count(place):
		var time := anim.track_get_key_time(place, k)
		if time <= span[1] + 0.0005 or time >= span[2] - 0.0005:
			continue
		var u := smoothstep(0.0, 1.0, (time - span[1]) / (span[2] - span[1]))
		var legs := {}
		for side: String in ends:
			var a: Dictionary = ends[side][0]
			var b: Dictionary = ends[side][1]
			var leg := _leg_of(anim, side, time)
			leg["ankle"] = (a["foot"].origin as Vector3).lerp(b["foot"].origin, u)
			leg["sole"] = (a["foot"].basis.get_rotation_quaternion() as Quaternion).slerp(b["foot"].basis.get_rotation_quaternion(), u)
			leg["reach"] = maxf(a["up"].origin.distance_to(a["foot"].origin), b["up"].origin.distance_to(b["foot"].origin))
			legs[side] = leg
		var body_at := _global(anim, hips, time)
		body_at.origin.y -= _drop(body_at, legs)
		var turns := {}
		for side: String in legs:
			turns[side] = _reach(body_at, legs[side], Quaternion.IDENTITY)
		todo.append([k, time, above.affine_inverse() * body_at.origin, turns])
	for x: Array in todo:
		anim.track_set_key_value(place, x[0], x[2])
		for side: String in x[3]:
			for i in 3:
				var track := anim.find_track(_path(dumped[side + ["UpperLeg", "LowerLeg", "Foot"][i]]), Animation.TYPE_ROTATION_3D)
				_put(anim, track, Animation.TYPE_ROTATION_3D, x[1], x[3][side][i])


## The kind of body part a track turns ("Chest", "UpperArm"...); "" for hair, cloth and fingers.
func _kind(path: NodePath) -> String:
	var bone := String(path.get_concatenated_subnames())
	for h: String in dumped:
		if skel.get_bone_name(dumped[h]) == bone:
			return h.trim_prefix("Left").trim_prefix("Right")
	return ""


## `motion`: the numbers of tools/anim/motion.json when the move asked for "motion", else empty and nothing changes.
func _join(parts: Array, spans: Array, flow: Dictionary, motion: Dictionary = {}) -> Animation:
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
		var kind := _kind(path) if not motion.is_empty() and type == Animation.TYPE_ROTATION_3D else ""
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
				_put(out, t, type, time, _value(p["anim"], ids[pi], type, _source_time(p, time - span[0]), path))
				time += STEP
			var last: Variant = _value(p["anim"], ids[pi], type, _source_time(p, span[1] - span[0]), path)
			_put(out, t, type, span[1], last)
			if pi < parts.size() - 1:
				var next: Variant = _value(parts[pi + 1]["anim"], ids[pi + 1], type, parts[pi + 1]["a"], path)
				time = span[1] + STEP
				var flows: bool = not flow.is_empty() and _same_feet(parts, pi)
				while time < span[2] - 0.0005:
					var u := smoothstep(0.0, 1.0, (time - span[1]) / (span[2] - span[1]))
					if flows:
						u = _flow(flow, path, (time - span[1]) / (span[2] - span[1]), pi == parts.size() - 2)
					elif kind != "":    # the move asked for "motion": the body starts the change in order
						u = Motion.blend_share(motion, kind, (time - span[1]) / (span[2] - span[1]), span[2] - span[1])
					var v: Variant = (last as Quaternion).slerp(next, u) if type == Animation.TYPE_ROTATION_3D else (last as Vector3).lerp(next, u)
					if type == Animation.TYPE_ROTATION_3D and not (p["wave"] as Dictionary).is_empty():
						v = _wave(p["wave"], path, (time - span[1]) / (span[2] - span[1])) * (v as Quaternion)
					_put(out, t, type, time, v)
					time += STEP
	_plant(out, spans)
	for pi in parts.size() - 1:
		if _same_feet(parts, pi):
			_keep_feet(out, spans[pi])
	return out


## True when this part and the next stand on the same footprints and at least one of them borrowed them ("legs").
static func _same_feet(parts: Array, pi: int) -> bool:
	return parts[pi]["stands"] == parts[pi + 1]["stands"] and (parts[pi]["legs"] or parts[pi + 1]["legs"])


## How far a bone is on its way (0 to 1) at the share x of a change: the hips go first, the hand last.
func _flow(flow: Dictionary, path: NodePath, x: float, last: bool) -> float:
	var bone := String(path.get_concatenated_subnames())
	var late := 0.5    # hair, cloth and fingers that are not in the list
	var trunk := false
	for h: String in dumped:
		if skel.get_bone_name(dumped[h]) == bone:
			var kind := h.trim_prefix("Left").trim_prefix("Right")
			late = float(flow["order"].get(kind, 0.0))
			trunk = kind in ["Hips", "Spine", "Chest", "UpperChest"]
	var spread := float(flow["spread"])
	var v := clampf((x - late * spread) / (1.0 - spread), 0.0, 1.0)
	if not (last and trunk):
		return smoothstep(0.0, 1.0, v)
	# there after the share "arrive" of its time, then once past it and back
	var there := float(flow["arrive"])
	return smoothstep(0.0, there, v) + float(flow["over"]) * pow(sin(PI * clampf((v - 1.0 + there) / there, 0.0, 1.0)), 2.0)


## The extra turn of a waving hand at the share x of a change.
func _wave(wave: Dictionary, path: NodePath, x: float) -> Quaternion:
	var side := "Right" if wave["hand"] == "R" else "Left"
	if path != _path(dumped[side + "Hand"]):
		return Quaternion.IDENTITY
	var above := skel.get_bone_global_rest(skel.get_bone_parent(dumped[side + "Hand"])).basis.get_rotation_quaternion()
	var deg: float = float(wave["deg"]) * sin(TAU * float(wave["times"]) * x) * sin(PI * x)
	return above.inverse() * Quaternion(Vector3(1, 0, 0), deg_to_rad(deg)) * above


## Which second of its clip a part shows, `t` seconds after the part started. After 'to' it stands still, or drifts.
static func _source_time(p: Dictionary, t: float) -> float:
	var play: float = (p["b"] - p["a"]) / p["speed"]
	if t <= play:
		return p["a"] + t * p["speed"]
	return minf(p["b"] + (t - play) * p["drift"], maxf((p["anim"] as Animation).length, p["b"]))


## Cross-fading bent and straight legs can push the feet through the floor: lift the hips that much in blends.
func _plant(anim: Animation, spans: Array) -> void:
	var track := anim.find_track(NodePath("%%GeneralSkeleton:%s" % skel.get_bone_name(hips)), Animation.TYPE_POSITION_3D)
	if track < 0:
		return
	var up := _to_hips_parent()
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


## Skeleton space -> the hips' parent space.
func _to_hips_parent() -> Basis:
	var up := Basis.IDENTITY
	var parent := skel.get_bone_parent(hips)
	while parent >= 0:
		up = up * skel.get_bone_rest(parent).basis.inverse()
		parent = skel.get_bone_parent(parent)
	return up


## Brings the body back over its own spot. a to b = the whole piece of this clip that the move uses, also when several parts share it,
## so that every part of it gets the same shift and nothing jumps between them.
func _come_home(anim: Animation, a: float, b: float, most: float, lift: float) -> void:
	var track := anim.find_track(_path(hips), Animation.TYPE_POSITION_3D)
	if track < 0:
		return
	var stands := INF
	for foot: int in feet:
		stands = minf(stands, skel.get_bone_global_rest(foot).origin.y)
	var low := INF
	var high := -INF
	for f in int(round((b - a) / STEP)) + 1:
		var floor_at := _floor(anim, minf(a + f * STEP, b))
		low = minf(low, floor_at)
		high = maxf(high, floor_at)
	if high - low > lift:
		_ground(anim)
		low = stands
	var home := skel.get_bone_global_rest(hips).origin
	var from := _global(anim, hips, a).origin
	var gone := _global(anim, hips, b).origin - from
	gone.y = 0.0
	if gone.length() <= most:
		gone = Vector3.ZERO
	var first := Vector3(home.x - from.x, stands - low, home.z - from.z)
	var up := _to_hips_parent()
	for k in anim.track_get_key_count(track):
		var u := clampf((anim.track_get_key_time(track, k) - a) / (b - a), 0.0, 1.0)
		anim.track_set_key_value(track, k, (anim.track_get_key_value(track, k) as Vector3) + up * (first - gone * u))


## The piece of one clip that part i belongs to: the parts before and after it that go on in the same clip count too. -> [from, to]
static func _same_piece(parts: Array, i: int, length: float) -> Array[float]:
	var a := func(k: int) -> float: return float(parts[k].get("from", 0.0))
	var b := func(k: int) -> float: return minf(float(parts[k].get("to", length)), length)
	var goes_on := func(k: int) -> bool:    # part k + 1 goes on where part k stops
		return parts[k]["clip"] == parts[k + 1]["clip"] and bool(parts[k].get("at_home", false)) and bool(parts[k + 1].get("at_home", false)) and absf(b.call(k) - a.call(k + 1)) < 0.05
	var first := i
	while first > 0 and goes_on.call(first - 1):
		first -= 1
	var last := i
	while last < parts.size() - 1 and goes_on.call(last):
		last += 1
	return [a.call(first), b.call(last)]


## Takes out what the clip says about these weapons and keeps each in its one place.
func _hold_weapons(anim: Animation, model_path: String, places: Dictionary) -> void:
	if places.is_empty():
		return
	for i in range(anim.get_track_count() - 1, -1, -1):
		var node := String(anim.track_get_path(i).get_concatenated_names())
		if places.keys().any(func(w: String) -> bool: return "/%s" % WeaponTracks.NODE_PREFIX in node and "/%s/" % w in node):
			anim.remove_track(i)
	var spec := {}
	for w: String in places:
		spec[w] = [[0.0, places[w]]]
	var wrong := WeaponTracks.add(anim, model_path, spec)
	if wrong != "":
		print("PROBLEM FAIL \"weapons\" of a part: %s" % wrong)


## A step is not a jump: the whole body is moved up or down so that the lower foot always stands on the floor.
func _ground(anim: Animation) -> void:
	var track := anim.find_track(_path(hips), Animation.TYPE_POSITION_3D)
	if track < 0:
		return
	var stands := INF
	for foot: int in feet:
		stands = minf(stands, skel.get_bone_global_rest(foot).origin.y)
	var up := _to_hips_parent()
	var off: Array[float] = []    # worked out first, written after, so no frame reads a changed one
	for k in anim.track_get_key_count(track):
		off.append(stands - _floor(anim, anim.track_get_key_time(track, k)))
	for k in off.size():
		anim.track_set_key_value(track, k, (anim.track_get_key_value(track, k) as Vector3) + up * Vector3(0, off[k], 0))


## Height of the lowest foot at a time of the new clip.
func _floor(anim: Animation, time: float) -> float:
	var low := INF
	for foot: int in feet:
		low = minf(low, _global(anim, foot, time).origin.y)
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


## Sword jumps at seams and the fastest moment. Body pops are found by move_checks.py from the dump.
func _measure(anim: Animation, parts: Array, spans: Array) -> void:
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
	var fastest := [0.0, 0.0]
	var time := dt
	while time <= anim.length + 0.0005:    # a 1/30 s window slid in small steps, so no turn is missed
		for i in tracks:
			var deg := rad_to_deg(anim.rotation_track_interpolate(i, time - dt).angle_to(anim.rotation_track_interpolate(i, time)))
			if deg > fastest[0]:
				fastest = [deg, time]
		time += dt / 4.0
	print("FASTEST %.3f" % fastest[1])

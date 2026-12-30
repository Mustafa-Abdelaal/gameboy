extends SceneTree
## Takes the animation out of a foreign .glb/.gltf/.fbx (a file with a skeleton AND an animation,
## e.g. a Mixamo "FBX with skin" download) and saves it as a clip for one of our characters.
## Use tools/anim/import_clip.sh (it checks the file type and converts paths). Args after "--":
##   --character=<id> --file=<res:// path or absolute path> [--name=ClipName] [--loop=1]
##   [--no-root-motion=1] [--bonemap=<json>] [--trim=start,end] [--anim=<animation name in the file>]
##   [--fingers=1] [--fps=30] [--no-extra-bones=1] [--exclude-bones=ClothBack,Hair] [--source-turn-y=<degrees>] [--model=res://x.tscn] [--out-lib=res://x.res]
##   [--in-place=1] (hips never move sideways: for clips that walk out and back, e.g. Mixamo entrances)
##   [--speed=1.5] (play the kept part faster: 2 = twice as fast)
##   [--segments=a-b@speed+hold,...] (instead of --trim/--speed: pieces of the file in seconds, in rising order, each
##   with an optional speed and an optional freeze in seconds on its last pose, e.g. 0.1-0.7@1.5+0.1,1.4-2.25@2)
##   [--no-attach=1] [--no-record=1] [--library=<name>]  (library name: imported by default; stock = assets/characters/<id>/<id>_stock.res)
##   [--use-profile=1] [--source-profile=<character id>]  (body profiles, docs/pipeline/body-profiles.md: hips travel
##   scaled by the hip-joint height ratio, and each hand placed around the chest scaled to our body; the
##   file's body is measured on the spot unless --source-profile names whose clip it is)
##   [--fit-body=1]  (implies --use-profile; docs/pipeline/fit-body.md: feet planted in the file stay still
##   on our floor, a two-handed grip stays together, hands are pushed out of the body with small capped
##   arm turns, then the old clearance only where an arm is still inside (the guard); loose cloth listed
##   in content/clip_marks/fit_limits.tres does not count as body; numbers there too)
##
## How the retarget works (absolute pose, per bone):
##   D = how far the source bone turned from its own rest orientation (world space)
##   C = the small swing that turns OUR bone's rest direction onto the SOURCE bone's rest direction
##       (so a T-pose source and an A-pose character agree on where the arm points)
##   our bone's world orientation = D * C * (our rest orientation)
## Only rotations of the humanoid bones are copied, plus the hips position (scaled by the leg-length
## ratio). On the same skeleton the other bones' positions and scales come too, turned into our bones'
## axes (our model's import points them differently from the file's). Fingers are skipped unless --fingers=1. The clip goes into the library "imported" of the
## character (assets/characters/<id>/<id>_imported.res) next to the existing clips, never over them.
## Exit codes: 0 ok, 1 failed, 2 bad usage, 3 bones could not be mapped, 4 file cannot be read.

const WeaponTracks := preload("res://tools/anim/weapon_tracks.gd")
const PoseLib := preload("res://tools/anim/pose_lib.gd")
const BodyClearance := preload("res://tools/anim/body_clearance.gd")
const BodyMeasure := preload("res://tools/anim/body_measure.gd")
const FitBody := preload("res://tools/anim/fit_body.gd")
const BodyExempt := preload("res://tools/anim/body_exempt.gd")
const FIT_LIMITS := "res://content/clip_marks/fit_limits.tres"
const PROFILE_DIR := "res://content/body_profiles"
const FPS := 30.0
const EXTRA_MOVE_EPS := 0.001      # same-skeleton extra bones: position or scale off rest by more than this gets keyed
## The library the clip goes into: "imported" by default, or --library=<name> (e.g. "stock").
var LIB_NAME := "imported"
## Bones whose direction (towards the next bone down the chain) is matched between the rigs.
const SWING_CHILD := {
	"LeftShoulder": "LeftUpperArm", "RightShoulder": "RightUpperArm",
	"LeftUpperArm": "LeftLowerArm", "RightUpperArm": "RightLowerArm",
	"LeftLowerArm": "LeftHand", "RightLowerArm": "RightHand",
	"LeftUpperLeg": "LeftLowerLeg", "RightUpperLeg": "RightLowerLeg",
	"LeftLowerLeg": "LeftFoot", "RightLowerLeg": "RightFoot",
}
const SWING_INHERIT := {"LeftHand": "LeftLowerArm", "RightHand": "RightLowerArm"}
const CORE := ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head"]
const LIMB := ["Shoulder", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot", "Toes"]
const SIDE_ALIASES := {
	"shoulder": "Shoulder", "clavicle": "Shoulder", "collar": "Shoulder",
	"arm": "UpperArm", "upperarm": "UpperArm", "forearm": "LowerArm", "lowerarm": "LowerArm", "hand": "Hand",
	"upleg": "UpperLeg", "upperleg": "UpperLeg", "thigh": "UpperLeg",
	"leg": "LowerLeg", "lowerleg": "LowerLeg", "calf": "LowerLeg",
	"foot": "Foot", "toebase": "Toes", "toes": "Toes", "toe": "Toes",
}
const CORE_ALIASES := {
	"hips": "Hips", "pelvis": "Hips", "spine": "Spine", "spine1": "Chest", "spine2": "UpperChest",
	"chest": "Chest", "upperchest": "UpperChest", "neck": "Neck", "head": "Head",
}

var args := {}
var rig := PoseLib.new()          # our character
var t_skel: Skeleton3D
var t_root: Node3D
var _fit_ran := false              # --fit-body ran on this clip (then the guard runs at save)


func _initialize() -> void:
	_main.call_deferred()      # the scene tree must be running, or global transforms are empty


func _main() -> void:
	quit(_run())


func _args() -> Dictionary:
	var r := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var p := a.substr(2).split("=", true, 1)
			r[p[0]] = p[1] if p.size() > 1 else "1"
	return r


func _flag(key: String) -> bool:
	return args.has(key) and String(args[key]) not in ["0", "false", ""]


func _fail(code: int, msg: String) -> int:
	printerr("import_clip: ", msg)
	return code


# ------------------------------------------------------------------ main flow

func _run() -> int:
	args = _args()
	if not args.has("character") or not args.has("file"):
		return _fail(2, "usage: --character=<id> --file=<path> [--name=] [--loop=1] [--no-root-motion=1] [--bonemap=] [--trim=a,b]")
	var cid := String(args["character"])
	if args.has("library"):
		LIB_NAME = String(args["library"])
	var model_path := String(args.get("model", _find_model(cid)))
	if model_path == "" or not ResourceLoader.exists(model_path):
		return _fail(1, "no model scene for character '%s' (looked for assets/characters/%s/%s_model.tscn and assets/characters/%s_model.tscn). Pass --model=res://...tscn" % [cid, cid, cid, cid])
	var packed := load(model_path) as PackedScene
	t_root = packed.instantiate() as Node3D
	root.add_child(t_root)
	t_skel = PoseLib.find_skeleton(t_root)
	if t_skel == null:
		return _fail(1, "the model scene %s has no skeleton" % model_path)
	var err := rig.setup(t_skel, "")
	if err != "":
		return _fail(1, "our character's skeleton: " + err)

	var file := String(args["file"])
	if file.get_extension().to_lower() == "json":
		if _flag("fit-body"):
			print("note: --fit-body works on .glb/.gltf/.fbx files only; ignored for a shared clip (the plain arm clearance runs instead)")
		return _run_shared(cid, model_path, file)
	# ---- read the foreign file
	var loaded := _load_foreign(file)
	if loaded.has("error"):
		return _fail(4, String(loaded["error"]))
	var s_root: Node3D = loaded["root"]
	root.add_child(s_root)
	var s_skel := PoseLib.find_skeleton(s_root)
	if s_skel == null:
		return _fail(4, "the file has no skeleton (no bones), so there is nothing to retarget. It must be an animated character file, e.g. a Mixamo download with 'With Skin' ticked.")
	var players := s_root.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return _fail(4, "the file has a skeleton but no animation in it. Pick a file that contains the animation (Mixamo: download one animation, 'With Skin').")
	var s_player := players[0] as AnimationPlayer
	var picked := _pick_animation(s_player)
	if picked == &"":
		return _fail(4, "the file's animation player has no usable animation (only RESET).")
	var src_anim := s_player.get_animation(picked)
	print("source: %d bones, animation '%s' %.2f s (%d tracks)" % [s_skel.get_bone_count(), picked, src_anim.length, src_anim.get_track_count()])

	# ---- bone naming
	var mapres := _map_source(s_skel)
	if mapres.has("error"):
		return _fail(3, String(mapres["error"]))
	var smap: Dictionary = mapres["map"]            # humanoid name -> source bone index
	print("bone naming: ", mapres["how"], " (", smap.size(), " bones mapped)")

	# ---- clip name, trim, options
	var clip_name := String(args.get("name", _default_name(file))).strip_edges()
	clip_name = _clean_name(clip_name)
	var t0 := 0.0
	var t1 := src_anim.length
	if args.has("trim"):
		var parts := String(args["trim"]).split(",")
		if parts.size() != 2 or not parts[0].is_valid_float() or not parts[1].is_valid_float():
			return _fail(2, "--trim wants two numbers in seconds, like --trim=0.5,2.0")
		t0 = clampf(float(parts[0]), 0.0, src_anim.length)
		t1 = clampf(float(parts[1]), 0.0, src_anim.length)
		if t1 - t0 < 0.05:
			return _fail(2, "--trim leaves less than 0.05 s of animation (the clip is %.2f s long)" % src_anim.length)
	var pieces := _pieces(t0, t1, src_anim.length)
	if pieces.is_empty():
		return _fail(2, "--segments wants a-b@speed+hold pieces in seconds with rising times inside the clip (%.2f s long), --speed a number above 0, and --segments goes without --trim/--speed" % src_anim.length)
	var turn_y := deg_to_rad(float(args.get("source-turn-y", 0.0)))
	var res := _retarget(s_root, s_skel, s_player, picked, smap, pieces, turn_y)
	if res.has("error"):
		return _fail(1, String(res["error"]))
	var anim: Animation = res["anim"]
	if _flag("loop"):
		anim.loop_mode = Animation.LOOP_LINEAR
	print("retargeted: %d tracks, %.2f s, %d keys per track" % [anim.get_track_count(), anim.length, res["frames"]])
	for w in res["warnings"]:
		print("note: ", w)
	return _save_clip(cid, model_path, file, clip_name, anim, picked, t0, t1)


## The parts of the file to play, [from, to, speed, hold]: --segments, else --trim at --speed. [] = bad input.
func _pieces(t0: float, t1: float, length: float) -> Array:
	var speed := String(args.get("speed", "1"))
	if not args.has("segments"):
		return [[t0, t1, float(speed), 0.0]] if speed.is_valid_float() and float(speed) > 0.0 else []
	if args.has("trim") or args.has("speed"):
		return []
	var re := RegEx.create_from_string("^([0-9.]+)-([0-9.]+)(@([0-9.]+))?(\\+([0-9.]+))?$")
	var out := []
	var last := 0.0
	for text in String(args["segments"]).split(",", false):
		var m := re.search(text.strip_edges())
		if m == null:
			return []
		var a := float(m.get_string(1))
		var b := float(m.get_string(2))
		var v := float(m.get_string(4)) if m.get_string(4) != "" else 1.0
		if a < last - 0.0001 or b <= a or b > length + 0.005 or v <= 0.0:
			return []
		last = b
		out.append([a, minf(b, length), v, float(m.get_string(6))])
	return out


## Where in the file the new clip is at time t.
func _source_time(pieces: Array, t: float) -> float:
	for p in pieces:
		var moving: float = (p[1] - p[0]) / p[2]
		if t <= moving:
			return p[0] + t * p[2]
		t -= moving
		if t <= p[3]:
			return p[1]
		t -= p[3]
	return pieces[-1][1]


## Saves the clip into the character's "imported" library (other clips stay), attaches the library
## to the model scene and notes the source in pipeline/<id>/clips.json.
func _save_clip(cid: String, model_path: String, file: String, clip_name: String, anim: Animation, picked: StringName, t0: float, t1: float) -> int:
	var lib_path := String(args.get("out-lib", _lib_path(model_path, cid)))
	var lib: AnimationLibrary = null
	if ResourceLoader.exists(lib_path):
		lib = ResourceLoader.load(lib_path, "AnimationLibrary", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
	if lib == null:
		lib = AnimationLibrary.new()
	var replaced := lib.has_animation(clip_name)
	if replaced:
		lib.remove_animation(clip_name)
	# the plain clearance runs whenever the fit did not (no --fit-body, or a shared .json clip that ignores it)
	var mode := FitBody.clearance_mode(_flag("no-clearance"), _fit_ran)
	if mode == "old":
		var clearance := BodyClearance.new()
		clearance.setup(t_root, rig)
		print(clearance.fix_note(clip_name, anim))
	elif mode == "guard":
		_fit_guard(cid, clip_name, anim)
	var spec := WeaponTracks.clip_spec(model_path, clip_name)
	var weapon_err := WeaponTracks.add(anim, model_path, spec)
	if weapon_err != "" and not spec.is_empty():
		return _fail(1, "clip_weapons.json, %s (the new clip is %.2f s long): %s" % [clip_name, anim.length, weapon_err])
	if weapon_err != "":
		print("note: no weapon tracks: ", weapon_err)
	lib.add_animation(clip_name, anim)
	var serr := ResourceSaver.save(lib, lib_path)
	if serr != OK:
		return _fail(1, "could not save %s (error %d)" % [lib_path, serr])
	print("saved clip '%s'%s into %s (library now has: %s)" % [clip_name, " (replaced the old one)" if replaced else "", lib_path, ", ".join(lib.get_animation_list())])
	if not args.has("out-lib") and not _flag("no-attach"):
		var note := _attach_to_scene(model_path, lib_path)
		if note != "":
			print(note)
	if not args.has("out-lib") and not _flag("no-record"):    # a library of its own is a trial, not a clip of the hero
		_record(cid, clip_name, file, picked, t0, t1)
	print("IMPORTED OK: use it as '%s/%s' (viewer: tools/viewer.sh %s)" % [LIB_NAME, clip_name, cid])
	return 0


# ------------------------------------------------------------------ finding and reading files

func _find_model(cid: String) -> String:
	for p in ["res://assets/characters/%s/%s_model.tscn" % [cid, cid], "res://assets/characters/%s_model.tscn" % cid]:
		if ResourceLoader.exists(p):
			return p
	return ""


func _lib_path(model_path: String, cid: String) -> String:
	return model_path.get_base_dir() + "/%s_%s.res" % [cid, LIB_NAME]


## Returns {"root": Node3D} or {"error": plain message}.
func _load_foreign(file: String) -> Dictionary:
	var ext := file.get_extension().to_lower()
	var doc: GLTFDocument
	var state := GLTFState.new()
	if ext == "fbx":
		if not ClassDB.class_exists("FBXDocument"):
			return {"error": "this Godot build cannot read .fbx files. Convert the file to .glb (Blender: File > Export > glTF 2.0) and try again."}
		doc = ClassDB.instantiate("FBXDocument")
		state = ClassDB.instantiate("FBXState")
	elif ext == "glb" or ext == "gltf":
		doc = GLTFDocument.new()
	else:
		return {"error": "cannot read a .%s file (use .glb, .gltf or .fbx)" % ext}
	var path := file
	if not file.begins_with("res://") and not FileAccess.file_exists(file):
		return {"error": "file not found: " + file}
	var err := doc.append_from_file(path, state, 0, file.get_base_dir())
	if err != OK:
		return {"error": "Godot could not read '%s' (error %d). The file may be damaged or an unsupported variant." % [file.get_file(), err]}
	# Godot bakes every bone curve at bake_fps (default 30). Bake at the clip's own rate, or a 60 fps
	# source loses every second key (B04).
	var node := doc.generate_scene(state, float(_args().get("fps", FPS)))
	if node == null or not (node is Node3D):
		return {"error": "Godot read '%s' but found no 3D scene in it." % file.get_file()}
	return {"root": node}


func _pick_animation(ap: AnimationPlayer) -> StringName:
	var best := &""
	var best_len := -1.0
	var names: PackedStringArray = []
	for n in ap.get_animation_list():
		if String(n) == "RESET":
			continue
		names.append(String(n))
		var a := ap.get_animation(n)
		if args.has("anim") and (String(n) == String(args["anim"]) or String(n).ends_with("/" + String(args["anim"]))):
			return n
		if a.length > best_len:
			best_len = a.length
			best = n
	if args.has("anim"):
		printerr("import_clip: the file has no animation called '%s'. It has: %s. Using the longest one." % [args["anim"], ", ".join(names)])
	elif names.size() > 1:
		print("note: the file has %d animations (%s). Using the longest, '%s'. Pick another with --anim=<name>." % [names.size(), ", ".join(names), best])
	return best


func _default_name(file: String) -> String:
	return file.get_file().get_basename()


## Letters, digits and underscore only; starts with a capital; never empty.
func _clean_name(n: String) -> String:
	var out := ""
	var up := true
	for ch in n:
		if ch.is_valid_identifier() or (ch >= "0" and ch <= "9") or ch == "_":
			out += ch.to_upper() if up else ch
			up = false
		elif ch == " " or ch == "-" or ch == ".":
			up = true
	if out == "" or (out[0] >= "0" and out[0] <= "9"):
		out = "Clip" + out
	return out


# ------------------------------------------------------------------ bone naming

## "mixamorig:LeftForeArm" / "mixamorig_LeftForeArm" / "LeftForeArm" -> "leftforearm"
func _norm(n: String) -> String:
	if ":" in n:
		n = n.get_slice(":", n.count(":"))
	var low := n.to_lower()
	if low.begins_with("mixamorig"):
		low = low.substr(9)
	var out := ""
	for ch in low:
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out


## Returns {"map": {humanoid: index}, "how": text} or {"error": text}.
func _map_source(s_skel: Skeleton3D) -> Dictionary:
	var table := {}   # humanoid -> source bone name
	var how := ""
	if args.has("bonemap") and String(args["bonemap"]) != "":
		var data: Variant = PoseLib.load_json(String(args["bonemap"]))
		if data == null or not (data is Dictionary) or not data.has("map"):
			return {"error": "cannot read the bone map '%s' (it must be a JSON file with a \"map\" table: humanoid bone name -> bone name in the file)" % args["bonemap"]}
		if data.has("checked") and not data["checked"]:
			print("note: the bone map says \"checked\": false. Open it, check left/right and knee/ankle, then set it to true.")
		table = data["map"]
		how = "your bone map " + String(args["bonemap"])
	else:
		table = _auto_table(s_skel)
		how = "recognised automatically (Mixamo / Godot style names)"
		if not _has_required(table):
			var found := _detect_bonemap(s_skel)
			if found != "":
				var data2: Variant = PoseLib.load_json(found)
				table = data2["map"]
				how = "bone map " + found
	var map := {}
	for h in table:
		var idx := s_skel.find_bone(String(table[h]))
		if idx < 0:
			continue
		map[h] = idx
	var fingers := _flag("fingers")
	if not fingers:
		for h in map.keys():
			if PoseLib._is_finger(h):
				map.erase(h)
	var missing := PackedStringArray()
	for b in PoseLib.REQUIRED_CENTER:
		if not map.has(b):
			missing.append(b)
	for s in PoseLib.SIDES:
		for b in PoseLib.REQUIRED_SIDE:
			if not map.has(s + b):
				missing.append(s + b)
	if not missing.is_empty():
		var bones := PackedStringArray()
		for i in s_skel.get_bone_count():
			bones.append(s_skel.get_bone_name(i))
		return {"error": "I could not tell which bones of the file are: %s.\nThe file's bones are: %s\nGive me a bone map with --bonemap=<file.json> (python3 tools/pipeline/propose_bonemap.py <file> <out.json> makes a first guess for .glb/.gltf; check it and set \"checked\" to true)." % [
			", ".join(missing), ", ".join(bones.slice(0, 80)) + (" ..." if bones.size() > 80 else "")]}
	return {"map": map, "how": how}


func _has_required(table: Dictionary) -> bool:
	for b in PoseLib.REQUIRED_CENTER:
		if not table.has(b):
			return false
	for s in PoseLib.SIDES:
		for b in PoseLib.REQUIRED_SIDE:
			if not table.has(s + b):
				return false
	return true


func _auto_table(s_skel: Skeleton3D) -> Dictionary:
	var t := {}
	for i in s_skel.get_bone_count():
		var key := _norm(s_skel.get_bone_name(i))
		var h := ""
		if CORE_ALIASES.has(key):
			h = CORE_ALIASES[key]
		else:
			for side in ["left", "right"]:
				if key.begins_with(side):
					var rest := key.substr(side.length())
					var label := "Left" if side == "left" else "Right"
					if SIDE_ALIASES.has(rest):
						h = label + SIDE_ALIASES[rest]
					else:
						h = label + _finger_name(rest)
					break
		if h != "" and h != "Left" and h != "Right" and not t.has(h):
			t[h] = s_skel.get_bone_name(i)
	return t


## "handindex2" -> "IndexIntermediate" (Mixamo style); "" when it is not a finger.
func _finger_name(rest: String) -> String:
	if not rest.begins_with("hand"):
		return ""
	rest = rest.substr(4)
	var fingers := {"thumb": "Thumb", "index": "Index", "middle": "Middle", "ring": "Ring", "pinky": "Little", "little": "Little"}
	for f in fingers:
		if rest.begins_with(f) and rest.length() == f.length() + 1:
			var d := int(rest.substr(f.length()))
			if f == "thumb":
				return ["", "ThumbMetacarpal", "ThumbProximal", "ThumbDistal"][clampi(d, 0, 3)] if d in [1, 2, 3] else ""
			return ["", fingers[f] + "Proximal", fingers[f] + "Intermediate", fingers[f] + "Distal"][clampi(d, 0, 3)] if d in [1, 2, 3] else ""
	return ""


func _detect_bonemap(s_skel: Skeleton3D) -> String:
	var d := DirAccess.open(PoseLib.BONEMAP_DIR)
	if d == null:
		return ""
	for f in d.get_files():
		if f.ends_with(".json"):
			var data: Variant = PoseLib.load_json(PoseLib.BONEMAP_DIR + f)
			if data != null and s_skel.find_bone(String(data.get("detect", ""))) >= 0:
				return PoseLib.BONEMAP_DIR + f
	return ""


# ------------------------------------------------------------------ the retarget

func _rot(b: Basis) -> Quaternion:
	return b.orthonormalized().get_rotation_quaternion()


## Rest global transforms (skeleton space) of any skeleton.
func _rest_globals(sk: Skeleton3D) -> Array[Transform3D]:
	var g: Array[Transform3D] = []
	for i in sk.get_bone_count():
		var p := sk.get_bone_parent(i)
		g.append(sk.get_bone_rest(i) if p < 0 else g[p] * sk.get_bone_rest(i))
	return g


func _pose_globals(sk: Skeleton3D) -> Array[Transform3D]:
	var g: Array[Transform3D] = []
	for i in sk.get_bone_count():
		var p := sk.get_bone_parent(i)
		g.append(sk.get_bone_pose(i) if p < 0 else g[p] * sk.get_bone_pose(i))
	return g


func _lowest_foot_y(g: Array[Transform3D], map: Dictionary, frame: Transform3D) -> float:
	var y := INF
	for s in PoseLib.SIDES:
		if map.has(s + "Foot"):
			y = minf(y, (frame * g[map[s + "Foot"]].origin).y)
	return y


func _retarget(s_root: Node3D, s_skel: Skeleton3D, s_player: AnimationPlayer, anim_name: StringName, smap: Dictionary, pieces: Array, turn_y: float) -> Dictionary:
	var warnings: PackedStringArray = []
	var s_rest0 := _rest_globals(s_skel)
	if not args.has("source-turn-y"):
		# our left is +X. If the file's left arm is on the -X side, its character faces the other way: turn it round.
		var lx := (s_skel.global_transform * s_rest0[smap["LeftUpperArm"]].origin).x
		var rx := (s_skel.global_transform * s_rest0[smap["RightUpperArm"]].origin).x
		if lx < rx:
			turn_y = PI
			print("note: the file's character faces the other way (its left arm is on our right); turned it by 180 degrees. Override with --source-turn-y=<deg>.")
	var qy := Quaternion(Vector3.UP, turn_y)
	var s_frame := Transform3D(Basis(qy), Vector3.ZERO) * s_skel.global_transform     # skeleton space -> world
	var t_frame := t_skel.global_transform
	var sq := _rot(s_frame.basis)
	var tq := _rot(t_frame.basis)
	var s_rest := _rest_globals(s_skel)
	var t_n := rig.n_bones
	# world-space rest orientations
	var s_rw := {}
	var t_rw := {}
	for h in smap:
		s_rw[h] = sq * _rot(s_rest[smap[h]].basis)
	for h in rig.hmap:
		t_rw[h] = tq * _rot(rig.rest_g[rig.hmap[h]].basis)
	# the bones we can copy: mapped on both sides
	var copy: Array[String] = []
	for h in smap:
		if rig.hmap.has(h):
			copy.append(h)
	for b in PoseLib.REQUIRED_CENTER:
		if not copy.has(b):
			return {"error": "our character lacks the bone %s" % b}
	var dropped: PackedStringArray = []
	for h in smap:
		if not rig.hmap.has(h):
			dropped.append(h)
	if not dropped.is_empty():
		warnings.append("the file has bones our character lacks (not copied): " + ", ".join(dropped))
	# same skeleton (the clip was made for this very rig, e.g. HSR exports): every other bone that exists
	# under the same name in both (coat, hair, belts, twist bones, face) is copied with the same formula and no swing correction
	var extra := {}    # our bone index -> source bone index
	if not _flag("no-extra-bones"):
		# our humanoid bones carry Godot's names (Hips, LeftUpperArm...); the file's are in the bone map. The others match by name.
		var found := {}   # our bone index -> source bone index
		for i in t_n:
			var hh: String = rig.hname.get(i, "")
			var si := int(smap[hh]) if hh != "" and smap.has(hh) else s_skel.find_bone(rig.names[i])
			if si >= 0:
				found[i] = si
		if found.size() == t_n and s_skel.get_bone_count() == t_n:
			for i in t_n:
				var hh: String = rig.hname.get(i, "")
				if hh != "" and copy.has(hh):
					continue
				extra[i] = found[i]
			print("same skeleton: copying %d more bones by name (%d humanoid + %d = %d)" % [extra.size(), copy.size(), extra.size(), copy.size() + extra.size()])
	var x_srw := {}
	var x_trw := {}
	for i in extra:
		x_srw[i] = sq * _rot(s_rest[extra[i]].basis)
		x_trw[i] = tq * _rot(rig.rest_g[i].basis)
	# C: swing that turns our rest bone direction onto the source rest direction
	var c_of := {}
	for h in copy:
		c_of[h] = Quaternion.IDENTITY
	for h in SWING_CHILD:
		var ch: String = SWING_CHILD[h]
		if copy.has(h) and copy.has(ch):
			var d_s := ((s_frame * s_rest[smap[ch]].origin) - (s_frame * s_rest[smap[h]].origin)).normalized()
			var d_t := ((t_frame * rig.rest_g[rig.hmap[ch]].origin) - (t_frame * rig.rest_g[rig.hmap[h]].origin)).normalized()
			c_of[h] = Quaternion(d_t, d_s)
	for h in SWING_INHERIT:
		if copy.has(h):
			c_of[h] = c_of.get(SWING_INHERIT[h], Quaternion.IDENTITY)
	# the biggest swings, so the owner can see how different the rest poses were
	var big: PackedStringArray = []
	for h in c_of:
		var ang := rad_to_deg((c_of[h] as Quaternion).get_angle())
		if ang > 8.0:
			big.append("%s %.0f deg" % [h, ang])
	if not big.is_empty():
		print("rest poses differ (file vs our character): ", ", ".join(big), " - corrected")
	# fingers follow the hand's correction, or they bend off a hand whose arm rests at another angle
	for h in copy:
		if PoseLib._is_finger(h):
			c_of[h] = c_of.get("LeftHand" if h.begins_with("Left") else "RightHand", Quaternion.IDENTITY)

	# hips scaling: leg-length ratio (hips height above the ankles)
	var s_foot_y := _lowest_foot_y(s_rest, smap, s_frame)
	var t_foot_y := _lowest_foot_y(rig.rest_g, rig.hmap, t_frame)
	var s_hips_w := s_frame * s_rest[smap["Hips"]].origin
	var t_hips_w := t_frame * rig.rest_g[rig.hips_idx].origin
	var s_leg := s_hips_w.y - s_foot_y
	var t_leg := t_hips_w.y - t_foot_y
	if s_leg < 0.01 or t_leg < 0.01:
		return {"error": "cannot work out the leg length (hips are not above the feet in the rest pose)"}
	var ratio := t_leg / s_leg
	print("leg length ratio (our character / file) %.2f" % ratio)
	# body profiles: travel by the hip-joint height ratio, hands placed around the chest at our body's size
	var fit_on := _flag("fit-body")
	var use_profile := _flag("use-profile") or fit_on
	var arm_fit := {}
	var fit_src := {}      # --fit-body: what the file's body does, per frame (see tools/anim/fit_body.gd)
	if use_profile:
		var prof := _profiles(s_root, s_skel, smap)
		if prof.has("error"):
			return prof
		var tp_: BodyProfile = prof["target"]
		var sp_: BodyProfile = prof["source"]
		ratio = tp_.hip_joint_height / sp_.hip_joint_height
		print("body profiles: %s (%s) <- %s (%s); hips travel ratio (hip-joint height) %.2f, was %.2f by hips over ankles" % [
			tp_.id, tp_.body_type, sp_.id, sp_.body_type, ratio, t_leg / s_leg])
		arm_fit = _arm_fit_setup(smap, tp_, sp_)
		if arm_fit.has("error"):
			return arm_fit
		if fit_on:
			fit_src = _fit_source_setup(smap, s_rest, s_rw, s_frame, tp_, sp_)
			if fit_src.has("error"):
				return fit_src

	# sample times
	var span := 0.0
	for p in pieces:
		span += (p[1] - p[0]) / p[2] + p[3]
	var fps := float(args.get("fps", FPS))
	var n := maxi(int(ceil(span * fps)), 1)
	var times: Array[float] = []
	for i in n + 1:
		times.append(minf(span * float(i) / float(n), span))

	var frames_q: Array = []        # per frame: Array[Quaternion] per our bone index (local)
	# same skeleton: the extra bones' local position and scale too. HSR moves props this way: a weapon bone is a
	# child of the hips that rests on the floor and is carried into the hand by position keys (and hidden by scale 0).
	var x_pos := {}                 # our bone index -> Array[Vector3] per frame
	var x_scl := {}                 # our bone index -> Array[Vector3] per frame
	# a position is read in the parent bone's axes and a scale in the bone's own, and ours are not the file's:
	# Godot's retarget import of our model re-points them. Turn both over (rotations are already done in world space).
	var x_pturn := {}               # our bone index -> Basis: parent's axes, file -> ours
	var x_sturn := {}               # our bone index -> Basis: the bone's own axes, file -> ours
	for i in extra:
		x_pos[i] = []
		x_scl[i] = []
		x_sturn[i] = axes_turn(x_trw[i], x_srw[i])
		var p := rig.parent[i]
		var ph: String = rig.hname.get(p, "") if p >= 0 else ""
		if p < 0:
			x_pturn[i] = axes_turn(tq, sq)
		elif ph != "" and copy.has(ph):
			x_pturn[i] = axes_turn((c_of[ph] as Quaternion) * (t_rw[ph] as Quaternion), s_rw[ph])
		else:
			x_pturn[i] = axes_turn(x_trw[p], x_srw[p])
	var hips_world: Array[Vector3] = []   # per frame: source hips world position
	s_player.assigned_animation = anim_name
	s_player.play(anim_name)
	s_player.pause()
	var first_pose_rot := Quaternion.IDENTITY
	var moved := false
	for ti in times.size():
		s_player.seek(_source_time(pieces, times[ti]), true)
		s_player.advance(0.0)
		var sg := _pose_globals(s_skel)
		var aw := {}
		for h in smap:
			aw[h] = sq * _rot(sg[smap[h]].basis)
		if ti == 0:
			first_pose_rot = aw["Hips"]
		elif not moved and not aw["Hips"].is_equal_approx(first_pose_rot):
			moved = true
		hips_world.append(s_frame * sg[smap["Hips"]].origin)
		if fit_on:
			_fit_source_frame(fit_src, smap, sg, aw, s_frame)
		# our local rotations
		var lq: Array[Quaternion] = []
		lq.resize(t_n)
		var g_q: Array[Quaternion] = []       # our skeleton-space global rotations
		g_q.resize(t_n)
		for i in t_n:
			var p := rig.parent[i]
			var gpq := Quaternion.IDENTITY if p < 0 else g_q[p]
			var h: String = rig.hname.get(i, "")
			if h != "" and copy.has(h):
				var d_q: Quaternion = (aw[h] as Quaternion) * (s_rw[h] as Quaternion).inverse()
				var want_w: Quaternion = d_q * (c_of[h] as Quaternion) * (t_rw[h] as Quaternion)
				g_q[i] = tq.inverse() * want_w
				lq[i] = gpq.inverse() * g_q[i]
			elif extra.has(i):
				var sb: Basis = sg[extra[i]].basis
				# a bone scaled to 0 (a hidden prop) has no usable basis: chain the pose rotations instead
				var xq: Quaternion = sq * (_rot(sb) if absf(sb.determinant()) > 1e-9 else _pose_global_rot(s_skel, extra[i]))
				(x_pos[i] as Array).append((x_pturn[i] as Basis) * s_skel.get_bone_pose_position(extra[i]))
				(x_scl[i] as Array).append(turned_scale(x_sturn[i], s_skel.get_bone_pose_scale(extra[i])))
				var xd: Quaternion = xq * (x_srw[i] as Quaternion).inverse()
				g_q[i] = tq.inverse() * (xd * (x_trw[i] as Quaternion))
				lq[i] = gpq.inverse() * g_q[i]
			else:
				lq[i] = _rot(rig.rest_local[i].basis)
				g_q[i] = gpq * lq[i]
		if not arm_fit.is_empty():
			_arm_fit_frame(arm_fit, lq, g_q, sg, s_frame, aw, s_rw, tq, t_rw, t_frame)
		frames_q.append(lq)
	if not arm_fit.is_empty() and int(arm_fit["count"]) > 0:
		print("hands moved to fit the body: mean %.3f m, most %.3f m" % [float(arm_fit["moved_sum"]) / int(arm_fit["count"]), arm_fit["moved_max"]])
	if not moved:
		warnings.append("the file's animation does not move the hips orientation at all; it may be a still pose")

	# hips position
	var no_root := _flag("no-root-motion")
	var d_first := Vector2(hips_world[0].x - s_hips_w.x, hips_world[0].z - s_hips_w.z)
	var d_last := Vector2(hips_world[-1].x - s_hips_w.x, hips_world[-1].z - s_hips_w.z)
	var hips_local: Array[Vector3] = []
	var hp := rig.parent[rig.hips_idx]
	for ti in times.size():
		var hw := hips_world[ti]
		var dxz := Vector2(hw.x - s_hips_w.x, hw.z - s_hips_w.z)
		if no_root:
			# share of the file gone by, so a freeze does not slide the feet
			var from := _source_time(pieces, 0.0)
			var u := (_source_time(pieces, times[ti]) - from) / maxf(_source_time(pieces, span) - from, 0.001)
			dxz -= d_first.lerp(d_last, u)       # remove the net travel, keep sway and out-and-back moves
		if _flag("in-place"):
			dxz = Vector2.ZERO                   # no sideways hips motion at all (only up and down)
		var target_w := Vector3(t_hips_w.x + dxz.x * ratio, t_foot_y + (hw.y - s_foot_y) * ratio, t_hips_w.z + dxz.y * ratio)
		if use_profile:
			target_w.y = t_hips_w.y + (hw.y - s_hips_w.y) * ratio     # up and down from our own rest height
		var p_sk := t_frame.affine_inverse() * target_w
		if hp >= 0:
			p_sk = rig.rest_g[hp].affine_inverse() * p_sk
		hips_local.append(p_sk)

	if fit_on:
		# the fit reads the hips where they will play: Godot scales position keys by motion_scale
		var hips_played: Array[Vector3] = []
		for h in hips_local:
			hips_played.append(h * t_skel.motion_scale)
		fit_src["travel_scale"] = float(fit_src["travel_scale"]) * t_skel.motion_scale   # feet creep as the hips travel
		fit_src["motion_scale"] = t_skel.motion_scale             # foot heights follow the hips' played size too
		var fit_err := _fit_body(frames_q, hips_played, fit_src, t_frame, fps)
		if fit_err != "":
			return {"error": fit_err}
		_fit_ran = true

	# build the Animation
	var skel_path := PoseLib.default_skel_path(t_root, t_skel)
	var anim := Animation.new()
	anim.length = span
	anim.loop_mode = Animation.LOOP_NONE
	var tp := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(tp, "%s:%s" % [skel_path, rig.names[rig.hips_idx]])
	anim.track_set_interpolation_type(tp, Animation.INTERPOLATION_LINEAR)
	for ti in times.size():
		anim.position_track_insert_key(tp, times[ti], hips_local[ti])
	# bones whose name starts with one of these are not keyed (runtime spring bones drive them, see SkirtPhysicsData)
	var exclude: PackedStringArray = String(args.get("exclude-bones", "")).split(",", false)
	var moved_bones: Array[String] = []      # extra bones that also got position or scale keys
	# only bones with no copied humanoid bone below them (props, weapons, cloth, hair): a twist bone inside an arm
	# or leg (HipPart1_L, ElbowPart1_L) keeps its rest offset, else it would stretch the limb our way and not the file's
	var holds_body := {}
	for i in t_n:
		var h: String = rig.hname.get(i, "")
		if h != "" and copy.has(h):
			var p := rig.parent[i]
			while p >= 0 and not holds_body.has(p):
				holds_body[p] = true
				p = rig.parent[p]
	for i in t_n:
		var h: String = rig.hname.get(i, "")
		if not extra.has(i) and (h == "" or not copy.has(h)):
			continue
		var skip := false
		for pre in exclude:
			if extra.has(i) and String(rig.names[i]).begins_with(pre):
				skip = true
		if skip:
			continue
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, "%s:%s" % [skel_path, rig.names[i]])
		anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_LINEAR)
		var prev := Quaternion.IDENTITY
		for ti in times.size():
			var q: Quaternion = frames_q[ti][i]
			if ti > 0 and prev.dot(q) < 0.0:
				q = -q
			if ti == times.size() - 1 and ti > 0 and _flag("loop"):
				var q0: Quaternion = frames_q[0][i]   # a loop closes exactly (cloth and hair drift a little)
				q = q0 if prev.dot(q0) >= 0.0 else -q0
			prev = q
			anim.rotation_track_insert_key(tr, times[ti], q)
		if extra.has(i) and not holds_body.has(i):
			_key_extra_move(anim, "%s:%s" % [skel_path, rig.names[i]], times, x_pos[i], rig.rest_local[i].origin, true, moved_bones)
			_key_extra_move(anim, "%s:%s" % [skel_path, rig.names[i]], times, x_scl[i], rig.rest_local[i].basis.get_scale(), false, moved_bones)
	if not moved_bones.is_empty():
		print("same skeleton: also keyed position or scale on %d bones that move or hide (%s)" % [moved_bones.size(), ", ".join(PackedStringArray(moved_bones.slice(0, 6)))])
	return {"anim": anim, "frames": times.size(), "warnings": warnings}


## Takes a vector written in the file's bone axes into ours. Both arguments are that bone's rest
## orientation in world space.
static func axes_turn(ours: Quaternion, theirs: Quaternion) -> Basis:
	return Basis((ours.inverse() * theirs).normalized())


## A per-axis scale seen from the turned axes: axes swap places, a sign flip changes nothing.
static func turned_scale(turn: Basis, scale: Vector3) -> Vector3:
	return turn.x * turn.x * scale.x + turn.y * turn.y * scale.y + turn.z * turn.z * scale.z


## Global rotation of a source bone from its pose rotations alone (scale ignored, so a bone scaled to 0 still has one).
func _pose_global_rot(sk: Skeleton3D, bone: int) -> Quaternion:
	var q := Quaternion.IDENTITY
	var b := bone
	while b >= 0:
		q = sk.get_bone_pose_rotation(b) * q
		b = sk.get_bone_parent(b)
	return q


## Same-skeleton extra bone: keys its local position (is_pos) or scale when it leaves the rest value by more than
## EXTRA_MOVE_EPS on any frame. The values are already in our bones' axes (see axes_turn).
func _key_extra_move(anim: Animation, path: String, times: Array[float], vals: Array, rest: Vector3, is_pos: bool, moved_bones: Array[String]) -> void:
	var off := false
	for v in vals:
		if ((v as Vector3) - rest).length() > EXTRA_MOVE_EPS:
			off = true
			break
	if not off:
		return
	var ms := t_skel.motion_scale if is_pos and t_skel.motion_scale > 0.0 else 1.0   # Godot multiplies position keys by it
	var tr := anim.add_track(Animation.TYPE_POSITION_3D if is_pos else Animation.TYPE_SCALE_3D)
	anim.track_set_path(tr, path)
	anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_LINEAR)
	for ti in times.size():
		var v: Vector3 = vals[ti]
		if ti == times.size() - 1 and ti > 0 and _flag("loop"):
			v = vals[0]      # a loop closes exactly, like the rotations
		if is_pos:
			anim.position_track_insert_key(tr, times[ti], v / ms)
		else:
			anim.scale_track_insert_key(tr, times[ti], v)
	var bone := path.get_slice(":", 1)
	if not moved_bones.has(bone):
		moved_bones.append(bone)


# ------------------------------------------------------------------ body profiles (--use-profile)

## The file's skeleton seen like a PoseLib, so tools/anim/body_measure.gd can measure it.
class SourceRig:
	var sk: Skeleton3D
	var n_bones := 0
	var parent: Array[int] = []
	var rest_g: Array[Transform3D] = []
	var hmap := {}

	func _init(skel: Skeleton3D, smap: Dictionary, rest: Array[Transform3D]) -> void:
		sk = skel
		n_bones = skel.get_bone_count()
		for i in n_bones:
			parent.append(skel.get_bone_parent(i))
		rest_g = rest
		hmap = smap


## {"target": our BodyProfile, "source": the file's} or {"error": ...}. Ours comes from
## content/body_profiles/<id>.tres; the file's from --source-profile=<id>, else it is measured now.
func _profiles(s_root: Node3D, s_skel: Skeleton3D, smap: Dictionary) -> Dictionary:
	var out := {}
	for side in ["target", "source"]:
		var pid := String(args["character"]) if side == "target" else String(args.get("source-profile", ""))
		if pid == "":
			continue
		var path := "%s/%s.tres" % [PROFILE_DIR, pid]
		var p: BodyProfile = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as BodyProfile if ResourceLoader.exists(path) else null
		if p == null:
			return {"error": "--use-profile: no body profile %s (make it with tools/anim/measure_bodies.sh %s)" % [path, pid]}
		out[side] = p
	if not out.has("source"):
		var sp: BodyProfile = BodyMeasure.measure(s_root, SourceRig.new(s_skel, smap, _rest_globals(s_skel)))
		sp.id = &"the file (measured now)"
		var types := load(PROFILE_DIR + "/body_types.tres") as BodyTypes
		sp.body_type = types.classify(sp) if types != null else &""
		print("the file's body: hip joints %.3f m, arm %.3f m, shoulders %.3f m" % [sp.hip_joint_height, sp.arm_length, sp.shoulder_width])
		out["source"] = sp
	for side in out:
		var p: BodyProfile = out[side]
		if p.hip_joint_height <= 0.0 or p.arm_length <= 0.0 or p.shoulder_width <= 0.0:
			return {"error": "--use-profile: the %s body profile %s has a zero length; measure it again" % [side, p.id]}
	return out


## --fit-body: what the fit needs from the file once (docs/pipeline/fit-body.md).
func _fit_source_setup(smap: Dictionary, s_rest: Array[Transform3D], s_rw: Dictionary, s_frame: Transform3D, tp: BodyProfile, sp: BodyProfile) -> Dictionary:
	for s in PoseLib.SIDES:
		for b in ["UpperLeg", "LowerLeg", "Foot"]:
			if not smap.has(s + b) or not rig.hmap.has(s + b):
				return {"error": "--fit-body: %s is missing in one of the two skeletons" % (s + b)}
	var lift := tp.leg_length / sp.leg_length if tp.leg_length > 0.0 and sp.leg_length > 0.0 else tp.hip_joint_height / sp.hip_joint_height
	var grip := tp.hand_length / sp.hand_length if tp.hand_length > 0.0 and sp.hand_length > 0.0 else tp.arm_length / sp.arm_length
	var out := {"feet": {}, "feet_rest_y": {}, "hands": {}, "hands_rest": {}, "lift_scale": lift, "grip_scale": grip,
		"travel_scale": tp.hip_joint_height / sp.hip_joint_height,      # the same ratio the hips travel by
		"lock_feet": not _flag("no-root-motion") and not _flag("in-place")}
	for s in PoseLib.SIDES:
		out["feet"][s] = PackedVector3Array()
		out["feet_rest_y"][s] = (s_frame * s_rest[smap[s + "Foot"]].origin).y
		out["hands"][s] = []
		out["hands_rest"][s] = s_rw[s + "Hand"]
	print("fit body: foot heights scaled %.2f (leg length), grip offsets scaled %.2f (hand length)" % [lift, grip])
	return out


## --fit-body: one frame of the file: each foot's and hand's world position (hands with their world turn).
func _fit_source_frame(fit_src: Dictionary, smap: Dictionary, sg: Array[Transform3D], aw: Dictionary, s_frame: Transform3D) -> void:
	for s in PoseLib.SIDES:
		var feet: PackedVector3Array = fit_src["feet"][s]
		feet.append(s_frame * sg[smap[s + "Foot"]].origin)
		fit_src["feet"][s] = feet
		(fit_src["hands"][s] as Array).append(Transform3D(Basis(aw[s + "Hand"] as Quaternion), s_frame * sg[smap[s + "Hand"]].origin))


## --fit-body: runs tools/anim/fit_body.gd on the retargeted frames (changed in place). Returns an error or "".
func _fit_body(frames_q: Array, hips_local: Array[Vector3], fit_src: Dictionary, t_frame: Transform3D, fps: float) -> String:
	var lim := ResourceLoader.load(FIT_LIMITS, "", ResourceLoader.CACHE_MODE_IGNORE) as FitLimits
	if lim == null:
		return "--fit-body: cannot read %s" % FIT_LIMITS
	var bad := lim.validate()
	if not bad.is_empty():
		return "--fit-body: " + "; ".join(bad)
	var clear: BodyClearance = null
	if not _flag("no-clearance"):
		clear = BodyClearance.new()
		clear.exempt = BodyExempt.patterns(String(args["character"]), lim)
		clear.setup(t_root, rig)
		if not clear.exempt.is_empty():
			print("fit body: left out of the body (loose cloth): %s, %d vertices" % [", ".join(clear.exempt), clear.n_exempt_points])
	var fb := FitBody.new(rig, lim, clear, t_frame, fps, _flag("loop"))
	for line in fb.apply(frames_q, hips_local, fit_src):
		print(line)
	return ""


## --fit-body guard: the old clearance on the fitted clip, with the same loose cloth left out. It only
## turns arms on frames still inside the body, starting from the fitted pose, so the fit never leaves
## a hand deeper than a plain import would.
func _fit_guard(cid: String, clip_name: String, anim: Animation) -> void:
	var lim := ResourceLoader.load(FIT_LIMITS, "", ResourceLoader.CACHE_MODE_IGNORE) as FitLimits
	if lim == null or not lim.guard_on:
		return
	var clearance := BodyClearance.new()
	clearance.exempt = BodyExempt.patterns(cid, lim)
	clearance.setup(t_root, rig)
	if clearance.error != "":
		print("fit guard: skipped (%s)" % clearance.error)
		return
	var r := clearance.fix(anim)
	var b: Dictionary = r["before"]
	var a: Dictionary = r["after"]
	if not r["changed"]:
		print("fit guard %s: arms clear after the fit (%d frames checked)" % [clip_name, b["total"]])
		return
	print("fit guard %s: arm still inside on %d of %d frames (up to %.3f m) -> %d after (arms turned up to %.0f deg)%s" % [
		clip_name, b["frames"], b["total"], b["worst"], a["frames"], r["max_deg"],
		"" if int(a["frames"]) == 0 else "; still inside: " + String(a["where"])])
	if float(r["max_deg"]) > lim.guard_warn_turn_deg:
		print("WARNING: fit guard turned an arm %.0f deg (more than %.0f): look at the strip for a T-pose" % [r["max_deg"], lim.guard_warn_turn_deg])


## What the hand fitting needs once: the chest bone both rigs have, and the scale from the file's
## body to ours along the chest's sideways axis (x: shoulder plus arm) and its up and forward axes (arm).
func _arm_fit_setup(smap: Dictionary, tp: BodyProfile, sp: BodyProfile) -> Dictionary:
	var chest := ""
	for h in ["UpperChest", "Chest", "Spine"]:
		if smap.has(h) and rig.hmap.has(h):
			chest = h
			break
	for s in PoseLib.SIDES:
		for b in ["UpperArm", "LowerArm", "Hand"]:
			if not smap.has(s + b) or not rig.hmap.has(s + b):
				return {"error": "--use-profile: %s is missing in one of the two skeletons" % (s + b)}
	if chest == "":
		return {"error": "--use-profile: no spine or chest bone in both skeletons"}
	var arm_k := tp.arm_length / sp.arm_length
	var k := Vector3(tp.side_reach() / sp.side_reach(), arm_k, arm_k)
	print("hands placed around the %s, scaled sideways %.2f, up and forward %.2f" % [chest, k.x, k.y])
	return {"chest": chest, "k": k, "smap": smap, "moved_sum": 0.0, "moved_max": 0.0, "count": 0, "pole": {}}


## One frame: move each hand to where the file's hand is around its chest, scaled to our body, and bend
## the arm to reach it (two-bone, the elbow keeps its side). The hand keeps its turned orientation.
## lq and g_q (our local and skeleton-space rotations) are changed in place.
func _arm_fit_frame(fit: Dictionary, lq: Array[Quaternion], g_q: Array[Quaternion], sg: Array[Transform3D],
		s_frame: Transform3D, aw: Dictionary, s_rw: Dictionary, tq: Quaternion, t_rw: Dictionary, t_frame: Transform3D) -> void:
	var n := rig.n_bones
	var gt: Array[Transform3D] = []      # our pose, skeleton space (hips at rest: only offsets matter here)
	gt.resize(n)
	for i in n:
		var rl := rig.rest_local[i]
		var loc := Transform3D(Basis(lq[i]) * Basis.from_scale(rl.basis.get_scale()), rl.origin)
		gt[i] = loc if rig.parent[i] < 0 else gt[rig.parent[i]] * loc
	var chest: String = fit["chest"]
	var sw := func(h: String) -> Vector3:
		return s_frame * sg[int(fit["smap"][h])].origin
	var c_s: Vector3 = ((sw.call("LeftUpperArm") as Vector3) + (sw.call("RightUpperArm") as Vector3)) * 0.5
	var r_s: Quaternion = (aw[chest] as Quaternion) * (s_rw[chest] as Quaternion).inverse()
	var ua_l: int = rig.hmap["LeftUpperArm"]
	var ua_r: int = rig.hmap["RightUpperArm"]
	var c_t: Vector3 = t_frame * ((gt[ua_l].origin + gt[ua_r].origin) * 0.5)
	var r_t: Quaternion = (tq * g_q[rig.hmap[chest]]) * (t_rw[chest] as Quaternion).inverse()
	var k: Vector3 = fit["k"]
	var inv := t_frame.affine_inverse()
	var want := {}       # bone index -> wanted skeleton-space rotation
	for s in PoseLib.SIDES:
		var ua: int = rig.hmap[s + "UpperArm"]
		var la: int = rig.hmap[s + "LowerArm"]
		var hd: int = rig.hmap[s + "Hand"]
		var off: Vector3 = r_s.inverse() * ((sw.call(s + "Hand") as Vector3) - c_s)
		var goal: Vector3 = inv * (c_t + r_t * (off * k))
		var sp := gt[ua].origin
		var ep := gt[la].origin
		var wp := gt[hd].origin
		var l1 := (ep - sp).length()
		var l2 := (wp - ep).length()
		var to := goal - sp
		var dist := clampf(to.length(), absf(l1 - l2) + 0.001, (l1 + l2) * 0.999)
		var dir := to.normalized()
		var line := (wp - sp).normalized()
		var pole := (ep - sp) - line * line.dot(ep - sp)          # where the elbow points now
		pole -= dir * dir.dot(pole)
		if pole.length() < 0.001 * (l1 + l2):
			pole = fit["pole"].get(s, Vector3.BACK)              # a straight arm keeps the last bend side
		pole = pole.normalized()
		fit["pole"][s] = pole
		var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
		var e2 := sp + dir * a + pole * sqrt(maxf(l1 * l1 - a * a, 0.0))
		var w2 := sp + dir * dist
		var r_u := Quaternion((ep - sp).normalized(), (e2 - sp).normalized())
		var w_r := e2 + r_u * (wp - ep)
		var r_l := Quaternion((w_r - e2).normalized(), (w2 - e2).normalized())
		want[ua] = r_u * g_q[ua]
		want[la] = r_l * r_u * g_q[la]
		want[hd] = g_q[hd]
		var moved := (t_frame.basis * (w2 - wp)).length()
		fit["moved_sum"] = float(fit["moved_sum"]) + moved
		fit["moved_max"] = maxf(float(fit["moved_max"]), moved)
		fit["count"] = int(fit["count"]) + 1
	for i in n:
		var p := rig.parent[i]
		var gpq := Quaternion.IDENTITY if p < 0 else g_q[p]
		if want.has(i):
			g_q[i] = want[i]
			lq[i] = gpq.inverse() * g_q[i]
		else:
			g_q[i] = gpq * lq[i]


# ------------------------------------------------------------------ shared clips (dances from MikuMikuDance)
## A shared clip (assets/animations/shared/*.json, made by tools/anim/vmd_to_shared.py) holds, per frame,
## each humanoid bone's turn away from the source rest pose in model space, plus the hips and the two
## ankle targets measured in leg lengths. Fitting it to one character:
##   arms, spine, head, hands, fingers, feet: our bone = D * C * (our rest), like a normal import; C turns
##     our T-pose arm onto the source's A-pose arm (rest_dirs in the file), hands and fingers follow it
##   hips: our rest hips + offset * our leg length (hip joint height above the ankle)
##   legs: two-bone IK. Ankle target = our rest ankle + offset * our leg length. The knee points
##     between where the hips and the foot face. Feet never go below their rest height, toes never
##     below theirs, and if a target is out of reach the hips sink until it is reachable.

func _run_shared(cid: String, model_path: String, file: String) -> int:
	if not FileAccess.file_exists(file):
		return _fail(4, "file not found: " + file)
	var data: Variant = PoseLib.load_json(file)
	if not (data is Dictionary) or String((data as Dictionary).get("format", "")) != "shared_clip_v1":
		return _fail(4, "%s is not a shared clip (made by tools/anim/vmd_to_shared.py)" % file.get_file())
	var clip_name := _clean_name(String(args.get("name", data.get("name", _default_name(file)))).strip_edges())
	print("shared clip '%s': %d frames, %.2f s" % [data["name"], int(data["frames"]), float(data["length"])])
	var res := _fit_shared(data)
	if res.has("error"):
		return _fail(1, String(res["error"]))
	var anim: Animation = res["anim"]
	if _flag("loop") or bool(data.get("loop", false)):
		anim.loop_mode = Animation.LOOP_LINEAR
	print("fitted: %d tracks, %.2f s, %d keys per track" % [anim.get_track_count(), anim.length, res["frames"]])
	for w in res["warnings"]:
		print("note: ", w)
	return _save_clip(cid, model_path, file, clip_name, anim, &"shared clip", 0.0, anim.length)


static func _q3(v: Array) -> Quaternion:
	var x := float(v[0])
	var y := float(v[1])
	var z := float(v[2])
	return Quaternion(x, y, z, sqrt(maxf(0.0, 1.0 - x * x - y * y - z * z))).normalized()


static func _v3(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


func _fit_shared(data: Dictionary) -> Dictionary:
	var warnings: PackedStringArray = []
	var rot: Dictionary = data["rot"]
	var n_frames := int(data["frames"])
	var fps := float(data.get("fps", FPS))
	var t_frame := t_skel.global_transform          # skeleton space -> world
	var inv_frame := t_frame.affine_inverse()
	var tq := _rot(t_frame.basis)
	var tqi := tq.inverse()
	var n := rig.n_bones
	# world rest positions we need
	var wpos := func(h: String) -> Vector3: return t_frame * rig.rest_g[rig.hmap[h]].origin
	var leg := 0.0
	for s in PoseLib.SIDES:
		leg += (wpos.call(s + "UpperLeg") as Vector3).y - (wpos.call(s + "Foot") as Vector3).y
	leg *= 0.5
	if leg < 0.01:
		return {"error": "cannot work out the leg length (hips are not above the feet in the rest pose)"}
	print("leg length (hip joint above ankle) %.3f m" % leg)
	# C: our rest arm direction -> the source's rest arm direction (A-pose); hands and fingers inherit
	var c_of := {}
	var rest_dirs: Dictionary = data.get("rest_dirs", {})
	for s in PoseLib.SIDES:
		for pair in [["UpperArm", "LowerArm"], ["LowerArm", "Hand"]]:
			var h: String = s + pair[0]
			var ch: String = s + pair[1]
			if rest_dirs.has(h) and rig.hmap.has(h) and rig.hmap.has(ch):
				var d_t := ((wpos.call(ch) as Vector3) - (wpos.call(h) as Vector3)).normalized()
				c_of[h] = Quaternion(d_t, _v3(rest_dirs[h]).normalized())
		var hand_c: Quaternion = c_of.get(s + "LowerArm", Quaternion.IDENTITY)
		for h in rig.hmap:
			if String(h).begins_with(s) and (String(h).ends_with("Hand") or PoseLib._is_finger(String(h))):
				c_of[h] = hand_c
	print("rest pose: our arms turned %.0f / %.0f deg onto the dance's A-pose" % [
		rad_to_deg((c_of.get("LeftUpperArm", Quaternion.IDENTITY) as Quaternion).get_angle()),
		rad_to_deg((c_of.get("RightUpperArm", Quaternion.IDENTITY) as Quaternion).get_angle())])
	# which of our bones take which data (UpperChest follows Chest; legs are solved by IK)
	var src_of := {}
	for i in n:
		var h: String = rig.hname.get(i, "")
		if h == "" or h.ends_with("UpperLeg") or h.ends_with("LowerLeg"):
			continue
		var key := "Chest" if h == "UpperChest" else h
		if rot.has(key):
			src_of[i] = key
	var unused: PackedStringArray = []
	for key in rot:
		if not rig.hmap.has(key) and not (key == "Chest" and rig.hmap.has("UpperChest")):
			unused.append(key)
	if not unused.is_empty() and unused.size() < 12:
		warnings.append("our character lacks these bones, their motion is skipped: " + ", ".join(unused))
	elif not unused.is_empty():
		warnings.append("our character lacks %d of the dance's bones (fingers?), their motion is skipped" % unused.size())
	var fwd_sk := (tqi * Vector3(0, 0, 1)).normalized()
	var up_sk := (tqi * Vector3.UP).normalized()
	var hips_rest_w: Vector3 = wpos.call("Hips")
	var hp := rig.parent[rig.hips_idx]
	var times: Array[float] = []
	var frames_q: Array = []
	var hips_local: Array[Vector3] = []
	var lowered := 0
	var lowered_max := 0.0
	var lifted := 0
	for f in n_frames:
		times.append(float(f) / fps)
		# skeleton-space global rotation wanted for every bone with data
		var want := {}
		for i in src_of:
			var d: Quaternion = _q3(rot[src_of[i]][f])
			var h: String = rig.hname[i]
			var c: Quaternion = c_of.get(h, Quaternion.IDENTITY)
			want[i] = tqi * d * c * tq * _rot(rig.rest_g[i].basis)
		# ankle targets (world), kept on or above the floor
		var targets := {}
		for s in PoseLib.SIDES:
			var ankle0: Vector3 = wpos.call(s + "Foot")
			var t: Vector3 = ankle0 + _v3(data["foot_pos"][s][f]) * leg
			t.y = maxf(t.y, ankle0.y)
			if rig.hmap.has(s + "Toes") and rot.has(s + "Foot"):
				var toe0: Vector3 = wpos.call(s + "Toes")
				var toe: Vector3 = t + _q3(rot[s + "Foot"][f]) * (toe0 - ankle0)
				if toe.y < toe0.y:
					t.y += toe0.y - toe.y
					lifted += 1
			targets[s] = inv_frame * t
		# hips position (world), lowered if a foot target is out of reach
		var hips_w := hips_rest_w + _v3(data["hips_pos"][f]) * leg
		var q := []
		var g := []
		for attempt in 2:
			var hips_sk := inv_frame * hips_w
			var p_local := hips_sk if hp < 0 else rig.rest_g[hp].affine_inverse() * hips_sk
			q.resize(n)
			g.resize(n)
			var sink := 0.0
			for i in n:
				var p := rig.parent[i]
				var gp: Transform3D = Transform3D.IDENTITY if p < 0 else g[p]
				var origin := p_local if i == rig.hips_idx else rig.rest_local[i].origin
				var h: String = rig.hname.get(i, "")
				var lq: Quaternion
				if h.ends_with("UpperLeg"):
					var s := "Left" if h.begins_with("Left") else "Right"
					var lower: int = rig.hmap[s + "LowerLeg"]
					var foot: int = rig.hmap[s + "Foot"]
					var pole_hips: Vector3 = (gp.basis.get_rotation_quaternion() * _rot(rig.rest_g[p].basis).inverse()) * fwd_sk
					var pole_foot: Vector3 = (tqi * _q3(rot[s + "Foot"][f]) * tq) * fwd_sk if rot.has(s + "Foot") else pole_hips
					var ik := _two_bone(i, lower, foot, gp * origin, targets[s], (pole_hips + pole_foot), up_sk)
					sink = maxf(sink, ik[2])
					var up_g: Quaternion = ik[0]
					var lo_g: Quaternion = ik[1]
					q[i] = gp.basis.get_rotation_quaternion().inverse() * up_g
					g[i] = Transform3D(Basis(up_g), gp * origin)
					q[lower] = up_g.inverse() * lo_g
					continue
				if q[i] != null and (h.ends_with("LowerLeg")):
					g[i] = Transform3D(Basis(gp.basis.get_rotation_quaternion() * (q[i] as Quaternion)), gp * origin)
					continue
				if want.has(i):
					lq = gp.basis.get_rotation_quaternion().inverse() * (want[i] as Quaternion)
				else:
					lq = _rot(rig.rest_local[i].basis)
				q[i] = lq
				g[i] = Transform3D(Basis(gp.basis.get_rotation_quaternion() * lq), gp * origin)
			if sink <= 0.004 * leg / maxf(t_frame.basis.get_scale().y, 0.0001) or attempt == 1:
				break
			var drop := (t_frame.basis * Vector3(0, sink, 0)).length()
			hips_w.y -= drop
			lowered += 1
			lowered_max = maxf(lowered_max, drop)
			q = []
			g = []
		var lq_arr: Array[Quaternion] = []
		for i in n:
			lq_arr.append(q[i] as Quaternion)
		frames_q.append(lq_arr)
		var hips_sk2 := inv_frame * hips_w
		hips_local.append(hips_sk2 if hp < 0 else rig.rest_g[hp].affine_inverse() * hips_sk2)
	if lowered > 0:
		warnings.append("hips lowered on %d of %d frames (by up to %.0f cm) so the feet could reach their marks" % [lowered, n_frames, lowered_max * 100.0])
	if lifted > 0:
		warnings.append("a foot lifted on %d of %d foot-frames so its toes stay above the floor" % [lifted, n_frames * 2])
	# build the Animation
	var skel_path := PoseLib.default_skel_path(t_root, t_skel)
	var anim := Animation.new()
	anim.length = times[-1]
	anim.loop_mode = Animation.LOOP_NONE
	var tp := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(tp, "%s:%s" % [skel_path, rig.names[rig.hips_idx]])
	anim.track_set_interpolation_type(tp, Animation.INTERPOLATION_LINEAR)
	for ti in times.size():
		anim.position_track_insert_key(tp, times[ti], hips_local[ti])
	for i in n:
		var h: String = rig.hname.get(i, "")
		if not (src_of.has(i) or h.ends_with("UpperLeg") or h.ends_with("LowerLeg")):
			continue
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, "%s:%s" % [skel_path, rig.names[i]])
		anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_LINEAR)
		var prev := Quaternion.IDENTITY
		for ti in times.size():
			var qq: Quaternion = frames_q[ti][i]
			if ti > 0 and prev.dot(qq) < 0.0:
				qq = -qq
			prev = qq
			anim.rotation_track_insert_key(tr, times[ti], qq)
	return {"anim": anim, "frames": times.size(), "warnings": warnings}


## Two-bone IK in skeleton space. Returns [upper global rotation, lower global rotation, how far the
## target is out of reach (0 when reachable)]. The knee bends toward `pole` (forward).
func _two_bone(upper: int, lower: int, foot: int, hip_pos: Vector3, target: Vector3, pole_in: Vector3, up: Vector3) -> Array:
	var hip0 := rig.rest_g[upper].origin
	var knee0 := rig.rest_g[lower].origin
	var ankle0 := rig.rest_g[foot].origin
	var l1 := (knee0 - hip0).length()
	var l2 := (ankle0 - knee0).length()
	var to := target - hip_pos
	var reach := (l1 + l2) * 0.999
	var out := maxf(0.0, to.length() - reach)
	var dist := clampf(to.length(), absf(l1 - l2) + 0.001, reach)
	var dir := to.normalized()
	var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var pole := pole_in - dir * dir.dot(pole_in)
	if pole.length() < 0.2:
		pole = up - dir * dir.dot(up)
	pole = pole.normalized()
	var knee := hip_pos + dir * a + pole * h
	var ankle := hip_pos + dir * dist
	var up_g := Quaternion((knee0 - hip0).normalized(), (knee - hip_pos).normalized()) * _rot(rig.rest_g[upper].basis)
	var low_g := Quaternion((ankle0 - knee0).normalized(), (ankle - knee).normalized()) * _rot(rig.rest_g[lower].basis)
	# the out-of-reach distance as a vertical drop of the hips (roughly what fixes it)
	var sink := 0.0
	if out > 0.0:
		var horiz := to - up * to.dot(up)
		var v2 := reach * reach - horiz.length_squared()
		sink = (-to.dot(up) - sqrt(v2)) if v2 > 0.0 else out
		sink = maxf(sink, 0.0)
	return [up_g, low_g, sink]


# ------------------------------------------------------------------ saving and records

## Adds the library to the model scene (text edit) so the viewer and the game find it as "imported/<Clip>".
func _attach_to_scene(model_path: String, lib_path: String) -> String:
	var text := FileAccess.get_file_as_string(model_path)
	if text.contains("libraries/%s " % LIB_NAME):
		return "model scene already loads the library '%s'" % LIB_NAME
	var lines := text.split("\n")
	var out: PackedStringArray = []
	var last_ext := -1
	var player_at := -1
	for i in lines.size():
		if lines[i].begins_with("[ext_resource"):
			last_ext = i
		if lines[i].begins_with("[node name=\"AnimationPlayer\""):
			player_at = i
	if player_at < 0 or last_ext < 0:
		return "note: could not add the library to %s automatically (no AnimationPlayer node found). Add: libraries/imported = ExtResource(...) yourself." % model_path
	for i in lines.size():
		out.append(lines[i])
		if i == last_ext:
			out.append("[ext_resource type=\"AnimationLibrary\" path=\"%s\" id=\"9_%s\"]" % [lib_path, LIB_NAME])
		if i == player_at:
			out.append("libraries/%s = ExtResource(\"9_%s\")" % [LIB_NAME, LIB_NAME])
	var f := FileAccess.open(model_path, FileAccess.WRITE)
	if f == null:
		return "note: could not write %s" % model_path
	f.store_string("\n".join(out))
	return "added library '%s' to %s" % [LIB_NAME, model_path]


func _record(cid: String, clip_name: String, file: String, anim_name: StringName, t0: float, t1: float) -> void:
	var path := String(args.get("clips-json", "res://pipeline/%s/clips.json" % cid))
	var data := {"clips": {}}
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and parsed.has("clips"):
			data = parsed
	var src := String(args.get("source-label", file))
	var opts := {}
	for k in ["library", "loop", "no-root-motion", "in-place", "bonemap", "trim", "speed", "segments", "anim", "fingers", "source-turn-y", "fps", "no-clearance", "exclude-bones", "use-profile", "fit-body"]:
		if args.has(k):
			opts[k] = args[k]
	var tool := "import_vmd.sh" if file.get_extension().to_lower() == "json" else "import_clip.sh"
	var redo := "tools/anim/%s %s \"%s\" --name %s" % [tool, cid, src, clip_name]
	for k in opts:
		redo += " --" + k + ("" if String(opts[k]) == "1" else " " + String(opts[k]))
	data["clips"][clip_name] = {
		"library": LIB_NAME,
		"source_file": src,
		"source_animation": String(anim_name),
		"imported": Time.get_datetime_string_from_system(false, true).substr(0, 10),
		"options": opts,
		"redo": redo,
	}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		print("note: could not write ", path)
		return
	f.store_string(JSON.stringify(data, "  ") + "\n")
	print("recorded in ", path)

extends RefCounted
## Pose math for the animation kit (see docs/pipeline/authoring-animations.md).
##
## One PoseLib wraps one Skeleton3D. It knows the humanoid bone names, the rest pose, and how
## to turn a pose ("each bone rotated by X/Y/Z degrees in MODEL-SPACE axes") into the local
## rotations Godot wants. Recipes (JSON) are turned into Animation resources by build().
##
## Model-space axes: X = the character's left (+X) / right (-X), Y = up, Z = the way it faces.
## Rotation order of an [x, y, z] triple: Z first, then Y, then X (all about fixed model axes).
## The conversion (each bone, parent p): local = E_p^-1 * d * E_i, where E is the rest global
## rotation (arms tilted to the canonical rest if the rig rests differently) and d is the triple.
## Children inherit the parent's delta, so a triple on the lower arm is "extra on top of the arm".

const HandIk := preload("res://tools/anim/hand_ik.gd")
const Motion := preload("res://tools/anim/motion.gd")    # in-between movement, only for a recipe that has "motion"
const RECIPE_DIR := "res://tools/anim/recipes/"
const CHARACTER_DIR := "res://assets/characters/"
const OWN_RECIPE_DIR := "res://pipeline/%s/recipes/"
const STANCE_DIR := "res://tools/anim/stances/"
const BONEMAP_DIR := "res://tools/anim/bonemaps/"

## Hips height (skeleton units) of the rig the recipes were first authored on (Kiana).
## Position values (hips and foot offsets, in meters) are scaled by hips_height / this.
const REF_HIPS_HEIGHT := 1.1454
## The rest pose recipes are written against: arms hang this many degrees below horizontal
## (Kiana's rig rests like this; a true T-pose rig is tilted down by this much before posing).
const CANON_ARM_DROP_DEG := 37.4
## An arm already within this many degrees of the canonical rest is left alone.
const ARM_TOLERANCE_DEG := 6.0
## Finger curl at curl = 1 (degrees per segment).
const CURL_PROXIMAL := 80.0
const CURL_INTERMEDIATE := 95.0
const CURL_DISTAL := 55.0
const CURL_METACARPAL := 15.0
const THUMB_FACTOR := 0.6

## Per-key easing (the optional string at the end of a recipe key). Curve maths, not gameplay.
const EASES: PackedStringArray = ["linear", "in", "out", "inout", "snap", "over", "hold"]
const DEFAULT_EASE := "inout"
const EASE_POWER := 3.0        # how sharp "in" and "out" bend
const SNAP_POWER := 6.0        # "snap": about 80 % of the way after a quarter of the time
const OVER_BACK := 1.70158     # "over": the standard "back" constant, peaks 10 % past the target
const EASED_BAKE_FPS := 60.0
const TIME_STEP := 0.0001      # eased key times are rounded to this
const HOLD_GAP := 0.0002       # "hold": the old value is keyed this long before the jump

const SIDES := ["Left", "Right"]
const FINGERS := ["Index", "Middle", "Ring", "Little"]
## Single fingers, "R_Index_curl": 0 straight, 1 fist. A finger with no keys of its own follows R_curl / L_curl.
const CURL_FINGERS := ["Thumb", "Index", "Middle", "Ring", "Little"]
## Named hands: "R_hand_shape": [[time, "flick", ease?], ...] is short for keys on all five fingers. Values: "hands" in this file.
const SHAPE_KEY := "_hand_shape"
const HANDS_FILE := "res://tools/anim/move_limits.json"
const FINGER_SEGS := ["Proximal", "Intermediate", "Distal"]
const SIDE_BONES := ["Shoulder", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot", "Toes"]
const CENTER_BONES := ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head"]
## Bones a rig must have (UpperChest, Toes, Shoulder and fingers are optional).
const REQUIRED_CENTER := ["Hips", "Spine", "Head"]
const REQUIRED_SIDE := ["UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot"]

var sk: Skeleton3D
var n_bones := 0
var names: Array[String] = []
var parent: Array[int] = []
var rest_local: Array[Transform3D] = []
var rest_g: Array[Transform3D] = []
var eff: Array[Quaternion] = []        # E_i: rest global rotation after arm correction
var hmap: Dictionary = {}              # humanoid name -> bone index
var hname: Dictionary = {}             # bone index -> humanoid name
var hips_idx := -1
var pos_scale := 1.0
var map_name := "humanoid names"
var arm_correction_deg := {"Left": 0.0, "Right": 0.0}
var missing_optional: PackedStringArray = []
# for the hand channels (hand_ik.gd); filled by use_weapons()
var grip_offset := {}                  # side -> fist centre from the wrist, model rest axes
var blade_tip := {}                    # side -> way the held prop's long axis points, model rest axes
var warnings := {}                     # message without numbers -> "message at time"


# ------------------------------------------------------------------ static helpers

## "L_UpperArm" -> "LeftUpperArm"; names without a prefix are returned unchanged.
static func humanoid_name(key: String) -> String:
	if key.begins_with("L_"):
		return "Left" + key.substr(2)
	if key.begins_with("R_"):
		return "Right" + key.substr(2)
	return key


## Swap left and right in a channel name: "L_UpperArm" <-> "R_UpperArm".
static func mirror_key(key: String) -> String:
	if key.begins_with("L_"):
		return "R_" + key.substr(2)
	if key.begins_with("R_"):
		return "L_" + key.substr(2)
	return key


## Mirror a value left <-> right: rotation triples flip y and z, positions flip x, curl stays.
static func mirror_value(key: String, v: Vector3) -> Vector3:
	if key.ends_with("curl"):
		return v
	if key.ends_with("_pos") or key.ends_with("Pos"):
		return Vector3(-v.x, v.y, v.z)
	return Vector3(v.x, -v.y, -v.z)


static func euler_quat(v: Vector3) -> Quaternion:
	return Quaternion(Vector3(1, 0, 0), deg_to_rad(v.x)) \
		* Quaternion(Vector3(0, 1, 0), deg_to_rad(v.y)) \
		* Quaternion(Vector3(0, 0, 1), deg_to_rad(v.z))


## All channel names a recipe may use.
static func channel_names() -> PackedStringArray:
	var out: PackedStringArray = ["Hips_pos"]
	for b in CENTER_BONES:
		out.append(b)
	for s in ["L_", "R_"]:
		for b in SIDE_BONES:
			if b == "UpperLeg" or b == "LowerLeg":
				continue
			out.append(s + b)
		out.append(s + "curl")
		out.append(s + "FootPos")
	return out


## The single-finger channels. Not in channel_names(): a finger without keys has no channel, it follows its hand.
static func finger_channels() -> PackedStringArray:
	var out := PackedStringArray()
	for s in ["L_", "R_"]:
		for f in CURL_FINGERS:
			out.append(s + f + "_curl")
	return out


static func is_scalar_channel(ch: String) -> bool:
	return ch.ends_with("curl")


static func load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var txt := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	if parsed == null:
		printerr("pose_lib: cannot parse JSON ", path)
	return parsed


## Default pose: every channel at zero (except nothing special), as a Dictionary name -> Vector3.
static func zero_pose() -> Dictionary:
	var p := {}
	for ch in channel_names():
		p[ch] = Vector3.ZERO
	return p


## Load a stance JSON and return it as a full pose Dictionary (channel -> Vector3).
static func load_stance(stance_name: String) -> Dictionary:
	var p := zero_pose()
	if stance_name == "" or stance_name == "none":
		return p
	var data: Variant = load_json(STANCE_DIR + stance_name + ".json")
	if data == null:
		printerr("pose_lib: stance '%s' not found in %s" % [stance_name, STANCE_DIR])
		return {}
	for ch in data["pose"]:
		p[ch] = to_vec(data["pose"][ch])
	return p


static func to_vec(x: Variant) -> Vector3:
	if x is Array:
		var a: Array = x
		if a.size() == 3:
			return Vector3(a[0], a[1], a[2])
		if a.size() == 1:
			return Vector3(a[0], 0, 0)
	return Vector3(float(x), 0, 0)


# ------------------------------------------------------------------ rig setup

## Returns "" on success or a clear error message.
func setup(skeleton: Skeleton3D, bonemap_path: String = "") -> String:
	sk = skeleton
	n_bones = sk.get_bone_count()
	names.clear()
	parent.clear()
	rest_local.clear()
	rest_g.clear()
	for i in n_bones:
		names.append(sk.get_bone_name(i))
		parent.append(sk.get_bone_parent(i))
		rest_local.append(sk.get_bone_rest(i))
	for i in n_bones:
		var g := rest_local[i]
		if parent[i] >= 0:
			g = rest_g[parent[i]] * rest_local[i]
		rest_g.append(g)
	var err := _build_map(bonemap_path)
	if err != "":
		return err
	hips_idx = hmap["Hips"]
	var hips_h := rest_g[hips_idx].origin.y
	pos_scale = hips_h / REF_HIPS_HEIGHT if hips_h > 0.01 else 1.0
	_compute_eff()
	return ""


func _build_map(bonemap_path: String) -> String:
	hmap.clear()
	hname.clear()
	var all := PackedStringArray()
	for b in CENTER_BONES:
		all.append(b)
	for s in SIDES:
		for b in SIDE_BONES:
			all.append(s + b)
		for f in FINGERS:
			for seg in FINGER_SEGS:
				all.append(s + f + seg)
		for seg in ["Metacarpal", "Proximal", "Distal"]:
			all.append(s + "Thumb" + seg)
	var table := {}   # humanoid -> actual bone name
	if bonemap_path == "" and sk.find_bone("Hips") >= 0:
		for h in all:
			table[h] = h
	else:
		var path := bonemap_path
		if path == "":
			path = _detect_bonemap()
		if path == "":
			return "no humanoid 'Hips' bone and no bone map in %s matches this skeleton (bones start with: %s). Add a bone map JSON there (see ue_mannequin.json) or pass --bonemap." % [
				BONEMAP_DIR, ", ".join(names.slice(0, 4))]
		var data: Variant = load_json(path)
		if data == null:
			return "cannot read bone map %s" % path
		table = data["map"]
		map_name = String(data.get("name", path))
	for h in all:
		var bn: String = table.get(h, "")
		var idx := sk.find_bone(bn) if bn != "" else -1
		if idx >= 0:
			hmap[h] = idx
			hname[idx] = h
	var missing := PackedStringArray()
	for b in REQUIRED_CENTER:
		if not hmap.has(b):
			missing.append(b)
	for s in SIDES:
		for b in REQUIRED_SIDE:
			if not hmap.has(s + b):
				missing.append(s + b)
	if not missing.is_empty():
		return "skeleton '%s' lacks required humanoid bones: %s (bone map: %s)" % [sk.name, ", ".join(missing), map_name]
	for h in ["UpperChest", "Chest", "Neck", "LeftShoulder", "RightShoulder", "LeftToes", "RightToes"]:
		if not hmap.has(h):
			missing_optional.append(h)
	return ""


func _detect_bonemap() -> String:
	var d := DirAccess.open(BONEMAP_DIR)
	if d == null:
		return ""
	for f in d.get_files():
		if not f.ends_with(".json"):
			continue
		var data: Variant = load_json(BONEMAP_DIR + f)
		if data != null and sk.find_bone(String(data.get("detect", ""))) >= 0:
			return BONEMAP_DIR + f
	return ""


## Rigs whose arms rest differently from the canonical rest (CANON_ARM_DROP_DEG below
## horizontal; e.g. a flat T-pose) get their arms tilted to it first, so recipes behave the
## same on every rig. The correction is inherited by everything below the upper arm.
func _compute_eff() -> void:
	eff.clear()
	var corr: Array[Quaternion] = []
	for i in n_bones:
		corr.append(Quaternion.IDENTITY)
	for s in SIDES:
		var up: int = hmap[s + "UpperArm"]
		var lo: int = hmap[s + "LowerArm"]
		var dir := (rest_g[lo].origin - rest_g[up].origin).normalized()
		var drop := deg_to_rad(CANON_ARM_DROP_DEG)
		var target := Vector3(cos(drop), -sin(drop), 0) if s == "Left" else Vector3(-cos(drop), -sin(drop), 0)
		var ang := rad_to_deg(dir.angle_to(target))
		arm_correction_deg[s] = ang
		if ang > ARM_TOLERANCE_DEG:
			var c := Quaternion(dir, target)
			for i in n_bones:
				if _is_descendant(i, up):
					corr[i] = c
	for i in n_bones:
		eff.append(corr[i] * rest_g[i].basis.get_rotation_quaternion())


func _is_descendant(i: int, anc: int) -> bool:
	var p := i
	while p >= 0:
		if p == anc:
			return true
		p = parent[p]
	return false


## cfg: the character's weapons.json (weapon_tracks.gd config_for), {} for none. The first weapon's
## hand placement says where the fist holds and which way the blade points.
func use_weapons(cfg: Dictionary) -> void:
	grip_offset.clear()
	blade_tip.clear()
	if cfg.is_empty():
		return
	var first: Dictionary = cfg["weapons"].values()[0]["at"]
	for s in SIDES:
		var place: String = s.to_lower() + "_hand"
		if first.has(place):
			grip_offset[s] = to_vec(first[place]["pos"])
			blade_tip[s] = to_vec(first[place]["tip"])


func warn(message: String, t: float) -> void:
	var id := message.rstrip("0123456789. m").split(" by ")[0]
	if not warnings.has(id):
		warnings[id] = "%s (first at %.2fs)" % [message, t]


# ------------------------------------------------------------------ solving one pose

## pose: Dictionary channel -> Vector3 (see channel_names()). Returns
## {"q": Array[Quaternion] local rotation per bone, "hips": Vector3 local hips position,
##  "g": Array[Transform3D] global transforms in skeleton space}.
func solve(pose: Dictionary) -> Dictionary:
	var q: Array[Quaternion] = []
	q.resize(n_bones)
	var g: Array[Transform3D] = []
	g.resize(n_bones)
	var ik_done := {}
	var hp_parent := parent[hips_idx]
	var hp_basis := Basis.IDENTITY if hp_parent < 0 else rest_g[hp_parent].basis
	var hips_pos: Vector3 = rest_local[hips_idx].origin + hp_basis.inverse() * ((pose["Hips_pos"] as Vector3) * pos_scale)
	for i in n_bones:
		var p := parent[i]
		var gp := Transform3D.IDENTITY if p < 0 else g[p]
		var origin := rest_local[i].origin
		if i == hips_idx:
			origin = hips_pos
		var h: String = hname.get(i, "")
		var lq: Quaternion
		if h.ends_with("UpperLeg"):
			var side := "L_" if h.begins_with("Left") else "R_"
			var lower: int = hmap[h.replace("Upper", "Lower")]
			var foot: int = hmap[h.replace("UpperLeg", "Foot")]
			var res := _leg_ik(i, lower, foot, gp, (pose[side + "FootPos"] as Vector3) * pos_scale)
			q[i] = res[0]
			q[lower] = res[1]
			ik_done[lower] = true
			g[i] = Transform3D(Basis(gp.basis.get_rotation_quaternion() * q[i]), gp * origin)
			continue
		if ik_done.has(i):
			g[i] = Transform3D(Basis(gp.basis.get_rotation_quaternion() * q[i]), gp * origin)
			continue
		if h.ends_with("Foot"):
			var side2 := "L_" if h.begins_with("Left") else "R_"
			var want := euler_quat(pose[side2 + "Foot"] as Vector3) * rest_g[i].basis.get_rotation_quaternion()
			lq = gp.basis.get_rotation_quaternion().inverse() * want
		elif _is_finger(h):
			var left := h.begins_with("Left")
			var side3 := "L_" if left else "R_"
			var curl: float = (pose.get(_finger_channel(h, side3), pose[side3 + "curl"]) as Vector3).x
			lq = rest_local[i].basis.get_rotation_quaternion() * _finger_curl(i, h, curl, left)
		else:
			var d := Quaternion.IDENTITY
			var key := _channel_for(h)
			if key != "" and pose.has(key):
				d = euler_quat(pose[key] as Vector3)
			var ep := Quaternion.IDENTITY if p < 0 else eff[p]
			lq = ep.inverse() * d * eff[i]
		q[i] = lq
		g[i] = Transform3D(Basis(gp.basis.get_rotation_quaternion() * lq), gp * origin)
	return {"q": q, "hips": hips_pos, "g": g}


func _globals(q: Array[Quaternion], hips_pos: Vector3) -> Array[Transform3D]:
	var g: Array[Transform3D] = []
	g.resize(n_bones)
	for i in n_bones:
		var gp := Transform3D.IDENTITY if parent[i] < 0 else g[parent[i]]
		var origin := hips_pos if i == hips_idx else rest_local[i].origin
		g[i] = Transform3D(Basis(gp.basis.get_rotation_quaternion() * q[i]), gp * origin)
	return g


static func _is_finger(h: String) -> bool:
	return h.contains("Index") or h.contains("Middle") or h.contains("Ring") \
		or h.contains("Little") or h.contains("Thumb")


## Humanoid bone name -> recipe channel name ("LeftUpperArm" -> "L_UpperArm").
static func _channel_for(h: String) -> String:
	if h.begins_with("Left"):
		return "L_" + h.substr(4)
	if h.begins_with("Right"):
		return "R_" + h.substr(5)
	return h


static func _finger_channel(h: String, side: String) -> String:
	for f: String in CURL_FINGERS:
		if h.contains(f):
			return side + f + "_curl"
	return side + "curl"


## The recipe with every "R_hand_shape" / "L_hand_shape" written out as five finger channels.
## A finger that also has keys of its own keeps those. Problems go into `bad`.
static func expand_hands(r: Dictionary, bad: PackedStringArray) -> Dictionary:
	var keys: Dictionary = r.get("keys", {})
	if not keys.has("R" + SHAPE_KEY) and not keys.has("L" + SHAPE_KEY):
		return r
	var hands: Dictionary = (load_json(HANDS_FILE) as Dictionary)["hands"]
	var out := r.duplicate(true)
	for side in ["R", "L"]:
		if not keys.has(side + SHAPE_KEY):
			continue
		out["keys"].erase(side + SHAPE_KEY)
		for f: String in CURL_FINGERS:
			var ch := "%s_%s_curl" % [side, f]
			if keys.has(ch):
				continue
			var lst: Array = []
			for k in keys[side + SHAPE_KEY]:
				if not (k is Array) or k.size() < 2 or not (hands.get(k[1]) is Dictionary):
					bad.append("%s.%s%s: write [time, hand, ease?]; hands: %s" % [r.get("name", "?"), side, SHAPE_KEY,
						", ".join(hands.keys().filter(func(h: String) -> bool: return hands[h] is Dictionary))])
					return out
				lst.append([k[0], float(hands[k[1]][f])] + (k as Array).slice(2))
			out["keys"][ch] = lst
	return out


func _finger_curl(i: int, h: String, c: float, left: bool) -> Quaternion:
	var amount := 0.0
	if h.ends_with("Proximal"):
		amount = CURL_PROXIMAL
	elif h.ends_with("Intermediate"):
		amount = CURL_INTERMEDIATE
	elif h.ends_with("Distal"):
		amount = CURL_DISTAL
	elif h.ends_with("Metacarpal"):
		amount = CURL_METACARPAL
	if h.contains("Thumb"):
		amount *= THUMB_FACTOR
	var model_axis := Vector3(0, 0, -1) if left else Vector3(0, 0, 1)
	var axis_local := Basis(eff[i]).inverse() * model_axis
	return Quaternion(axis_local.normalized(), deg_to_rad(amount * c))


## Two-bone leg IK: the ankle goes to (rest ankle + foot_off), the knee bends toward +Z.
func _leg_ik(upper: int, lower: int, foot: int, parent_g: Transform3D, foot_off: Vector3) -> Array:
	var hip_pos := parent_g * rest_local[upper].origin
	var knee0 := rest_g[lower].origin
	var ankle0 := rest_g[foot].origin
	var hip0 := rest_g[upper].origin
	var l1 := (knee0 - hip0).length()
	var l2 := (ankle0 - knee0).length()
	var target := ankle0 + foot_off
	var to := target - hip_pos
	var dist := minf(to.length(), (l1 + l2) * 0.9995)
	var dir := to.normalized()
	var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	# the knee bumps toward the hips' own forward direction (so a leaning or falling body keeps natural knees)
	var fwd: Vector3 = (parent_g.basis * rest_g[parent[upper]].basis.inverse()) * Vector3(0, 0, 1)
	var pole := fwd - dir * dir.dot(fwd)
	if pole.length() < 0.25:
		pole = Vector3(0, 1, 0) - dir * dir.dot(Vector3(0, 1, 0))
	pole = pole.normalized()
	var knee := hip_pos + dir * a + pole * h
	var ankle := hip_pos + dir * dist
	var up_g := Quaternion((knee0 - hip0).normalized(), (knee - hip_pos).normalized()) * rest_g[upper].basis.get_rotation_quaternion()
	var low_g := Quaternion((ankle0 - knee0).normalized(), (ankle - knee).normalized()) * rest_g[lower].basis.get_rotation_quaternion()
	var hq := parent_g.basis.get_rotation_quaternion()
	return [hq.inverse() * up_g, up_g.inverse() * low_g]


# ------------------------------------------------------------------ recipes

## Load every recipe in RECIPE_DIR, then the model's own ones: name -> Dictionary.
## A model in res://assets/characters/<id>/ also gets res://pipeline/<id>/recipes/*.json; on a
## same name the character's recipe wins.
static func load_all_recipes(model_path: String = "") -> Dictionary:
	var out := {}
	var dirs: Array[String] = [RECIPE_DIR]
	var parts := model_path.trim_prefix(CHARACTER_DIR).split("/")
	if model_path.begins_with(CHARACTER_DIR) and parts.size() > 1:
		dirs.append(OWN_RECIPE_DIR % parts[0])
	for dir in dirs:
		var d := DirAccess.open(dir)
		if d == null:
			continue
		for f in d.get_files():
			if f.ends_with(".json") and not f.ends_with(".move.json"):  # .move.json joins clips (move.sh)
				var r: Variant = load_json(dir + f)
				if r != null:
					out[String(r.get("name", f.get_basename()))] = r
	return out


## Checks a recipe's shape. Returns an Array of problem strings (empty = fine).
static func validate_recipe(r: Dictionary) -> PackedStringArray:
	var bad := PackedStringArray()
	r = expand_hands(r, bad)
	if not bad.is_empty():
		return bad
	var nm := String(r.get("name", "?"))
	if not r.has("length") or float(r["length"]) <= 0.0:
		bad.append("%s: 'length' (seconds, > 0) is required" % nm)
		return bad
	var length := float(r["length"])
	var known := channel_names() + finger_channels()
	var keys: Dictionary = r.get("keys", {})
	var words := _words(r)
	var on_time := Motion.on_time_problem(Motion.of_recipe(r))
	if on_time != "":
		bad.append("%s: %s" % [nm, on_time])
	bad.append_array(HandIk.validate(r, EASES))
	for ch in keys:
		if HandIk.is_channel(ch):
			continue
		if not known.has(ch):
			bad.append("%s: unknown channel '%s' (valid: %s)" % [nm, ch, ", ".join(known + HandIk.CHANNELS)])
			continue
		var want := 2 if is_scalar_channel(ch) else 4
		var last_t := -1.0
		for k in keys[ch]:
			if not (k is Array) or (k.size() != want and not (k.size() == want + 1 and k[want] is String)):
				bad.append("%s.%s: each key needs %d numbers (time%s), plus an optional ease name" % [nm, ch, want, "" if want == 2 else ", x, y, z"])
				break
			if k.size() > want and not words.has(k[want]):
				bad.append("%s.%s: unknown ease '%s' (valid: %s)" % [nm, ch, k[want], ", ".join(words)])
				break
			var t := float(k[0])
			if t < 0.0 or t > length + 0.0001 or t <= last_t:
				bad.append("%s.%s: key times must rise and stay within 0..length (got %s)" % [nm, ch, str(t)])
				break
			last_t = t
	return bad


## Recipe -> full Animation for this rig. Returns {"anim": Animation, "error": String}.
## skel_path: the node path prefix of the skeleton as seen from the AnimationPlayer's root.
func build(r: Dictionary, skel_path: String, mirror: bool = false) -> Dictionary:
	var problems := validate_recipe(r)
	if not problems.is_empty():
		return {"error": "\n".join(problems)}
	r = expand_hands(r, problems)
	var base := load_stance(String(r.get("base", "stance_relaxed")))
	if base.is_empty():
		return {"error": "%s: stance '%s' not found" % [r.get("name", "?"), r.get("base", "")]}
	var length := float(r["length"])
	var loop := bool(r.get("loop", false))
	var hold := bool(r.get("hold_end", false))
	var interp := String(r.get("interp", "cubic"))
	var do_mirror := mirror != bool(r.get("mirror", false))
	var keys: Dictionary = r.get("keys", {})
	for ch: String in keys:    # a single finger starts and ends like the rest of its hand
		if ch.ends_with("_curl") and not base.has(ch) and base.has(ch.left(2) + "curl"):
			base[ch] = base[ch.left(2) + "curl"]
	var motion := Motion.of_recipe(r)    # empty unless the recipe asks for it ("motion"): then nothing below changes
	if _has_eases(keys) or not motion.is_empty():
		interp = "eased"
	var eased := interp == "eased"
	# per channel: sorted key list [[t, Vector3, ease (optional)]], with implicit base keys at both ends
	var chans := {}
	var times := {0.0: true, length: true}
	for ch in base:
		var base_v: Vector3 = base[ch]
		var lst: Array = []
		for k in keys.get(ch, []):
			var a: Array = k
			var v := Vector3(a[1], 0, 0) if is_scalar_channel(ch) else Vector3(a[1], a[2], a[3])
			var t := snappedf(float(a[0]), TIME_STEP) if eased else float(a[0])
			var want := 2 if is_scalar_channel(ch) else 4
			lst.append([t, v, String(a[want])] if a.size() > want else [t, v])
			times[t] = true
		if lst.is_empty():
			lst.append([0.0, base_v])
		if lst[0][0] > 0.0:
			lst.push_front([0.0, base_v])
		if lst[-1][0] < length - 0.00001:
			lst.append([length, lst[-1][1] if hold else base_v])
		chans[ch] = lst
	if do_mirror:
		var m := {}
		for ch in chans:
			var lst2: Array = []
			for kv in chans[ch]:
				var mirrored: Array = (kv as Array).duplicate()
				mirrored[1] = mirror_value(ch, kv[1])
				lst2.append(mirrored)
			m[mirror_key(ch)] = lst2
		chans = m
	var hand_chans := HandIk.channels(r, EASES, do_mirror)
	var hints := HandIk.elbows(r, do_mirror)
	for ch in hand_chans:
		for kv in hand_chans[ch]:
			times[snappedf(kv[0], TIME_STEP) if eased else float(kv[0])] = true
	warnings.clear()
	var tlist: Array = times.keys()
	tlist.sort()
	if interp == "smooth":
		var dense := {}
		for t in tlist:
			dense[t] = true
		var steps: Array = tlist.duplicate()
		for i in steps.size() - 1:
			var span: float = steps[i + 1] - steps[i]
			var n := maxi(int(ceil(span * 30.0)), 1)
			for j in range(1, n):
				dense[snappedf(steps[i] + span * j / n, 0.0001)] = true
		tlist = dense.keys()
		tlist.sort()
	elif eased:
		tlist = _eased_times(chans, tlist, length)
	# arcs and IK only exist at baked times: with hand channels, bake at 60 fps with straight lines
	if not hand_chans.is_empty() and not eased:
		var both := chans.duplicate()
		both.merge(hand_chans)
		tlist = _eased_times(both, tlist, length)
	elif eased and not hand_chans.is_empty():
		for ch in hand_chans:
			for kv in hand_chans[ch]:
				if kv[2] == "hold" and kv[0] > 0.0:
					tlist.append(snappedf(kv[0] - HOLD_GAP, TIME_STEP))
		var unique := {}
		for t in tlist:
			unique[t] = true
		tlist = unique.keys()
		tlist.sort()
	var solved: Array = []
	for t in tlist:
		var pose := {}
		for ch: String in chans:
			if motion.is_empty():
				pose[ch] = eval_channel(chans[ch], t, interp)
			else:    # each part of the body a little behind or ahead of the typed times, and the feel of each change
				pose[ch] = Motion.eval(chans[ch], t - Motion.delay(motion, ch, t, length), motion, ease_amount, Motion.is_turn(ch))
		solved.append(solve(pose))
	if not motion.is_empty() and bool(motion.get("hand_curves", true)):
		for s: String in SIDES:    # an arm typed as angles: its wrist goes along a curve through its key places
			if not (hand_chans.has(s.left(1) + "_HandPos") or hand_chans.has(s.left(1) + "_Blade")):
				Motion.hand_on_curve(self, solved, tlist, chans, s, motion, length, ease_amount)
	if not hand_chans.is_empty():
		HandIk.apply(self, solved, tlist, hand_chans, hints, interp, ease_amount)
	var track_interp := interp if hand_chans.is_empty() else "eased"
	var sides: Array = []
	for s in ["Left", "Right"]:
		if hand_chans.has(s.left(1) + "_HandPos") or hand_chans.has(s.left(1) + "_Blade"):
			sides.append(s)
	return {"anim": _to_animation(tlist, solved, length, loop, track_interp, skel_path),
		"warnings": warnings.values(), "hand_sides": sides}


## The words a key of this recipe may carry: the ease names, and the feel words when it asks for motion.
static func _words(r: Dictionary) -> PackedStringArray:
	var words := EASES.duplicate()
	if not Motion.of_recipe(r).is_empty():
		for w in Motion.feel_words():
			if not words.has(w):
				words.append(w)
	return words


static func _has_eases(keys: Dictionary) -> bool:
	if HandIk.has_eases(keys):
		return true
	for ch in keys:
		if HandIk.is_channel(ch):
			continue
		var want := 2 if is_scalar_channel(ch) else 4
		for k in keys[ch]:
			if (k as Array).size() > want:
				return true
	return false


## Bake times of an eased clip: the key times, a 60 fps grid, and the frame before each "hold" jump.
static func _eased_times(chans: Dictionary, key_times: Array, length: float) -> Array:
	var out := {}
	for t in key_times:
		out[t] = true
	for ch in chans:
		for kv in chans[ch]:
			if kv.size() > 2 and kv[2] == "hold" and kv[0] > 0.0:
				out[snappedf(kv[0] - HOLD_GAP, TIME_STEP)] = true
	var fixed: Array = out.keys()
	for i in range(1, int(ceil(length * EASED_BAKE_FPS))):
		var t := snappedf(i / EASED_BAKE_FPS, TIME_STEP)
		# a grid point right beside a key would only make two keys at nearly the same time
		if t < length and not fixed.any(func(f: float) -> bool: return absf(f - t) <= HOLD_GAP + TIME_STEP):
			out[t] = true
	var list: Array = out.keys()
	list.sort()
	return list


## How far along the move (0 = previous key, 1 = this key) at fraction u of the segment's time.
static func ease_amount(ease_name: String, u: float) -> float:
	match ease_name:
		"linear":
			return u
		"in":
			return pow(u, EASE_POWER)
		"out":
			return 1.0 - pow(1.0 - u, EASE_POWER)
		"snap":
			return 1.0 - pow(1.0 - u, SNAP_POWER)
		"over":
			var v := u - 1.0
			return 1.0 + (OVER_BACK + 1.0) * v * v * v + OVER_BACK * v * v
		"hold":
			return 0.0 if u < 1.0 else 1.0
	return u * u * (3.0 - 2.0 * u)   # inout


## Value of one channel at time t. keys: sorted [[t, Vector3, ease (optional)]] covering 0..length.
static func eval_channel(keys: Array, t: float, interp: String) -> Vector3:
	var n := keys.size()
	if n == 1 or t <= keys[0][0]:
		return keys[0][1]
	if t >= keys[n - 1][0]:
		return keys[n - 1][1]
	var i := 0
	while i < n - 2 and t >= keys[i + 1][0]:
		i += 1
	var t0: float = keys[i][0]
	var t1: float = keys[i + 1][0]
	var p0: Vector3 = keys[i][1]
	var p1: Vector3 = keys[i + 1][1]
	var u := (t - t0) / (t1 - t0)
	if interp == "eased":
		var next: Array = keys[i + 1]
		return p0 + (p1 - p0) * ease_amount(next[2] if next.size() > 2 else DEFAULT_EASE, u)
	if interp == "linear":
		return p0.lerp(p1, u)
	if interp == "smooth":
		return p0.lerp(p1, u * u * (3.0 - 2.0 * u))
	# cubic: cardinal spline with tangents from neighbouring keys (non-uniform times)
	var m0 := Vector3.ZERO
	var m1 := Vector3.ZERO
	if i > 0:
		m0 = (p1 - keys[i - 1][1]) / (t1 - float(keys[i - 1][0]))
	if i + 2 < n:
		m1 = (keys[i + 2][1] - p0) / (float(keys[i + 2][0]) - t0)
	var dt := t1 - t0
	var u2 := u * u
	var u3 := u2 * u
	return p0 * (2.0 * u3 - 3.0 * u2 + 1.0) + m0 * dt * (u3 - 2.0 * u2 + u) \
		+ p1 * (-2.0 * u3 + 3.0 * u2) + m1 * dt * (u3 - u2)


func _to_animation(tlist: Array, solved: Array, length: float, loop: bool, interp: String, skel_path: String) -> Animation:
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var itype := Animation.INTERPOLATION_CUBIC if interp == "cubic" else Animation.INTERPOLATION_LINEAR
	var tp := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(tp, "%s:%s" % [skel_path, names[hips_idx]])
	anim.track_set_interpolation_type(tp, itype)
	anim.track_set_interpolation_loop_wrap(tp, loop)
	for ki in tlist.size():
		anim.position_track_insert_key(tp, tlist[ki], solved[ki]["hips"])
	for i in n_bones:
		if not hname.has(i):
			continue
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, "%s:%s" % [skel_path, names[i]])
		anim.track_set_interpolation_type(tr, itype)
		anim.track_set_interpolation_loop_wrap(tr, loop)
		var prev := Quaternion.IDENTITY
		for ki in tlist.size():
			var qq: Quaternion = solved[ki]["q"][i]
			if ki > 0 and prev.dot(qq) < 0.0:
				qq = -qq
			prev = qq
			anim.rotation_track_insert_key(tr, tlist[ki], qq)
	return anim


# ------------------------------------------------------------------ finding things in a scene

static func find_skeleton(root: Node) -> Skeleton3D:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Skeleton3D:
			return n
		for c in n.get_children():
			stack.append(c)
	return null


## The path to put in front of ":Bone" in track paths: "%Name" if the skeleton has a unique
## name (works with the AnimationPlayer sitting next to the glb), else the path from model_root.
static func default_skel_path(model_root: Node, skeleton: Skeleton3D) -> String:
	if skeleton.unique_name_in_owner:
		return "%" + String(skeleton.name)
	return String(model_root.get_path_to(skeleton))


## The node that track paths of anim resolve against (an ancestor of the skeleton, or the model
## root). Returns null if no ancestor works.
static func player_root_for(model_root: Node, skeleton: Skeleton3D, anim: Animation) -> Node:
	if anim.get_track_count() == 0:
		return model_root
	var tpath := anim.track_get_path(0)
	var node_part := NodePath(tpath.get_concatenated_names())
	var cand: Node = skeleton
	while cand != null:
		if cand.get_node_or_null(node_part) == skeleton:
			return cand
		if cand == model_root:
			break
		cand = cand.get_parent()
	return null

extends SceneTree
## Builds Kiana's hand-authored clips and saves ONE AnimationLibrary:
##   res://assets/characters/kiana_rigged_custom_anims.res   (git-ignored, Kiana-only)
## Run: tools/godot.sh headless --script res://tools/build_kiana_animations.gd
##
## HOW POSES ARE WRITTEN
## A pose is a Dictionary of overrides on top of BASE (the relaxed stance, arms down).
##  - Bone rotations are strings like "z-64 x-4": steps applied left to right, each a
##    rotation in MODEL-SPACE axes (X = her left-right, Y = up, Z = the way she faces),
##    in degrees. A child bone inherits its parent's rotation, so a string is "extra on
##    top of the parent". Keys are "Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
##    and sided ones "L_Shoulder", "L_UpperArm", "L_LowerArm", "L_Hand", "L_Toes", ...
##    (R_ = right). M("...") mirrors a string left <-> right.
##  - "L_Foot"/"R_Foot": the foot's ABSOLUTE rotation in model space (not inherited).
##  - "hips_pos": Vector3 meters, hips offset from rest. Legs are solved with a 2-bone IK so
##    feet stay where "L_foot_pos"/"R_foot_pos" (ankle offset from rest, meters) say.
##  - "L_curl"/"R_curl": 0 open hand .. 1 tight fist.
## A clip is an Array of [time, overrides]. Every key is BASE.merged(overrides).
## Rotations in the file are absolute local rotations (what Godot expects):
##   local = parent_rest_global^-1 * d * parent_rest_global * rest_local

const OUT := "res://assets/characters/kiana_rigged_custom_anims.res"
const MODEL := "res://assets/characters/kiana_model.tscn"
const SKEL_PATH := "%GeneralSkeleton"

var sk: Skeleton3D
var n_bones := 0
var rest_local: Array[Transform3D] = []
var rest_g: Array[Transform3D] = []
var parent: Array[int] = []
var names: Array[String] = []
var base: Dictionary = {}


static func V(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


## Mirror a rotation string left <-> right (rotations about Y and Z flip sign).
static func M(s: String) -> String:
	var out: PackedStringArray = []
	for tok in s.split(" ", false):
		var ax := tok.substr(0, 1).to_lower()
		var v := tok.substr(1).to_float()
		if ax != "x":
			v = -v
		out.append("%s%s" % [ax, _fmt(v)])
	return " ".join(out)


static func _fmt(v: float) -> String:
	return "%.2f" % v


func _initialize() -> void:
	var model: Node = load(MODEL).instantiate()
	sk = model.find_child("GeneralSkeleton", true, false)
	if sk == null:
		printerr("no GeneralSkeleton")
		quit(1)
		return
	n_bones = sk.get_bone_count()
	for i in n_bones:
		names.append(sk.get_bone_name(i))
		parent.append(sk.get_bone_parent(i))
		rest_local.append(sk.get_bone_rest(i))
	for i in n_bones:
		var g := rest_local[i]
		if parent[i] >= 0:
			g = rest_g[parent[i]] * rest_local[i]
		rest_g.append(g)
	base = make_base()

	var lib := AnimationLibrary.new()
	var clips := {
		"Kiana_Idle": clip_idle(),
		"Kiana_Hit": clip_hit(),
		"Kiana_Defeat": clip_defeat(),
		"Kiana_Slash": clip_slash(),
		"Kiana_Shoot": clip_shoot(),
		"Kiana_Heavy_Slash": clip_heavy_slash(),
		"Kiana_Heavy_Headshot": clip_headshot(),
	}
	for cname in clips:
		var c: Dictionary = clips[cname]
		var anim := build_animation(c)
		lib.add_animation(cname, anim)
		print("built ", cname, " len=", anim.length, " tracks=", anim.get_track_count())
	var err := ResourceSaver.save(lib, OUT)
	print("saved ", OUT, " err=", err)
	model.free()
	quit(0 if err == OK else 1)


# ------------------------------------------------------------------ poses

func make_base() -> Dictionary:
	var b := {
		"hips_pos": V(0, -0.012, 0),
		"Hips": "",
		"Spine": "x2", "Chest": "x1", "UpperChest": "",
		"Neck": "x-2", "Head": "x-1",
		"L_Shoulder": "z-5", "R_Shoulder": M("z-5"),
		"L_UpperArm": "z-54 x-4", "R_UpperArm": M("z-54 x-4"),
		"L_LowerArm": "x-16", "R_LowerArm": M("x-16"),
		"L_Hand": "", "R_Hand": "",
		"L_curl": 0.25, "R_curl": 0.25,
		"L_foot_pos": V(0, 0, 0), "R_foot_pos": V(0, 0, 0),
		"L_Foot": "", "R_Foot": "",
		"L_Toes": "", "R_Toes": "",
	}
	return b


## Idle: built from sine waves with the loop length as period, so it always closes.
func clip_idle() -> Dictionary:
	var T := 3.6
	var keys: Array = []
	var steps := 12
	for k in steps + 1:
		var t := T * float(k) / steps
		var ph := TAU * t / T
		var br := 0.5 - 0.5 * cos(ph)          # breath 0 (out) .. 1 (in), peak at T/2
		var sw := sin(ph)                      # slow sway
		var hd := sin(ph - 0.9)                # head lags the body
		var o := {
			"hips_pos": V(-0.034 + 0.004 * sw, -0.014 - 0.004 * br, 0.0),
			"Hips": "z%s y%s" % [_fmt(-3.5 + 0.7 * sw), _fmt(3.0 - 0.8 * sw)],
			"Spine": "z%s y%s x%s" % [_fmt(2.5 - 0.5 * sw), _fmt(-1.5), _fmt(2.0 - 1.0 * br)],
			"Chest": "z%s x%s" % [_fmt(1.5), _fmt(1.0 - 2.5 * br)],
			"UpperChest": "x%s" % _fmt(-1.5 * br),
			"Neck": "x-2 z%s" % _fmt(-1.0 + 0.5 * hd),
			"Head": "x%s z%s y%s" % [_fmt(-1.0 + 0.8 * br), _fmt(-1.0 + 0.6 * hd), _fmt(-3.0 + 1.5 * hd)],
			"L_Shoulder": "z%s" % _fmt(-6.0 + 1.2 * br),
			"R_Shoulder": "z%s" % _fmt(6.0 - 1.2 * br),
			"L_UpperArm": "z%s x%s" % [_fmt(-54.0 - 1.0 * sw + 0.8 * br), _fmt(-5.0 + 1.0 * sw)],
			"L_LowerArm": "x%s" % _fmt(-18.0 - 2.0 * sw),
			"L_Hand": "x%s z%s" % [_fmt(-3.0 + 1.0 * sw), _fmt(4.0)],
			# right hand rests near the hip
			"R_UpperArm": "z%s x%s" % [_fmt(50.0 + 0.8 * br), _fmt(-2.0)],
			"R_LowerArm": "x%s z%s" % [_fmt(-52.0 - 1.5 * br), _fmt(-12.0)],
			"R_Hand": "x%s z%s" % [_fmt(-12.0), _fmt(-6.0)],
			"R_curl": 0.3,
			"L_foot_pos": V(0.07, 0.0, 0.11),
			"R_foot_pos": V(-0.01, 0.0, -0.01),
			"L_Foot": "y-12",
			"R_Foot": "y8",
		}
		keys.append([t, o])
	return {"length": T, "loop": true, "keys": keys}


func clip_hit() -> Dictionary:
	var impact := {
		"hips_pos": V(-0.01, -0.05, -0.10),
		"Hips": "x-6 z-3",
		"Spine": "x-9 y-6", "Chest": "x-10 y-4", "UpperChest": "x-8",
		"Neck": "x-10", "Head": "x-16 z5 y10",
		"L_Shoulder": "z-2 y10", "R_Shoulder": "z2 y-10",
		"L_UpperArm": "z-48 x18", "R_UpperArm": M("z-48 x18"),
		"L_LowerArm": "x-34", "R_LowerArm": M("x-34"),
		"L_curl": 0.1, "R_curl": 0.1,
		"L_foot_pos": V(0.06, 0.0, 0.02), "R_foot_pos": V(-0.02, 0.0, -0.14),
		"R_Foot": "y8",
	}
	var mid := {
		"hips_pos": V(-0.01, -0.06, -0.08),
		"Hips": "x-3 z-3",
		"Spine": "x-5 y-3", "Chest": "x-5", "UpperChest": "x-3",
		"Neck": "x-4", "Head": "x-8 z3 y5",
		"L_UpperArm": "z-54 x10", "R_UpperArm": M("z-54 x10"),
		"L_LowerArm": "x-28", "R_LowerArm": M("x-28"),
		"L_foot_pos": V(0.06, 0.0, 0.02), "R_foot_pos": V(-0.02, 0.0, -0.14),
		"R_Foot": "y8",
	}
	var late := {
		"hips_pos": V(-0.02, -0.03, -0.03),
		"Spine": "x3", "Chest": "x1", "Head": "x3",
		"L_foot_pos": V(0.05, 0.0, 0.05), "R_foot_pos": V(-0.01, 0.0, -0.07),
	}
	return {"length": 0.6, "loop": false, "keys": [
		[0.0, {}], [0.07, impact], [0.2, impact.merged({"Head": "x-12 z4 y8"}, true)], [0.34, mid],
		[0.5, late], [0.6, {"hips_pos": V(-0.01, -0.02, -0.02)}]]}


func clip_defeat() -> Dictionary:
	var hit := {
		"hips_pos": V(-0.01, -0.05, -0.08),
		"Hips": "x-5 z-3",
		"Spine": "x-8 y-5", "Chest": "x-9", "UpperChest": "x-6",
		"Neck": "x-8", "Head": "x-14 z5 y8",
		"L_UpperArm": "z-48 x16", "R_UpperArm": M("z-48 x16"),
		"L_LowerArm": "x-30", "R_LowerArm": M("x-30"),
		"L_foot_pos": V(0.06, 0.0, 0.0), "R_foot_pos": V(-0.02, 0.0, -0.12),
	}
	var stagger := {
		"hips_pos": V(0.0, -0.22, -0.10),
		"Hips": "x8 z-4", "Spine": "x14 z3", "Chest": "x12", "UpperChest": "x6",
		"Neck": "x10", "Head": "x12 z6",
		"L_UpperArm": "z-40 x12", "R_UpperArm": M("z-30 x24"),
		"L_LowerArm": "x-45", "R_LowerArm": M("x-30"),
		"L_foot_pos": V(0.12, 0.0, 0.05), "R_foot_pos": V(-0.10, 0.0, -0.22),
		"R_Foot": "y12", "L_Foot": "y-12",
	}
	var kneel := {
		"hips_pos": V(0.0, -0.55, -0.05),
		"Hips": "x4", "Spine": "x12", "Chest": "x10", "UpperChest": "x6",
		"Neck": "x14", "Head": "x16 z6",
		"L_Shoulder": "z-8", "R_Shoulder": M("z-8"),
		"L_UpperArm": "z-50 x14", "R_UpperArm": M("z-50 x14"),
		"L_LowerArm": "x-12", "R_LowerArm": M("x-12"),
		"L_curl": 0.2, "R_curl": 0.2,
		"L_foot_pos": V(0.0, 0.0, -0.42), "R_foot_pos": V(0.0, 0.0, -0.42),
		"L_Foot": "x50", "R_Foot": "x50",
	}
	var slump := {
		"hips_pos": V(0.0, -0.6, 0.0),
		"Hips": "x18", "Spine": "x22", "Chest": "x16", "UpperChest": "x10",
		"Neck": "x10", "Head": "x10 y20",
		"L_UpperArm": "z-35 x30", "R_UpperArm": M("z-35 x30"),
		"L_LowerArm": "x-22", "R_LowerArm": M("x-22"),
		"L_foot_pos": V(0.0, 0.0, -0.42), "R_foot_pos": V(0.0, 0.0, -0.42),
		"L_Foot": "x50", "R_Foot": "x50",
	}
	var floor_pose := {
		"hips_pos": V(0.0, -1.0, 0.05),
		"Hips": "x80", "Spine": "x4", "Chest": "x4", "UpperChest": "x2",
		"Neck": "x-10", "Head": "x-30 y65",
		"L_Shoulder": "z-4", "R_Shoulder": M("z-4"),
		"L_UpperArm": "z-20 y25 x10", "R_UpperArm": M("z-30 y25 x-5"),
		"L_LowerArm": "x-10", "R_LowerArm": M("x-25"),
		"L_curl": 0.15, "R_curl": 0.15,
		"L_foot_pos": V(0.05, 0.02, -0.85), "R_foot_pos": V(-0.08, 0.30, -0.75),
		"L_Foot": "x70", "R_Foot": "x40",
	}
	return {"length": 1.4, "loop": false, "keys": [
		[0.0, {}], [0.1, hit], [0.34, stagger], [0.62, kneel], [0.82, slump], [1.12, floor_pose.merged({"hips_pos": V(0.0, -0.9, 0.12)}, true)], [1.4, floor_pose]]}


func clip_slash() -> Dictionary:
	var wind := {
		"hips_pos": V(0.0, -0.05, -0.06),
		"Hips": "y-14", "Spine": "y-8 x-3", "Chest": "y-8", "UpperChest": "y-6",
		"Neck": "y8", "Head": "y16 x-2",
		"R_Shoulder": "z-10",
		"R_UpperArm": "z-75 x-20", "R_LowerArm": "x-60", "R_Hand": "x-20",
		"R_curl": 0.9,
		"L_UpperArm": "z-50 x8", "L_LowerArm": "x-35", "L_curl": 0.3,
		"R_foot_pos": V(-0.02, 0.0, -0.14), "L_foot_pos": V(0.05, 0.0, 0.08),
		"R_Foot": "y-15", "L_Foot": "y-10",
	}
	var mid := {
		"hips_pos": V(0.0, -0.09, 0.12),
		"Hips": "y4 x5", "Spine": "y8 x6", "Chest": "y6 x3", "UpperChest": "y4",
		"Neck": "y-4", "Head": "y-6",
		"R_Shoulder": "z-2 y14",
		"R_UpperArm": "y88 x-8", "R_LowerArm": "x-4", "R_Hand": "x-8",
		"R_curl": 0.9,
		"L_UpperArm": "z-45 x-12", "L_LowerArm": "x-30", "L_curl": 0.3,
		"R_foot_pos": V(0.0, 0.0, 0.24), "L_foot_pos": V(0.09, 0.0, -0.02),
		"R_Foot": "y-10", "L_Foot": "y-10",
	}
	var end := mid.merged({
		"Hips": "y18 x6", "Spine": "y12 x8", "Chest": "y8 x4", "UpperChest": "y4",
		"Head": "y-14 x4",
		"R_UpperArm": "y105 x40", "R_LowerArm": "x-10",
	}, true)
	var rec := {
		"hips_pos": V(0.0, -0.04, 0.06),
		"Hips": "y8", "Spine": "y5 x3", "Chest": "y3",
		"R_UpperArm": "z40 y20 x25", "R_LowerArm": "x-35", "R_curl": 0.8,
		"R_foot_pos": V(0.0, 0.0, 0.14), "L_foot_pos": V(0.06, 0.0, 0.0),
	}
	return {"length": 0.9, "loop": false, "keys": [
		[0.0, {}], [0.22, wind], [0.30, wind.merged({"R_UpperArm": "z-78 x-24", "Hips": "y-17"}, true)],
		[0.38, mid], [0.46, end], [0.6, end], [0.75, rec], [0.9, {"hips_pos": V(0, -0.012, 0)}]]}


func shoot_aim() -> Dictionary:
	return {
		"hips_pos": V(0.0, -0.03, 0.0),
		"Hips": "y-8 z-1", "Spine": "y-6 x2", "Chest": "y-6", "UpperChest": "y-3",
		"Neck": "y8", "Head": "y10 z3 x-2",
		"L_Shoulder": "z-2 y-14",
		"L_UpperArm": "y-88 x-38", "L_LowerArm": "x-4 y4", "L_Hand": "x-52",
		"L_curl": 0.85,
		"R_UpperArm": M("z-62 x10"), "R_LowerArm": M("x-40"), "R_curl": 0.3,
		"L_foot_pos": V(0.06, 0.0, 0.10), "R_foot_pos": V(-0.04, 0.0, -0.16),
		"L_Foot": "y-10", "R_Foot": "y-28",
	}


func clip_shoot() -> Dictionary:
	var aim := shoot_aim()
	var kick := aim.merged({
		"hips_pos": V(0.0, -0.03, -0.03),
		"Spine": "y-6 x-1", "Chest": "y-6 x-3", "UpperChest": "y-3 x-2",
		"Head": "y10 z3 x-5",
		"L_Shoulder": "z-2 y-8 x-4",
		"L_UpperArm": "y-84 x-56", "L_LowerArm": "x-12", "L_Hand": "x-62",
	}, true)
	var settle := aim.merged({"L_UpperArm": "y-89 x-36", "Chest": "y-6 x1"}, true)
	return {"length": 0.35, "loop": false, "keys": [
		[0.0, aim], [0.05, kick], [0.15, settle], [0.35, aim]]}


func clip_heavy_slash() -> Dictionary:
	var wind := {
		"hips_pos": V(0.0, -0.16, -0.10),
		"Hips": "y-20 x-6", "Spine": "y-12 x-8", "Chest": "y-10 x-6", "UpperChest": "y-6 x-4",
		"Neck": "y10", "Head": "y22 x-4",
		"R_Shoulder": "z-14",
		"R_UpperArm": "z-92 x-28", "R_LowerArm": "x-75", "R_Hand": "x-25",
		"R_curl": 0.95,
		"L_UpperArm": "z-62 y-20 x-10", "L_LowerArm": "x-40", "L_curl": 0.3,
		"R_foot_pos": V(-0.04, 0.0, -0.22), "L_foot_pos": V(0.08, 0.0, 0.12),
		"R_Foot": "y-20", "L_Foot": "y-12",
	}
	var mid := {
		"hips_pos": V(0.0, -0.26, 0.20),
		"Hips": "y6 x10", "Spine": "y10 x10", "Chest": "y8 x6", "UpperChest": "y4 x2",
		"Neck": "y-4", "Head": "y-8 x6",
		"R_Shoulder": "z-2 y16",
		"R_UpperArm": "y88 x2", "R_LowerArm": "x-6", "R_Hand": "x-8",
		"R_curl": 0.95,
		"L_UpperArm": "z-50 x-14 y-10", "L_LowerArm": "x-34", "L_curl": 0.3,
		"R_foot_pos": V(-0.02, 0.0, 0.40), "L_foot_pos": V(0.14, 0.0, -0.12),
		"R_Foot": "y-12", "L_Foot": "y-25",
	}
	var end := mid.merged({
		"Hips": "y22 x12", "Spine": "y14 x10", "Chest": "y10 x6", "UpperChest": "y6",
		"Head": "y-18 x8",
		"R_UpperArm": "y100 x52", "R_LowerArm": "x-10",
	}, true)
	var finish := end.merged({
		"hips_pos": V(0.0, -0.22, 0.18),
		"L_Shoulder": "z-4 y-10",
		"L_UpperArm": "y-50 x-20", "L_LowerArm": "x-45", "L_curl": 0.7,
		"Head": "y-12 x4",
	}, true)
	return {"length": 0.8, "loop": false, "keys": [
		[0.0, {}], [0.26, wind], [0.34, wind.merged({"R_UpperArm": "z-96 x-30", "Hips": "y-24 x-8"}, true)],
		[0.44, mid], [0.52, end], [0.62, end], [0.8, finish]]}


func clip_headshot() -> Dictionary:
	var pre := {
		"hips_pos": V(0.0, -0.10, 0.05),
		"Hips": "y-8", "Spine": "y-6 x4", "Chest": "y-6", "UpperChest": "y-3",
		"Neck": "y8", "Head": "y10",
		"L_Shoulder": "z-4 y-8",
		"L_UpperArm": "y-50 x-20", "L_LowerArm": "x-45", "L_curl": 0.7,
		"R_UpperArm": M("z-62 x10"), "R_LowerArm": M("x-40"), "R_curl": 0.3,
		"L_foot_pos": V(0.06, 0.0, 0.14), "R_foot_pos": V(-0.04, 0.0, -0.10),
		"L_Foot": "y-10", "R_Foot": "y-28",
	}
	var aim := pre.merged({
		"hips_pos": V(0.0, -0.08, 0.14),
		"Spine": "y-8 x5", "Chest": "y-8 x2", "UpperChest": "y-4",
		"Head": "y12 x-6 z3",
		"L_Shoulder": "z-2 y-16",
		"L_UpperArm": "y-88 x-46", "L_LowerArm": "x-3", "L_Hand": "x-52",
		"L_curl": 0.9,
		"L_foot_pos": V(0.07, 0.0, 0.30), "R_foot_pos": V(-0.04, 0.0, 0.02),
	}, true)
	var kick := aim.merged({
		"hips_pos": V(0.0, -0.08, 0.04),
		"Hips": "y-8 x-5", "Spine": "y-8 x-4", "Chest": "y-8 x-6", "UpperChest": "y-4 x-4",
		"Head": "y12 x-14 z3",
		"L_Shoulder": "z-2 y-8 x-6",
		"L_UpperArm": "y-82 x-70", "L_LowerArm": "x-14", "L_Hand": "x-62",
	}, true)
	var hold := aim.merged({
		"hips_pos": V(0.0, -0.06, 0.08),
		"Hips": "y-8 x-2", "Spine": "y-8 x-2", "Chest": "y-8 x-3",
		"Head": "y14 x-8 z5",
		"L_UpperArm": "y-84 x-56", "L_LowerArm": "x-14", "L_Hand": "x-54",
		"R_UpperArm": M("z-58 x4"), "R_LowerArm": M("x-60"),
	}, true)
	return {"length": 0.6, "loop": false, "keys": [
		[0.0, pre], [0.14, aim], [0.2, kick], [0.3, aim.merged({"L_UpperArm": "y-88 x-47"}, true)], [0.6, hold]]}


# ------------------------------------------------------------------ math

func rot(s: String) -> Quaternion:
	var q := Quaternion.IDENTITY
	for tok in s.split(" ", false):
		var ax := tok.substr(0, 1).to_lower()
		var d := deg_to_rad(tok.substr(1).to_float())
		var axis := Vector3(1, 0, 0)
		if ax == "y":
			axis = Vector3(0, 1, 0)
		elif ax == "z":
			axis = Vector3(0, 0, 1)
		q = Quaternion(axis, d) * q
	return q


func bname(key: String) -> String:
	if key.begins_with("L_"):
		return "Left" + key.substr(2)
	if key.begins_with("R_"):
		return "Right" + key.substr(2)
	return key


func bidx(n: String) -> int:
	return sk.find_bone(n)


## Solve one pose. Returns {"q": Array[Quaternion] local rotations, "hips": Vector3}
func solve(pose: Dictionary) -> Dictionary:
	var q: Array[Quaternion] = []
	q.resize(n_bones)
	var g: Array[Transform3D] = []
	g.resize(n_bones)
	var hips_pos: Vector3 = rest_local[0].origin + (pose["hips_pos"] as Vector3)
	var skip := {}  # bones solved by IK / absolute
	var finger_bones := {}
	for side in ["Left", "Right"]:
		for f in ["Index", "Middle", "Ring", "Little", "Thumb"]:
			for seg in ["Proximal", "Intermediate", "Distal", "Metacarpal"]:
				finger_bones[side + f + seg] = true

	for i in n_bones:
		var n := names[i]
		var p := parent[i]
		var gp := Transform3D.IDENTITY if p < 0 else g[p]
		var origin := rest_local[i].origin
		if i == 0:
			origin = hips_pos
		var lq: Quaternion
		if n.ends_with("UpperLeg"):
			var side := "L_" if n.begins_with("Left") else "R_"
			var res := leg_ik(i, g[0], pose[side + "foot_pos"] as Vector3)
			q[i] = res[0]
			q[i + 1] = res[1]
			g[i] = Transform3D(Basis(gp.basis.get_rotation_quaternion() * q[i]), gp * origin)
			continue
		if n.ends_with("LowerLeg"):
			g[i] = Transform3D(Basis(g[p].basis.get_rotation_quaternion() * q[i]), g[p] * origin)
			continue
		if n.ends_with("Foot") and not n.begins_with("mixamorig"):
			var side2 := "L_" if n.begins_with("Left") else "R_"
			var want := rot(pose[side2 + "Foot"]) * rest_g[i].basis.get_rotation_quaternion()
			lq = g[p].basis.get_rotation_quaternion().inverse() * want
		elif finger_bones.has(n):
			var side3 := "L_" if n.begins_with("Left") else "R_"
			lq = rest_local[i].basis.get_rotation_quaternion() * finger_curl(i, n, float(pose[side3 + "curl"]), n.begins_with("Left"))
		else:
			var key := key_for(n)
			var d := Quaternion.IDENTITY
			if key != "" and pose.has(key):
				d = rot(pose[key])
			var rp := Quaternion.IDENTITY if p < 0 else rest_g[p].basis.get_rotation_quaternion()
			lq = rp.inverse() * d * rp * rest_local[i].basis.get_rotation_quaternion()
		q[i] = lq
		g[i] = Transform3D(Basis(gp.basis.get_rotation_quaternion() * lq), gp * origin)
	return {"q": q, "hips": hips_pos, "g": g}


func key_for(n: String) -> String:
	if n.begins_with("Left"):
		return "L_" + n.substr(4)
	if n.begins_with("Right"):
		return "R_" + n.substr(5)
	return n


func finger_curl(i: int, n: String, c: float, left: bool) -> Quaternion:
	var amount := 0.0
	if n.ends_with("Proximal"):
		amount = 80.0
	elif n.ends_with("Intermediate"):
		amount = 95.0
	elif n.ends_with("Distal"):
		amount = 55.0
	elif n.ends_with("Metacarpal"):
		amount = 15.0
	if n.contains("Thumb"):
		amount *= 0.6
	var model_axis := Vector3(0, 0, -1) if left else Vector3(0, 0, 1)
	var axis_local := rest_g[i].basis.inverse() * model_axis
	return Quaternion(axis_local.normalized(), deg_to_rad(amount * c))


func leg_ik(upper: int, hips_g: Transform3D, foot_off: Vector3) -> Array:
	var lower := upper + 1
	var foot := upper + 2
	var hip_pos := hips_g * rest_local[upper].origin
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
	var pole := Vector3(0, 0, 1) - dir * dir.dot(Vector3(0, 0, 1))
	if pole.length() < 0.25:
		pole = Vector3(0, 1, 0) - dir * dir.dot(Vector3(0, 1, 0))
	pole = pole.normalized()
	var knee := hip_pos + dir * a + pole * h
	var ankle := hip_pos + dir * dist
	var up_g := Quaternion((knee0 - hip0).normalized(), (knee - hip_pos).normalized()) * rest_g[upper].basis.get_rotation_quaternion()
	var low_g := Quaternion((ankle0 - knee0).normalized(), (ankle - knee).normalized()) * rest_g[lower].basis.get_rotation_quaternion()
	var hq := hips_g.basis.get_rotation_quaternion()
	var lq_up := hq.inverse() * up_g
	var lq_low := up_g.inverse() * low_g
	return [lq_up, lq_low]


# ------------------------------------------------------------------ animation

func build_animation(c: Dictionary) -> Animation:
	var anim := Animation.new()
	anim.length = c["length"]
	anim.loop_mode = Animation.LOOP_LINEAR if c["loop"] else Animation.LOOP_NONE
	var keys: Array = c["keys"]
	var solved: Array = []
	for k in keys:
		var pose := base.merged(k[1], true)
		solved.append(solve(pose))
	# hips position track
	var tp := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(tp, "%s:Hips" % SKEL_PATH)
	anim.track_set_interpolation_type(tp, Animation.INTERPOLATION_CUBIC)
	anim.track_set_interpolation_loop_wrap(tp, c["loop"])
	for ki in keys.size():
		anim.position_track_insert_key(tp, keys[ki][0], solved[ki]["hips"])
	for i in n_bones:
		var n := names[i]
		if n.begins_with("mixamorig"):
			continue
		var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, "%s:%s" % [SKEL_PATH, n])
		anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_CUBIC)
		anim.track_set_interpolation_loop_wrap(tr, c["loop"])
		var prev := Quaternion.IDENTITY
		for ki in keys.size():
			var qq: Quaternion = solved[ki]["q"][i]
			if ki > 0 and prev.dot(qq) < 0.0:
				qq = -qq
			prev = qq
			anim.rotation_track_insert_key(tr, keys[ki][0], qq)
	return anim

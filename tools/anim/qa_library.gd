extends SceneTree
## Cheap numeric checks on every clip of a library, no rendering. Prints PASS/WARN/FAIL lines
## and a summary; exit code 1 if any FAIL.
## Usage: tools/godot.sh headless --script res://tools/anim/qa_library.gd -- \
##          --model res://x.tscn --lib res://lib.res [--clips Idle,Slash] [--bonemap path]
## Checks: track paths resolve on the model, no NaN, loop clips close, no sudden pops
## (angular speed between keys), knees and elbows bend the natural way, spine/neck/head within
## range, feet and joints not sunk into the floor. All limits are the constants below.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const BodyClearance := preload("res://tools/anim/body_clearance.gd")
const SAMPLE_DT := 1.0 / 30.0
const LOOP_ROT_TOL_DEG := 1.0
const LOOP_POS_TOL := 0.01
const POP_WARN_DEG_S := 2500.0
const POP_FAIL_DEG_S := 6000.0
const MIN_DT := 1.0 / 60.0
const BEND_MIN_DEG := 8.0              # smaller bends are too straight to judge direction
const BEND_BACKWARD_FAIL_DEG := 15.0
const SPINE_WARN := 40.0
const SPINE_FAIL := 70.0
const NECK_WARN := 50.0
const NECK_FAIL := 80.0
const HEAD_WARN := 60.0
const HEAD_FAIL := 90.0
const HIPS_TILT_WARN := 60.0           # fine for falling / lying clips
const FOOT_SINK_WARN := 0.03           # meters at reference size (scaled by the rig)
const FOOT_SINK_FAIL := 0.08
const JOINT_SINK_WARN := 0.05

var rig: RefCounted
var clearance: RefCounted             # body_clearance.gd: the arms-inside-the-body check
var skel: Skeleton3D
var fails := 0
var warns := 0
var elbow_ref := {}     # "Left"/"Right" -> hinge axis in the upper-arm frame


func _args() -> Dictionary:
	var r := {}
	var raw := OS.get_cmdline_user_args()
	for i in raw.size():
		if raw[i].begins_with("--"):
			var p := raw[i].substr(2).split("=", true, 1)
			if p.size() > 1:
				r[p[0]] = p[1]
			elif i + 1 < raw.size() and not raw[i + 1].begins_with("--"):
				r[p[0]] = raw[i + 1]
			else:
				r[p[0]] = "true"
	return r


func _initialize() -> void:
	var args := _args()
	if not args.has("model") or not args.has("lib"):
		printerr("usage: --model res://x.tscn --lib res://lib.res [--clips A,B]")
		quit(2)
		return
	var model: Node = (load(String(args["model"])) as PackedScene).instantiate()
	skel = PoseLib.find_skeleton(model)
	var lib := load(String(args["lib"])) as AnimationLibrary
	if skel == null or lib == null:
		printerr("qa: cannot load model skeleton or library")
		quit(2)
		return
	rig = PoseLib.new()
	var err: String = rig.setup(skel, String(args.get("bonemap", "")))
	if err != "":
		printerr("qa: ", err)
		quit(2)
		return
	_calibrate_elbows()
	clearance = BodyClearance.new()
	clearance.setup(model, rig)
	var clips: Array = Array(lib.get_animation_list())
	clips.sort()
	if args.has("clips"):
		clips = Array(String(args["clips"]).split(",", false))
	for c in clips:
		if not lib.has_animation(c):
			_line("FAIL", c, "clip not in library")
			continue
		_check_clip(model, c, lib.get_animation(c))
	print("SUMMARY: %d clips, %d FAIL, %d WARN" % [clips.size(), fails, warns])
	model.free()
	quit(1 if fails > 0 else 0)


func _line(level: String, clip: String, msg: String) -> void:
	if level == "FAIL":
		fails += 1
	elif level == "WARN":
		warns += 1
	print("%-5s %-20s %s" % [level, clip, msg])


func _calibrate_elbows() -> void:
	var res: Dictionary = rig.solve(PoseLib.load_stance("stance_relaxed"))
	var g: Array = res["g"]
	for s: String in PoseLib.SIDES:
		var up: int = rig.hmap[s + "UpperArm"]
		var lo: int = rig.hmap[s + "LowerArm"]
		var ha: int = rig.hmap[s + "Hand"]
		var u: Vector3 = g[lo].origin - g[up].origin
		var v: Vector3 = g[ha].origin - g[lo].origin
		elbow_ref[s] = (g[up].basis.inverse() * u.cross(v)).normalized()


## True when a bent knee folds the wrong way. The hinge is read in the thigh bone's own frame, where a natural bend always turns
## about the rest pose's +X. The hips frame is no good for this: a raised or turned-out leg flips the sign there (Acheron's
## Ani_Skill02 read "113 deg backwards" at 0.87 s while the thigh frame agrees with the natural hinge at 0.98).
static func knee_backwards(thigh: Basis, thigh_rest: Basis, upper: Vector3, lower: Vector3) -> bool:
	var axis := thigh.inverse() * upper.cross(lower)
	return axis.dot(thigh_rest.inverse() * Vector3.RIGHT) < 0.0


## Global transforms (skeleton space) of every bone at time t.
func _pose_at(anim: Animation, t: float, tracks: Dictionary) -> Array:
	var n: int = rig.n_bones
	var g: Array = []
	g.resize(n)
	for i in n:
		var q: Quaternion = rig.rest_local[i].basis.get_rotation_quaternion()
		var o: Vector3 = rig.rest_local[i].origin
		if tracks.has(i):
			var tr: Dictionary = tracks[i]
			if tr.has("rot"):
				q = anim.rotation_track_interpolate(tr["rot"], t)
			if tr.has("pos"):
				o = anim.position_track_interpolate(tr["pos"], t)
		var local := Transform3D(Basis(q), o)
		g[i] = local if rig.parent[i] < 0 else g[rig.parent[i]] * local
	return g


func _check_clip(model: Node, cname: String, anim: Animation) -> void:
	var ok: Array[String] = []
	var bad_any := false
	var tracks := {}
	var nan := false
	# --- paths
	var proot := PoseLib.player_root_for(model, skel, anim)
	var path_bad := ""
	if proot == null:
		path_bad = "track paths do not resolve to the model's skeleton"
	for ti in anim.get_track_count():
		var p := anim.track_get_path(ti)
		if String(p).contains("/WeaponAt_"):
			continue
		var bone := String(p.get_concatenated_subnames())
		var bi := skel.find_bone(bone)
		if bi < 0:
			path_bad = "track %d: bone '%s' not on the skeleton" % [ti, bone]
			break
		var d: Dictionary = tracks.get(bi, {})
		if anim.track_get_type(ti) == Animation.TYPE_ROTATION_3D:
			d["rot"] = ti
		elif anim.track_get_type(ti) == Animation.TYPE_POSITION_3D:
			d["pos"] = ti
		tracks[bi] = d
	if path_bad != "":
		_line("FAIL", cname, path_bad)
		return
	ok.append("paths")
	# --- NaN and pops
	var max_speed := 0.0
	var pop_at := ""
	var loop_bad := ""
	for bi in tracks:
		var tr: Dictionary = tracks[bi]
		if tr.has("rot"):
			var ti: int = tr["rot"]
			var n := anim.track_get_key_count(ti)
			var prev := Quaternion.IDENTITY
			for k in n:
				var q: Quaternion = anim.track_get_key_value(ti, k)
				if is_nan(q.x) or is_nan(q.y) or is_nan(q.z) or is_nan(q.w):
					nan = true
				if k > 0:
					var dt := maxf(anim.track_get_key_time(ti, k) - anim.track_get_key_time(ti, k - 1), MIN_DT)
					var ang := rad_to_deg(prev.angle_to(q)) if prev.dot(q) >= 0.0 else rad_to_deg(prev.angle_to(-q))
					var sp := ang / dt
					if sp > max_speed:
						max_speed = sp
						pop_at = "%s at %.2fs" % [rig.names[bi], anim.track_get_key_time(ti, k)]
				prev = q
			if anim.loop_mode == Animation.LOOP_LINEAR and n > 1:
				var a: Quaternion = anim.track_get_key_value(ti, 0)
				var b: Quaternion = anim.track_get_key_value(ti, n - 1)
				var da := rad_to_deg(a.angle_to(b)) if a.dot(b) >= 0.0 else rad_to_deg(a.angle_to(-b))
				if da > LOOP_ROT_TOL_DEG:
					loop_bad = "%s first/last key differ by %.1f deg" % [rig.names[bi], da]
		if tr.has("pos"):
			var tp: int = tr["pos"]
			var n2 := anim.track_get_key_count(tp)
			for k in n2:
				var v: Vector3 = anim.track_get_key_value(tp, k)
				if is_nan(v.x) or is_nan(v.y) or is_nan(v.z):
					nan = true
			if anim.loop_mode == Animation.LOOP_LINEAR and n2 > 1:
				var dd := (anim.track_get_key_value(tp, 0) as Vector3).distance_to(anim.track_get_key_value(tp, n2 - 1))
				if dd > LOOP_POS_TOL * rig.pos_scale:
					loop_bad = "hips position first/last key differ by %.3f m" % dd
	if nan:
		_line("FAIL", cname, "NaN in keys")
		bad_any = true
	else:
		ok.append("nan")
	if anim.loop_mode == Animation.LOOP_LINEAR:
		if loop_bad != "":
			_line("FAIL", cname, "loop does not close: " + loop_bad)
			bad_any = true
		else:
			ok.append("loop")
	if max_speed > POP_FAIL_DEG_S:
		_line("FAIL", cname, "pop: %.0f deg/s (%s)" % [max_speed, pop_at])
	elif max_speed > POP_WARN_DEG_S:
		_line("WARN", cname, "very fast move: %.0f deg/s (%s)" % [max_speed, pop_at])
	else:
		ok.append("pops")
	# --- pose sampling
	var warn_j := {}
	var fail_j := {}
	var min_ankle := 0.0
	var sink_at := ""
	var min_joint := 0.0
	var rest_min_joint := 1000.0
	for i in rig.n_bones:
		if rig.hname.has(i) and not String(rig.hname[i]).ends_with("Toes"):
			rest_min_joint = minf(rest_min_joint, rig.rest_g[i].origin.y)
	var rest_ankle := {}
	for s: String in PoseLib.SIDES:
		rest_ankle[s] = rig.rest_g[rig.hmap[s + "Foot"]].origin.y
	var t := 0.0
	var steps := int(ceil(anim.length / SAMPLE_DT))
	for si in steps + 1:
		t = minf(si * SAMPLE_DT, anim.length)
		var g: Array = _pose_at(anim, t, tracks)
		var tag := "%.2fs" % t
		var hips_rot: Basis = g[rig.hips_idx].basis * rig.rest_g[rig.hips_idx].basis.inverse()
		# knees and elbows
		for s: String in PoseLib.SIDES:
			var hip: int = rig.hmap[s + "UpperLeg"]
			var kn: int = rig.hmap[s + "LowerLeg"]
			var an: int = rig.hmap[s + "Foot"]
			var u: Vector3 = hips_rot.inverse() * (g[kn].origin - g[hip].origin)
			var v: Vector3 = hips_rot.inverse() * (g[an].origin - g[kn].origin)
			var fk := rad_to_deg(u.angle_to(v))
			if fk > BEND_MIN_DEG and knee_backwards(g[hip].basis, rig.rest_g[hip].basis, g[kn].origin - g[hip].origin, g[an].origin - g[kn].origin):
				var key := s + " knee bends backwards"
				if fk > BEND_BACKWARD_FAIL_DEG:
					fail_j[key] = "%.0f deg at %s" % [fk, tag]
				else:
					warn_j[key] = "%.0f deg at %s" % [fk, tag]
			var up: int = rig.hmap[s + "UpperArm"]
			var lo: int = rig.hmap[s + "LowerArm"]
			var ha: int = rig.hmap[s + "Hand"]
			var ua: Vector3 = g[lo].origin - g[up].origin
			var va: Vector3 = g[ha].origin - g[lo].origin
			var fe := rad_to_deg(ua.angle_to(va))
			if fe > BEND_MIN_DEG:
				var ax: Vector3 = (g[up].basis.inverse() * ua.cross(va)).normalized()
				if ax.dot(elbow_ref[s]) < -0.3:
					var key2 := s + " elbow bends backwards"
					if fe > BEND_BACKWARD_FAIL_DEG:
						fail_j[key2] = "%.0f deg at %s" % [fe, tag]
					else:
						warn_j[key2] = "%.0f deg at %s" % [fe, tag]
			var dy: float = g[rig.hmap[s + "Foot"]].origin.y - rest_ankle[s]
			if dy < min_ankle:
				min_ankle = dy
				sink_at = tag
		# spine, neck, head: angle of the local rotation away from rest
		for h: String in ["Spine", "Chest", "UpperChest", "Neck", "Head"]:
			if not rig.hmap.has(h):
				continue
			var bi: int = rig.hmap[h]
			var lq: Quaternion = (g[rig.parent[bi]].basis.inverse() * g[bi].basis).get_rotation_quaternion()
			var dev := rad_to_deg(rig.rest_local[bi].basis.get_rotation_quaternion().angle_to(lq))
			var lim_w := SPINE_WARN
			var lim_f := SPINE_FAIL
			if h == "Neck":
				lim_w = NECK_WARN
				lim_f = NECK_FAIL
			elif h == "Head":
				lim_w = HEAD_WARN
				lim_f = HEAD_FAIL
			if dev > lim_f:
				fail_j["%s bend %.0f deg" % [h, lim_f]] = "%.0f deg at %s" % [dev, tag]
			elif dev > lim_w:
				warn_j["%s bend over %.0f" % [h, lim_w]] = "%.0f deg at %s" % [dev, tag]
		var tilt := rad_to_deg((hips_rot * Vector3.UP).angle_to(Vector3.UP))
		if tilt > HIPS_TILT_WARN:
			warn_j["hips tilted over %.0f deg (ok for falls)" % HIPS_TILT_WARN] = "%.0f deg at %s" % [tilt, tag]
		for i in rig.n_bones:
			if rig.hname.has(i) and not String(rig.hname[i]).ends_with("Toes"):
				min_joint = minf(min_joint, g[i].origin.y - rest_min_joint)
	for k in fail_j:
		_line("FAIL", cname, "%s (%s)" % [k, fail_j[k]])
	for k in warn_j:
		_line("WARN", cname, "%s (%s)" % [k, warn_j[k]])
	if fail_j.is_empty() and warn_j.is_empty():
		ok.append("joints")
	var k: float = rig.pos_scale
	if min_ankle < -FOOT_SINK_FAIL * k:
		_line("FAIL", cname, "foot sinks %.3f m below rest height (at %s)" % [-min_ankle, sink_at])
	elif min_ankle < -FOOT_SINK_WARN * k:
		_line("WARN", cname, "foot sinks %.3f m below rest height (at %s)" % [-min_ankle, sink_at])
	elif min_joint < -JOINT_SINK_WARN * k:
		_line("WARN", cname, "a joint goes %.3f m below the floor" % -min_joint)
	else:
		ok.append("feet")
	var inside: String = clearance.qa_message(anim)
	if inside != "":
		_line("WARN", cname, inside)
	else:
		ok.append("arms clear of body")
	print("PASS  %-20s %s | length %.2fs, %d tracks, fastest move %.0f deg/s (%s)" % [cname, ", ".join(ok), anim.length, anim.get_track_count(), max_speed, pop_at])

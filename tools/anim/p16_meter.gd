extends SceneTree
## P16 scratch meter: plays ONE clip from ANY animation library on ANY model (no battle, no window) and measures it with
## the same five measures and limits as tools/anim/motion_meter.gd, plus extra numbers for borrowed clips
## (sink/float, hips height, hand reach, grip spread). Prints a "P16ROW" line for tables.
##   godot --headless --fixed-fps 30 --script res://tools/anim/p16_meter.gd -- --model=res://x.tscn --lib=res://l.res --clip=Name --tag=label
## The model stands at the origin and is never moved (the battle's dash and turn are not simulated), so "home"
## here is how far the HIPS end up from where they were in the rest pose (root offset / drift).

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const BodyClearance := preload("res://tools/anim/body_clearance.gd")
const BodyExempt := preload("res://tools/anim/body_exempt.gd")
const CORE_BONES := ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot"]

var limits: MotionLimits
var sk: Skeleton3D
var rig: PoseLib
var clearance: BodyClearance
var hero_id := ""
var move_name := ""
var tag := ""
var started_at := 0
var rot_log: Array = []
var pos_log: Array[Vector3] = []
var foot_log: Array = []
var inside_log: Array = []
var extra_log: Array = []   # per frame: Dictionary of raw numbers
var home := Vector3.ZERO
var inject := PackedStringArray()
var model: Node3D
var ap: AnimationPlayer


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--") and "=" in s:
			var p := s.substr(2).split("=", true, 1)
			a[p[0]] = p[1]
	limits = load("res://content/clip_marks/motion_limits.tres") as MotionLimits
	tag = String(a.get("tag", ""))
	hero_id = String(a.get("model", "")).get_file().get_basename()
	move_name = String(a.get("clip", ""))
	model = (load(String(a["model"])) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	await process_frame
	sk = PoseLib.find_skeleton(model)
	rig = PoseLib.new()
	var err := rig.setup(sk, "")
	if err != "":
		printerr("p16_meter: ", err); quit(2); return
	clearance = BodyClearance.new()
	clearance.exempt = BodyExempt.patterns(BodyExempt.id_for_model(String(a["model"])))   # loose cloth (fit-body.md)
	var cerr := clearance.setup(model, rig)
	if cerr != "":
		printerr("p16_meter: body layer skipped (%s)" % cerr)
	var lib := ResourceLoader.load(String(a["lib"]), "AnimationLibrary", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
	var clip := String(a["clip"])
	if lib == null or not lib.has_animation(clip):
		printerr("p16_meter: library %s has no clip %s" % [a["lib"], clip]); quit(2); return
	var anim := lib.get_animation(clip)
	for n in model.find_children("*", "AnimationPlayer", true, false):
		n.get_parent().remove_child(n)
		n.free()
	var proot := PoseLib.player_root_for(model, sk, anim)
	if proot == null:
		printerr("p16_meter: cannot find where the clip's tracks point"); quit(2); return
	ap = AnimationPlayer.new()
	proot.add_child(ap)
	var l2 := AnimationLibrary.new()
	l2.add_animation(&"c", anim)
	ap.add_animation_library("p16", l2)
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	sk.reset_bone_poses()
	await process_frame
	# rest references
	var rest_foot_y := []
	for side in PoseLib.SIDES:
		rest_foot_y.append(_world(side + "Foot").y)
	_rest = {"foot_y": rest_foot_y, "hips": _world("Hips"), "head_y": _world("Head").y}
	var arm := 0.0
	var leg := 0.0
	arm = _world("LeftUpperArm").distance_to(_world("LeftLowerArm")) + _world("LeftLowerArm").distance_to(_world("LeftHand"))
	leg = _world("LeftUpperLeg").distance_to(_world("LeftLowerLeg")) + _world("LeftLowerLeg").distance_to(_world("LeftFoot"))
	_rest["arm"] = arm
	_rest["leg"] = leg
	_rest["hips_h"] = _world("Hips").y
	ap.play("p16/c")
	ap.seek(0.0, true)
	var frames := int(ceil(anim.length * limits.fps))
	for f in frames + 1:
		ap.seek(float(f) / limits.fps, true)
		_record()
	_finish(anim.length)


var _rest := {}


func _world(h: String) -> Vector3:
	if not rig.hmap.has(h):
		return Vector3.ZERO
	return sk.global_transform * sk.get_bone_global_pose(rig.hmap[h]).origin


func _record() -> void:
	var rots: Array = []
	rots.resize(rig.n_bones)
	var g: Array = []
	g.resize(rig.n_bones)
	for i in rig.n_bones:
		rots[i] = sk.get_bone_pose_rotation(i)
		g[i] = sk.get_bone_global_pose(i)
	rot_log.append(rots)
	var hips := _world("Hips")
	pos_log.append(Vector3(hips.x - _rest["hips"].x, 0.0, hips.z - _rest["hips"].z))
	var feet: Array = []
	for side in PoseLib.SIDES:
		feet.append(_world(side + "Foot"))
	foot_log.append(feet)
	var worst := [-INF, ""]
	if clearance != null and clearance.error == "":
		for side in PoseLib.SIDES:
			var arm: Dictionary = clearance._arm_points(g, side, Quaternion.IDENTITY, Quaternion.IDENTITY)
			for pt in arm["pts"]:
				var r: Array = clearance._depth(pt[0], g, pt[1], pt[2] == BodyClearance.SEG_LOWER)
				if r[0] > worst[0]:
					worst = [r[0], "%s %s" % [side, pt[3]]]
	inside_log.append(worst)
	var lh := _world("LeftHand")
	var rh := _world("RightHand")
	var ls := _world("LeftUpperArm")
	var rs := _world("RightUpperArm")
	extra_log.append({"hips_y": hips.y, "lh_y": lh.y, "rh_y": rh.y, "grip": lh.distance_to(rh),
		"reachL": ls.distance_to(lh), "reachR": rs.distance_to(rh), "head_y": _world("Head").y})


func _finish(length: float) -> void:
	var first := 1
	var last := rot_log.size() - 1
	var seconds := func(f: int) -> float: return float(f) / limits.fps
	var results: Array = []
	results.append(_measure_jumps(first, last, seconds))
	results.append(_measure_slide(first, last, seconds))
	results.append(_measure_inside(first, last, seconds))
	results.append(_measure_home(last))
	results.append(_measure_dead(first, last))
	print("p16_meter: %s | %s | clip %s | %.2f s (%d frames)" % [tag, hero_id, move_name, length, last - first + 1])
	var faults := 0
	for r in results:
		print("%-12s %-6s %s" % [r["name"], "PASS" if r["ok"] else "FAULT", r["summary"]])
		if not r["ok"]:
			faults += 1
			for d in r["details"]:
				print("               - %s" % d)
	# extras
	var sink := 1e9      # lowest ankle below its rest height (m); negative = into the floor
	var float_f := 0     # frames with BOTH ankles more than 0.10 m above rest height
	var ankle_lowest := 1e9
	var hips_min := 1e9
	var hips_max := -1e9
	var grip_min := 1e9
	var grip_max := -1e9
	var grip0 := 0.0
	var hand_low := 1e9
	var reach_max := 0.0
	var hand_high_over_head := -1e9
	for f in range(first, last + 1):
		var e: Dictionary = extra_log[f]
		var dl: float = foot_log[f][0].y - _rest["foot_y"][0]
		var dr: float = foot_log[f][1].y - _rest["foot_y"][1]
		sink = minf(sink, minf(dl, dr))
		if minf(dl, dr) > 0.10:
			float_f += 1
		hips_min = minf(hips_min, e["hips_y"])
		hips_max = maxf(hips_max, e["hips_y"])
		grip_min = minf(grip_min, e["grip"])
		grip_max = maxf(grip_max, e["grip"])
		hand_low = minf(hand_low, minf(e["lh_y"], e["rh_y"]))
		reach_max = maxf(reach_max, maxf(e["reachL"], e["reachR"]))
		hand_high_over_head = maxf(hand_high_over_head, maxf(e["lh_y"], e["rh_y"]) - e["head_y"])
	var drift_max := 0.0
	for p in pos_log:
		drift_max = maxf(drift_max, p.length())
	var row := {
		"tag": tag, "clip": move_name, "sec": "%.2f" % length,
		"jump_deg": "%.0f" % _top_jump(first, last),
		"slide": "%.2f" % _top_slide(first, last),
		"inside_m": "%.3f" % _top_inside(first, last),
		"drift_end": "%.2f" % pos_log[last].length(), "drift_max": "%.2f" % drift_max,
		"dead": "%d" % _dead_count(first, last),
		"sink_m": "%.3f" % sink, "airborne_s": "%.2f" % (float(float_f) / limits.fps),
		"hips_rel_min": "%.2f" % (hips_min / _rest["hips_h"]), "hips_rel_max": "%.2f" % (hips_max / _rest["hips_h"]),
		"grip_min_m": "%.2f" % grip_min, "grip_max_m": "%.2f" % grip_max,
		"hand_low_m": "%.2f" % hand_low, "hand_over_head_m": "%.2f" % hand_high_over_head,
		"reach_max_m": "%.2f" % reach_max, "armlen_m": "%.2f" % _rest["arm"], "leglen_m": "%.2f" % _rest["leg"], "hips_rest_m": "%.2f" % _rest["hips_h"],
		"faults": "%d" % faults}
	var parts := PackedStringArray()
	for k in row:
		parts.append("%s=%s" % [k, row[k]])
	print("P16ROW " + "|".join(parts))
	quit(1 if faults > 0 else 0)


func _top_jump(first: int, last: int) -> float:
	var best := 0.0
	for i in rig.n_bones:
		if not rig.hname.has(i):
			continue
		for f in range(first + 1, last + 1):
			best = maxf(best, _angle_deg(rot_log[f - 1][i], rot_log[f][i]))
	return best


func _top_slide(first: int, last: int) -> float:
	var best := 0.0
	for s in 2:
		var ankle_idle: float = _rest["foot_y"][s]
		for f in range(first + 1, last + 1):
			var now: Vector3 = foot_log[f][s]
			var before: Vector3 = foot_log[f - 1][s]
			if maxf(now.y, before.y) < ankle_idle + limits.foot_floor_margin_m:
				best = maxf(best, Vector2(now.x - before.x, now.z - before.z).length() * limits.fps)
	return best


func _top_inside(first: int, last: int) -> float:
	var best := 0.0
	for f in range(first, last + 1):
		best = maxf(best, inside_log[f][0])
	return best / rig.pos_scale if rig.pos_scale != 0.0 else best


func _dead_count(first: int, last: int) -> int:
	var core := {}
	for h in rig.hmap:
		for c in CORE_BONES:
			if String(h).ends_with(c) and not String(h).contains("Shoulder"):
				core[rig.hmap[h]] = h
	var n := 0
	for i in core:
		var most := 0.0
		for f in range(first + 1, last + 1):
			most = maxf(most, _angle_deg(rot_log[first][i], rot_log[f][i]))
		if most < limits.movement_epsilon_degrees:
			n += 1
	return n


func _angle_deg(a: Quaternion, b: Quaternion) -> float:
	return rad_to_deg(a.angle_to(b))


## 1. Jumps: one bone leaving its own smooth path (bone_jumps.gd). The biggest one-frame turns are printed too.
func _measure_jumps(first: int, last: int, seconds: Callable) -> Dictionary:
	var worst: Array = []   # [degrees, bone name, second]
	var loose := 0.0       # the worst bone that is not a humanoid body bone (hair, belts, cloth: spring physics), not judged
	var loose_name := ""
	var cloth_best := {"Ribbon": [0.0, "-", 0.0], "Skirt": [0.0, "-", 0.0]}   # worst one-frame turn of any ribbon / skirt bone in the clip's keys, printed only
	for i in rig.n_bones:
		var best := 0.0
		var at := first
		for f in range(first + 1, last + 1):
			var d := _angle_deg(rot_log[f - 1][i], rot_log[f][i])
			if d > best:
				best = d
				at = f
		if rig.hname.has(i):
			worst.append([best, sk.get_bone_name(i), seconds.call(at)])
		elif best > loose:
			loose = best
			loose_name = sk.get_bone_name(i)
		if not rig.hname.has(i):
			for key in cloth_best:
				if String(sk.get_bone_name(i)).to_lower().contains(key.to_lower()) and best > cloth_best[key][0]:
					cloth_best[key] = [best, sk.get_bone_name(i), seconds.call(at)]
	worst.sort_custom(func(a, b): return a[0] > b[0])
	var details: Array = []
	var jumps := preload("res://tools/anim/bone_jumps.gd").find(rot_log, rig.hname.keys(), first, last, limits)
	var over := jumps.size()
	for j in jumps:
		if details.size() < limits.jump_report_count:
			details.append("%s jumps %.0f degrees in one frame at %.2f s" % [sk.get_bone_name(j[1]), j[0], seconds.call(j[2])])
	if over > details.size():
		details.append("and %d more bones jump" % (over - details.size()))
	var top: Array = worst[0] if not worst.is_empty() else [0.0, "-", 0.0]
	return {"name": "bone jump", "ok": over == 0, "details": details,
			"summary": "%s %.1f deg/frame at %.2f s ; %d bones jump; cloth and hair not judged (worst %s %.0f; keys of ribbon %s %.0f at %.2f s, skirt %s %.0f at %.2f s)" % [top[1], top[0], top[2], over, loose_name, loose,
				cloth_best["Ribbon"][1], cloth_best["Ribbon"][0], cloth_best["Ribbon"][2], cloth_best["Skirt"][1], cloth_best["Skirt"][0], cloth_best["Skirt"][2]]}


## 2. A foot on the ground that moves along the floor. Measured in the hero's own frame, so the dash
## and the turn of the whole body (done by the battle, not the clip) do not count.
func _measure_slide(first: int, last: int, seconds: Callable) -> Dictionary:
	var details: Array = []
	var worst := 0.0
	var worst_at := 0.0
	var worst_side := ""
	var min_frames := ceili(limits.slide_min_seconds * limits.fps)
	for s in PoseLib.SIDES.size():
		var side: String = PoseLib.SIDES[s]
		var ankle_idle: float = _rest["foot_y"][s]
		var run_start := -1
		var run_peak := 0.0
		for f in range(first + 1, last + 2):
			var speed := 0.0
			var grounded := false
			if f <= last:
				var now: Vector3 = foot_log[f][s]
				var before: Vector3 = foot_log[f - 1][s]
				speed = Vector2(now.x - before.x, now.z - before.z).length() * limits.fps
				grounded = maxf(now.y, before.y) < ankle_idle + limits.foot_floor_margin_m
			if grounded and speed > limits.max_foot_slide_mps:
				if run_start < 0:
					run_start = f
				run_peak = maxf(run_peak, speed)
				if speed > worst:
					worst = speed
					worst_at = seconds.call(f)
					worst_side = side
			else:
				if run_start >= 0 and f - run_start >= min_frames:
					details.append("%s foot slides up to %.2f m/s from %.2f s to %.2f s" % [side, run_peak, seconds.call(run_start), seconds.call(f - 1)])
				run_start = -1
				run_peak = 0.0
	return {"name": "foot slide", "ok": details.is_empty(), "details": details,
			"summary": "%s foot %.2f m/s at %.2f s while on the ground (limit %.2f for %.2f s)" % [worst_side if worst > 0.0 else "-", worst, worst_at, limits.max_foot_slide_mps, limits.slide_min_seconds]}


## 3. Arms, wrists and hands inside the body (the layer of tools/anim/body_clearance.gd).
func _measure_inside(first: int, last: int, seconds: Callable) -> Dictionary:
	if clearance == null or clearance.error != "":
		return {"name": "hands in body", "ok": true, "details": [], "summary": "skipped: no body layer"}
	var limit: float = limits.max_inside_depth_m * rig.pos_scale
	var spans := {}
	var deepest := -INF
	var deepest_at := 0.0
	var deepest_what := ""
	for f in range(first, last + 1):
		var d: float = inside_log[f][0]
		if d > deepest:
			deepest = d
			deepest_at = seconds.call(f)
			deepest_what = inside_log[f][1]
		if d > limit:
			var key: String = inside_log[f][1]
			var span: Array = spans.get(key, [f, f, d])
			spans[key] = [mini(span[0], f), maxi(span[1], f), maxf(span[2], d)]
	var details: Array = []
	for key in spans:
		details.append("%s inside the body up to %.3f m, %.2f s to %.2f s" % [key, spans[key][2], seconds.call(spans[key][0]), seconds.call(spans[key][1])])
	return {"name": "hands in body", "ok": details.is_empty(), "details": details,
			"summary": "%s %.3f m deep at %.2f s (limit %.3f)" % [deepest_what, maxf(deepest, 0.0), deepest_at, limit]}


## 4. Where the hero ends up.
func _measure_home(last: int) -> Dictionary:
	var d := pos_log[last].distance_to(home)
	var far := 0.0
	for p in pos_log:
		far = maxf(far, p.distance_to(home))
	var details: Array = []
	if d > limits.max_home_distance_m:
		details.append("the hero stands %.2f m from home when the move is over (it went out as far as %.2f m)" % [d, far])
	return {"name": "home", "ok": details.is_empty(), "details": details,
			"summary": "%.3f m from home at the end (limit %.2f), furthest %.2f m" % [d, limits.max_home_distance_m, far]}


## 5. Main body bones that never turn over the whole run.
func _measure_dead(first: int, last: int) -> Dictionary:
	var core := {}
	for h in rig.hmap:
		for c in CORE_BONES:
			if String(h).ends_with(c) and not String(h).contains("Shoulder"):
				core[rig.hmap[h]] = h
	var dead: Array = []
	var other_dead := 0
	for i in rig.n_bones:
		var most := 0.0
		for f in range(first + 1, last + 1):
			most = maxf(most, _angle_deg(rot_log[first][i], rot_log[f][i]))
		if most < limits.movement_epsilon_degrees:
			if core.has(i):
				dead.append("%s (%s)" % [core[i], sk.get_bone_name(i)])
			else:
				other_dead += 1
	var details: Array = []
	if not dead.is_empty():
		details.append("never moves in the whole run: %s" % ", ".join(dead))
	return {"name": "dead bones", "ok": dead.is_empty(), "details": details,
			"summary": "%d of %d main bones never move (limit %.1f deg); %d other bones are still too (not judged)" % [dead.size(), core.size(), limits.movement_epsilon_degrees, other_dead]}

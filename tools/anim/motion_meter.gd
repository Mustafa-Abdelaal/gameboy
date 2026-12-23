extends SceneTree
## The motion meter: plays one battle move of one hero through the real battle (rehearsal room, headless,
## idle -> move -> back home) and measures it frame by frame. Prints a table with PASS / FAULT per measure and
## the seconds of each fault; exit code 1 if any measure is a FAULT. Every limit is data:
## content/clip_marks/motion_limits.tres (class MotionLimits). How to read it: docs/pipeline/motion-meter.md.
##   tools/anim/motion_meter.sh <hero> [basic|light|heavy|ultimate]
## which runs: godot --headless --fixed-fps 30 --script res://tools/anim/motion_meter.gd -- --rehearse=<hero> --move=<move>
## Self-test (proves a snap is caught): add --inject-snap=<BoneName>:<degrees>:<seconds from move start>.
## Seconds in the report count from the moment the move starts (negative = the idle lead-in before it).

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const BodyClearance := preload("res://tools/anim/body_clearance.gd")
const BodyExempt := preload("res://tools/anim/body_exempt.gd")
const BATTLE_SCENE := "res://game/battle/battle.tscn"
const LIMITS_ID := &"motion_limits"
## Bones that are expected to move in any move, by humanoid name (fingers and toes are left out).
const CORE_BONES := ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot"]

var limits: MotionLimits
var battle: Node3D
var hero  # a CombatantView (left untyped: game classes use autoloads, which a --script file cannot name while compiling)
var sk: Skeleton3D
var rig: PoseLib
var clearance: BodyClearance
var hero_id := ""
var move_name := "basic"
var inject := PackedStringArray()
var frame := 0
var begun := false
var started_at := -1      # index into rot_log of the first frame the move was playing
var quiet_frames := 0
var left_idle := false   # the hero has left its idle clip or its home spot since the move was fired
var done := false
var warned_fps := false
var last_pos := Vector3.ZERO
var home := Vector3.ZERO
# one entry per recorded frame
var rot_log: Array = []           # per frame: every bone's local rotation (Quaternion)
var pos_log: Array[Vector3] = []  # hero.position
var foot_log: Array = []          # per frame: [left, right] ankle position in the hero's own frame (the body's travel and turning taken off)
var inside_log: Array = []        # [depth (m), "Left wrist"] of the deepest arm point, or [-INF, ""]
var clip_log: Array[String] = []  # the clip playing on the hero's player
var idle_clip := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rehearse="):
			hero_id = a.substr(11)
		elif a.begins_with("--move="):
			move_name = a.substr(7)
		elif a.begins_with("--inject-snap="):
			inject = a.substr(14).split(":")

## First frame (the autoloads are ready by then): loads the limits and starts the battle.
func _begin() -> void:
	begun = true
	# Autoloads are not known names while a --script file compiles: fetch them from the tree.
	var content: Node = root.get_node("Content")
	limits = content.registry.find(&"MotionLimits", LIMITS_ID) as MotionLimits
	if limits == null or hero_id == "":
		printerr("motion_meter: needs content/clip_marks/motion_limits.tres and --rehearse=<hero> [--move=<move>]")
		quit(2)
		return
	# The battle reads --rehearse=<hero> from the command line by itself. The move is fired here, after
	# `lead_frames` of idle, so the step from idle into the move is measured too.
	battle = (load(BATTLE_SCENE) as PackedScene).instantiate()
	root.add_child(battle)


func _process(delta: float) -> bool:
	if done:
		return true
	if not begun:
		_begin()
		return done
	frame += 1
	if not warned_fps and frame > 5 and absf(delta - 1.0 / limits.fps) > 0.0005:
		warned_fps = true
		printerr("motion_meter: the run is not at %d frames per second (delta %.4f): start Godot with --fixed-fps %d, or the seconds are wrong" % [limits.fps, delta, limits.fps])
	if float(frame) / limits.fps > limits.max_seconds:
		_finish("the move did not finish within %.0f s" % limits.max_seconds)
		return true
	if hero == null:
		_find_hero()
		return false
	_record()
	if started_at < 0:
		if rot_log.size() > limits.lead_frames:
			started_at = rot_log.size() - 1
			battle._rehearsal_fire(move_name)
		return false
	if clip_log[-1] != idle_clip or not pos_log[-1].is_equal_approx(home):
		left_idle = true
	if left_idle:
		var still: bool = pos_log.size() > 1 and pos_log[-1].is_equal_approx(pos_log[-2])
		if clip_log[-1] == idle_clip and still:
			quiet_frames += 1
		else:
			quiet_frames = 0
		if float(quiet_frames) / limits.fps >= limits.settle_seconds:
			_finish("")
			return true
	return false


## Waits for the hero's view and skeleton, then builds the rig and the body layer.
func _find_hero() -> void:
	if battle.sim == null or battle.sim.party.is_empty():
		return
	var key = battle.sim.party[0].key
	if not battle.views.has(key):
		return
	var view = battle.views[key]
	if view._skeleton == null or view._anim == null or view._model == null:
		printerr("motion_meter: %s has no model skeleton or animation player (a capsule hero cannot be measured)" % hero_id)
		quit(2)
		done = true
		return
	hero = view
	sk = view._skeleton
	rig = PoseLib.new()
	var err := rig.setup(sk, "")
	if err != "":
		printerr("motion_meter: ", err)
		quit(2)
		done = true
		return
	clearance = BodyClearance.new()
	clearance.exempt = BodyExempt.patterns(String(hero_id))   # loose cloth a hand may brush (docs/pipeline/fit-body.md)
	var cerr := clearance.setup(view._model, rig)
	if cerr != "":
		printerr("motion_meter: body layer skipped (%s)" % cerr)
	idle_clip = String(view._clips.get(&"idle", &""))
	home = view.home_position


func _record() -> void:
	var rots: Array = []
	rots.resize(rig.n_bones)
	var g: Array = []
	g.resize(rig.n_bones)
	for i in rig.n_bones:
		rots[i] = sk.get_bone_pose_rotation(i)
		g[i] = sk.get_bone_global_pose(i)
	rot_log.append(rots)
	pos_log.append(hero.position)
	var feet: Array = []
	for side in PoseLib.SIDES:
		var world: Vector3 = sk.global_transform * (g[rig.hmap[side + "Foot"]] as Transform3D).origin
		feet.append(hero.global_transform.basis.orthonormalized().inverse() * (world - hero.global_position))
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
	clip_log.append(hero._anim.current_animation)


func _finish(problem: String) -> void:
	done = true
	if hero == null or started_at < 0:
		printerr("motion_meter: the move never started (%s)" % (problem if problem != "" else "no move"))
		print("motion_meter: RESULT FAULTS")
		quit(1)
		return
	var first := 1  # frame 0 can still be the unposed rest pose
	var last := rot_log.size() - 1
	_apply_injection(first)
	var seconds := func(f: int) -> float: return float(f - started_at) / limits.fps
	var results: Array = []   # [measure, ok, summary, details...]
	results.append(_measure_jumps(first, last, seconds))
	results.append(_measure_slide(first, last, seconds))
	results.append(_measure_inside(first, last, seconds))
	results.append(_measure_home(last))
	results.append(_measure_dead(first, last))
	if problem != "":
		results.append({"name": "run", "ok": false, "summary": problem, "details": []})
	var played := PackedStringArray()
	for f in range(started_at, last + 1):
		if clip_log[f] != "" and clip_log[f] != idle_clip and not played.has(clip_log[f]):
			played.append(clip_log[f])
	print("motion_meter: %s %s | clip %s | idle clip %s | measured %.2f s (%d frames at %d fps), move starts at 0.00 s, ends %.2f s" % [
			hero_id, move_name, ", ".join(played), idle_clip, float(last - first + 1) / limits.fps, last - first + 1, limits.fps, seconds.call(last)])
	var faults := 0
	print("%-12s %-6s %s" % ["measure", "result", "worst / limit"])
	for r in results:
		print("%-12s %-6s %s" % [r["name"], "PASS" if r["ok"] else "FAULT", r["summary"]])
		if not r["ok"]:
			faults += 1
			for d in r["details"]:
				print("               - %s" % d)
	print("motion_meter: RESULT %s (%d of %d measures faulted)" % ["PASSED" if faults == 0 else "FAULTS", faults, results.size()])
	quit(1 if faults > 0 else 0)


## Self-test: turns one bone by `degrees` on the one frame at `seconds` from the move start (data only, never the game).
func _apply_injection(first: int) -> void:
	if inject.size() != 3:
		return
	var bone := sk.find_bone(inject[0])
	var f := started_at + roundi(inject[2].to_float() * limits.fps)
	if bone < 0 or f < first or f >= rot_log.size():
		printerr("motion_meter: --inject-snap does not fit (bone %s, second %s)" % [inject[0], inject[2]])
		return
	var q: Quaternion = rot_log[f][bone]
	rot_log[f][bone] = Quaternion(Vector3.UP, deg_to_rad(inject[1].to_float())) * q
	print("motion_meter: SELF-TEST injected a %s degree snap on %s at %.2f s" % [inject[1], inject[0], inject[2].to_float()])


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
		var ankle_idle: float = foot_log[first][s].y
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

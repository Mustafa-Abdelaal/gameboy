extends SceneTree
## Makes a hero's battle entrance: run in from behind his place and stop (queue row L43).
## The run is the free stock jog (first import it into a scratch library, see the line below); the stop and
## the legs are worked out here: every foot on the floor is pinned to one spot and the leg is bent to reach it
## (two-bone IK: from where the hip and the ankle are, work out the knee), so no foot slides.
## The clip carries the travel in the hips, starts behind the hero's place and ends on the idle's first pose.
## Numbers: pipeline/<hero>/run_in.json. Prints how far each planted foot moves.
##   tools/anim/import_clip.sh <hero> assets/animations/ual1/UAL1_Standard.glb --name Stock_Jog --loop --library preview \
##       --bonemap res://tools/anim/bonemaps/ue_mannequin.json --anim Jog_Fwd_Loop --no-root-motion --no-record
##   godot --headless --script res://pipeline/welt/run_in.gd -- --hero=welt      (then delete the preview library)

const FPS := 60.0
const IDLE := "Ani_StandBy"
const JOG := "Stock_Jog"
const CLIP := "Run_In"
const SIDES: Array[String] = ["Left", "Right"]

var sk: Skeleton3D
var cfg: Dictionary
var idle: Animation
var jog: Animation
var scale_up := 1.0  # metres in the world per skeleton unit
var motion := 1.0  # the game multiplies every position key by this
var fwd := 1.0  # which way along the skeleton's z is forward
var tracks := {}  # animation -> {"r": {bone: track}, "p": {bone: track}}
var idle_pose := {}
var idle_global: Array[Transform3D] = []


func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var hero: String = args.get("--hero", "")
	var dir := "res://assets/characters/%s/%s_" % [hero, hero]
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://pipeline/%s/run_in.json" % hero))
	var model := (load(dir + "model.tscn") as PackedScene).instantiate()
	root.add_child(model)
	sk = model.find_children("*", "Skeleton3D", true, false)[0]
	var into := load(dir + "imported.res") as AnimationLibrary
	var scratch := load(dir + "preview.res") as AnimationLibrary
	if into == null or scratch == null or not scratch.has_animation(JOG):
		push_error("run_in: missing library or jog clip for '%s'" % hero)
		quit(1)
		return
	idle = into.get_animation(IDLE)
	jog = scratch.get_animation(JOG)
	scale_up = sk.global_transform.basis.get_scale().y
	motion = sk.motion_scale
	for anim: Animation in [idle, jog]:
		tracks[anim] = _track_map(anim)
	idle_pose = _sample(idle, 0.0)
	_apply(idle_pose)
	for i in sk.get_bone_count():
		idle_global.append(sk.get_bone_global_pose(i))
	fwd = signf(_at("LeftToes").z - _at("LeftFoot").z)
	var made := _build()
	if into.has_animation(CLIP):
		into.remove_animation(CLIP)
	into.add_animation(CLIP, made)
	var err := ResourceSaver.save(into)
	print("run_in: %s saved, %.2f s, error %d" % [hero, made.length, err])
	quit(0 if err == OK else 1)


func _bone(bone_name: String) -> int:
	return sk.find_bone(bone_name)


func _at(bone_name: String) -> Vector3:
	return sk.get_bone_global_pose(_bone(bone_name)).origin


func _track_map(anim: Animation) -> Dictionary:
	var out := {"r": {}, "p": {}, "s": {}}
	for t in anim.get_track_count():
		var bone := sk.find_bone(String(anim.track_get_path(t).get_concatenated_subnames()))
		if bone < 0:
			continue
		match anim.track_get_type(t):
			Animation.TYPE_ROTATION_3D: out["r"][bone] = t
			Animation.TYPE_POSITION_3D: out["p"][bone] = t
			Animation.TYPE_SCALE_3D: out["s"][bone] = t
	return out


## One moment of a clip as bone -> [rotation, position in skeleton units as the game shows it].
func _sample(anim: Animation, time: float) -> Dictionary:
	var out := {}
	var map: Dictionary = tracks[anim]
	for i in sk.get_bone_count():
		var rest := sk.get_bone_rest(i)
		var rot := rest.basis.get_rotation_quaternion()
		var pos := rest.origin
		if map["r"].has(i):
			rot = anim.rotation_track_interpolate(map["r"][i], time)
		if map["p"].has(i):
			pos = anim.position_track_interpolate(map["p"][i], time) * motion
		out[i] = [rot, pos]
	return out


func _apply(pose: Dictionary) -> void:
	for i: int in pose:
		sk.set_bone_pose_rotation(i, pose[i][0])
		sk.set_bone_pose_position(i, pose[i][1])


func _jog_at(time: float) -> Dictionary:
	return _sample(jog, fposmod(time, jog.length))


func _smooth(from: float, to: float, x: float) -> float:
	return smoothstep(from, to, x)


## Where the stock jog has each foot on the floor: {on, off (jog seconds, off > on), speed (units a second)}.
func _stance(side: String) -> Dictionary:
	var n := 120
	var step := jog.length / n
	var feet: Array[Vector3] = []
	var low := INF
	for k in n:
		_apply(_jog_at(k * step))
		feet.append(_at(side + "Foot"))
		low = minf(low, feet[k].y)
	var down: Array[bool] = []
	for k in n:
		var back := (feet[(k + 1) % n].z - feet[(k + n - 1) % n].z) * fwd < 0.0
		down.append(back and feet[k].y < low + float(cfg["floor_tolerance"]) / scale_up)
	var best_on := 0
	var best_len := 0
	for k in n:
		if down[k] and not down[(k + n - 1) % n]:
			var length := 0
			while down[(k + length) % n] and length < n:
				length += 1
			if length > best_len:
				best_len = length
				best_on = k
	var travelled := (feet[best_on].z - feet[(best_on + best_len - 1) % n].z) * fwd
	return {"on": best_on * step, "off": (best_on + best_len - 1) * step, "speed": travelled / ((best_len - 1) * step)}


func _build() -> Animation:
	var rate: float = cfg["jog_rate"]
	var run_s: float = cfg["run_seconds"]  # until the front foot plants to stop
	var brake: float = float(cfg["brake_metres"]) / scale_up
	var total: float = run_s + float(cfg["stop_seconds"])
	var front := 0 if idle_global[_bone("LeftFoot")].origin.z * fwd >= idle_global[_bone("RightFoot")].origin.z * fwd else 1
	var rear := 1 - front
	var stance := [_stance("Left"), _stance("Right")]
	var speed: float = (stance[0]["speed"] + stance[1]["speed"]) * 0.5 * rate
	var brake_s := 2.0 * brake / speed
	var jog_of := func(t: float) -> float: return float(stance[front]["on"]) + (t - run_s) * rate
	var root_z := func(t: float) -> float:  # forward travel still to go is negative
		if t <= run_s:
			return -brake - speed * (run_s - t)
		var u := clampf((t - run_s) / brake_s, 0.0, 1.0)
		return -brake * (1.0 - u) * (1.0 - u)
	var idle_foot: Array[Vector3] = []
	for side in SIDES:
		idle_foot.append(idle_global[_bone(side + "Foot")].origin)
	# The jog's own ankle at time t, carried forward by the travel.
	var natural := func(f: int, t: float) -> Vector3:
		_apply(_jog_at(jog_of.call(t)))
		return _at(SIDES[f] + "Foot") + Vector3(0.0, 0.0, fwd * root_z.call(t))
	# Pins: {from, to (seconds), spot}. A foot inside a pin does not move.
	var pins: Array = [[], []]
	for f in 2:
		var period := jog.length / rate
		var first: float = run_s + (float(stance[f]["on"]) - float(stance[front]["on"])) / rate
		var held: float = (float(stance[f]["off"]) - float(stance[f]["on"])) / rate
		for m in range(-6, 3):
			var from := first + m * period
			if from + held < 0.0 or from >= run_s - 0.01:
				continue
			var to := minf(from + held, run_s - 0.02)
			var spot: Vector3 = natural.call(f, (from + to) * 0.5)
			spot.y = idle_foot[f].y
			pins[f].append({"from": from, "to": to, "spot": spot})
	pins[front].append({"from": run_s, "to": total, "spot": idle_foot[front]})
	var rear_land: float = run_s + float(cfg["rear_step_seconds"])
	var rear_off: float = pins[rear][-1]["to"] if not pins[rear].is_empty() else 0.0
	pins[rear].append({"from": rear_land, "to": total, "spot": idle_foot[rear]})

	var frames := int(ceilf(total * FPS)) + 1
	var rots: Array = []
	var hips: Array[Vector3] = []
	var hips_bone := _bone("Hips")
	for k in frames:
		var t := minf(k / FPS, total)
		var run_w := 1.0 - _smooth(run_s - float(cfg["settle_lead"]), run_s + float(cfg["settle_seconds"]), t)
		var jp := _jog_at(jog_of.call(t))
		var pose := {}
		for i: int in idle_pose:
			var w := _weight(sk.get_bone_name(i)) * run_w
			pose[i] = [(idle_pose[i][0] as Quaternion).slerp(jp[i][0], w).normalized(), idle_pose[i][1]]
		# the hips: height and sway of the jog, the travel, the sink and settle of the stop
		var at: Vector3 = (idle_pose[hips_bone][1] as Vector3).lerp(jp[hips_bone][1], run_w)
		at.z += fwd * root_z.call(t)
		var x := t - run_s
		var down: float = cfg["sink_down_seconds"]
		var up: float = cfg["sink_up_seconds"]
		var sink := _smooth(0.0, down, x) if x < down else 1.0 - _smooth(down, down + up, x)
		at.y -= sink * float(cfg["sink_metres"]) / scale_up
		var carry := clampf((x - brake_s * 0.5) / (total - run_s - brake_s * 0.5), 0.0, 1.0)
		at.z += fwd * sin(carry * PI) * float(cfg["overshoot_metres"]) / scale_up
		pose[hips_bone][1] = at
		_apply(pose)
		# where each ankle has to be
		var targets: Array[Vector3] = []
		var flat: Array[float] = []
		for f in 2:
			var nat: Vector3 = natural.call(f, t)
			var goal := _foot_goal(f, t, nat, pins[f], natural)
			if f == rear and t > rear_off and t < rear_land:
				var s := _smooth(rear_off, rear_land, t)
				goal = (pins[rear][-2]["spot"] as Vector3).lerp(idle_foot[rear], s)
				goal.y += sin(s * PI) * float(cfg["rear_lift_metres"]) / scale_up
			goal.y = maxf(goal.y, idle_foot[f].y)
			targets.append(goal)
			flat.append(_flatness(t, pins[f]))
		var jog_feet: Array[Quaternion] = []
		_apply(jp)
		for side in SIDES:
			jog_feet.append(sk.get_bone_global_pose(_bone(side + "Foot")).basis.get_rotation_quaternion())
		_apply(pose)
		# never ask a leg for more than its length: the hips come down instead
		for _pass in 4:
			var drop := 0.0
			for f in 2:
				var a := _at(SIDES[f] + "UpperLeg")
				var reach := (a.distance_to(_at(SIDES[f] + "LowerLeg")) + _at(SIDES[f] + "LowerLeg").distance_to(_at(SIDES[f] + "Foot"))) * 0.995
				var flat_way := Vector2(targets[f].x - a.x, targets[f].z - a.z).length()
				if a.distance_to(targets[f]) > reach and flat_way < reach:
					drop = maxf(drop, (a.y - targets[f].y) - sqrt(reach * reach - flat_way * flat_way))
			if drop <= 0.0001:
				break
			pose[hips_bone][1] = (pose[hips_bone][1] as Vector3) - Vector3(0.0, drop, 0.0)
			_apply(pose)
		for f in 2:
			var want := jog_feet[f].slerp(idle_global[_bone(SIDES[f] + "Foot")].basis.get_rotation_quaternion(), maxf(flat[f], 1.0 - run_w))
			_reach_leg(SIDES[f], targets[f], want)
		# the last moments are the idle's first pose exactly
		var home := _smooth(total - float(cfg["home_seconds"]), total, t)
		var out := {}
		for i: int in pose:
			out[i] = sk.get_bone_pose_rotation(i).slerp(idle_pose[i][0], home).normalized()
		rots.append(out)
		hips.append((sk.get_bone_pose_position(hips_bone)).lerp(idle_pose[hips_bone][1], home))
	var made := _write(total, rots, hips)
	_measure(made, pins, total)
	print("  travel %.2f m, speed %.2f m/s, front foot %s, rear foot lands %.2f s" % [
			-float(root_z.call(0.0)) * scale_up, speed * scale_up, SIDES[front], rear_land])
	return made


## How much of the jog a bone takes (the rest is the idle): the legs all of it, a calm trunk and arms only part.
func _weight(bone_name: String) -> float:
	if bone_name.ends_with("UpperLeg") or bone_name.ends_with("LowerLeg") or bone_name == "Hips":
		return 1.0
	for side in SIDES:
		for part in ["Shoulder", "UpperArm", "LowerArm", "Hand"]:
			if bone_name == side + part:
				return cfg["arm_" + side.to_lower()]
	if bone_name in ["Spine", "Chest", "UpperChest"]:
		return cfg["trunk"]
	if bone_name in ["Neck", "Head"]:
		return cfg["head"]
	return 0.0


## The ankle's place: on a pin it stands still; between two pins it follows the jog, bent to leave one and meet the next.
func _foot_goal(f: int, t: float, nat: Vector3, list: Array, natural: Callable) -> Vector3:
	var before: Dictionary = {}
	var after: Dictionary = {}
	for pin: Dictionary in list:
		if t >= pin["from"] and t <= pin["to"]:
			return pin["spot"]
		if pin["to"] < t:
			before = pin
		elif after.is_empty():
			after = pin
	var fix_before := Vector3.ZERO
	var fix_after := Vector3.ZERO
	var from := 0.0
	var to := 0.0
	if not before.is_empty():
		from = before["to"]
		fix_before = (before["spot"] as Vector3) - (natural.call(f, from) as Vector3)
	if not after.is_empty():
		to = after["from"]
		fix_after = (after["spot"] as Vector3) - (natural.call(f, to) as Vector3)
	if before.is_empty():
		return nat + fix_after
	if after.is_empty():
		return nat + fix_before
	return nat + fix_before.lerp(fix_after, _smooth(from, to, t))


## 1 while the sole lies flat on the floor, easing in and out around each pin.
func _flatness(t: float, list: Array) -> float:
	var ease_s: float = cfg["sole_ease_seconds"]
	var best := 0.0
	for pin: Dictionary in list:
		var away := maxf(float(pin["from"]) - t, t - float(pin["to"]))
		best = maxf(best, 1.0 - _smooth(0.0, ease_s, away))
	return best


## Bends one leg so its ankle is on `target`, the knee staying on the side the jog has it, then turns the foot.
func _reach_leg(side: String, target: Vector3, foot_turn: Quaternion) -> void:
	var up := _bone(side + "UpperLeg")
	var low := _bone(side + "LowerLeg")
	var foot := _bone(side + "Foot")
	var a := sk.get_bone_global_pose(up).origin
	var b := sk.get_bone_global_pose(low).origin
	var c := sk.get_bone_global_pose(foot).origin
	var la := a.distance_to(b)
	var lb := b.distance_to(c)
	var line := target - a
	var d := clampf(line.length(), absf(la - lb) + 0.001, la + lb - 0.0001)
	line = line.normalized()
	var pole := (b - a) - line * (b - a).dot(line) + Vector3(0.0, 0.0, fwd * la * 0.15)
	pole = (pole - line * pole.dot(line)).normalized()
	var along := (la * la + d * d - lb * lb) / (2.0 * d)
	var knee := a + line * along + pole * sqrt(maxf(la * la - along * along, 0.0))
	_turn(up, Quaternion((b - a).normalized(), (knee - a).normalized()))
	b = sk.get_bone_global_pose(low).origin
	c = sk.get_bone_global_pose(foot).origin
	_turn(low, Quaternion((c - b).normalized(), (target - b).normalized()))
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(foot)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(foot, (parent.inverse() * foot_turn).normalized())


## Turns a bone by `by`, given in skeleton space.
func _turn(bone: int, by: Quaternion) -> void:
	var now := sk.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone, (parent.inverse() * by * now).normalized())


## The clip: a rotation track for every bone the idle or the jog turns, the hips' way, and the idle's other
## position and scale tracks held still, so the last picture is the idle's first one.
func _write(total: float, rots: Array, hips: Array[Vector3]) -> Animation:
	var made := Animation.new()
	made.length = total
	var turned := {}
	var path_of := {}
	for anim: Animation in [idle, jog]:
		for bone: int in tracks[anim]["r"]:
			turned[bone] = true
			if not path_of.has(bone):
				path_of[bone] = anim.track_get_path(tracks[anim]["r"][bone])
	for bone: int in turned:
		var track := made.add_track(Animation.TYPE_ROTATION_3D)
		made.track_set_path(track, path_of[bone])
		for k in rots.size():
			made.rotation_track_insert_key(track, minf(k / FPS, total), rots[k][bone])
	var hips_bone := _bone("Hips")
	var way := made.add_track(Animation.TYPE_POSITION_3D)
	made.track_set_path(way, path_of[hips_bone])
	for k in hips.size():
		made.position_track_insert_key(way, minf(k / FPS, total), hips[k] / motion)
	for t in idle.get_track_count():
		var kind := idle.track_get_type(t)
		var bone := sk.find_bone(String(idle.track_get_path(t).get_concatenated_subnames()))
		if kind == Animation.TYPE_POSITION_3D and bone != hips_bone:
			var track := made.add_track(kind)
			made.track_set_path(track, idle.track_get_path(t))
			made.position_track_insert_key(track, 0.0, idle.position_track_interpolate(t, 0.0))
		elif kind == Animation.TYPE_SCALE_3D:
			var track := made.add_track(kind)
			made.track_set_path(track, idle.track_get_path(t))
			made.scale_track_insert_key(track, 0.0, idle.scale_track_interpolate(t, 0.0))
	return made


## Reads the saved clip back and prints how far each planted ankle and toe moves along the floor.
func _measure(made: Animation, pins: Array, total: float) -> void:
	tracks[made] = _track_map(made)
	for f in 2:
		for pin: Dictionary in pins[f]:
			var from := maxf(pin["from"], 0.0)
			var to := minf(pin["to"], total)
			var line := "  %s foot planted %.2f to %.2f s:" % [SIDES[f], from, to]
			for part in ["Foot", "Toes"]:
				var seen: Array[Vector3] = []
				var t := from
				while t <= to:
					_apply(_sample(made, t))
					seen.append(sk.global_transform * _at(SIDES[f] + part))
					t += 1.0 / FPS
				var worst := 0.0
				for p in seen:
					for q in seen:
						worst = maxf(worst, Vector2(p.x - q.x, p.z - q.z).length())
				line += "  %s moves %.1f cm" % [part.to_lower(), worst * 100.0]
			print(line)

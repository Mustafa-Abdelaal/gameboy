extends SceneTree
## Moves Alice's hands out of her hip ornament and thigh, in the finished clips (idle and moves), by turning only the
## shoulder and elbow: the wrist bends as before and the hand ends a few cm further out, on the surface instead of in it.
## Timing and keys stay as they are. Run again after any clip is re-imported or rebuilt (it skips what is already done):
##   tools/heavy.sh tools/godot.sh headless --script res://pipeline/alice/arm_off_hip.gd
## Settings and the way out it found: pipeline/alice/arm_off_hip.json. Delete "direction" there to measure it again.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const Inside := preload("res://tools/anim/inside_check.gd")
const SETTINGS := "res://pipeline/alice/arm_off_hip.json"
const DIR := "res://assets/characters/alice/"

var rig: RefCounted
var check: RefCounted
var cfg: Dictionary
var libs := {}


func _init() -> void:
	quit(_run())


func _run() -> int:
	cfg = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS))
	var model: Node = (load(DIR + "alice_model.tscn") as PackedScene).instantiate()
	root.add_child(model)
	rig = PoseLib.new()
	var err: String = rig.setup(PoseLib.find_skeleton(model), "")
	if err == "":
		check = Inside.new()
		err = check.setup(rig, model)
	if err != "":
		printerr("arm_off_hip: ", err)
		return 2
	for name: String in ["imported", "custom"]:
		libs[name] = load(DIR + ("alice_imported.res" if name == "imported" else "alice_anims.res"))
	for rule: Dictionary in cfg["rules"]:
		if not rule.has("direction"):
			var found: Variant = _direction(rule)
			if found == null:
				printerr("arm_off_hip: no way out found for ", rule["name"])
				return 1
			rule["direction"] = found
		for key: String in rule["clips"]:
			var lib: AnimationLibrary = libs[key.get_slice("/", 0)]
			var done := _move(lib.get_animation(key.get_slice("/", 1)), rule)
			print("arm_off_hip: %s %s: %d keys moved" % [rule["name"], key, done])
	for name: String in libs:
		if ResourceSaver.save(libs[name]) != OK:
			return 1
	FileAccess.open(SETTINGS, FileAccess.WRITE).store_string(JSON.stringify(cfg, "  ") + "\n")
	return 0


## Global pose of every bone at time t.
func _pose(anim: Animation, t: float) -> Array:
	var local: Array = []
	for i in rig.n_bones:
		local.append(rig.rest_local[i])
	for tr in anim.get_track_count():
		var bone: int = rig.sk.find_bone(String(anim.track_get_path(tr)).get_slice(":", 1))
		if bone < 0:
			continue
		if anim.track_get_type(tr) == Animation.TYPE_ROTATION_3D:
			var s: Vector3 = local[bone].basis.get_scale()
			local[bone].basis = Basis(anim.rotation_track_interpolate(tr, t)).scaled_local(s)
		elif anim.track_get_type(tr) == Animation.TYPE_POSITION_3D:
			local[bone].origin = anim.position_track_interpolate(tr, t)
	var g: Array = []
	g.resize(rig.n_bones)
	for i in rig.n_bones:
		g[i] = local[i] if rig.parent[i] < 0 else (g[rig.parent[i]] as Transform3D) * local[i]
	return g


## New global rotations [upper, lower, hand] that put the wrist `shift` (model space) from where it is. The hand goes
## with the forearm, so the wrist bends exactly as much as before.
func _solve(g: Array, side: String, shift: Vector3) -> Array:
	var u: Transform3D = g[rig.hmap[side + "UpperArm"]]
	var l: Transform3D = g[rig.hmap[side + "LowerArm"]]
	var h: Transform3D = g[rig.hmap[side + "Hand"]]
	var upper := l.origin - u.origin
	var lower := h.origin - l.origin
	var goal := h.origin + shift - u.origin
	var a := upper.length()
	var b := lower.length()
	var d := clampf(goal.length(), absf(a - b) + 0.001, a + b - 0.001)
	var axis := upper.cross(lower).normalized()
	var bend := PI - acos(clampf((a * a + b * b - d * d) / (2.0 * a * b), -1.0, 1.0))
	var elbow := Quaternion(axis, bend - upper.angle_to(lower))
	var reach := upper + elbow * lower
	var swing := Quaternion(reach.normalized(), goal.normalized())
	return [swing * u.basis.get_rotation_quaternion(), swing * elbow * l.basis.get_rotation_quaternion(),
		swing * elbow * h.basis.get_rotation_quaternion()]


func _shift_in_model(g: Array, offset: Vector3) -> Vector3:
	var hips: int = rig.hips_idx
	return (g[hips].basis.get_rotation_quaternion() * rig.rest_g[hips].basis.get_rotation_quaternion().inverse()) * offset


func _local(g: Array, side: String) -> Array:
	var out: Array = []
	for bone: String in ["UpperArm", "LowerArm"]:
		var i: int = rig.hmap[side + bone]
		out.append(g[rig.parent[i]].basis.get_rotation_quaternion().inverse() * g[i].basis.get_rotation_quaternion())
	return out


## The shortest way out of the body (hips frame, unit length), measured at the rule's worst moment.
func _direction(rule: Dictionary) -> Variant:
	var key: String = rule["at_clip"]
	var g := _pose((libs[key.get_slice("/", 0)] as AnimationLibrary).get_animation(key.get_slice("/", 1)), rule["at_time"])
	var side: String = rule["side"]
	var out_x := signf(g[rig.hmap[side + "Hand"]].origin.x - g[rig.hips_idx].origin.x)
	var best: Variant = null
	var step: float = cfg["search_step_m"]
	var n := int(float(cfg["search_max_m"]) / step)
	for ix in n + 1:
		for iz in range(-n, n + 1):
			for iy in range(-n, n + 1):
				var off := Vector3(out_x * ix, iy, iz) * step
				if best != null and off.length() >= (best as Vector3).length():
					continue
				if _depth(g, side, _solve(g, side, _shift_in_model(g, off))) <= float(cfg["target_depth_m"]):
					best = off
	if best == null:
		return null
	var v: Vector3 = (best as Vector3).normalized()
	print("arm_off_hip: %s: %.1f cm too deep, out %s (%.1f cm)" % [rule["name"],
		_depth(g, side, []) * 100.0, v, (best as Vector3).length() * 100.0])
	return [v.x, v.y, v.z]


## A copy of the pose with the arm (and everything on it) turned to the solved rotations.
func _apply(g: Array, side: String, turned: Array) -> Array:
	var out := g.duplicate()
	var chain: Array = [rig.hmap[side + "UpperArm"], rig.hmap[side + "LowerArm"], rig.hmap[side + "Hand"]]
	for i in rig.n_bones:
		var p: int = rig.parent[i]
		var local: Transform3D = g[i] if p < 0 else (g[p] as Transform3D).affine_inverse() * (g[i] as Transform3D)
		out[i] = local if p < 0 else (out[p] as Transform3D) * local
		var at := chain.find(i)
		if at >= 0:
			out[i].basis = Basis(turned[at] as Quaternion).scaled_local(g[i].basis.get_scale())
	return out


func _depth(g: Array, side: String, turned: Array) -> float:
	var p := g if turned.is_empty() else _apply(g, side, turned)
	var elbow: Vector3 = p[rig.hmap[side + "LowerArm"]].origin
	var hand: Transform3D = p[rig.hmap[side + "Hand"]]
	var points: Array = [hand.origin, hand * (check.body.knuckle[side] as Vector3)]
	for f: float in [0.25, 0.5, 0.75]:
		points.append(elbow.lerp(hand.origin, f))
	if rig.hmap.has(side + "MiddleDistal"):
		points.append(p[rig.hmap[side + "MiddleDistal"]].origin)
	var worst := -INF
	for at: Vector3 in points:
		worst = maxf(worst, check.depth(at, p)[0])
	return worst


## How far (metres) this pose's wrist has to go along `way` to be clear: 0 when it already is.
func _needed(g: Array, side: String, way: Vector3) -> float:
	if _depth(g, side, []) <= float(cfg["target_depth_m"]):
		return 0.0
	var best := 0.0
	var least := _depth(g, side, [])
	var step: float = cfg["search_step_m"]
	for i in range(1, int(float(cfg["search_max_m"]) / step) + 1):
		var d := _depth(g, side, _solve(g, side, _shift_in_model(g, way * (i * step))))
		if d <= float(cfg["target_depth_m"]):
			return i * step
		if d < least:
			least = d
			best = i * step
	return best


## Eases the raw amounts over time: never less than needed, no jumps, and a clip that starts or ends clear still does.
func _eased(times: Array, raw: PackedFloat64Array) -> PackedFloat64Array:
	var reach: float = cfg["ease_s"]
	var held := raw.duplicate()
	for i in times.size():
		for j in times.size():
			if absf(times[i] - times[j]) <= reach:
				held[i] = maxf(held[i], raw[j])
	var out := held.duplicate()
	for i in times.size():
		var sum := 0.0
		var count := 0
		for j in times.size():
			if absf(times[i] - times[j]) <= reach:
				sum += held[j]
				count += 1
		out[i] = sum / count
		if raw[0] == 0.0:
			out[i] *= smoothstep(times[0], times[0] + reach, times[i])
		if raw[raw.size() - 1] == 0.0:
			out[i] *= 1.0 - smoothstep(times[-1] - reach, times[-1], times[i])
	return out


func _move(anim: Animation, rule: Dictionary) -> int:
	var side: String = rule["side"]
	var way := Vector3(rule["direction"][0], rule["direction"][1], rule["direction"][2])
	var tracks: Array = []
	var seen := {}
	for bone: String in ["UpperArm", "LowerArm", "Hand"]:
		var name := String(rig.sk.get_bone_name(rig.hmap[side + bone]))
		for tr in anim.get_track_count():
			if anim.track_get_type(tr) == Animation.TYPE_ROTATION_3D and String(anim.track_get_path(tr)).ends_with(":" + name):
				tracks.append(tr)
				for k in anim.track_get_key_count(tr):
					seen[anim.track_get_key_time(tr, k)] = true
	if tracks.size() != 3:
		printerr("arm_off_hip: a clip has no full arm tracks")
		return 0
	# read every pose first, then write: a changed key must not feed its neighbours
	var times: Array = seen.keys()
	times.sort()
	var poses: Array = []
	var raw := PackedFloat64Array()
	for t: float in times:
		poses.append(_pose(anim, t))
		raw.append(_needed(poses[-1], side, way))
	var amounts := _eased(times, raw)
	var writes: Array = []
	var moved_keys := 0
	for n in times.size():
		if amounts[n] <= 0.0:
			continue
		var g: Array = poses[n]
		var moved := _apply(g, side, _solve(g, side, _shift_in_model(g, way * amounts[n])))
		moved_keys += 1
		for i in 3:
			var bone: int = rig.hmap[side + ["UpperArm", "LowerArm", "Hand"][i]]
			var q: Quaternion = moved[rig.parent[bone]].basis.get_rotation_quaternion().inverse() * moved[bone].basis.get_rotation_quaternion()
			writes.append([tracks[i], times[n], q])
	for row: Array in writes:
		anim.rotation_track_insert_key(row[0], row[1], row[2])
	var most := 0.0
	for a: float in amounts:
		most = maxf(most, a)
	print("arm_off_hip: most moved %.1f cm" % (most * 100.0))
	return moved_keys

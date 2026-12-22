extends RefCounted
## Position-based arm posing for recipes (docs/pipeline/authoring-animations.md, "Placing the
## hands"): R_HandPos / L_HandPos put the fist at a point relative to a spot on the body (two-bone
## arm IK: the elbow is worked out), R_Blade / L_Blade turn the wrist so the held prop points a
## given way. Used by pose_lib.gd; recipes without these channels never get here.

const POS_CHANNELS: PackedStringArray = ["R_HandPos", "L_HandPos"]
const BLADE_CHANNELS: PackedStringArray = ["R_Blade", "L_Blade"]
const CHANNELS: PackedStringArray = ["R_HandPos", "L_HandPos", "R_Blade", "L_Blade"]
const ANCHORS: PackedStringArray = ["chest", "head", "hip_l", "hip_r", "front", "over_r_shoulder", "over_l_shoulder", "low_front"]
const DEFAULT_ANCHOR := "chest"
const FREE := "free"                    # "this arm goes back to its angle channels"

# Tool numbers (posing limits and rig shape), metres on the reference rig, not gameplay.
const WRIST_MAX_DEG := 70.0             # biggest wrist bend a blade aim may ask for
const TWIST_MAX_DEG := 100.0            # biggest forearm roll
const PALM_ALONG := 0.85                # fist centre: this far from the wrist to the middle finger knuckle
const PALM_DROP := 0.02                 # and this far below it
const PALM_DEFAULT := 0.07              # no finger bones: this far along the forearm
const ELBOW_POLE := Vector3(0.6, -0.65, -0.45)  # left elbow points out, down, back (right: x flipped)
const CROSS_POLE_Z := 0.8               # elbow forward amount when the hand is far across the body
const CROSS_REACH := 0.3                # metres past its own shoulder, inward, that counts as far across


static func is_channel(ch: String) -> bool:
	return CHANNELS.has(ch)


static func _ease_of(k: Array) -> String:
	if k.size() > 2 and k[-1] is String and k[-1] != FREE:
		return k[-1]
	return ""


static func has_eases(keys: Dictionary) -> bool:
	for ch in keys:
		if is_channel(ch):
			for k in keys[ch]:
				if _ease_of(k) != "":
					return true
	return false


## [t, anchor?, x, y, z, ease?] -> [t, Vector3, ease, anchor]; [t, "free", ease?] has anchor "free".
## Returns [] when the key is malformed.
static func _parse(k: Variant, ch: String, default_anchor: String, eases: PackedStringArray) -> Array:
	if not (k is Array) or k.size() < 2 or k[0] is String:
		return []
	var ease_name := _ease_of(k)
	var body: Array = k.slice(1, k.size() - (1 if ease_name != "" else 0))
	if ease_name != "" and not eases.has(ease_name):
		return []
	if body.size() == 1 and body[0] is String and body[0] == FREE:
		return [float(k[0]), Vector3.ZERO, ease_name, FREE]
	var anchor := default_anchor
	if POS_CHANNELS.has(ch) and body.size() == 4 and body[0] is String:
		anchor = body.pop_front()
		if not ANCHORS.has(anchor):
			return []
	if body.size() != 3 or body.any(func(x: Variant) -> bool: return x is String):
		return []
	var v := Vector3(body[0], body[1], body[2])
	if BLADE_CHANNELS.has(ch) and v.length() < 0.001:
		return []
	return [float(k[0]), v, ease_name, anchor if POS_CHANNELS.has(ch) else ""]


static func validate(r: Dictionary, eases: PackedStringArray) -> PackedStringArray:
	var bad := PackedStringArray()
	var nm := String(r.get("name", "?"))
	var length := float(r["length"])
	for block in ["anchors", "elbows"]:
		for ch in r.get(block, {}):
			if not POS_CHANNELS.has(ch):
				bad.append("%s: '%s' takes %s, not '%s'" % [nm, block, " or ".join(POS_CHANNELS), ch])
	for ch in r.get("anchors", {}):
		if not ANCHORS.has(r["anchors"][ch]):
			bad.append("%s: unknown anchor '%s' (valid: %s)" % [nm, r["anchors"][ch], ", ".join(ANCHORS)])
	var keys: Dictionary = r.get("keys", {})
	for ch in keys:
		if not is_channel(ch):
			continue
		var last := -1.0
		for k in keys[ch]:
			var p := _parse(k, ch, DEFAULT_ANCHOR, eases)
			if p.is_empty():
				var shape := "[time, anchor?, x, y, z, ease?]" if POS_CHANNELS.has(ch) else "[time, x, y, z, ease?] (not all zero)"
				bad.append("%s.%s: bad key %s; write %s or [time, \"free\"]. Anchors: %s. Eases: %s" % [
					nm, ch, str(k), shape, ", ".join(ANCHORS), ", ".join(eases)])
				break
			if p[0] < 0.0 or p[0] > length + 0.0001 or p[0] <= last:
				bad.append("%s.%s: key times must rise and stay within 0..length (got %s)" % [nm, ch, str(p[0])])
				break
			last = p[0]
	return bad


## Channel -> parsed key list covering 0..length (implicit "free" at both ends unless hold_end).
static func channels(r: Dictionary, eases: PackedStringArray, mirror: bool) -> Dictionary:
	var out := {}
	var length := float(r["length"])
	var keys: Dictionary = r.get("keys", {})
	for ch in CHANNELS:
		if not keys.has(ch) or (keys[ch] as Array).is_empty():
			continue
		var anchor := String(r.get("anchors", {}).get(ch, DEFAULT_ANCHOR))
		var lst: Array = []
		for k in keys[ch]:
			lst.append(_parse(k, ch, anchor, eases))
		if lst[0][0] > 0.0:
			lst.push_front([0.0, Vector3.ZERO, "", FREE])
		if lst[-1][0] < length - 0.00001:
			var end: Array = [length, Vector3.ZERO, "", FREE]
			if bool(r.get("hold_end", false)):
				end = [length, lst[-1][1], "", lst[-1][3]]
			lst.append(end)
		var name: String = ch
		if mirror:
			name = ("L_" if ch.begins_with("R_") else "R_") + ch.substr(2)
			for kv in lst:
				kv[1] = _flip(kv[1])
				kv[3] = _mirror_anchor(kv[3])
		out[name] = lst
	return out


## Channel -> elbow-direction hint (character axes).
static func elbows(r: Dictionary, mirror: bool) -> Dictionary:
	var out := {}
	for ch in r.get("elbows", {}):
		var a: Array = r["elbows"][ch]
		var v := Vector3(a[0], a[1], a[2])
		if mirror:
			out[("L_" if String(ch).begins_with("R_") else "R_") + String(ch).substr(2)] = _flip(v)
		else:
			out[ch] = v
	return out


static func _flip(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, v.z)


static func _mirror_anchor(a: String) -> String:
	match a:
		"hip_l": return "hip_r"
		"hip_r": return "hip_l"
		"over_l_shoulder": return "over_r_shoulder"
		"over_r_shoulder": return "over_l_shoulder"
	return a


## Which two keys time t lies between and how far along (eased).
static func sample(lst: Array, t: float, interp: String, ease_fn: Callable) -> Dictionary:
	var i := 0
	while i < lst.size() - 2 and t >= lst[i + 1][0]:
		i += 1
	var k0: Array = lst[i]
	var k1: Array = lst[mini(i + 1, lst.size() - 1)]
	var span: float = k1[0] - k0[0]
	var u := 1.0 if span <= 0.0 else clampf((t - k0[0]) / span, 0.0, 1.0)
	var name: String = k1[2]
	if name == "":
		name = "linear" if interp == "linear" else "inout"
	return {"from": k0, "to": k1, "a": float(ease_fn.call(name, u))}


# ------------------------------------------------------------------ solving

## Changes the arm rotations in base (pose_lib's angle-posed result) to meet the samples.
## rig: PoseLib. samples: channel -> sample(). Returns the new local rotations.
static func apply(rig: Object, base: Dictionary, samples: Dictionary, elbow_hints: Dictionary, t: float) -> Array[Quaternion]:
	var q: Array[Quaternion] = []
	q.assign(base["q"])
	for side in ["Left", "Right"]:
		var p: String = side.left(1) + "_"
		var pos: Dictionary = samples.get(p + "HandPos", {})
		var blade: Dictionary = samples.get(p + "Blade", {})
		if not pos.is_empty() or not blade.is_empty():
			_arm(rig, base["g"], q, side, pos, blade, elbow_hints.get(p + "HandPos", null), t)
	return q


static func _rot(x: Transform3D) -> Quaternion:
	return x.basis.get_rotation_quaternion()


## World position of an anchor plus offset, moving rigidly with its bone.
static func anchor_point(rig: Object, g: Array, anchor: String, offset: Vector3) -> Vector3:
	var s: float = rig.pos_scale
	var hips: int = rig.hmap["Hips"]
	var chest: int = rig.hmap.get("UpperChest", rig.hmap.get("Chest", rig.hmap["Spine"]))
	var h: Vector3 = rig.rest_g[hips].origin
	var ls: Vector3 = rig.rest_g[rig.hmap["LeftUpperArm"]].origin
	var rs: Vector3 = rig.rest_g[rig.hmap["RightUpperArm"]].origin
	var sh := (ls + rs) * 0.5
	var bone := chest
	var at := Vector3.ZERO
	match anchor:
		"chest": at = Vector3(h.x, sh.y - 0.10 * s, sh.z + 0.16 * s)
		"front": at = Vector3(h.x, sh.y - 0.15 * s, sh.z + 0.40 * s)
		"over_l_shoulder": at = ls + Vector3(0, 0.18, -0.04) * s
		"over_r_shoulder": at = rs + Vector3(0, 0.18, -0.04) * s
		"head":
			bone = rig.hmap["Head"]
			at = rig.rest_g[bone].origin + Vector3(0, 0.07, 0.13) * s
		"hip_l", "hip_r":
			bone = hips
			at = h + Vector3(0.18 if anchor == "hip_l" else -0.18, 0.0, 0.16) * s
		"low_front":
			bone = hips
			at = h + Vector3(0, 0.02, 0.35) * s
	return (g[bone] as Transform3D) * (rig.rest_g[bone].affine_inverse() * (at + offset * s))


static func _turn(from: Vector3, to: Vector3, a: float, via_axis: Vector3) -> Quaternion:
	if from.dot(to) < -0.99:     # opposite directions: say which way round
		var axis := from.cross(via_axis)
		if axis.length() < 0.01:
			axis = from.cross(Vector3.UP)
		return Quaternion(axis.normalized(), from.angle_to(to) * a)
	var full := Quaternion(from, to)
	return Quaternion(full.get_axis().normalized(), full.get_angle() * a) if full.get_angle() > 0.00001 else Quaternion.IDENTITY


static func _frame(x: Vector3, n: Vector3) -> Basis:
	var y := (n - x * x.dot(n)).normalized()
	return Basis(x, y, x.cross(y))


## Palm point in the Hand bone's own frame.
static func _palm(rig: Object, side: String) -> Vector3:
	var hand: int = rig.hmap[side + "Hand"]
	var inv: Basis = rig.rest_g[hand].basis.inverse()
	if rig.grip_offset.has(side):
		return inv * (rig.grip_offset[side] as Vector3)
	var wrist: Vector3 = rig.rest_g[hand].origin
	var s: float = rig.pos_scale
	if rig.hmap.has(side + "MiddleProximal"):
		return inv * ((rig.rest_g[rig.hmap[side + "MiddleProximal"]].origin - wrist) * PALM_ALONG + Vector3(0, -PALM_DROP * s, 0))
	var lo: Vector3 = rig.rest_g[rig.hmap[side + "LowerArm"]].origin
	return inv * ((wrist - lo).normalized() * PALM_DEFAULT * s)


static func _arm(rig: Object, g: Array, q: Array[Quaternion], side: String, pos: Dictionary, blade: Dictionary, hint: Variant, t: float) -> void:
	var up: int = rig.hmap[side + "UpperArm"]
	var lo: int = rig.hmap[side + "LowerArm"]
	var hand: int = rig.hmap[side + "Hand"]
	var par: int = rig.parent[up]
	var par_q := Quaternion.IDENTITY if par < 0 else _rot(g[par])
	var shoulder: Vector3 = (g[up] as Transform3D).origin
	# rotations of any in-between bones (twist bones) stay as posed
	var mid_lo := _rot(g[up]).inverse() * _rot(g[rig.parent[lo]])
	var mid_hand := _rot(g[lo]).inverse() * _rot(g[rig.parent[hand]])
	var fk_up := q[up]
	var fk_lo := q[lo]
	var fk_hand := q[hand]

	var weight := 0.0
	var target := Vector3.ZERO
	if not pos.is_empty():
		var k0: Array = pos["from"]
		var k1: Array = pos["to"]
		var a: float = pos["a"]
		var free0: bool = k0[3] == FREE
		var free1: bool = k1[3] == FREE
		if not (free0 and free1):
			var t0 := Vector3.ZERO if free0 else anchor_point(rig, g, k0[3], k0[1])
			var t1 := Vector3.ZERO if free1 else anchor_point(rig, g, k1[3], k1[1])
			if free0:
				target = t1
				weight = a
			elif free1:
				target = t0
				weight = 1.0 - a
			else:      # an arc round the shoulder: turn the direction, change the distance
				var d0 := t0 - shoulder
				var d1 := t1 - shoulder
				var turn := _turn(d0.normalized(), d1.normalized(), a, Vector3(0, 0, 1))
				target = shoulder + (turn * d0.normalized()) * lerpf(d0.length(), d1.length(), a)
				weight = 1.0

	if weight > 0.00001:
		var chest: int = rig.hmap.get("UpperChest", rig.hmap.get("Chest", rig.hmap["Spine"]))
		var body := _rot(g[chest]) * _rot(rig.rest_g[chest]).inverse()
		var sign := 1.0 if side == "Left" else -1.0
		var pole: Vector3 = hint if hint != null else ELBOW_POLE * Vector3(sign, 1, 1)
		if hint == null:   # reaching across the body: the elbow comes forward, clear of the chest
			var inward: float = -sign * (body.inverse() * (target - shoulder)).x
			pole.z = lerpf(ELBOW_POLE.z, CROSS_POLE_Z, clampf(inward / (CROSS_REACH * rig.pos_scale), 0.0, 1.0))
		pole = body * pole.normalized()
		var palm := _palm(rig, side)
		var forearm_q := _rot(g[lo])
		var hand_q := forearm_q * mid_hand * fk_hand
		var res: Array = []
		for i in 8:
			var wrist := target - hand_q * palm
			res = _two_bone(rig, side, shoulder, wrist, pole)
			hand_q = _hand(rig, side, res[1], mid_hand, fk_hand, res[2], blade, -1.0)[1]
		if res[3] > 0.02 * rig.pos_scale and weight > 0.99:
			rig.warn("%s hand target is out of reach by %.2f m" % [side, res[3]], t)
		var up_q: Quaternion = res[0]
		var lo_q: Quaternion = res[1]
		var new_up := par_q.inverse() * up_q
		var new_lo := (up_q * mid_lo).inverse() * lo_q
		q[up] = fk_up.slerp(new_up, weight)
		q[lo] = fk_lo.slerp(new_lo, weight)

	if not blade.is_empty():
		var lo_parent := par_q * q[up] * mid_lo
		var lo_q := lo_parent * q[lo]
		var elbow := shoulder + (par_q * q[up]) * _rot(g[up]).inverse() * ((g[lo] as Transform3D).origin - shoulder)
		var wrist_dir: Vector3 = (lo_q * _rot(g[lo]).inverse() * ((g[hand] as Transform3D).origin - (g[lo] as Transform3D).origin)).normalized()
		var res := _hand(rig, side, lo_q, mid_hand, fk_hand, wrist_dir, blade, t)
		q[lo] = lo_parent.inverse() * (res[0] as Quaternion)
		q[hand] = ((res[0] as Quaternion) * mid_hand).inverse() * (res[1] as Quaternion)


## Upper and lower arm global rotations that put the wrist at `wrist`.
## Returns [upper, lower, forearm direction, metres the target was out of reach].
static func _two_bone(rig: Object, side: String, shoulder: Vector3, wrist: Vector3, pole: Vector3) -> Array:
	var up: int = rig.hmap[side + "UpperArm"]
	var lo: int = rig.hmap[side + "LowerArm"]
	var hand: int = rig.hmap[side + "Hand"]
	var a0: Vector3 = rig.rest_g[up].origin
	var b0: Vector3 = rig.rest_g[lo].origin
	var c0: Vector3 = rig.rest_g[hand].origin
	var l1 := (b0 - a0).length()
	var l2 := (c0 - b0).length()
	var to := wrist - shoulder
	var dist := clampf(to.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.9995)
	var dir := to.normalized()
	var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var side_way := pole - dir * dir.dot(pole)
	if side_way.length() < 0.1:
		side_way = Vector3(0, 0, -1) - dir * dir.dot(Vector3(0, 0, -1))
	side_way = side_way.normalized()
	var elbow := shoulder + dir * a + side_way * h
	var u1 := (elbow - shoulder).normalized()
	var f1 := (shoulder + dir * dist - elbow).normalized()
	# the elbow hinge: at the canonical rest the forearm bends toward +Z
	var canon := (rig.eff[up] as Quaternion) * _rot(rig.rest_g[up]).inverse()
	var u0 := canon * (b0 - a0).normalized()
	var f0 := canon * (c0 - b0).normalized()
	var n0 := u0.cross(Vector3(0, 0, 1)).normalized()
	var flex := -side_way - u1 * u1.dot(-side_way)
	var n1 := u1.cross(flex.normalized())
	var du := _frame(u1, n1) * _frame(u0, n0).inverse()
	var dl := _frame(f1, n1) * _frame(f0, n0).inverse()
	return [du.get_rotation_quaternion() * rig.eff[up], dl.get_rotation_quaternion() * rig.eff[lo], f1,
		maxf(to.length() - (l1 + l2), 0.0)]


## Forearm and hand global rotations with the blade aim applied. t < 0: no warnings.
static func _hand(rig: Object, side: String, lo_q: Quaternion, mid: Quaternion, fk_hand: Quaternion, forearm: Vector3, blade: Dictionary, t: float) -> Array:
	var neutral := lo_q * mid * fk_hand
	if blade.is_empty():
		return [lo_q, neutral]
	var k0: Array = blade["from"]
	var k1: Array = blade["to"]
	var a: float = blade["a"]
	var free0: bool = k0[3] == FREE
	var free1: bool = k1[3] == FREE
	if free0 and free1:
		return [lo_q, neutral]
	var want: Vector3
	var weight := 1.0
	if free0:
		want = (k1[1] as Vector3).normalized()
		weight = a
	elif free1:
		want = (k0[1] as Vector3).normalized()
		weight = 1.0 - a
	else:
		var d0 := (k0[1] as Vector3).normalized()
		want = _turn(d0, (k1[1] as Vector3).normalized(), a, Vector3.UP) * d0
	if weight <= 0.00001:
		return [lo_q, neutral]
	var hand: int = rig.hmap[side + "Hand"]
	var axis: Vector3 = rig.rest_g[hand].basis.inverse() * (rig.blade_tip.get(side, Vector3(0, 0, 1)) as Vector3).normalized()
	axis = axis.normalized()
	# roll the forearm first, bend the wrist for the rest
	var now := neutral * axis
	var p0 := now - forearm * forearm.dot(now)
	var p1 := want - forearm * forearm.dot(want)
	var roll := 0.0
	if p0.length() > 0.05 and p1.length() > 0.05:
		roll = p0.normalized().signed_angle_to(p1.normalized(), forearm) * minf(p1.length() / 0.4, 1.0)
	roll = clampf(roll, -deg_to_rad(TWIST_MAX_DEG), deg_to_rad(TWIST_MAX_DEG))
	var rolled := Quaternion(forearm.normalized(), roll) * neutral
	var from := (rolled * axis).normalized()
	var bend := from.angle_to(want)
	var share := 1.0
	if bend > deg_to_rad(WRIST_MAX_DEG):
		share = deg_to_rad(WRIST_MAX_DEG) / bend
		if t >= 0.0 and weight > 0.99:
			rig.warn("%s wrist clamped: the blade misses its direction by %d degrees" % [side, int(rad_to_deg(bend) - WRIST_MAX_DEG)], t)
	var aimed := _turn(from, want, share, Vector3.UP) * rolled
	var lo_new := Quaternion(forearm.normalized(), roll * 0.5 * weight) * lo_q
	return [lo_new, neutral.slerp(aimed, weight)]

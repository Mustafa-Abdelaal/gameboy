extends RefCounted
## Position-based arm posing for recipes (docs/pipeline/authoring-animations.md, "Placing the
## hands"): R_HandPos / L_HandPos put the fist at a point relative to a spot on the body (two-bone
## arm IK: the elbow is worked out), R_Blade / L_Blade turn the wrist so the held prop points a
## given way. Used by pose_lib.gd; recipes without these channels never get here. This file reads the
## channels; arm_path.gd works out the arm for the whole clip at once.

const ArmPath := preload("res://tools/anim/arm_path.gd")
const Motion := preload("res://tools/anim/motion.gd")

const POS_CHANNELS: PackedStringArray = ["R_HandPos", "L_HandPos"]
const BLADE_CHANNELS: PackedStringArray = ["R_Blade", "L_Blade"]
const CHANNELS: PackedStringArray = ["R_HandPos", "L_HandPos", "R_Blade", "L_Blade"]
const ANCHORS: PackedStringArray = ["chest", "head", "hip_l", "hip_r", "front", "over_r_shoulder", "over_l_shoulder", "low_front"]
const DEFAULT_ANCHOR := "chest"
const FREE := "free"                    # "this arm goes back to its angle channels"

# Tool numbers (posing limits and rig shape), metres on the reference rig, not gameplay.
const PALM_ALONG := 0.85                # fist centre: this far from the wrist to the middle finger knuckle
const PALM_DROP := 0.02                 # and this far below it
const PALM_DEFAULT := 0.07              # no finger bones: this far along the forearm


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
				var word: Variant = k[-1] if k is Array and not (k as Array).is_empty() else null
				if word is String and not eases.has(word) and Motion.feel_words().has(word):
					bad.append("%s.%s: '%s' does nothing on a hand placed by position or on a blade; use one of %s there" % [
						nm, ch, word, ", ".join(eases)])
					break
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


## Which two keys time t lies between, how far along (eased), and the number of the first key.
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
	return {"from": k0, "to": k1, "a": float(ease_fn.call(name, u)), "i": i}


# ------------------------------------------------------------------ solving

## Changes the arm rotations in solved (pose_lib's angle-posed frames, one per time) to meet the
## hand channels. rig: PoseLib. chans: channels(). ease_fn: pose_lib's ease_amount.
static func apply(rig: Object, solved: Array, times: Array, chans: Dictionary, elbow_hints: Dictionary, interp: String, ease_fn: Callable) -> void:
	for side in ["Left", "Right"]:
		var p: String = side.left(1) + "_"
		if not chans.has(p + "HandPos") and not chans.has(p + "Blade"):
			continue
		var samples := {p + "HandPos": [], p + "Blade": []}
		for ch in samples:
			if chans.has(ch):
				for t in times:
					samples[ch].append(sample(chans[ch], t, interp, ease_fn))
		var arm := ArmPath.new()
		arm.setup(rig, side, _palm(rig, side))
		arm.run(solved, times, samples[p + "HandPos"], samples[p + "Blade"], elbow_hints.get(p + "HandPos", null),
			func(g: Array, anchor: String, offset: Vector3) -> Vector3: return anchor_point(rig, g, anchor, offset))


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

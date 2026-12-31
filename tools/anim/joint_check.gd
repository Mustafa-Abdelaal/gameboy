extends RefCounted
## One kind of check for clip_check.gd: elbows, knees, neck, back, wrists and shoulders against the limits in
## move_limits.json "joints". Everything is measured from where the joints are and how far a bone has turned from the
## model's rest pose, so it does not depend on which way a rig's bone axes point.
##
## A kind of check is a RefCounted with: setup(rig, model) -> error text or "", start(anim), sample(t, g) (g = the
## global transform of every bone, skeleton space), finish() -> Array of faults
## {"joint", "level": "WARN"|"FAIL", "value", "limit", "time", "ranges": [[from, to, peak], ...]}.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const LIMITS := "res://tools/anim/move_limits.json"
## Below this bend an elbow or knee has no direction to speak of (measurement noise, not a gameplay number).
const BEND_MIN_DEG := 8.0
## How clearly the bend must point against the hinge before it counts as backwards (-1 = straight against it).
const BACKWARDS_DOT := -0.3

var rig: RefCounted
var lim: Dictionary
var left := Vector3.RIGHT       # the model's own directions, read from the rest pose
var up := Vector3.UP
var fwd := Vector3.BACK
var chest := 0                  # the highest back bone
var hinge := {}                 # upper bone index -> hinge axis in its own frame
var rest_dir := {}              # joint bone index -> direction to the next joint, in its parent's frame
var _found := {}                # joint name -> {"value", "time", "ranges"}
var _step := 0.0


func setup(pose_rig: RefCounted, _model: Node) -> String:
	rig = pose_rig
	var data: Variant = PoseLib.load_json(LIMITS)
	if data == null or not data.has("joints"):
		return "no \"joints\" block in %s" % LIMITS
	lim = data["joints"]
	_step = 1.0 / float(lim["sample_fps"])
	var g: Array = rig.rest_g
	chest = _bone("UpperChest") if rig.hmap.has("UpperChest") else (_bone("Chest") if rig.hmap.has("Chest") else _bone("Spine"))
	up = (g[_bone("Head")].origin - g[rig.hips_idx].origin).normalized()
	var across: Vector3 = g[_bone("LeftUpperArm")].origin - g[_bone("RightUpperArm")].origin
	left = (across - up * across.dot(up)).normalized()
	fwd = left.cross(up).normalized()
	for s: String in PoseLib.SIDES:
		_set_hinge(_bone(s + "UpperArm"), _bone(s + "LowerArm"), fwd)       # an elbow folds forward
		_set_hinge(_bone(s + "UpperLeg"), _bone(s + "LowerLeg"), -fwd)      # a knee folds backward
		var tip := _finger(s)
		if tip >= 0:
			rest_dir[_bone(s + "Hand")] = _dir(g, _bone(s + "LowerArm"), _bone(s + "Hand"), tip)
		if rig.hmap.has(s + "Shoulder"):
			var sh := _bone(s + "Shoulder")
			rest_dir[sh] = _dir(g, rig.parent[sh], sh, _bone(s + "UpperArm"))
	return ""


func _bone(human: String) -> int:
	return rig.hmap[human]


func _finger(side: String) -> int:
	for f: String in ["MiddleProximal", "IndexProximal", "RingProximal"]:
		if rig.hmap.has(side + f):
			return _bone(side + f)
	return -1


## Direction from bone a to bone b, seen in the frame of bone `frame`.
func _dir(g: Array, frame: int, a: int, b: int) -> Vector3:
	return ((g[frame] as Transform3D).basis.orthonormalized().inverse() * (g[b].origin - g[a].origin)).normalized()


func _set_hinge(upper: int, lower: int, folds_to: Vector3) -> void:
	var a: Vector3 = (rig.rest_g[lower].origin - rig.rest_g[upper].origin).normalized()
	var f := (folds_to - a * folds_to.dot(a)).normalized()
	hinge[upper] = (rig.rest_g[upper] as Transform3D).basis.orthonormalized().inverse() * a.cross(f).normalized()


func start(_anim: Animation) -> void:
	_found = {}


func sample(t: float, g: Array) -> void:
	for s: String in PoseLib.SIDES:
		var side := s.to_lower() + " "
		_fold(t, g, side + "elbow", "elbow", _bone(s + "UpperArm"), _bone(s + "LowerArm"), _bone(s + "Hand"))
		_fold(t, g, side + "knee", "knee", _bone(s + "UpperLeg"), _bone(s + "LowerLeg"), _bone(s + "Foot"))
		var hand := _bone(s + "Hand")
		if rest_dir.has(hand):
			var now := _dir(g, _bone(s + "LowerArm"), hand, _finger(s))
			_over(t, side + "wrist bent", "wrist_bent", rad_to_deg(now.angle_to(rest_dir[hand])))
		if rig.hmap.has(s + "Shoulder"):
			var sh := _bone(s + "Shoulder")
			var now2 := _dir(g, rig.parent[sh], sh, _bone(s + "UpperArm"))
			_over(t, side + "shoulder turned", "shoulder_turned", rad_to_deg(now2.angle_to(rest_dir[sh])))
		var arm: Vector3 = (g[_bone(s + "LowerArm")].origin - g[_bone(s + "UpperArm")].origin).normalized()
		var seen := _turn(g, chest).inverse() * arm
		_over(t, side + "upper arm behind the body", "upper_arm_behind", rad_to_deg(asin(clampf(-seen.dot(fwd), -1.0, 1.0))))
	_trunk(t, "back", _turn(g, rig.hips_idx).inverse() * _turn(g, chest))
	_trunk(t, "neck", _turn(g, chest).inverse() * _turn(g, _bone("Head")))


## How far bone i has turned from its rest pose, in the model's rest directions.
func _turn(g: Array, i: int) -> Basis:
	return (g[i] as Transform3D).basis.orthonormalized() * (rig.rest_g[i] as Transform3D).basis.orthonormalized().inverse()


func _fold(t: float, g: Array, name: String, kind: String, a: int, b: int, c: int) -> void:
	var u: Vector3 = g[b].origin - g[a].origin
	var v: Vector3 = g[c].origin - g[b].origin
	var bend := rad_to_deg(u.angle_to(v))
	if bend <= BEND_MIN_DEG:
		return
	var axis: Vector3 = (g[a] as Transform3D).basis.orthonormalized() * (hinge[a] as Vector3)
	var need := u.cross(v).normalized()
	_over(t, name + " bent too far", kind + "_bent", bend)
	if need.dot(axis) >= BACKWARDS_DOT or bend <= float(lim[kind + "_backwards"][0]):
		return
	# The joint folds against the way the upper bone faces. By itself that proves nothing: a hand on the hip looks right
	# with the upper arm bone left unturned. It is wrong when the whole limb would have to turn further than it can,
	# either to make this bend or the way the clip has turned the bone (that wrings the skin).
	var from := _turn(g, chest if kind == "elbow" else rig.hips_idx)
	var limb := u.normalized()
	var rest_limb: Vector3 = (rig.rest_g[b].origin - rig.rest_g[a].origin).normalized()
	var rest_axis: Vector3 = (rig.rest_g[a] as Transform3D).basis.orthonormalized() * (hinge[a] as Vector3)
	var plain := from * (Basis(Quaternion(rest_limb, from.inverse() * limb)) * rest_axis)    # the limb aimed there, not turned
	var turned := rad_to_deg(maxf(absf(plain.signed_angle_to(need, limb)), absf(plain.signed_angle_to(axis - limb * axis.dot(limb), limb))))
	if turned > float(lim[kind + "_turned"][0]) and bend <= float(lim[kind + "_backwards"][1]):
		_over(t, name + " bent a little the wrong way", kind + "_backwards", bend)    # barely past straight: a warning
	elif turned > float(lim[kind + "_turned"][0]):
		_over(t, name + " bent the wrong way, limb twisted", kind + "_turned", turned)
	else:
		_over(t, name + " folds across the upper bone's twist", kind + "_across", rad_to_deg(need.angle_to(axis)))


## The back or the neck: a lean forward or back, a bend to the side and a twist.
func _trunk(t: float, part: String, turn: Basis) -> void:
	var q := turn.get_rotation_quaternion()
	if q.w < 0.0:
		q = -q
	var about := Vector3(q.x, q.y, q.z).dot(up)
	var twist := Quaternion(up.x * about, up.y * about, up.z * about, q.w).normalized()
	var top := (q * twist.inverse()) * up
	var lean := rad_to_deg(atan2(top.dot(fwd), top.dot(up)))
	_over(t, part + " leaning forward", part + "_forward", lean)
	_over(t, part + " leaning back", part + "_back", -lean)
	_over(t, part + " bent to the side", part + "_side", absf(rad_to_deg(asin(clampf(top.dot(left), -1.0, 1.0)))))
	_over(t, part + " twisted", part + "_twist", absf(rad_to_deg(2.0 * atan2(about, q.w))))


func _over(t: float, joint: String, key: String, value: float) -> void:
	if value <= float(lim[key][0]):
		return
	if not _found.has(joint):
		_found[joint] = {"key": key, "value": value, "time": t, "ranges": []}
	var f: Dictionary = _found[joint]
	if value > f["value"]:
		f["value"] = value
		f["time"] = t
	var ranges: Array = f["ranges"]
	if not ranges.is_empty() and t - ranges[-1][1] <= _step * 1.5:
		ranges[-1][1] = t
		ranges[-1][2] = maxf(ranges[-1][2], value)
	else:
		ranges.append([t, t, value])


func finish() -> Array:
	var out: Array = []
	for joint: String in _found:
		var f: Dictionary = _found[joint]
		var pair: Array = lim[f["key"]]
		var ranges: Array = []
		for r: Array in f["ranges"]:
			ranges.append([snappedf(r[0], 0.001), snappedf(r[1], 0.001), roundf(r[2])])
		out.append({"joint": joint, "level": "FAIL" if f["value"] > float(pair[1]) else "WARN", "value": roundf(f["value"]),
			"limit": pair[0], "broken": pair[1], "time": snappedf(f["time"], 0.01), "ranges": ranges})
	return out

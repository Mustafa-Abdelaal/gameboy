extends RefCounted
## One kind of check for clip_check.gd: is a forearm, a hand or a held weapon inside the body or the clothes?
## The shapes are two sets, and a point is as deep as the deeper of the two says:
## - the body and skirt fitted from the model's own mesh at rest (body_clearance.gd: thin slices that reach as far
##   as the cloth does, each moving with its hips, back or leg bone, so a wide dress makes a wide shape);
## - the capsules the hero already has to keep hair out of the body (content/presentation/<id>_cloth.tres).
##   They are only read: hair and cloth physics are not touched.
## Depth = how far the middle of the limb (the bone line) is under that surface. Limits: move_limits.json "inside".
## Cloth that swings in the game is taken at its rest shape, and a weapon is taken as it hangs in the hand (not
## as a move's cues steer or draw it): in a clip whose move steers the weapon by cues the weapon is not judged at
## all, and in an idle variation that puts it away on the back it is judged there.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const BodyClearance := preload("res://tools/anim/body_clearance.gd")
const BodyExempt := preload("res://tools/anim/body_exempt.gd")
const LIMITS := "res://tools/anim/move_limits.json"
const CLOTH := "res://content/presentation/%s_cloth.tres"
const SKIN := "res://content/skins/%s_default.tres"
const TIMELINE := "res://content/presentation/timelines/%s.tres"
## Points taken on one weapon mesh (how finely it is sampled, not a gameplay number).
const WEAPON_POINTS := 40

var clip := ""                 # set by clip_runner.gd; only weapon_shown_in needs it
var rig: RefCounted
var lim: Dictionary
var body: RefCounted
var capsules: Array = []       # [bone, offset, half length, radius]
var weapons: Array = []        # [hand bone, name, points in the hand bone's frame]
var shown_in: Array = []       # weapon_shown_in: empty = the weapons are always in the hands
var steered := {}              # clip -> true: the move's cues place the weapon, so where it is can't be read here
var stowed := {}               # idle clip -> [bone, place, from, until]: the right weapon is put away for a while
var deepest := {}              # fault name -> the point (skeleton space) at its worst moment, for stills
var _found := {}
var _open := {}                # fault name -> [from, to, peak, peak time, peak point]
var _step := 0.0


func setup(pose_rig: RefCounted, model: Node) -> String:
	rig = pose_rig
	var data: Variant = PoseLib.load_json(LIMITS)
	if data == null or not data.has("inside"):
		return "no \"inside\" block in %s" % LIMITS
	lim = data["inside"]
	var cid := BodyExempt.id_for_model(model.scene_file_path)
	body = BodyClearance.new()
	var err: String = body.setup(model, rig)
	if err != "":
		return err
	if ResourceLoader.exists(CLOTH % cid):
		_add_capsules((load(CLOTH % cid) as Resource).get("colliders"))
	if ResourceLoader.exists(SKIN % cid):
		var skin: Resource = load(SKIN % cid)
		shown_in = (skin.get("weapon_shown_in") as Array)
		_read_moves(skin)
		_add_weapon(skin.get("weapon_scene"), "RightHand", skin.get("weapon_offset"), skin.get("weapon_rotation_degrees"))
		_add_weapon(skin.get("offhand_weapon_scene"), "LeftHand", skin.get("offhand_weapon_offset"),
			skin.get("offhand_weapon_rotation_degrees"))
	return ""


func _read_moves(skin: Resource) -> void:
	var moves: Dictionary = skin.get("move_anims")
	for move: StringName in moves:
		if not ResourceLoader.exists(TIMELINE % move):
			continue
		if (load(TIMELINE % move).get("cues") as Array).any(func(c: Resource) -> bool: return c.get("kind") == &"steer"):
			for c: StringName in moves[move]:
				steered[String(c)] = true
	for v: Resource in skin.get("idle_variations"):
		var bone: int = rig.sk.find_bone(v.get("weapon_bone"))
		if bone >= 0:
			var turn: Vector3 = v.get("weapon_rotation_degrees")
			stowed[String(v.get("clip"))] = [bone, Transform3D(Basis.from_euler(turn * (PI / 180.0)), v.get("weapon_offset")),
				v.get("weapon_from"), v.get("weapon_until")]


func _add_capsules(list: Array) -> void:
	for c: Dictionary in list:
		var name := String(c["bone"])
		var bone: int = rig.sk.find_bone(name)
		if bone < 0 or name.contains("Arm") or name.contains("Hand"):
			continue            # an arm is never "inside" itself
		var radius := float(c["radius"])
		capsules.append([bone, c.get("offset", Vector3.ZERO), maxf(float(c["height"]) * 0.5 - radius, 0.0), radius])


func _add_weapon(scene: PackedScene, hand: String, offset: Vector3, degrees: Vector3) -> void:
	if scene == null or not rig.hmap.has(hand):
		return
	var root := scene.instantiate() as Node3D
	var place := Transform3D(Basis.from_euler(degrees * (PI / 180.0)), offset)
	var points := PackedVector3Array()
	var meshes: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.append(root)
	for mi: MeshInstance3D in meshes:
		if mi.mesh == null:
			continue
		var to_root := Transform3D.IDENTITY
		var n: Node3D = mi
		while n != root:
			to_root = n.transform * to_root
			n = n.get_parent() as Node3D
		var faces := mi.mesh.get_faces()
		var every := maxi(faces.size() / WEAPON_POINTS, 1)
		for i in range(0, faces.size(), every):
			points.append(root.transform * (to_root * faces[i]))
	root.free()
	if not points.is_empty():
		weapons.append([rig.hmap[hand], hand.trim_suffix("Hand").to_lower() + " weapon", points, place])


func start(_anim: Animation) -> void:
	_found = {}
	_open = {}
	deepest = {}
	_step = 0.0


func sample(t: float, g: Array) -> void:
	var now := {}                     # fault name -> [depth in cm, point]
	for side: String in PoseLib.SIDES:
		var name := side.to_lower() + " "
		var elbow: Vector3 = g[rig.hmap[side + "LowerArm"]].origin
		var hand: Transform3D = g[rig.hmap[side + "Hand"]]
		for f: float in [0.25, 0.5, 0.75]:
			_test(now, name + "forearm", elbow.lerp(hand.origin, f), g)
		var knuckle: Vector3 = hand * (body.knuckle[side] as Vector3)
		_test(now, name + "hand", hand.origin, g)
		_test(now, name + "hand", knuckle, g)
		if rig.hmap.has(side + "MiddleDistal"):
			_test(now, name + "hand", g[rig.hmap[side + "MiddleDistal"]].origin, g)
	if (shown_in.is_empty() or StringName(clip) in shown_in) and not steered.has(clip):
		for w: Array in weapons:
			var at: Transform3D = (g[w[0]] as Transform3D) * (w[3] as Transform3D)
			var away: Array = stowed.get(clip, [])
			var put_away: bool = not away.is_empty() and w[1] == "right weapon" and t >= away[2] and t < away[3]
			if put_away:
				at = (g[away[0]] as Transform3D) * (away[1] as Transform3D)
			for p: Vector3 in w[2]:
				# the part in the fist is the hand's business
				if put_away or ((w[3] as Transform3D) * p).length() > float(lim["grip_m"]):
					_test(now, w[1], at * p, g)
	for key: String in now:
		if _open.has(key) and t - _open[key][1] > _step_of(t) * 1.5:
			_close(key)
		if not _open.has(key):
			_open[key] = [t, t, now[key][0], t, now[key][1]]
			continue
		var run: Array = _open[key]
		run[1] = t
		if now[key][0] > run[2]:
			run[2] = now[key][0]
			run[3] = t
			run[4] = now[key][1]
	_step = t


## The time between this picture and the one before.
func _step_of(t: float) -> float:
	return maxf(t - _step, 0.001)


## Keeps the deepest point of each limb in each thing, when it is past the warning depth.
func _test(now: Dictionary, part: String, p: Vector3, g: Array) -> void:
	var hit := depth(p, g)
	var cm: float = hit[0] * 100.0
	if cm <= float(lim["weapon_cm" if part.ends_with("weapon") else "arm_cm"][0]):
		return
	var key := "%s in %s" % [part, hit[1]]
	if not now.has(key) or cm > now[key][0]:
		now[key] = [cm, p]


## How far point p (skeleton space) is under the surface in pose g: [metres (negative = outside), what it is in].
func depth(p: Vector3, g: Array) -> Array:
	var best := -INF
	var what := ""
	for part: Dictionary in body.parts:
		var d: float = body._depth(p, g, 0.0, false, part)[0]
		if d > best:
			best = d
			what = _thing(part["bone"])
	for c: Array in capsules:
		var at: Transform3D = g[c[0]]
		var mid: Vector3 = at * (c[1] as Vector3)
		var along: Vector3 = at.basis.y.normalized() * float(c[2])
		var d: float = float(c[3]) - p.distance_to(Geometry3D.get_closest_point_to_segment(p, mid - along, mid + along))
		if d > best:
			best = d
			what = _thing(c[0])
	return [best, what]


func _thing(bone: int) -> String:
	var n := String(rig.hname.get(bone, rig.sk.get_bone_name(bone)))
	if n == "Head":
		return "the head"
	if n == "Hips":
		return "the hips or skirt"
	if n.ends_with("Leg"):
		return "the %s %s or skirt" % [n.substr(0, n.length() - 8).to_lower(), "thigh" if n.ends_with("UpperLeg") else "shin"]
	return "the chest or waist"


func _close(key: String) -> void:
	var run: Array = _open[key]
	_open.erase(key)
	var pair: Array = lim["weapon_cm" if key.contains("weapon in ") else "arm_cm"]
	if run[1] - run[0] < float(lim["min_seconds"]) - 0.001:
		return
	if not _found.has(key):
		_found[key] = {"value": 0.0, "time": 0.0, "ranges": [], "limit": pair}
	var f: Dictionary = _found[key]
	f["ranges"].append([snappedf(run[0], 0.001), snappedf(run[1], 0.001), snappedf(run[2], 0.1)])
	if run[2] > f["value"]:
		f["value"] = run[2]
		f["time"] = run[3]
		deepest[key] = run[4]


func finish() -> Array:
	for key: String in _open.keys():
		_close(key)
	var out: Array = []
	for key: String in _found:
		var f: Dictionary = _found[key]
		var pair: Array = f["limit"]
		out.append({"check": "inside", "joint": key, "level": "FAIL" if f["value"] > float(pair[1]) else "WARN",
			"value": snappedf(f["value"], 0.1), "limit": pair[0], "broken": pair[1], "time": snappedf(f["time"], 0.01),
			"ranges": f["ranges"],
			"at": [snappedf(deepest[key].x, 0.001), snappedf(deepest[key].y, 0.001), snappedf(deepest[key].z, 0.001)]})
	return out

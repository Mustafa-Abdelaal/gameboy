extends RefCounted
## Body clearance: keeps arms and hands out of the body, skirt and dress.
## Plain-language overview: docs/pipeline/authoring-animations.md, "Body clearance".
##
## setup() builds an invisible "outer layer" of the character once, from the rest-pose mesh:
## every vertex that belongs to the body (torso, hips, skirt, legs; not arms, hands, weapons,
## head, hair or loose props) is sorted into horizontal slices, and each slice stores how far the
## surface reaches in every direction around its middle. A wide skirt therefore makes wide slices.
## The layer is split into parts that move with their bone (hips, spine, chest, each leg).
##
## fix(anim) checks every frame (30 per second) of a baked clip: elbow, wrist, knuckles and the
## middle of each upper arm and forearm must stay outside the layer by about an arm's thickness.
## Where one is inside, the upper arm is turned away from the body at the shoulder (the forearm
## at the elbow too, if the shoulder alone would need a very big turn) just enough to get it out.
## The corrections fade in and out over a few frames so nothing pops, and only the upper-arm and
## forearm tracks are re-keyed. Hands held out in front of the body (sword thrusts) are outside
## the layer and are left alone: the test is "inside", not "close to".
##
## Big heads (Sonic): when the head is much taller than a human head (HEAD_BIG_RATIO), the head and
## neck join the layer as their own parts that move with the Neck and Head bones. Only the forearm,
## wrist and knuckles are tested against them (the upper arm and elbow sit right under a big head),
## and the fix is the same shoulder/elbow turn. Normal heads are left out, exactly as before.
##
## count(anim) is the same test without fixing; qa_library.gd reports it per clip.

const PoseLib := preload("res://tools/anim/pose_lib.gd")

# ---- tuning (tool numbers, not gameplay). Lengths are meters on the reference rig (Kiana) and
# ---- are scaled by the rig's size (PoseLib.pos_scale).
const SLICE_M := 0.05                 # height of one horizontal slice of the layer
const SECTORS := 24                   # directions stored around each slice (15 degrees apart)
const MIN_SLICE_POINTS := 8           # slices with fewer vertices are left empty (no layer there)
const ARM_WEIGHT_MAX := 0.2           # vertex with more skin weight on shoulder/arm/hand/weapon bones: not body
const OTHER_WEIGHT_MAX := 0.5         # same for neck/head/hair, feet, and bones outside the body (props)
const CARRIER_MIN_WEIGHT := 0.25      # a vertex also moves with every body bone it has this much weight on
const TOP_BELOW_SHOULDER_M := 0.08    # the layer stops this far below the shoulder joints (armpits stay free)
const FAR_BACK_M := 0.25              # vertices further behind the body's middle line are left out (wings, halo, cape tails)
const FAR_SIDE_M := 0.75              # vertices further out sideways than this are left out (big props)
const TORSO_SIDE_M := 0.02            # chest/spine vertices wider than the shoulder joints plus this are left out
                                      # (shoulder puffs, collars: the upper arm always sits next to them)
const TORSO_BELOW_HIPS_M := 0.05      # chest/spine vertices this far below the hips joint are left out (long hair, ribbons)
const CLEAR_UPPER_M := 0.015          # how far the middle of the upper arm must stay outside (arm thickness;
                                      # kept small because a hanging upper arm always brushes the chest side)
const CLEAR_ELBOW_M := 0.02
const CLEAR_FOREARM_M := 0.03
const CLEAR_WRIST_M := 0.025
const CLEAR_KNUCKLE_M := 0.015
const TRIGGER_M := 0.01               # a frame is fixed only when a point is deeper than this
const EPS_M := 0.003                  # extra push so a fixed point ends just outside
const SAMPLE_FPS := 30.0
const MAX_ITERS := 12                 # push steps per frame
const STEP_MAX_DEG := 15.0            # biggest single push step
const MAX_UPPER_DEG := 55.0           # past this shoulder turn, forearm points are fixed at the elbow
const MAX_LOWER_DEG := 60.0           # biggest elbow turn
const RAMP_S := 0.15                  # corrections fade in and out over this long (no popping)
const MIN_FIX_DEG := 0.5              # an arm whose correction never reaches this is left untouched
const ROUNDS := 3                     # fix, smooth, re-check; repeat while something is still inside
const HEAD_BIG_RATIO := 0.5           # the head joins the layer when its height (neck joint to top of the head)
                                      # is more than this share of the hips height (human heads 0.24-0.37, Sonic 0.83)
const HEAD_WEIGHT_MIN := 0.5          # a vertex is head when at least this share of its skin weight is on neck/head/hair bones
const HEAD_BELOW_NECK_M := 0.03       # the head layer starts this far below the neck joint (long hair below is left out)
const HEAD_FAR_M := 1.0               # head vertices further than this from the head's middle line are left out
                                      # (big enough to keep Sonic's quills: they are part of the head's outline)

const SEG_UPPER := 0
const SEG_LOWER := 1

var rig: PoseLib
var k := 1.0                          # rig size factor
var parts: Array = []                 # [{"bone": int, "y0": float, "head": bool, "slices": Array (null or {"c": Vector2, "r": PackedFloat32Array})}]
var n_points := 0
var head_ratio := 0.0                 # head height / hips height (rest pose)
var head_on := false                  # the head is big, so it is part of the layer
var n_head_points := 0
var knuckle := {}                     # side -> Vector3 knuckle point in the Hand bone's frame (rest)
var error := ""
## Name patterns left out of the layer (loose cloth a hand may brush): bones (and everything under
## them), mesh node names and material names; `*` wildcards, case ignored. Set before setup(); empty
## keeps the layer as before. Filled from content/clip_marks/fit_limits.tres by tools/anim/body_exempt.gd.
var exempt := PackedStringArray()
var n_exempt_points := 0
var _axis_lo := Vector3.ZERO          # body middle line: hips joint ...
var _axis_hi := Vector3.ZERO          # ... to head joint (rest pose)
var _torso := {}                      # bone index of Spine, Chest, UpperChest -> true
var _torso_side := 0.0                # widest a chest/spine vertex may sit from the middle line
var _torso_min_y := 0.0               # lowest a chest/spine vertex may sit
var _head_cls := PackedInt32Array()   # bone -> its Neck or Head bone (hair, eyes, jaw included), -1 otherwise


# ------------------------------------------------------------------ building the layer

## Builds the layer from the skinned meshes under model_root that use the rig's skeleton.
## Returns "" or a plain error (then fix() and count() do nothing).
func setup(model_root: Node, p_rig: PoseLib) -> String:
	rig = p_rig
	k = rig.pos_scale
	var sk: Skeleton3D = rig.sk
	var cls := _classify_bones()
	_head_cls = _classify_head_bones()
	_axis_lo = rig.rest_g[rig.hips_idx].origin
	_axis_hi = rig.rest_g[rig.hmap["Head"]].origin
	for h in ["Spine", "Chest", "UpperChest"]:
		if rig.hmap.has(h):
			_torso[rig.hmap[h]] = true
	_torso_side = TORSO_SIDE_M * k
	for side in PoseLib.SIDES:
		var ua: Vector3 = rig.rest_g[rig.hmap[side + "UpperArm"]].origin
		_torso_side = maxf(_torso_side, absf(ua.x - _axis_at(ua.y).x) + TORSO_SIDE_M * k)
	_torso_min_y = _axis_lo.y - TORSO_BELOW_HIPS_M * k
	var pts := {}                          # carrier bone -> PackedVector3Array
	var head_pts := {}                     # Neck or Head bone -> PackedVector3Array
	for node in model_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.get_node_or_null(mi.skeleton) != sk:
			continue
		var binds := _binds(mi)
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			if _exempt_surface(mi, s):
				n_exempt_points += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				continue
			if arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_WEIGHTS] == null:
				continue
			_add_surface(arr, binds, cls, pts, head_pts)
	var top := minf(rig.rest_g[rig.hmap["LeftUpperArm"]].origin.y, rig.rest_g[rig.hmap["RightUpperArm"]].origin.y) \
		- TOP_BELOW_SHOULDER_M * k
	parts.clear()
	for c in pts:
		var part := _build_part(int(c), pts[c], -INF, top)
		if not part.is_empty():
			parts.append(part)
	if parts.is_empty():
		error = "no body vertices found (no skinned mesh on this skeleton?)"
		return error
	# the head joins the layer only when it is big (Sonic); normal heads stay out, as before
	var neck_y: float = rig.rest_g[rig.hmap.get("Neck", rig.hmap["Head"])].origin.y
	var head_lo := neck_y - HEAD_BELOW_NECK_M * k
	var head_top := -INF
	for c in head_pts:
		for v in head_pts[c]:
			if v.y >= head_lo:
				head_top = maxf(head_top, v.y)
	var hips_y: float = rig.rest_g[rig.hips_idx].origin.y
	head_ratio = (head_top - neck_y) / hips_y if head_top > -INF and hips_y > 0.001 else 0.0
	head_on = head_ratio > HEAD_BIG_RATIO
	if head_on:
		for c in head_pts:
			var part := _build_part(int(c), head_pts[c], head_lo, INF)
			if not part.is_empty():
				part["head"] = true
				parts.append(part)
	for side in PoseLib.SIDES:
		var h: int = rig.hmap[side + "Hand"]
		if rig.hmap.has(side + "MiddleProximal"):
			knuckle[side] = rig.rest_g[h].affine_inverse() * rig.rest_g[rig.hmap[side + "MiddleProximal"]].origin
		else:
			var lo: int = rig.hmap[side + "LowerArm"]
			var dir: Vector3 = rig.rest_g[h].origin - rig.rest_g[lo].origin
			knuckle[side] = rig.rest_g[h].affine_inverse() * (rig.rest_g[h].origin + dir * 0.35)
	return ""


## One line about the layer, for logs.
func describe() -> String:
	if error != "":
		return "body layer: none (%s)" % error
	var names := PackedStringArray()
	var used := 0
	for p in parts:
		var n := 0
		for s in p["slices"]:
			if s != null:
				n += 1
		used += n
		names.append("%s %d" % [rig.hname.get(p["bone"], rig.names[p["bone"]]), n])
	var hy: float = rig.rest_g[rig.hips_idx].origin.y
	var head_note := ("head is big (%.2f of hips height): head and neck are in the layer, %d vertices, hands and forearms kept out" % [head_ratio, n_head_points]) \
		if head_on else ("head is normal size (%.2f of hips height): left out" % head_ratio)
	return "body layer: %d vertices, %d slices (%s); at hip height: half width %.2f m, front %.2f m, back %.2f m; %s" % [
		n_points, used, ", ".join(names), _extent(hy, Vector3(1, 0, 0)), _extent(hy, Vector3(0, 0, 1)), _extent(hy, Vector3(0, 0, -1)), head_note]


## Bone -> carrier bone index (a body bone), -1 for arm bones, -2 for other (head, feet, props).
func _classify_bones() -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(rig.n_bones)
	for i in rig.n_bones:
		var b: int = i
		var res := -2
		while b >= 0:
			if not rig.hname.has(b) and _exempt_name(rig.sk.get_bone_name(b)):
				break                              # loose cloth: not body (res stays -2)
			if rig.hname.has(b):
				var h: String = rig.hname[b]
				if h.contains("Shoulder") or h.contains("Arm") or h.contains("Hand") or PoseLib._is_finger(h):
					res = -1
				elif h in ["Hips", "Spine", "Chest", "UpperChest"] or h.ends_with("UpperLeg") or h.ends_with("LowerLeg"):
					res = b
				break
			b = rig.parent[b]
		out[i] = res
	return out


func _exempt_name(n: String) -> bool:
	for pat in exempt:
		if n.matchn(pat):
			return true
	return false


func _exempt_surface(mi: MeshInstance3D, s: int) -> bool:
	if exempt.is_empty():
		return false
	if _exempt_name(String(mi.name)):
		return true
	for m in [mi.get_surface_override_material(s), mi.mesh.surface_get_material(s)]:
		if m != null and _exempt_name((m as Material).resource_name):
			return true
	return false


## Bone -> the Neck or Head bone it belongs to (hair, eyes and jaw count as Head), -1 for every other bone.
func _classify_head_bones() -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(rig.n_bones)
	for i in rig.n_bones:
		var b: int = i
		var res := -1
		while b >= 0:
			if rig.hname.has(b):
				if rig.hname[b] in ["Neck", "Head"]:
					res = b
				break
			b = rig.parent[b]
		out[i] = res
	return out


## Skin bind index -> [bone index, bind transform in skeleton space at rest].
func _binds(mi: MeshInstance3D) -> Array:
	var out: Array = []
	var skin := mi.skin
	if skin == null:
		for i in rig.n_bones:
			out.append([i, Transform3D.IDENTITY])     # Godot's own skin: vertices are in rest pose already
		return out
	for j in skin.get_bind_count():
		var b := skin.get_bind_bone(j)
		if b < 0:
			b = rig.sk.find_bone(skin.get_bind_name(j))
		if b < 0:
			out.append([-1, Transform3D.IDENTITY])
		else:
			out.append([b, rig.rest_g[b] * skin.get_bind_pose(j)])
	return out


func _add_surface(arr: Array, binds: Array, cls: PackedInt32Array, pts: Dictionary, head_pts: Dictionary) -> void:
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / maxi(verts.size(), 1)
	for vi in verts.size():
		var p := Vector3.ZERO
		var wsum := 0.0
		var arm_w := 0.0
		var other_w := 0.0
		var carriers := {}
		var head_w := 0.0
		var heads := {}                    # Neck or Head bone -> weight
		for j in per:
			var w := weights[vi * per + j]
			if w <= 0.0:
				continue
			var bi := bones[vi * per + j]
			if bi < 0 or bi >= binds.size() or binds[bi][0] < 0:
				other_w += w
				continue
			var bone: int = binds[bi][0]
			p += ((binds[bi][1] as Transform3D) * verts[vi]) * w
			wsum += w
			var c := cls[bone]
			if c == -1:
				arm_w += w
			elif c == -2:
				other_w += w
			else:
				carriers[c] = carriers.get(c, 0.0) + w
			var hc := _head_cls[bone]
			if hc >= 0:
				head_w += w
				heads[hc] = heads.get(hc, 0.0) + w
		if wsum > 0.0 and arm_w <= ARM_WEIGHT_MAX and head_w >= HEAD_WEIGHT_MIN * wsum:
			_add_head_point(p / wsum, heads, head_pts)
		if wsum <= 0.0 or arm_w > ARM_WEIGHT_MAX or other_w > OTHER_WEIGHT_MAX or carriers.is_empty():
			continue
		p /= wsum
		var ax := _axis_at(p.y)
		if ax.z - p.z > FAR_BACK_M * k or Vector2(p.x - ax.x, p.z - ax.z).length() > FAR_SIDE_M * k:
			continue
		var best := -1
		var best_w := -1.0
		for c in carriers:
			if carriers[c] > best_w:
				best_w = carriers[c]
				best = c
		var torso_ok := p.y >= _torso_min_y and absf(p.x - ax.x) <= _torso_side
		var used := false
		for c in carriers:
			if c != best and carriers[c] < CARRIER_MIN_WEIGHT:
				continue
			if _torso.has(c) and not torso_ok:
				continue
			if not pts.has(c):
				pts[c] = PackedVector3Array()
			pts[c].append(p)
			used = true
		if used:
			n_points += 1


## A head vertex goes to its main Neck/Head bone (and any other one it has CARRIER_MIN_WEIGHT on).
func _add_head_point(p: Vector3, heads: Dictionary, head_pts: Dictionary) -> void:
	var ax := _axis_at(p.y)
	if Vector2(p.x - ax.x, p.z - ax.z).length() > HEAD_FAR_M * k:
		return
	var best := -1
	var best_w := -1.0
	for c in heads:
		if heads[c] > best_w:
			best_w = heads[c]
			best = c
	for c in heads:
		if c != best and heads[c] < CARRIER_MIN_WEIGHT:
			continue
		if not head_pts.has(c):
			head_pts[c] = PackedVector3Array()
		head_pts[c].append(p)
	n_head_points += 1


## Point on the body's middle line at height y (rest pose).
func _axis_at(y: float) -> Vector3:
	var f := clampf((y - _axis_lo.y) / maxf(_axis_hi.y - _axis_lo.y, 0.001), 0.0, 1.0)
	return _axis_lo.lerp(_axis_hi, f)


## One part of the layer from the vertices between heights bottom and top (rest pose).
func _build_part(bone: int, p: PackedVector3Array, bottom: float, top: float) -> Dictionary:
	var ymin := INF
	var ymax := -INF
	for v in p:
		if v.y >= bottom and v.y <= top:
			ymin = minf(ymin, v.y)
			ymax = maxf(ymax, v.y)
	if ymin == INF:
		return {}
	var step := SLICE_M * k
	var n := int(floor((ymax - ymin) / step)) + 1
	var buckets: Array = []
	for i in n:
		buckets.append(PackedVector3Array())
	for v in p:
		if v.y >= bottom and v.y <= top:
			buckets[mini(int((v.y - ymin) / step), n - 1)].append(v)
	var slices: Array = []
	var any := false
	for b: PackedVector3Array in buckets:
		if b.size() < MIN_SLICE_POINTS:
			slices.append(null)
			continue
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for v in b:
			lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.z))
			hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.z))
		var c := (lo + hi) * 0.5
		var r := PackedFloat32Array()
		r.resize(SECTORS)
		r.fill(-1.0)
		for v in b:
			var d := Vector2(v.x, v.z) - c
			var si := _sector(d)
			r[si] = maxf(r[si], d.length())
		_fill_gaps(r)
		slices.append({"c": c, "r": r})
		any = true
	if not any:
		return {}
	return {"bone": bone, "y0": ymin, "head": false, "slices": slices}


static func _sector(d: Vector2) -> int:
	var a := atan2(d.x, d.y) + PI            # 0..2pi, 0 = straight back
	return clampi(int(a / TAU * SECTORS), 0, SECTORS - 1)


## Empty directions get the radius interpolated from their nearest filled neighbours.
static func _fill_gaps(r: PackedFloat32Array) -> void:
	var filled := []
	for i in SECTORS:
		if r[i] >= 0.0:
			filled.append(i)
	if filled.is_empty():
		r.fill(0.0)
		return
	for i in SECTORS:
		if r[i] >= 0.0:
			continue
		var a := i
		var da := 0
		while r[a] < 0.0:
			a = (a - 1 + SECTORS) % SECTORS
			da += 1
		var b: int = i
		var db := 0
		while r[b] < 0.0:
			b = (b + 1) % SECTORS
			db += 1
		r[i] = lerpf(r[a], r[b], float(da) / float(da + db))


## Radius of the layer at height y in a horizontal direction (rest pose, skeleton space).
func _extent(y: float, dir: Vector3) -> float:
	var best := 0.0
	for part in parts:
		var s: Variant = _slice_at(part, y)
		if s == null:
			continue
		best = maxf(best, _radius(s, Vector2(dir.x, dir.z)))
	return best


func _slice_at(part: Dictionary, y: float) -> Variant:
	var i := int(floor((y - float(part["y0"])) / (SLICE_M * k)))
	var sl: Array = part["slices"]
	if i < 0 or i >= sl.size():
		return null
	return sl[i]


## Layer radius of one slice in direction d (interpolated between stored directions).
static func _radius(s: Dictionary, d: Vector2) -> float:
	var r: PackedFloat32Array = s["r"]
	var a := (atan2(d.x, d.y) + PI) / TAU * SECTORS - 0.5
	var i0 := int(floor(a))
	var f := a - i0
	return lerpf(r[(i0 + SECTORS) % SECTORS], r[(i0 + 1 + SECTORS) % SECTORS], f)


# ------------------------------------------------------------------ the inside test

## How deep point p (skeleton space, pose g) is inside the layer grown by clear. The head parts
## (big heads only) count only when with_head is true. only: test that one part instead of all (inside_check.gd).
## Returns [depth (negative = outside), outward direction in skeleton space, deepest in the head].
func _depth(p: Vector3, g: Array, clear: float, with_head := false, only := {}) -> Array:
	var best := -INF
	var best_n := Vector3.ZERO
	var best_head := false
	var step := SLICE_M * k
	for part in (parts if only.is_empty() else [only]):
		if part["head"] and not with_head:
			continue
		var c: int = part["bone"]
		var gc: Transform3D = g[c]
		var to_rest: Transform3D = rig.rest_g[c] * gc.affine_inverse()
		var q := to_rest * p
		var sl: Array = part["slices"]
		var fy := (q.y - float(part["y0"])) / step
		var i := int(floor(fy))
		if i < 0 or i >= sl.size() or sl[i] == null:
			continue
		# blend with the neighbouring slice so the layer has no steps
		var f := fy - i - 0.5
		var j := i + (1 if f > 0.0 else -1)
		var w := absf(f)
		if j < 0 or j >= sl.size() or sl[j] == null:
			w = 0.0
			j = i
		var dep := 0.0
		var nrm := Vector2.ZERO
		for pair in [[i, 1.0 - w], [j, w]]:
			if pair[1] <= 0.0:
				continue
			var s: Dictionary = sl[pair[0]]
			var d := Vector2(q.x, q.z) - (s["c"] as Vector2)
			if d.length() < 0.0001:
				d = Vector2(0, 0.0001)
			dep += (_radius(s, d) + clear - d.length()) * float(pair[1])
			nrm += d.normalized() * float(pair[1])
		if dep > best:
			best = dep
			best_head = part["head"]
			var n3 := Vector3(nrm.x, 0, nrm.y).normalized()
			best_n = (gc.basis.orthonormalized() * rig.rest_g[c].basis.orthonormalized().inverse()) * n3
	return [best, best_n, best_head]


## The test points of one arm, after global turns du (about the shoulder) and dl (about the elbow).
## Returns [[point, clearance, segment, name], ...] and the shoulder and elbow positions.
func _arm_points(g: Array, side: String, du: Quaternion, dl: Quaternion) -> Dictionary:
	var sh: Vector3 = (g[rig.hmap[side + "UpperArm"]] as Transform3D).origin
	var el0: Vector3 = (g[rig.hmap[side + "LowerArm"]] as Transform3D).origin
	var hand: Transform3D = g[rig.hmap[side + "Hand"]]
	var wr0 := hand.origin
	var kn0: Vector3 = hand * (knuckle[side] as Vector3)
	var el := sh + du * (el0 - sh)
	var wr := el + dl * (du * (wr0 - el0))
	var kn := el + dl * (du * (kn0 - el0))
	return {"sh": sh, "el": el, "pts": [
		[(sh + el) * 0.5, CLEAR_UPPER_M * k, SEG_UPPER, "upper arm"],
		[el, CLEAR_ELBOW_M * k, SEG_UPPER, "elbow"],
		[(el + wr) * 0.5, CLEAR_FOREARM_M * k, SEG_LOWER, "forearm"],
		[wr, CLEAR_WRIST_M * k, SEG_LOWER, "wrist"],
		[kn, CLEAR_KNUCKLE_M * k, SEG_LOWER, "hand"]]}


## Deepest point of one arm: [depth, point, outward dir, segment, name].
func _worst(g: Array, side: String, du: Quaternion, dl: Quaternion) -> Array:
	var a := _arm_points(g, side, du, dl)
	var worst := [-INF, Vector3.ZERO, Vector3.ZERO, 0, ""]
	for pt in a["pts"]:
		var r := _depth(pt[0], g, pt[1], pt[2] == SEG_LOWER)
		if r[0] > worst[0]:
			worst = [r[0], pt[0], r[1], pt[2], pt[3]]
	worst.append(a["sh"])
	worst.append(a["el"])
	return worst


## Turns (global) that push one arm out of the layer at one frame, starting from du, dl.
func _solve_frame(g: Array, side: String, du: Quaternion, dl: Quaternion) -> Array:
	var w := _worst(g, side, du, dl)
	if w[0] <= TRIGGER_M * k:
		return [du, dl]
	var step_max := deg_to_rad(STEP_MAX_DEG)
	for it in MAX_ITERS:
		if w[0] <= 0.0:
			break
		var p: Vector3 = w[1]
		var target: Vector3 = p + (w[2] as Vector3) * (w[0] + EPS_M * k)
		var at_elbow: bool = w[3] == SEG_LOWER and rad_to_deg(du.get_angle()) > MAX_UPPER_DEG
		var pivot: Vector3 = w[6] if at_elbow else w[5]
		var a := (p - pivot)
		var b := (target - pivot)
		if a.length() < 0.001 * k or b.length() < 0.001 * k:
			break
		var rot := Quaternion(a.normalized(), b.normalized())
		if rot.get_angle() > step_max:
			rot = Quaternion(rot.get_axis(), step_max)
		if at_elbow:
			var nl := (rot * dl).normalized()
			if rad_to_deg(nl.get_angle()) > MAX_LOWER_DEG:
				break
			dl = nl
		else:
			du = (rot * du).normalized()
		w = _worst(g, side, du, dl)
	return [du, dl]


# ------------------------------------------------------------------ clips

## Fixes anim in place. Returns {"changed": bool, "before": count(), "after": count(), "max_deg": float}.
func fix(anim: Animation) -> Dictionary:
	var before := count(anim)
	if error != "" or int(before["frames"]) == 0:
		return {"changed": false, "before": before, "after": before, "max_deg": 0.0}
	var tracks := _tracks(anim)
	var grid := _grid(anim)
	var loop := anim.loop_mode != Animation.LOOP_NONE
	var n := grid.size()
	var changed := false
	var max_deg := 0.0
	var poses: Array = []
	for t in grid:
		poses.append(_pose_at(anim, t, tracks))
	for side in PoseLib.SIDES:
		var up: int = rig.hmap[side + "UpperArm"]
		var lo: int = rig.hmap[side + "LowerArm"]
		if not tracks.has(up) or not tracks[up].has("rot") or not tracks.has(lo) or not tracks[lo].has("rot"):
			continue
		# per frame local corrections (rotation vectors in the parent bone's frame)
		var vu: Array = []
		var vl: Array = []
		for i in n:
			vu.append(Vector3.ZERO)
			vl.append(Vector3.ZERO)
		for r in ROUNDS:
			var need := false
			var add_u: Array = []
			var add_l: Array = []
			for i in n:
				var g: Array = poses[i]
				var cur := _to_global(g, side, vu[i], vl[i])
				var res := _solve_frame(g, side, cur[0], cur[1])
				var loc := _to_local(g, side, res[0], res[1])
				var du_v: Vector3 = _rotvec(loc[0]) - (vu[i] as Vector3)
				var dl_v: Vector3 = _rotvec(loc[1]) - (vl[i] as Vector3)
				add_u.append(du_v)
				add_l.append(dl_v)
				if du_v.length() > 0.0001 or dl_v.length() > 0.0001:
					need = true
			if not need:
				break
			add_u = _smooth(add_u, grid, loop)
			add_l = _smooth(add_l, grid, loop)
			for i in n:
				vu[i] = (vu[i] as Vector3) + (add_u[i] as Vector3)
				vl[i] = (vl[i] as Vector3) + (add_l[i] as Vector3)
		var peak := 0.0
		for i in n:
			peak = maxf(peak, rad_to_deg(maxf((vu[i] as Vector3).length(), (vl[i] as Vector3).length())))
		if peak < MIN_FIX_DEG:
			continue
		max_deg = maxf(max_deg, peak)
		_rekey(anim, tracks[up]["rot"], grid, vu)
		_rekey(anim, tracks[lo]["rot"], grid, vl)
		changed = true
	return {"changed": changed, "before": before, "after": count(anim) if changed else before, "max_deg": max_deg}


## Frames (30 per second) where an arm point is inside the layer by more than TRIGGER_M.
## Returns {"frames": int, "total": int, "worst": float (m), "where": String}.
func count(anim: Animation) -> Dictionary:
	var out := {"frames": 0, "total": 0, "worst": 0.0, "where": ""}
	if error != "":
		return out
	var tracks := _tracks(anim)
	var grid := _grid(anim)
	out["total"] = grid.size()
	var spans := {}       # "Left hand" -> [first t, last t]
	for t in grid:
		var g := _pose_at(anim, t, tracks)
		var hit := false
		for side in PoseLib.SIDES:
			var a := _arm_points(g, side, Quaternion.IDENTITY, Quaternion.IDENTITY)
			for pt in a["pts"]:
				var r := _depth(pt[0], g, pt[1], pt[2] == SEG_LOWER)
				var d: float = r[0]
				if d > TRIGGER_M * k:
					hit = true
					var key: String = side + " " + String(pt[3]) + (" in head" if r[2] else "")
					var sp: Array = spans.get(key, [t, t])
					spans[key] = [minf(sp[0], t), maxf(sp[1], t)]
					if d > out["worst"]:
						out["worst"] = d
		if hit:
			out["frames"] += 1
	var bits := PackedStringArray()
	for key in spans:
		bits.append("%s %.2f-%.2fs" % [key, spans[key][0], spans[key][1]])
	out["where"] = ", ".join(bits)
	return out


## Runs fix() and returns one log line about it.
func fix_note(clip: String, anim: Animation) -> String:
	if error != "":
		return "clearance %-18s skipped (%s)" % [clip, error]
	var r := fix(anim)
	var b: Dictionary = r["before"]
	var a: Dictionary = r["after"]
	if not r["changed"]:
		return "clearance %-18s arms clear (%d frames checked)" % [clip, b["total"]]
	return "clearance %-18s arm inside body on %d of %d frames (up to %.3f m) -> %d after fixing (arms turned up to %.0f deg)%s" % [
		clip, b["frames"], b["total"], b["worst"], a["frames"], r["max_deg"],
		"" if int(a["frames"]) == 0 else "; still inside: " + String(a["where"])]


## One QA line (or "" when the clip is clean).
func qa_message(anim: Animation) -> String:
	var c := count(anim)
	if int(c["frames"]) == 0:
		return ""
	return "arm inside body: %d of %d frames, up to %.3f m (%s)" % [c["frames"], c["total"], c["worst"], c["where"]]


# ------------------------------------------------------------------ helpers

func _tracks(anim: Animation) -> Dictionary:
	var tracks := {}
	for ti in anim.get_track_count():
		var bi: int = rig.sk.find_bone(String(anim.track_get_path(ti).get_concatenated_subnames()))
		if bi < 0:
			continue
		var d: Dictionary = tracks.get(bi, {})
		if anim.track_get_type(ti) == Animation.TYPE_ROTATION_3D:
			d["rot"] = ti
		elif anim.track_get_type(ti) == Animation.TYPE_POSITION_3D:
			d["pos"] = ti
		tracks[bi] = d
	return tracks


func _grid(anim: Animation) -> PackedFloat32Array:
	var n := maxi(int(ceil(anim.length * SAMPLE_FPS - 0.001)), 1)
	var out := PackedFloat32Array()
	for i in n + 1:
		out.append(anim.length * i / n)
	return out


## Global transforms (skeleton space) of every bone at time t (bones without tracks stay at rest).
func _pose_at(anim: Animation, t: float, tracks: Dictionary) -> Array:
	var g: Array = []
	g.resize(rig.n_bones)
	for i in rig.n_bones:
		var q: Quaternion = rig.rest_local[i].basis.get_rotation_quaternion()
		var o: Vector3 = rig.rest_local[i].origin
		if tracks.has(i):
			var tr: Dictionary = tracks[i]
			if tr.has("rot"):
				q = anim.rotation_track_interpolate(tr["rot"], t)
			if tr.has("pos"):
				# Godot scales position keys by the skeleton's motion_scale when it plays them (Sonic: 0.44)
				o = anim.position_track_interpolate(tr["pos"], t) * rig.sk.motion_scale
		var local := Transform3D(Basis(q), o)
		g[i] = local if rig.parent[i] < 0 else (g[rig.parent[i]] as Transform3D) * local
	return g


func _grot(g: Array, i: int) -> Quaternion:
	return (g[i] as Transform3D).basis.get_rotation_quaternion()


## Local corrections (rotation vectors) -> global turns about the shoulder and the elbow.
func _to_global(g: Array, side: String, vu: Vector3, vl: Vector3) -> Array:
	var rpar := _grot(g, rig.parent[rig.hmap[side + "UpperArm"]])
	var rp := _grot(g, rig.parent[rig.hmap[side + "LowerArm"]])
	var du := rpar * _quat(vu) * rpar.inverse()
	var dl := du * rp * _quat(vl) * rp.inverse() * du.inverse()
	return [du.normalized(), dl.normalized()]


func _to_local(g: Array, side: String, du: Quaternion, dl: Quaternion) -> Array:
	var rpar := _grot(g, rig.parent[rig.hmap[side + "UpperArm"]])
	var rp := _grot(g, rig.parent[rig.hmap[side + "LowerArm"]])
	var lu := rpar.inverse() * du * rpar
	var ll := rp.inverse() * du.inverse() * dl * du * rp
	return [lu.normalized(), ll.normalized()]


static func _quat(v: Vector3) -> Quaternion:
	var a := v.length()
	return Quaternion.IDENTITY if a < 0.000001 else Quaternion(v / a, a)


static func _rotvec(q: Quaternion) -> Vector3:
	if q.w < 0.0:
		q = -q
	var a := q.get_angle()
	return Vector3.ZERO if a < 0.000001 else q.get_axis() * a


## Ramp each correction in and out over RAMP_S (it never drops below what a frame needed), then
## soften the corners. Loops wrap around.
static func _smooth(v: Array, grid: PackedFloat32Array, loop: bool) -> Array:
	var n := v.size()
	if n < 2:
		return v
	var dt := grid[1] - grid[0]
	var rad := maxi(int(round(RAMP_S / maxf(dt, 0.0001))), 1)
	var period := n - 1 if loop else n
	var out: Array = []
	for i in n:
		var best := Vector3.ZERO
		for o in range(-rad, rad + 1):
			var j := i + o
			if loop:
				j = posmod(j, period)
			elif j < 0 or j >= n:
				continue
			var c: Vector3 = (v[j] as Vector3) * (1.0 - absf(float(o)) / float(rad + 1))
			if c.length() > best.length():
				best = c
		out.append(best)
	for pass_i in 2:
		var sm: Array = []
		for i in n:
			var a: int = posmod(i - 1, period) if loop else maxi(i - 1, 0)
			var b: int = posmod(i + 1, period) if loop else mini(i + 1, n - 1)
			var c: Vector3 = out[i]
			var s: Vector3 = (out[a] as Vector3) * 0.25 + c * 0.5 + (out[b] as Vector3) * 0.25
			# softening may change the direction a little but never shrinks a frame's correction
			if s.length() < c.length():
				s = c if s.length() < 0.000001 else s.normalized() * c.length()
			sm.append(s)
		out = sm
	if loop:
		out[n - 1] = out[0]
	return out


## Re-keys one rotation track: the old curve plus the correction, at the grid and old key times.
func _rekey(anim: Animation, ti: int, grid: PackedFloat32Array, corr: Array) -> void:
	var times := {}
	for t in grid:
		times[snappedf(t, 0.0001)] = true
	for kk in anim.track_get_key_count(ti):
		times[snappedf(anim.track_get_key_time(ti, kk), 0.0001)] = true
	var tl: Array = times.keys()
	tl.sort()
	var vals: Array = []
	for t in tl:
		var base := anim.rotation_track_interpolate(ti, t)
		vals.append((_quat(_corr_at(grid, corr, t)) * base).normalized())
	for kk in range(anim.track_get_key_count(ti) - 1, -1, -1):
		anim.track_remove_key(ti, kk)
	var prev := Quaternion.IDENTITY
	for i in tl.size():
		var q: Quaternion = vals[i]
		if i > 0 and prev.dot(q) < 0.0:
			q = -q
		prev = q
		anim.rotation_track_insert_key(ti, tl[i], q)


static func _corr_at(grid: PackedFloat32Array, corr: Array, t: float) -> Vector3:
	var n := grid.size()
	if t <= grid[0]:
		return corr[0]
	if t >= grid[n - 1]:
		return corr[n - 1]
	var i := 0
	while i < n - 2 and t >= grid[i + 1]:
		i += 1
	var f := (t - grid[i]) / maxf(grid[i + 1] - grid[i], 0.000001)
	return (corr[i] as Vector3).lerp(corr[i + 1], f)

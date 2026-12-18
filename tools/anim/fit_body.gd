extends RefCounted
## Body fit (P18 of docs/plans/character-pipeline.md; guide: docs/pipeline/fit-body.md).
## Runs inside tools/anim/import_clip.gd when --fit-body is given, after a clip has been moved onto
## our body and before it is saved, so the corrections are baked into the clip's keys and nothing
## extra runs in the battle. Three passes, in this order:
##   1. Feet: a foot that is planted in the SOURCE clip (low and slow there) is pinned where it first
##      touched down (plus the source's own slow creep, scaled) and the leg is bent to reach it (two-bone
##      IK), fading in and out. Every frame the ankle's height above the floor is the source's height
##      scaled by our leg length, so the feet stand on our floor, not the source's. A low source foot
##      that moves fast (it skates along the floor) is lifted into a small step instead.
##   2. Grip: when the source holds one weapon with both hands, the second hand is placed at the
##      source's offset from the main hand (turned with the main hand, scaled by hand size).
##   3. Hands out of the body: an arm point inside the body's outer layer (tools/anim/body_clearance.gd)
##      is pushed out by moving the hand a little and swinging the elbow round the shoulder-to-wrist
##      line, then solving the arm with two-bone IK. Both are capped, and so is the upper arm's turn,
##      so the arm never swings out into a T-pose the way the old clearance did.
## Every number comes from content/clip_marks/fit_limits.tres (FitLimits). Two-bone IK is analytic
## GDScript here, not Godot's TwoBoneIK3D: that one is a skeleton modifier that only acts during a
## frame update, while the import bakes keys with no frames running.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const BodyClearance := preload("res://tools/anim/body_clearance.gd")
## Points along an arm move this much less than the hand or elbow when the arm turns (geometry, not tuning):
## the middle of a bone travels half as far as its end.
const MID_LEVER := 2.0

var rig: PoseLib
var lim: FitLimits
var clearance: BodyClearance       # null or with an error: the hands-out pass is skipped
var t_frame: Transform3D           # our skeleton space -> world
var fps := 30.0
var loop := false				  # the clip loops: planted stretches and fades wrap round from its end to its start
var _tq := Quaternion.IDENTITY     # rotation part of t_frame
var _inv: Transform3D


func _init(p_rig: PoseLib, p_lim: FitLimits, p_clear: BodyClearance, p_frame: Transform3D, p_fps: float, p_loop := false) -> void:
	rig = p_rig
	lim = p_lim
	clearance = p_clear
	t_frame = p_frame
	fps = p_fps
	loop = p_loop
	_tq = p_frame.basis.get_rotation_quaternion()
	_inv = p_frame.affine_inverse()


# ------------------------------------------------------------------ pure maths (tests/unit/tools/test_fit_body.gd)

## Two-bone IK. a, b, c: the root, middle and end joints now; target: where c should go; pole: the
## side b bends toward. Returns {"b", "c": new joint positions, "up": the turn for the upper bone,
## "low": the turn for the lower bone applied after "up" (both global), "miss": how far the target
## stays out of reach (0 when reachable)}. Bone lengths never change.
static func two_bone(a: Vector3, b: Vector3, c: Vector3, target: Vector3, pole: Vector3) -> Dictionary:
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var to := target - a
	var reach := (l1 + l2) * 0.9999
	var miss := maxf(0.0, to.length() - (l1 + l2))
	var d := clampf(to.length(), absf(l1 - l2) + 0.0001, reach)
	var dir := to.normalized() if to.length() > 0.000001 else (c - a).normalized()
	var p := pole - dir * dir.dot(pole)
	if p.length() < 0.000001:
		p = (b - a) - dir * dir.dot(b - a)
	if p.length() < 0.000001:
		p = dir.cross(Vector3.RIGHT) if absf(dir.x) < 0.9 else dir.cross(Vector3.UP)
	p = p.normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var b2 := a + dir * x + p * h
	var c2 := a + dir * d
	var up := arc(b - a, b2 - a)
	var c_r := b2 + up * (c - b)
	var low := arc(c_r - b2, c2 - b2)
	return {"b": b2, "c": c2, "up": up, "low": low, "miss": miss}


## The shortest turn from one direction to another (also when they point opposite ways).
static func arc(from: Vector3, to: Vector3) -> Quaternion:
	if from.length() < 0.000001 or to.length() < 0.000001:
		return Quaternion.IDENTITY
	var f := from.normalized()
	var t := to.normalized()
	if f.dot(t) < -0.999999:
		var axis := f.cross(Vector3.RIGHT if absf(f.x) < 0.9 else Vector3.UP).normalized()
		return Quaternion(axis, PI)
	return Quaternion(f, t).normalized()


## Planted frames of one foot. heights: the ankle above its rest height per frame; floor: its (x, z)
## per frame, both in metres. A frame is planted when the ankle is lower than max_h and moves slower
## than max_speed (m/s, to and from its neighbours); planted stretches shorter than min_frames are dropped.
## wrap (a looping clip): a stretch at the end and one at the start are one stretch, so together they count.
static func planted(heights: PackedFloat32Array, floor: PackedVector2Array, p_fps: float, max_h: float, max_speed: float, min_frames: int, wrap := false) -> PackedByteArray:
	var n := heights.size()
	var out := PackedByteArray()
	out.resize(n)
	var sp := floor_speeds(floor, p_fps)
	for f in n:
		out[f] = 1 if heights[f] < max_h and sp[f] < max_speed else 0
	var lead := 0		  # planted frames at the very start and at the very end (they join when wrapping)
	while lead < n and out[lead] == 1:
		lead += 1
	var tail := 0
	while tail < n - lead and out[n - 1 - tail] == 1:
		tail += 1
	var f := 0
	while f < n:
		if out[f] == 0:
			f += 1
			continue
		var e := f
		while e < n and out[e] == 1:
			e += 1
		var length := e - f
		if wrap and lead < n:
			if f == 0:
				length += tail
			elif e == n:
				length += lead
		if length < min_frames:
			for i in range(f, e):
				out[i] = 0
		f = e
	return out


## Speed along the floor per frame (m/s): the faster of the moves to and from the neighbouring frames.
static func floor_speeds(floor: PackedVector2Array, p_fps: float) -> PackedFloat32Array:
	var n := floor.size()
	var out := PackedFloat32Array()
	out.resize(n)
	for f in n:
		var sp := 0.0
		if f > 0:
			sp = maxf(sp, floor[f].distance_to(floor[f - 1]) * p_fps)
		if f < n - 1:
			sp = maxf(sp, floor[f + 1].distance_to(floor[f]) * p_fps)
		out[f] = sp
	return out


## Frames where a low foot moves fast along the floor (it skates): lower than max_h, faster than min_speed.
static func dragged(heights: PackedFloat32Array, floor: PackedVector2Array, p_fps: float, max_h: float, min_speed: float) -> PackedByteArray:
	var sp := floor_speeds(floor, p_fps)
	var out := PackedByteArray()
	out.resize(heights.size())
	for f in heights.size():
		out[f] = 1 if heights[f] < max_h and sp[f] > min_speed else 0
	return out


## For every frame: how strongly it follows the nearest marked stretch (1 inside, easing to 0 over
## blend_frames outside) and the first frame of that stretch (-1 when none is near).
## wrap (a looping clip): the end joins the start, so a stretch at the end and one at the start are one
## stretch (its first frame is the one at the end) and the fade runs across the seam.
## Returns [PackedFloat32Array weights, PackedInt32Array anchors].
static func lock_weights(flags: PackedByteArray, blend_frames: int, wrap := false) -> Array:
	var n := flags.size()
	var runs: Array = []
	var f := 0
	while f < n:
		if flags[f] == 0:
			f += 1
			continue
		var e := f
		while e < n and flags[e] == 1:
			e += 1
		runs.append([f, e - 1])
		f = e
	if wrap and runs.size() > 1 and runs[0][0] == 0 and runs[runs.size() - 1][1] == n - 1:
		var first: Array = runs.pop_front()
		var last: Array = runs.pop_back()
		runs.append([last[0], first[1] + n])		# one stretch running past the end: frames n.. are frames 0..
	var w := PackedFloat32Array()
	var anchor := PackedInt32Array()
	w.resize(n)
	anchor.resize(n)
	for i in n:
		var best := 0.0
		var at := -1
		for r in runs:
			var dist := n + blend_frames + 1
			for shift in ([0, -n, n] if wrap else [0]):
				var j: int = i + shift
				var d := 0
				if j < r[0]:
					d = r[0] - j
				elif j > r[1]:
					d = j - r[1]
				dist = mini(dist, d)
			var wi := 1.0 if dist == 0 else smoothstep(0.0, 1.0, 1.0 - float(dist) / float(blend_frames + 1))
			if wi > best:
				best = wi
				at = r[0]
		w[i] = best
		anchor[i] = at
	return [w, anchor]


## Foot targets (world, y up). free: where the foot would be per frame (already at the right floor
## height). A frame tied to a planted stretch is pulled toward the (x, z) the foot had on that
## stretch's first frame plus how far the SOURCE foot has crept since then (src: the source foot's
## (x, z) per frame, scaled by travel), by its weight; the height always stays the frame's own.
## A source foot that stands still gives a target foot that stands still.
static func lock_targets(free: PackedVector3Array, weights: PackedFloat32Array, anchors: PackedInt32Array, src: PackedVector2Array, travel: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(free.size())
	for i in free.size():
		var p := free[i]
		var a := anchors[i]
		if a >= 0 and weights[i] > 0.0:
			var creep := (src[i] - src[a]) * travel
			p = p.lerp(Vector3(free[a].x + creep.x, p.y, free[a].z + creep.y), weights[i])
		out[i] = p
	return out


## Spreads each frame's correction to its neighbours, fading over rad frames (a frame never gets less
## than it needed), then softens the corners. Same idea as body_clearance.gd's smoothing.
## wrap (a looping clip): the end is next to the start, so the spreading and softening run across the seam.
static func ramp_max(v: Array, rad: int, wrap := false) -> Array:
	var n := v.size()
	if n < 2 or rad < 1:
		return v.duplicate()
	var out: Array = []
	for i in n:
		var best := Vector3.ZERO
		for o in range(-rad, rad + 1):
			var j := i + o
			if wrap:
				j = posmod(j, n)
			elif j < 0 or j >= n:
				continue
			var c: Vector3 = (v[j] as Vector3) * (1.0 - absf(float(o)) / float(rad + 1))
			if c.length() > best.length():
				best = c
		out.append(best)
	for _pass in 2:
		var sm: Array = []
		for i in n:
			var c: Vector3 = out[i]
			var prev: Vector3 = out[posmod(i - 1, n) if wrap else maxi(i - 1, 0)]
			var next: Vector3 = out[posmod(i + 1, n) if wrap else mini(i + 1, n - 1)]
			var s: Vector3 = prev * 0.25 + c * 0.5 + next * 0.25
			if s.length() < c.length():
				s = c if s.length() < 0.000001 else s.normalized() * c.length()
			sm.append(s)
		out = sm
	return out


# ------------------------------------------------------------------ pose helpers

## Global transforms (our skeleton space, with rest scale) of one frame.
func globals(lq: Array[Quaternion], hips: Vector3) -> Array[Transform3D]:
	var g: Array[Transform3D] = []
	g.resize(rig.n_bones)
	for i in rig.n_bones:
		var rl := rig.rest_local[i]
		var loc := Transform3D(Basis(lq[i]) * Basis.from_scale(rl.basis.get_scale()), hips if i == rig.hips_idx else rl.origin)
		g[i] = loc if rig.parent[i] < 0 else g[rig.parent[i]] * loc
	return g


## Global rotation of bone i from the local rotations (no positions needed).
func chain_rot(lq: Array[Quaternion], i: int) -> Quaternion:
	var q := Quaternion.IDENTITY
	while i >= 0:
		q = lq[i] * q
		i = rig.parent[i]
	return q


## Sets bone i's local rotation so its global rotation becomes want.
func set_global(lq: Array[Quaternion], i: int, want: Quaternion) -> void:
	var p := rig.parent[i]
	var pq := Quaternion.IDENTITY if p < 0 else chain_rot(lq, p)
	lq[i] = (pq.inverse() * want).normalized()


## Applies a two-bone result to a limb (upper, lower, end bones). end_global: the end bone's wanted
## global rotation, or null to let it follow the lower bone.
func apply_limb(lq: Array[Quaternion], upper: int, lower: int, end: int, ik: Dictionary, end_global: Variant) -> void:
	var up: Quaternion = ik["up"]
	var low: Quaternion = ik["low"]
	var u_g := up * chain_rot(lq, upper)
	var l_g := low * up * chain_rot(lq, lower)
	var e_g: Quaternion = end_global if end_global != null else Quaternion.IDENTITY
	var keep_end := end_global != null
	set_global(lq, upper, u_g)
	set_global(lq, lower, l_g)
	if keep_end:
		set_global(lq, end, e_g)


## The direction a limb's middle joint bends to (away from the root-to-end line), or fallback when the
## joint is less than straight_share of the limb's length off that line (the limb counts as straight).
static func bend(a: Vector3, b: Vector3, c: Vector3, fallback: Vector3, straight_share: float) -> Vector3:
	var line := (c - a).normalized()
	var p := (b - a) - line * line.dot(b - a)
	return p if p.length() > straight_share * (a.distance_to(b) + b.distance_to(c)) else fallback


# ------------------------------------------------------------------ the passes

## Runs the three passes. frames_q: per frame our local rotations (Array[Quaternion], changed in place).
## hips_local: per frame the hips' local position (not changed). src: what import_clip.gd measured on
## the file's body (see _fit_source_setup there). Returns a list of log lines.
func apply(frames_q: Array, hips_local: Array[Vector3], src: Dictionary) -> PackedStringArray:
	var notes := PackedStringArray()
	notes.append_array(_feet(frames_q, hips_local, src))
	var can_clear := clearance != null and clearance.error == ""
	if not can_clear:
		notes.append("fit hands: skipped (no body layer: %s)" % ("none" if clearance == null else clearance.error))
	var grip := _grip_detect(src)
	if not grip["on"]:
		notes.append("fit grip: no two-handed grip in the source (hands together on %d%% of frames, needs %d%%)" % [
			int(grip["share"] * 100.0), int(lim.grip_min_share * 100.0)])
		if can_clear:
			notes.append_array(_clear(frames_q, hips_local, PoseLib.SIDES, PackedFloat32Array()))
		return notes
	# two hands on one weapon: clear the main arm, put the other hand on the grip, then clear the
	# other arm only where it is not holding (pushing it there would pull the grip apart)
	var main := String(lim.grip_main_side)
	var before := _grip_gap(frames_q, hips_local, src, grip)
	if can_clear:
		notes.append_array(_clear(frames_q, hips_local, [main], PackedFloat32Array()))
	_grip_apply(frames_q, hips_local, src, grip)
	if can_clear:
		notes.append_array(_clear(frames_q, hips_local, [_other(main)], grip["w"]))
	var after := _grip_gap(frames_q, hips_local, src, grip)
	notes.append("fit grip: two-handed on %d of %d frames (%s hand holds); wrist gap off from the source's (scaled by hand size) by %.3f m on average before the fit, %.3f m after; closest gap %.3f m in the source, %.3f m before, %.3f m after" % [
		grip["count"], frames_q.size(), main, before[0], after[0], before[2], before[1], after[1]])
	return notes


## What decides the arm clearance of an import: "old" (the plain clearance, because the fit did not run),
## "guard" (the fit ran: the old clearance only where an arm is still inside) or "none" (--no-clearance).
static func clearance_mode(no_clearance: bool, fit_ran: bool) -> String:
	if no_clearance:
		return "none"
	return "guard" if fit_ran else "old"


static func _other(side: String) -> String:
	return "Left" if side == "Right" else "Right"


func _frames(seconds: float) -> int:
	return maxi(int(round(seconds * fps)), 0)


## 1. Feet.
func _feet(frames_q: Array, hips_local: Array[Vector3], src: Dictionary) -> PackedStringArray:
	var notes := PackedStringArray()
	var n := frames_q.size()
	# the hips play at motion_scale times their keys (Godot scales position keys by it): heights get the same factor
	var lift_scale: float = float(src["lift_scale"]) * float(src.get("motion_scale", 1.0))
	for side in PoseLib.SIDES:
		var up_i: int = rig.hmap[side + "UpperLeg"]
		var lo_i: int = rig.hmap[side + "LowerLeg"]
		var ft_i: int = rig.hmap[side + "Foot"]
		var toe_i: int = rig.hmap.get(side + "Toes", -1)
		var s_feet: PackedVector3Array = src["feet"][side]
		var s_rest_y: float = src["feet_rest_y"][side]
		var heights := PackedFloat32Array()
		var floor := PackedVector2Array()
		for f in n:
			heights.append(s_feet[f].y - s_rest_y)
			floor.append(Vector2(s_feet[f].x, s_feet[f].z))
		var flags := planted(heights, floor, fps, lim.plant_height_m, lim.plant_speed_mps, maxi(_frames(lim.plant_min_seconds), 1), loop)
		if not src.get("lock_feet", true):
			flags.fill(0)      # the hips lost their travel (--no-root-motion, --in-place): pinned feet would drag
		var lw := lock_weights(flags, _frames(lim.foot_blend_seconds), loop)
		var drag := dragged(heights, floor, fps, lim.plant_height_m, lim.drag_speed_mps)
		var drag_w: PackedFloat32Array = lock_weights(drag, _frames(lim.foot_blend_seconds), loop)[0]
		var drag_n := 0
		var rest_y := (t_frame * rig.rest_g[ft_i].origin).y
		var free := PackedVector3Array()
		for f in n:
			drag_n += drag[f]
			var g := globals(frames_q[f], hips_local[f])
			var p := t_frame * g[ft_i].origin
			p.y = rest_y + maxf(heights[f] * lift_scale, drag_w[f] * lim.drag_lift_m)
			free.append(p)
		var targets := lock_targets(free, lw[0], lw[1], floor, src["travel_scale"])
		var planted_n := 0
		var missed := 0
		var miss_max := 0.0
		var moved_max := 0.0
		var pole_last := Vector3.ZERO
		for f in n:
			planted_n += flags[f]
			var lq: Array[Quaternion] = frames_q[f]
			var g := globals(lq, hips_local[f])
			var a := g[up_i].origin
			var b := g[lo_i].origin
			var c := g[ft_i].origin
			var fwd := (g[toe_i].origin - c) if toe_i >= 0 else Vector3.ZERO
			if pole_last == Vector3.ZERO:
				pole_last = fwd if fwd.length() > 0.0 else (_inv.basis * Vector3(0, 0, 1))
			var pole := bend(a, b, c, pole_last, lim.limb_straight_share)
			pole_last = pole
			var tgt := _inv * targets[f]
			var ik := two_bone(a, b, c, tgt, pole)
			var miss_w := (t_frame.basis * (tgt - (ik["c"] as Vector3))).length()
			if miss_w > lim.foot_miss_report_m:
				missed += 1
				miss_max = maxf(miss_max, miss_w)
			moved_max = maxf(moved_max, (t_frame.basis * ((ik["c"] as Vector3) - c)).length())
			apply_limb(lq, up_i, lo_i, ft_i, ik, chain_rot(lq, ft_i))
		notes.append("fit feet %s: planted on %d of %d frames in the source, kept as still as there; skating along the floor on %d frames, lifted into a step; ankle moved up to %.3f m%s" % [
			side, planted_n, n, drag_n, moved_max, "" if missed == 0 else "; out of reach on %d frames (up to %.3f m)" % [missed, miss_max]])
	return notes


## 2. Two-handed grip: is the source holding one weapon with both hands, and on which frames.
## Returns {"on", "share", "count", "flags": PackedByteArray, "w": PackedFloat32Array (faded weights)}.
func _grip_detect(src: Dictionary) -> Dictionary:
	var main := String(lim.grip_main_side)
	var s_main: Array = src["hands"][main]
	var s_off: Array = src["hands"][_other(main)]
	var n := s_main.size()
	var flags := PackedByteArray()
	flags.resize(n)
	var count := 0
	for f in n:
		var gap := (s_main[f] as Transform3D).origin.distance_to((s_off[f] as Transform3D).origin)
		flags[f] = 1 if gap < lim.grip_gap_max_m else 0
		count += flags[f]
	var share := float(count) / float(maxi(n, 1))
	var w: PackedFloat32Array = lock_weights(flags, _frames(lim.grip_blend_seconds), loop)[0]
	return {"on": share >= lim.grip_min_share, "share": share, "count": count, "flags": flags, "w": w}


## How far our wrist gap is from the source's (scaled by hand size) on the grip frames:
## [average difference, our closest gap, the source's closest gap], metres.
func _grip_gap(frames_q: Array, hips_local: Array[Vector3], src: Dictionary, grip: Dictionary) -> Array:
	var main := String(lim.grip_main_side)
	var s_main: Array = src["hands"][main]
	var s_off: Array = src["hands"][_other(main)]
	var m_i: int = rig.hmap[main + "Hand"]
	var o_i: int = rig.hmap[_other(main) + "Hand"]
	var flags: PackedByteArray = grip["flags"]
	var sum := 0.0
	var ours := INF
	var theirs := INF
	for f in frames_q.size():
		if flags[f] == 0:
			continue
		var g := globals(frames_q[f], hips_local[f])
		var gap := (t_frame.basis * (g[m_i].origin - g[o_i].origin)).length()
		var s_gap := (s_main[f] as Transform3D).origin.distance_to((s_off[f] as Transform3D).origin)
		sum += absf(gap - s_gap * float(src["grip_scale"]))
		ours = minf(ours, gap)
		theirs = minf(theirs, s_gap)
	return [sum / float(maxi(int(grip["count"]), 1)), ours, theirs]


## Puts the other hand at the source's offset from the main hand, turned with our main hand and
## scaled by hand size, and solves that arm (two-bone IK). The hand takes the source's turn relative
## to the main hand.
func _grip_apply(frames_q: Array, hips_local: Array[Vector3], src: Dictionary, grip: Dictionary) -> void:
	var main := String(lim.grip_main_side)
	var off := _other(main)
	var s_main: Array = src["hands"][main]
	var s_off: Array = src["hands"][off]
	var w: PackedFloat32Array = grip["w"]
	var rest_main: Quaternion = src["hands_rest"][main]
	var rest_off: Quaternion = src["hands_rest"][off]
	var grip_scale: float = src["grip_scale"]
	var m_i: int = rig.hmap[main + "Hand"]
	var ua: int = rig.hmap[off + "UpperArm"]
	var la: int = rig.hmap[off + "LowerArm"]
	var hd: int = rig.hmap[off + "Hand"]
	var our_rest_main := rig.rest_g[m_i].basis.get_rotation_quaternion()
	var our_rest_off := rig.rest_g[hd].basis.get_rotation_quaternion()
	var pole_last := Vector3.ZERO
	for f in frames_q.size():
		if w[f] <= 0.0:
			continue
		var lq: Array[Quaternion] = frames_q[f]
		var g := globals(lq, hips_local[f])
		var main_w := t_frame * g[m_i].origin
		var tm: Transform3D = s_main[f]
		var to_: Transform3D = s_off[f]
		var d_s_main := tm.basis.get_rotation_quaternion() * rest_main.inverse()
		var d_s_off := to_.basis.get_rotation_quaternion() * rest_off.inverse()
		var off_d := d_s_main.inverse() * (to_.origin - tm.origin)           # the offset in the main hand's turn
		var rel := d_s_main.inverse() * d_s_off
		var d_t_main := _tq * (chain_rot(lq, m_i) * our_rest_main.inverse()) * _tq.inverse()   # our main hand's turn, world
		var want_w := main_w + d_t_main * off_d * grip_scale
		var want_rot := _tq.inverse() * (d_t_main * rel) * _tq * our_rest_off           # skeleton space
		var sh := g[ua].origin
		var el := g[la].origin
		var wr := g[hd].origin
		if pole_last == Vector3.ZERO:
			pole_last = _inv.basis * Vector3(0, 0, -1)
		var pole := bend(sh, el, wr, pole_last, lim.limb_straight_share)
		pole_last = pole
		var ik := two_bone(sh, el, wr, wr.lerp(_inv * want_w, w[f]), pole)
		apply_limb(lq, ua, la, hd, ik, chain_rot(lq, hd).slerp(want_rot, w[f]))


## 3. Hands out of the body, for the arms of sides.
## skip: per frame how much NOT to correct (1 = leave alone; empty = correct everywhere).
func _clear(frames_q: Array, hips_local: Array[Vector3], sides: Array, skip: PackedFloat32Array) -> PackedStringArray:
	var notes := PackedStringArray()
	var n := frames_q.size()
	var rad := _frames(lim.clear_blend_seconds)
	for side in sides:
		var ua: int = rig.hmap[side + "UpperArm"]
		var la: int = rig.hmap[side + "LowerArm"]
		var hd: int = rig.hmap[side + "Hand"]
		var push: Array = []
		var roll: Array = []
		var before := 0.0
		var hit := 0
		var poles: Array = []
		var pole_last := Vector3.ZERO
		for f in n:
			var g := globals(frames_q[f], hips_local[f])
			if pole_last == Vector3.ZERO:
				pole_last = _inv.basis * Vector3(0, 0, -1)
			var pole := bend(g[ua].origin, g[la].origin, g[hd].origin, pole_last, lim.limb_straight_share)
			pole_last = pole
			poles.append(pole)
			var r := _clear_frame(g, side, pole)
			push.append(r[0])
			roll.append(Vector3(r[1], 0, 0))
			before = maxf(before, r[2])
			if r[2] > 0.0:
				hit += 1
		if hit == 0:
			notes.append("fit hands %s: clear of the body on all %d frames" % [side, n])
			continue
		push = ramp_max(push, rad, loop)
		roll = ramp_max(roll, rad, loop)
		var after := 0.0
		var turn_max := 0.0
		var push_max := 0.0
		for f in n:
			var lq: Array[Quaternion] = frames_q[f]
			var g := globals(lq, hips_local[f])
			var keep := 1.0 - (skip[f] if skip.size() > f else 0.0)
			var pr := _cap(g, side, (push[f] as Vector3) * keep, (roll[f] as Vector3).x * keep, poles[f])
			push[f] = pr[0]
			var ik := _arm_ik(g, side, pr[0], pr[1], poles[f])
			turn_max = maxf(turn_max, rad_to_deg((ik["up"] as Quaternion).get_angle()))
			push_max = maxf(push_max, (t_frame.basis * (push[f] as Vector3)).length())
			after = maxf(after, (clearance._worst(g, side, ik["up"], ik["low"]) as Array)[0])
			apply_limb(lq, ua, la, hd, ik, null)
		notes.append("fit hands %s: inside the body on %d of %d frames, up to %.3f m deep, %.3f m after (upper arm turned up to %.0f deg, hand moved up to %.3f m)" % [
			side, hit, n, before / clearance.k, maxf(after, 0.0) / clearance.k, turn_max, push_max])
	return notes


## Two-bone solve of one arm with the hand moved by push and the elbow swung by roll (radians) round
## the shoulder-to-hand line.
func _arm_ik(g: Array[Transform3D], side: String, push: Vector3, roll: float, pole0: Vector3) -> Dictionary:
	var sh := g[rig.hmap[side + "UpperArm"]].origin
	var el := g[rig.hmap[side + "LowerArm"]].origin
	var wr := g[rig.hmap[side + "Hand"]].origin
	var tgt := wr + push
	var axis := (tgt - sh).normalized()
	var pole := Quaternion(axis, roll) * pole0 if axis.length() > 0.5 and roll != 0.0 else pole0
	return two_bone(sh, el, wr, tgt, pole)


## One frame, one arm: [hand push (skeleton space), elbow roll (radians), depth before (skeleton units)].
func _clear_frame(g: Array[Transform3D], side: String, pole0: Vector3) -> Array:
	var w: Array = clearance._worst(g, side, Quaternion.IDENTITY, Quaternion.IDENTITY)
	var before: float = w[0]
	if before <= 0.0:
		return [Vector3.ZERO, 0.0, before]
	var sh := g[rig.hmap[side + "UpperArm"]].origin
	var el := g[rig.hmap[side + "LowerArm"]].origin
	var wr := g[rig.hmap[side + "Hand"]].origin
	var arm := sh.distance_to(el) + el.distance_to(wr)
	var max_push := lim.clear_max_push_arm_share * arm
	var max_roll := deg_to_rad(lim.clear_max_elbow_roll_deg)
	var margin := lim.clear_margin_m * clearance.k
	var p := Vector3.ZERO
	var th := 0.0
	for _step in lim.clear_steps:
		if float(w[0]) <= 0.0:
			break
		var amount: float = float(w[0]) + margin
		var nrm: Vector3 = w[2]
		var what := String(w[4])
		var p0 := p
		var th0 := th
		if what == "hand" or what == "wrist" or what == "forearm":
			p += nrm * amount * (MID_LEVER if what == "forearm" else 1.0)
		else:
			var axis := (wr + p - sh).normalized()
			var elbow: Vector3 = w[6]
			var r := elbow - (sh + axis * axis.dot(elbow - sh))
			var tangent := axis.cross(r.normalized())
			var lever := MID_LEVER if what == "upper arm" else 1.0
			var want := th + signf(tangent.dot(nrm)) * amount * lever / maxf(r.length(), lim.clear_min_elbow_lever_share * arm)
			th = clampf(want, -max_roll, max_roll)
			if absf(th - want) > 0.0001:
				p += nrm * amount * lever       # the roll is used up: move the hand out too, which takes the elbow along
		if p.length() > max_push:
			p = p.normalized() * max_push
		if p.is_equal_approx(p0) and is_equal_approx(th, th0):
			break
		var ik := _arm_ik(g, side, p, th, pole0)
		w = clearance._worst(g, side, ik["up"], ik["low"])
	var pr := _cap(g, side, p, th, pole0)
	return [pr[0], pr[1], before]


## The upper arm may turn at most clear_max_arm_turn_deg: scales a correction (hand push, elbow roll)
## back until it does. Returns [push, roll].
func _cap(g: Array[Transform3D], side: String, p: Vector3, th: float, pole0: Vector3) -> Array:
	var max_turn := deg_to_rad(lim.clear_max_arm_turn_deg)
	if (_arm_ik(g, side, p, th, pole0)["up"] as Quaternion).get_angle() <= max_turn:
		return [p, th]
	var lo := 0.0
	var hi := 1.0
	for _i in 10:
		var mid := (lo + hi) * 0.5
		if (_arm_ik(g, side, p * mid, th * mid, pole0)["up"] as Quaternion).get_angle() > max_turn:
			hi = mid
		else:
			lo = mid
	return [p * lo, th * lo]

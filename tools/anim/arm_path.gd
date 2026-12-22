extends RefCounted
## Solves one arm over a whole clip for the hand channels (hand_ik.gd reads the recipe, this file
## finds the motion). Working frame by frame made wrists and elbows flip: an elbow direction or a
## forearm roll worked out from one frame alone must jump somewhere. So here the two things the
## recipe leaves open are chosen for all frames together, as smooth curves:
##   swing: where the elbow sits on its circle round the line from shoulder to wrist
##   spin:  how the hand is turned round the blade (the blade's direction stays as asked)
## Any swing and spin still puts the fist on its spot, so smoothing them costs no accuracy.
## Steps: hand path (round head and torso), blade path, best route through a coarse grid of
## swing and spin, refine, write the bones. Requests the arm cannot meet are softly limited.

const FREE := "free"

# Tool numbers (posing limits and rig shape), metres on the reference rig, not gameplay.
const WRIST_MAX_DEG := 70.0             # biggest wrist bend a blade aim may ask for
const TWIST_MAX_DEG := 100.0            # biggest forearm roll
const LIMIT_SOFT_DEG := 20.0            # the last degrees before a limit are eased into
const GIVE_UP_DEG := 115.0               # past this bend the wrist eases back to straight, reached at 180
const ELBOW_MIN_DEG := 25.0             # smallest angle between upper arm and forearm
const REACH_SOFT := 0.035                # share of the arm's length eased into at full stretch
const ELBOW_POLE := Vector3(0.6, -0.65, -0.45)  # left elbow points out, down, back (right: x flipped)
const CROSS_POLE_Z := 0.8               # elbow forward amount when the hand is far across the body
const CROSS_REACH := 0.3                # metres past its own shoulder, inward, that counts as far across

# Head, chest and belly as ellipsoids: half sizes, and centre offsets from their bones.
const HEAD_R := Vector3(0.11, 0.14, 0.125)
const HEAD_AT := Vector3(0, 0.08, 0.02)
const CHEST_R := Vector3(0.17, 0.22, 0.125)
const CHEST_AT := Vector3(0, -0.12, 0)  # from the middle between the shoulders
const BELLY_R := Vector3(0.18, 0.32, 0.135)  # down to the top of the thighs
const BELLY_AT := Vector3(0, 0.02, 0)   # from the hips
const FIST_GAP := 0.05                  # the fist's middle stays this far outside
const BLADE_GAP := 0.02
const PUSH_MAX := 0.45                  # furthest a path is bent forward
const SHOULDER_GAP := 0.14              # but never past the shoulder joint closer than this
const BLADE_POINTS: Array[float] = [-0.1, 0.15, 0.3, 0.45, 0.6, 0.75]  # along the blade from the fist
const DETOURS: Array[float] = [0.6, 1.5]  # how far a blade swing may be bent aside

const GRID := 24                        # swing and spin steps per turn
const MOVE_COST := 0.015                # price of turning fast, against the price of an awkward pose
const REFINE_DEG: Array[float] = [6.0, 3.0, 3.0, 1.5, 1.5, 0.75]
const MIN_DT := 1.0 / 240.0


class Frame:
	var t := 0.0
	var dt := 0.0
	var g: Array                        # angle-posed globals
	var q: Array[Quaternion]            # locals, changed in place
	var shoulder: Vector3
	var body: Quaternion                # how the chest is turned
	var shapes: Array[Transform3D] = [] # model space -> unit sphere of each ellipsoid
	var fk_fist: Vector3
	var fk_low: Quaternion
	var fk_dir: Vector3                 # forearm direction of the angle pose
	var target: Vector3
	var pos_w := 0.0
	var want := Vector3.ZERO
	var blade_w := 0.0
	var pole: Vector3
	var line: Vector3                   # shoulder to target
	var side0: Vector3                  # swing 0
	var hand0: Quaternion               # spin 0


var rig: Object
var side := ""
var s := 1.0                            # position scale
var i_up := 0
var i_low := 0
var i_hand := 0
var len1 := 0.0
var len2 := 0.0
var palm: Vector3                       # fist centre in the hand bone's frame
var axis: Vector3                       # blade direction in the hand bone's frame
var up_ref: Basis                       # turns a (bone direction, hinge) frame into a bone rotation
var low_ref: Basis
var fr: Array[Frame] = []

# results of the last _arm_at()
var r_up: Quaternion
var r_low: Quaternion
var r_dir: Vector3
var r_elbow: Vector3
var r_miss := 0.0
var r_twist := 0.0                      # of the last _cost()


func setup(p_rig: Object, p_side: String, p_palm: Vector3) -> void:
	rig = p_rig
	side = p_side
	palm = p_palm
	s = rig.pos_scale
	i_up = rig.hmap[side + "UpperArm"]
	i_low = rig.hmap[side + "LowerArm"]
	i_hand = rig.hmap[side + "Hand"]
	var a: Vector3 = rig.rest_g[i_up].origin
	var b: Vector3 = rig.rest_g[i_low].origin
	var c: Vector3 = rig.rest_g[i_hand].origin
	len1 = a.distance_to(b)
	len2 = b.distance_to(c)
	axis = (rig.rest_g[i_hand].basis.inverse() * (rig.blade_tip.get(side, Vector3(0, 0, 1)) as Vector3)).normalized()
	# the elbow hinge: at the canonical rest the forearm bends toward +Z
	var canon: Quaternion = (rig.eff[i_up] as Quaternion) * _rot(rig.rest_g[i_up]).inverse()
	var u0 := canon * (b - a).normalized()
	var f0 := canon * (c - b).normalized()
	var n0 := u0.cross(Vector3(0, 0, 1)).normalized()
	up_ref = _frame(u0, n0).inverse() * Basis(rig.eff[i_up] as Quaternion)
	low_ref = _frame(f0, n0).inverse() * Basis(rig.eff[i_low] as Quaternion)


## solved: pose_lib.solve() results, one per time; their "q" is changed. pos, blade: one
## hand_ik.sample() per time (empty Array = channel not used). anchor: Callable(g, name, offset).
func run(solved: Array, times: Array, pos: Array, blade: Array, hint: Variant, anchor: Callable) -> void:
	_read_frames(solved, times)
	if not pos.is_empty():
		_hand_path(pos, anchor)
	if not blade.is_empty():
		_blade_path(blade)
	_references(hint)
	var path := _best_route()
	_refine(path)
	_write(path)


# ------------------------------------------------------------------ small maths

static func _rot(x: Transform3D) -> Quaternion:
	return x.basis.get_rotation_quaternion()


static func _frame(x: Vector3, n: Vector3) -> Basis:
	var y := (n - x * x.dot(n)).normalized()
	return Basis(x, y, x.cross(y))


static func _any_normal(d: Vector3) -> Vector3:
	return d.cross(Vector3.RIGHT if absf(d.x) < 0.7 else Vector3.UP).normalized()


## The shortest turn from one direction to another.
static func _turn(from: Vector3, to: Vector3) -> Quaternion:
	var c := from.cross(to)
	var n := c.length()
	if n < 0.000001:
		return Quaternion.IDENTITY if from.dot(to) > 0.0 else Quaternion(_any_normal(from), PI)
	return Quaternion(c / n, atan2(n, from.dot(to)))


static func _swing_dir(from: Vector3, to: Vector3, a: float) -> Vector3:
	var turn := _turn(from, to)
	return Quaternion(turn.get_axis().normalized(), turn.get_angle() * a) * from if turn.get_angle() > 0.0001 else to


## A direction's way from one key to the next: the short way round, and by way of `via` when the
## two point nearly opposite ways (the short way is then a coin toss that could change mid-move).
static func _arc(from: Vector3, to: Vector3, a: float, via: Vector3) -> Vector3:
	var opposite := smoothstep(-0.8, -0.98, from.dot(to))
	if opposite <= 0.0:
		return _swing_dir(from, to, a)
	var aside := via - from * from.dot(via)
	if aside.length() < 0.2:
		aside = _any_normal(from)
	var mid := ((from + to) + aside.normalized() * opposite).normalized()
	return _swing_dir(from, mid, a * 2.0) if a < 0.5 else _swing_dir(mid, to, a * 2.0 - 1.0)


## x up to a limit, eased into over the last `soft` of it: never past it, never a corner.
static func _soft_limit(x: float, limit: float, soft: float) -> float:
	var over := absf(x) - (limit - soft)
	return x if over <= 0.0 else signf(x) * (limit - soft * exp(-over / soft))


static func _near(angle: float, to: float) -> float:
	return to + wrapf(angle - to, -PI, PI)


# ------------------------------------------------------------------ what is asked for

func _read_frames(solved: Array, times: Array) -> void:
	fr.clear()
	var hips: int = rig.hmap["Hips"]
	var head: int = rig.hmap["Head"]
	var chest: int = rig.hmap.get("UpperChest", rig.hmap.get("Chest", rig.hmap["Spine"]))
	var mid: Vector3 = (rig.rest_g[rig.hmap["LeftUpperArm"]].origin + rig.rest_g[rig.hmap["RightUpperArm"]].origin) * 0.5
	var spots := [[head, rig.rest_g[head].origin + HEAD_AT * s, HEAD_R], [chest, mid + CHEST_AT * s, CHEST_R],
		[hips, rig.rest_g[hips].origin + BELLY_AT * s, BELLY_R]]
	for k in times.size():
		var f := Frame.new()
		f.t = times[k]
		f.dt = maxf(f.t - float(times[k - 1]), MIN_DT) if k > 0 else 1.0
		f.g = solved[k]["g"]
		f.q = solved[k]["q"]
		f.shoulder = (f.g[i_up] as Transform3D).origin
		f.body = _rot(f.g[chest]) * _rot(rig.rest_g[chest]).inverse()
		for spot in spots:
			var ball: Transform3D = rig.rest_g[spot[0]].affine_inverse() * Transform3D(Basis.from_scale(spot[2] * s), spot[1])
			f.shapes.append(((f.g[spot[0]] as Transform3D) * ball).affine_inverse())
		f.fk_fist = (f.g[i_hand] as Transform3D) * palm
		f.fk_low = _rot(f.g[i_low])
		f.fk_dir = (f.g[i_low] as Transform3D).origin.direction_to((f.g[i_hand] as Transform3D).origin)
		f.target = f.fk_fist
		fr.append(f)


## Metres a point is inside the head, chest or belly (below zero: outside).
func _inside(f: Frame, p: Vector3) -> float:
	var near := minf((f.shapes[0] * p).length(), minf((f.shapes[1] * p).length(), (f.shapes[2] * p).length()))
	return (1.0 - near) * 0.12 * s


## Frame numbers of each stretch between two keys, skipping stretches without a key.
static func _stretches(samples: Array) -> Array:
	var out: Array = []
	var last := -1
	for k in samples.size():
		if samples[k]["from"][3] == FREE and samples[k]["to"][3] == FREE:
			last = -1
			continue
		if samples[k]["i"] != last:
			last = samples[k]["i"]
			out.append([])
		out[-1].append(k)
	return out


## The fist's path: an arc round the shoulder, bent forward where it would cross the body.
func _hand_path(pos: Array, anchor: Callable) -> void:
	for stretch: Array in _stretches(pos):
		var push := 0.0
		var bumps: Array[float] = []
		for k: int in stretch:
			var f := fr[k]
			var k0: Array = pos[k]["from"]
			var k1: Array = pos[k]["to"]
			var a: float = pos[k]["a"]
			var fwd := f.body * Vector3(0, 0, 1)
			var p0: Vector3 = f.fk_fist if k0[3] == FREE else anchor.call(f.g, k0[3], k0[1])
			var p1: Vector3 = f.fk_fist if k1[3] == FREE else anchor.call(f.g, k1[3], k1[1])
			var d0 := p0 - f.shoulder
			var d1 := p1 - f.shoulder
			var way := f.shoulder + _arc(d0.normalized(), d1.normalized(), a, fwd) * lerpf(d0.length(), d1.length(), a)
			f.pos_w = 1.0
			f.target = way
			if k0[3] == FREE or k1[3] == FREE:   # joins and leaves the angle pose: the elbow blends over
				var part := clampf(a if k0[3] == FREE else 1.0 - a, 0.0, 1.0)
				f.pos_w = part * (2.0 - part)
			var bump := sin(PI * clampf(a, 0.0, 1.0))
			bumps.append(bump)
			if p0.distance_to(p1) > 0.05 * s and bump > 0.0:
				var allowed := maxf(-FIST_GAP * s, lerpf(_inside(f, p0), _inside(f, p1), a))
				var need := 0.0
				while need < PUSH_MAX * s and _inside(f, way + fwd * need) > allowed + 0.001:
					need += 0.01 * s
				push = maxf(push, minf(need / maxf(bump, 0.6), PUSH_MAX * s))
		while push > 0.0 and _near_shoulder(stretch, bumps, push):
			push -= 0.02 * s
		for j in stretch.size():
			var f := fr[stretch[j]]
			f.target += f.body * Vector3(0, 0, maxf(push, 0.0) * bumps[j])


## Whether pushing a path forward would drag it past the shoulder joint, where the arm must whirl.
func _near_shoulder(stretch: Array, bumps: Array[float], push: float) -> bool:
	for j in stretch.size():
		var f := fr[stretch[j]]
		var pushed := f.target + f.body * Vector3(0, 0, push * bumps[j])
		if pushed.distance_to(f.shoulder) < minf(SHOULDER_GAP * s, f.target.distance_to(f.shoulder) * 0.8):
			return true
	return false


## The blade's direction over time. Where the straight swing would cut through the head or
## torso, the swing is bent the way that clears them with the least extra turning.
func _blade_path(blade: Array) -> void:
	for stretch: Array in _stretches(blade):
		var k0: Array = blade[stretch[0]]["from"]
		var k1: Array = blade[stretch[0]]["to"]
		if k0[3] == FREE or k1[3] == FREE:
			for k: int in stretch:
				var a: float = blade[k]["a"]
				fr[k].want = ((k1 if k0[3] == FREE else k0)[1] as Vector3).normalized()
				fr[k].blade_w = clampf(a if k0[3] == FREE else 1.0 - a, 0.0, 1.0)
			continue
		var d0 := (k0[1] as Vector3).normalized()
		var d1 := (k1[1] as Vector3).normalized()
		var best := _blade_way(blade, stretch, d0, d1, Vector3.ZERO)
		var best_cost := _blade_cost(blade, stretch, best)
		if best_cost > 0.0 and d0.angle_to(d1) > 0.2:
			var body := fr[stretch[stretch.size() / 2]].body
			for i in 27:
				var v := Vector3(i % 3 - 1, (i / 3) % 3 - 1, i / 9 - 1)
				if v == Vector3.ZERO:
					continue
				for amount in DETOURS:
					var mid := ((d0 + d1).normalized() + body * v.normalized() * amount).normalized()
					var extra := d0.angle_to(mid) + mid.angle_to(d1) - d0.angle_to(d1)
					if extra >= best_cost or minf(d0.dot(mid), d1.dot(mid)) < -0.9:
						continue
					var way := _blade_way(blade, stretch, d0, d1, mid)
					var cost := _blade_cost(blade, stretch, way) + extra
					if cost < best_cost:
						best_cost = cost
						best = way
		for j in stretch.size():
			fr[stretch[j]].want = best[j]
			fr[stretch[j]].blade_w = 1.0


func _blade_way(blade: Array, stretch: Array, d0: Vector3, d1: Vector3, mid: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k: int in stretch:
		var a: float = blade[k]["a"]
		if mid == Vector3.ZERO:
			out.append(_arc(d0, d1, a, Vector3(0, 1, 0.5)).normalized())
		else:
			out.append(_swing_dir(_swing_dir(d0, mid, a), _swing_dir(mid, d1, a), a).normalized())
	return out


## 0 when the blade stays clear, else 1 per 10 cm at the deepest point (comparable to a radian).
func _blade_cost(blade: Array, stretch: Array, way: PackedVector3Array) -> float:
	var deep := PackedFloat32Array()
	for j in stretch.size():
		var worst := -1.0
		for along in BLADE_POINTS:
			worst = maxf(worst, _inside(fr[stretch[j]], fr[stretch[j]].target + way[j] * along * s))
		deep.append(worst)
	var cost := 0.0
	for j in stretch.size():
		var a := clampf(blade[stretch[j]]["a"], 0.0, 1.0)
		cost = maxf(cost, deep[j] - maxf(-BLADE_GAP * s, lerpf(deep[0], deep[-1], a)))
	return cost * 10.0 / s if cost > 0.005 * s else 0.0


# ------------------------------------------------------------------ choosing swing and spin

## Zero directions for swing and spin that are carried along from frame to frame, so a constant
## swing and spin never turns the arm more than the request itself does.
func _references(hint: Variant) -> void:
	var out_sign := 1.0 if side == "Left" else -1.0
	var before: Frame = null
	for f in fr:
		var pole: Vector3 = hint if hint != null else ELBOW_POLE * Vector3(out_sign, 1, 1)
		if hint == null:   # reaching across the body: the elbow comes forward, clear of the chest
			var inward: float = -out_sign * (f.body.inverse() * (f.target - f.shoulder)).x
			pole.z = lerpf(ELBOW_POLE.z, CROSS_POLE_Z, clampf(inward / (CROSS_REACH * s), 0.0, 1.0))
		f.pole = f.body * pole.normalized()
		f.line = f.shoulder.direction_to(f.target)
		if f.want == Vector3.ZERO:
			f.want = before.want if before != null else (rig.eff[i_hand] as Quaternion) * axis
		if before == null:
			var flat := f.pole - f.line * f.line.dot(f.pole)
			f.side0 = flat.normalized() if flat.length() > 0.05 else _any_normal(f.line)
			f.hand0 = _turn((rig.eff[i_hand] as Quaternion) * axis, f.want) * (rig.eff[i_hand] as Quaternion)
		else:
			f.side0 = _turn(before.line, f.line) * before.side0
			f.side0 = (f.side0 - f.line * f.line.dot(f.side0)).normalized()
			f.hand0 = (_turn(before.want, f.want) * before.hand0).normalized()
		before = f


## Upper and lower arm rotations that put the wrist at `wrist`, into r_up, r_low, r_dir, r_elbow,
## r_miss (metres short or too close; the distance is eased, never cut off).
func _arm_at(f: Frame, wrist: Vector3, swing: float) -> void:
	var to := wrist - f.shoulder
	var dist := to.length()
	var dir := to / dist if dist > 0.0001 else f.line
	var far := (len1 + len2) * 0.9995
	var near := sqrt(len1 * len1 + len2 * len2 - 2.0 * len1 * len2 * cos(deg_to_rad(ELBOW_MIN_DEG)))
	var soft := REACH_SOFT * far
	var d := dist
	if dist > far - soft:
		d = _soft_limit(dist, far, soft)
	elif dist < near + soft:
		d = near + soft * exp((dist - near - soft) / soft)
	r_miss = maxf(dist - far, near - dist)
	var out := _turn(f.line, dir) * f.side0
	out = out * cos(swing) + dir.cross(out) * sin(swing)
	var a := (len1 * len1 - len2 * len2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(len1 * len1 - a * a, 0.0))
	var arm := dir * a + out * h
	r_elbow = f.shoulder + arm
	r_dir = (dir * d - arm).normalized()
	var hinge := out.cross(dir)         # also right when the elbow is past square
	r_up = (_frame(arm.normalized(), hinge) * up_ref).get_rotation_quaternion()
	r_low = (_frame(r_dir, hinge) * low_ref).get_rotation_quaternion()


## How awkward a pose is: elbow away from its natural side or inside the body, wrist bent or
## rolled far, arm too short. About 1 for "clearly odd". Also sets r_twist.
func _cost(f: Frame, swing: float, spin: float) -> float:
	var cost := 0.0
	r_twist = 0.0
	var hand := Quaternion(f.want, spin) * f.hand0
	if f.pos_w > 0.0:
		var wrist := f.target - (hand * palm if f.blade_w > 0.5 else f.line * palm.length())
		_arm_at(f, wrist, swing)
		var inside := maxf(maxf(_inside(f, r_elbow), _inside(f, (r_elbow + wrist) * 0.5)) / (0.04 * s) + 0.5, 0.0)
		var miss := maxf(r_miss / (0.04 * s), 0.0)
		cost = f.pos_w * (1.0 - (r_elbow - f.shoulder).dot(f.pole) / len1 + minf(inside * inside, 9.0) + minf(miss * miss, 9.0))
	if f.blade_w > 0.0:
		var low := f.fk_low
		var dir := f.fk_dir
		if f.pos_w >= 1.0:
			low = r_low
			dir = r_dir
		elif f.pos_w > 0.0:
			low = low.slerp(r_low, f.pos_w)
			dir = low * (f.fk_low.inverse() * dir)
		var turn := hand * (low * _low_to_hand(f)).inverse()
		var along := turn.x * dir.x + turn.y * dir.y + turn.z * dir.z
		r_twist = wrapf(2.0 * atan2(along, turn.w), -PI, PI)
		var bend := 2.0 * acos(minf(sqrt(turn.w * turn.w + along * along), 1.0))
		var b := bend / deg_to_rad(WRIST_MAX_DEG)
		var w := absf(r_twist) / deg_to_rad(TWIST_MAX_DEG)
		var over_b := maxf(b - 0.75, 0.0)
		var over_w := maxf(w - 0.8, 0.0)
		cost += f.blade_w * (0.5 * b * b + 0.4 * w * w + 20.0 * (over_b * over_b + over_w * over_w))
	return cost


## Turn from the forearm to the hand as the recipe's own angles have it.
func _low_to_hand(f: Frame) -> Quaternion:
	return f.fk_low.inverse() * _rot(f.g[i_hand])


func _asked(f: Frame) -> bool:
	return f.pos_w > 0.99 or f.blade_w > 0.99


## The cheapest way through all frames on a grid of swings and spins (dynamic programming: for
## every state the best state before it). First and last frame are fixed at their own best pose,
## so a clip that starts where another ends, or a loop, matches.
func _best_route() -> PackedVector2Array:
	var n := fr.size()
	var swings := GRID if fr.any(func(f: Frame) -> bool: return f.pos_w > 0.0) else 1
	var spins := GRID if fr.any(func(f: Frame) -> bool: return f.blade_w > 0.0) else 1
	var count := swings * spins
	var step := TAU / GRID
	var moves: Array[Vector2i] = []
	for i in range(-2, 3):
		for j in range(-2, 3):
			if absi(i) + absi(j) <= 2 and (swings > 1 or i == 0) and (spins > 1 or j == 0):
				moves.append(Vector2i(i, j))
	var hops := PackedInt32Array()
	for c in count:
		for m in moves:
			hops.append(posmod(c / spins + m.x, swings) * spins + posmod(c % spins + m.y, spins))
	var total := PackedFloat32Array()
	var twist := PackedFloat32Array()
	total.resize(count)
	twist.resize(count)
	var came: Array[PackedInt32Array] = []
	for k in n:
		var f := fr[k]
		var own := PackedFloat32Array()
		var own_twist := PackedFloat32Array()
		var from := PackedInt32Array()
		own.resize(count)
		own_twist.resize(count)
		from.resize(count)
		for c in count:
			own[c] = _cost(f, (c / spins) * step, (c % spins) * step)
			own_twist[c] = r_twist
		if (k == 0 or k == n - 1) and _asked(f):
			var best := 0
			for c in count:
				if own[c] < own[best]:
					best = c
			for c in count:
				if c != best:
					own[c] += 100000.0
		if k == 0:
			total = own
			twist = own_twist
			came.append(from)
			continue
		var price := PackedFloat32Array()
		for m in moves:
			price.append(MOVE_COST / f.dt * step * step * (m.x * m.x + m.y * m.y))
		var twist_price := 0.25 * MOVE_COST / f.dt * f.blade_w
		var next := PackedFloat32Array()
		next.resize(count)
		for c in count:
			var best_cost := INF
			var best_from := 0
			var tw := own_twist[c]
			var at := c * moves.size()
			for m in moves.size():
				var b := hops[at + m]
				var turned := tw - twist[b]
				var cost := total[b] + price[m] + twist_price * turned * turned
				if cost < best_cost:
					best_cost = cost
					best_from = b
			next[c] = best_cost + own[c] * f.dt
			from[c] = best_from
		total = next
		twist = own_twist
		came.append(from)
	var c_at := 0
	for c in count:
		if total[c] < total[c_at]:
			c_at = c
	var cells := PackedInt32Array()
	cells.resize(n)
	for k in range(n - 1, -1, -1):
		cells[k] = c_at
		c_at = came[k][c_at]
	var out := PackedVector2Array()
	for k in n:
		var here := Vector2(cells[k] / spins, cells[k] % spins) * step
		out.append(here if k == 0 else Vector2(_near(here.x, out[k - 1].x), _near(here.y, out[k - 1].y)))
	return out


## Moves the route off the grid: every frame tries small changes against its own cost and its
## neighbours, then the curve is smoothed. The two ends only look at themselves.
func _refine(path: PackedVector2Array) -> void:
	var n := path.size()
	var twist := PackedFloat32Array()
	for k in n:
		_cost(fr[k], path[k].x, path[k].y)
		twist.append(r_twist)
	for deg in REFINE_DEG:
		var h := deg_to_rad(deg)
		for k in n:
			var f := fr[k]
			var end := (k == 0 or k == n - 1) and _asked(f)
			for again in (4 if end else 1):
				var best := path[k]
				var best_cost := INF
				var best_twist := twist[k]
				for offset: Vector2 in [Vector2.ZERO, Vector2(h, 0), Vector2(-h, 0), Vector2(0, h), Vector2(0, -h)]:
					var x := path[k] + offset
					var cost := _cost(f, x.x, x.y) * f.dt
					if not end:
						for m in [k - 1, k + 1]:
							if m >= 0 and m < n:
								var dt := fr[maxi(k, m)].dt
								var turned := r_twist - twist[m]
								cost += MOVE_COST / dt * (x.distance_squared_to(path[m]) + 0.25 * f.blade_w * turned * turned)
					if cost < best_cost:
						best_cost = cost
						best = x
						best_twist = r_twist
				path[k] = best
				twist[k] = best_twist
	for again in 6:
		var old := path.duplicate()
		for k in range(1, n - 1):
			path[k] = old[k] * 0.5 + (old[k - 1] + old[k + 1]) * 0.25


# ------------------------------------------------------------------ writing the bones

## Hand rotation for a forearm: the wanted one as far as wrist and forearm allow, `weight` of the
## way from the angle-posed wrist. Returns [hand, forearm roll, unlimited roll].
func _hand_on(f: Frame, low: Quaternion, dir: Vector3, spin: float, last_roll: float) -> Array:
	var plain := low * _low_to_hand(f)
	if f.blade_w <= 0.0:
		return [plain, 0.0, 0.0]
	var turn := (Quaternion(f.want, spin) * f.hand0) * plain.inverse()
	var along := turn.x * dir.x + turn.y * dir.y + turn.z * dir.z
	var roll := _near(2.0 * atan2(along, turn.w), last_roll)
	var bend := turn * Quaternion(dir, roll).inverse()
	if bend.w < 0.0:
		bend = -bend
	var v := Vector3(bend.x, bend.y, bend.z)
	var angle := 2.0 * atan2(v.length(), bend.w)
	# at 180 degrees the bend has no axis and the roll no value: both fade out before they can flip
	var sane := smoothstep(PI, deg_to_rad(GIVE_UP_DEG), angle)
	var used := _soft_limit(roll, deg_to_rad(TWIST_MAX_DEG), deg_to_rad(LIMIT_SOFT_DEG)) * f.blade_w * sane
	var hand := Quaternion(dir, used) * plain
	if angle > 0.0001:
		hand = Quaternion(v.normalized(), _soft_limit(angle, deg_to_rad(WRIST_MAX_DEG), deg_to_rad(LIMIT_SOFT_DEG)) * f.blade_w * sane) * hand
	return [hand.normalized(), used, roll]


func _write(path: PackedVector2Array) -> void:
	var n := fr.size()
	var ups: Array[Quaternion] = []     # full-weight turns from the angle pose, per frame
	var lows: Array[Quaternion] = []
	var rolls := PackedFloat32Array()
	rolls.resize(n)
	for round in 2:                     # the first round only finds the forearm rolls
		ups.clear()
		lows.clear()
		for k in n:
			var f := fr[k]
			var turns := _placed(f, path[k], rolls[k])
			ups.append(turns[0])
			lows.append(turns[1])
		_carry_signs(ups)
		_carry_signs(lows)
		for k in n:
			var arm := _blended(fr[k], ups[k], lows[k])
			rolls[k] = _hand_on(fr[k], arm[1], arm[2], path[k].y, rolls[k])[2]
		_unwind(rolls)
	for k in n:
		var f := fr[k]
		var arm := _blended(f, ups[k], lows[k])
		var low: Quaternion = arm[1]
		var res := _hand_on(f, low, arm[2], path[k].y, rolls[k])
		var low_to_mid := f.fk_low.inverse() * _rot(f.g[rig.parent[i_hand]])
		var rolled := Quaternion(arm[2], float(res[1]) * 0.5) * low   # half the roll shows in the forearm
		var up_q := (_up_parent(f).inverse() * (arm[0] as Quaternion)).normalized()
		f.q[i_low] = (((arm[0] as Quaternion) * _up_to_low(f)).inverse() * rolled).normalized()
		f.q[i_hand] = ((rolled * low_to_mid).inverse() * (res[0] as Quaternion)).normalized()
		f.q[i_up] = up_q
		_note_misses(f, arm, res[0])


func _up_parent(f: Frame) -> Quaternion:
	return Quaternion.IDENTITY if rig.parent[i_up] < 0 else _rot(f.g[rig.parent[i_up]])


## Any bones between upper and lower arm (twist bones) stay as posed.
func _up_to_low(f: Frame) -> Quaternion:
	return _rot(f.g[i_up]).inverse() * _rot(f.g[rig.parent[i_low]])


## Turns of the upper and lower arm from the angle pose that put the fist on its spot.
func _placed(f: Frame, x: Vector2, roll: float) -> Array:
	if f.pos_w <= 0.0:
		return [Quaternion.IDENTITY, Quaternion.IDENTITY]
	var hand := Quaternion(f.want, x.y) * f.hand0
	if f.blade_w < 0.5:
		_arm_at(f, f.target - f.line * palm.length(), x.x)
		hand = _hand_on(f, r_low, r_dir, x.y, roll)[0]
	for again in 6:                     # the wrist sits where the (limited) hand puts the fist on its spot
		_arm_at(f, f.target - hand * palm, x.x)
		hand = _hand_on(f, r_low, r_dir, x.y, roll)[0]
	return [f.q[i_up].inverse() * (_up_parent(f).inverse() * r_up), f.q[i_low].inverse() * ((r_up * _up_to_low(f)).inverse() * r_low)]


## Makes the forearm rolls one curve without 360 degree steps; each stretch with a blade aim
## then takes the full turn that suits its fully aimed frames best.
func _unwind(rolls: PackedFloat32Array) -> void:
	var start := 0
	while start < rolls.size():
		var stop := start + 1
		while stop < rolls.size() and fr[stop].blade_w > 0.0 and fr[stop - 1].blade_w > 0.0:
			rolls[stop] = _near(rolls[stop], rolls[stop - 1])
			stop += 1
		var sum := 0.0
		var weight := 0.0001
		for k in range(start, stop):
			var w := pow(fr[k].blade_w, 4.0) * fr[k].dt
			sum += rolls[k] * w
			weight += w
		var turns := roundf(sum / weight / TAU) * TAU
		for k in range(start, stop):
			rolls[k] -= turns
		start = stop


## Arm rotations pos_w of the way from the angle pose: [upper, lower, forearm direction].
func _blended(f: Frame, to_up: Quaternion, to_low: Quaternion) -> Array:
	if f.pos_w <= 0.0:
		return [_rot(f.g[i_up]), f.fk_low, f.fk_dir]
	var up := _up_parent(f) * f.q[i_up] * _part(to_up, f.pos_w)
	var low := up * _up_to_low(f) * f.q[i_low] * _part(to_low, f.pos_w)
	return [up, low, (low * (f.fk_low.inverse() * f.fk_dir)).normalized()]


## A share of a turn, the way round its sign says (a plain slerp picks the short way again on
## every frame, and flips when the turn is close to half a circle).
static func _part(turn: Quaternion, weight: float) -> Quaternion:
	var v := Vector3(turn.x, turn.y, turn.z)
	if v.length() < 0.00001:
		return Quaternion.IDENTITY
	return Quaternion(v.normalized(), 2.0 * atan2(v.length(), turn.w) * weight)


## Gives neighbouring frames the same sign, starting at each stretch's fully placed end.
func _carry_signs(turns: Array[Quaternion]) -> void:
	var n := turns.size()
	for k in n:
		if turns[k].w < 0.0:
			turns[k] = -turns[k]
	for k in range(1, n):               # blending out: carried forward
		if fr[k].pos_w > 0.0 and fr[k].pos_w < 1.0 and fr[k - 1].pos_w > 0.0 and turns[k].dot(turns[k - 1]) < 0.0:
			turns[k] = -turns[k]
	for k in range(n - 2, -1, -1):      # blending in: carried back
		if fr[k].pos_w > 0.0 and fr[k].pos_w < 1.0 and fr[k + 1].pos_w > 0.0 and turns[k].dot(turns[k + 1]) < 0.0:
			turns[k] = -turns[k]


func _note_misses(f: Frame, arm: Array, hand: Quaternion) -> void:
	if f.pos_w > 0.99:
		var up_to_elbow := _rot(f.g[i_up]).inverse() * ((f.g[i_low] as Transform3D).origin - f.shoulder)
		var fist := f.shoulder + (arm[0] as Quaternion) * up_to_elbow + (arm[2] as Vector3) * len2 + hand * palm
		var miss := fist.distance_to(f.target)
		if miss > 0.02 * s:
			rig.warn("%s hand target is out of reach by %.2f m" % [side, miss], f.t)
	if f.blade_w > 0.99:
		var off := rad_to_deg((hand * axis).angle_to(f.want))
		if off > 5.0:
			rig.warn("%s wrist clamped: the blade misses its direction by %d degrees" % [side, int(off)], f.t)

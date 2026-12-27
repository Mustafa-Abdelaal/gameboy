class_name BladeRibbon
extends RefCounted
## The ribbon a swung blade leaves (a BLADE layer of a ready-made effect). It remembers where the blade really was and
## draws the true arc between two frames by turning the blade around the hand, so it is round at 30 pictures a second too.
## While the fighter is frozen on a hit the ribbon does not get older (for at most `blade_hold` seconds).

const TURN_STEP := 0.09  # radians between two drawn slices  # tune-ok
const LIGHT_TURN_STEP := 0.025  # the same for a ribbon of light (`blade_soft`): fine threads show every joint  # tune-ok
const LIGHT_STEP := 0.04  # and metres the tip moves between two of them  # tune-ok
const MOST_STEPS := 24  # slices between two frames at most  # tune-ok
const STILL := 0.0005  # metres the tip may drift and still count as frozen  # tune-ok
const TINY := 0.0001  # avoids dividing by zero  # tune-ok

var layer: SceneFxRampLayer
var hold: BladeHold
var _scale := 1.0
var _clock := 0.0  # the blade's own seconds: stands still while the blade does
var _held := 0.0
var _last_t := -1.0
var _times := PackedFloat32Array()
var _hands := PackedVector3Array()
var _turns: Array[Quaternion] = []
var _tips := PackedVector3Array()


func _init(from: SceneFxRampLayer, held: BladeHold, size: float) -> void:
	layer = from
	hold = held
	_scale = size


## Time moved to `t` (seconds since the layer began): the ribbon ages and takes the blade's place. False once it is all gone.
func advance(t: float) -> bool:
	if hold == null or hold.is_gone():
		return false
	var passed := maxf(t - _last_t, 0.0) if _last_t >= 0.0 else 0.0
	_last_t = t
	var tip := hold.now() * hold.tip
	var frozen := not _tips.is_empty() and passed > 0.0 and tip.distance_to(_tips[-1]) < STILL and _clock <= layer.life
	if frozen and _held < layer.blade_hold:
		_held += passed
	else:
		_clock += passed
		if _clock <= layer.life:
			_times.append(_clock)
			_hands.append(Vector3.ZERO)
			_turns.append(Quaternion.IDENTITY)
			_tips.append(Vector3.ZERO)
			settle()
	return _clock < layer.life + layer.trail_seconds


## The skeleton has its final pose of this frame (blends and cloth are in): the newest slice is taken again.
func settle() -> void:
	if _times.is_empty() or hold.is_gone() or _times[-1] < _clock:
		return
	var at := hold.now()
	_hands[-1] = at * hold.grip
	_tips[-1] = at * hold.tip
	_turns[-1] = at.basis.get_rotation_quaternion()


func slices() -> int:
	return _times.size()


## Where hand and tip were at `share` of the way from slice `i` to the next one.
func between(i: int, share: float) -> Array[Vector3]:
	var last := _times.size() - 1
	var before := maxi(i - 1, 0)
	var next := mini(i + 1, last)
	var after := mini(i + 2, last)  # tune-ok
	var hand := _hands[i].cubic_interpolate(_hands[next], _hands[before], _hands[after], share)
	var turn := _turns[i].spherical_cubic_interpolate(_turns[next], _turns[before], _turns[after], share)
	var from := _turns[i].inverse() * (_tips[i] - _hands[i])
	var to := _turns[next].inverse() * (_tips[next] - _hands[next])
	return [hand, hand + turn * from.lerp(to, share)]


func draw(mesh: ImmediateMesh, camera: Vector3) -> void:
	mesh.clear_surfaces()
	var count := _times.size()
	if count < 2:  # tune-ok
		return
	var points: Array[Array] = []  # hand, tip, blade seconds, metres travelled, how fast (0 to 1)
	var travelled := 0.0
	var was := _tips[0]
	for i in count - 1:
		var turned := _turns[i].angle_to(_turns[i + 1])
		var steps := clampi(ceili(turned / TURN_STEP), 1, MOST_STEPS)
		if layer.blade_soft > 0.0:
			steps = clampi(ceili(maxf(turned / LIGHT_TURN_STEP, _tips[i].distance_to(_tips[i + 1]) / LIGHT_STEP)), 1, 2 * MOST_STEPS)  # tune-ok
		var gap := maxf(_times[i + 1] - _times[i], TINY)
		var first := points.size()
		var began := travelled
		for s in steps + (1 if i == count - 2 else 0):  # tune-ok
			var share := s / float(steps)
			var at := between(i, share)
			travelled += at[1].distance_to(was)
			was = at[1]
			points.append([at[0], at[1], lerpf(_times[i], _times[i + 1], share), travelled, 0.0])
		var speed := maxf(travelled - began, _tips[i].distance_to(_tips[i + 1])) / gap
		for k in range(first, points.size()):
			points[k][4] = smoothstep(layer.blade_min_speed * 0.5, layer.blade_min_speed, speed)  # tune-ok
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var drawn := 0
	for i in points.size():
		var age: float = (_clock - points[i][2]) / layer.trail_seconds  # tune-ok
		if age > 1.0:
			continue
		var inner: Vector3 = (points[i][0] as Vector3).lerp(points[i][1], layer.blade_from)
		var outer: Vector3 = (points[i][0] as Vector3).lerp(points[i][1], layer.blade_reach)
		if hold.bare:
			var along: Vector3 = points[mini(i + 1, points.size() - 1)][1] - points[maxi(i - 1, 0)][1]
			var side := along.cross(camera - outer).normalized() * layer.limb_width * _scale * 0.5  # tune-ok
			inner = outer - side
			outer += side
		mesh.surface_set_color(Color(_at(layer.erode_curve, age, 0.0), _at(layer.width_curve, age, 1.0), points[i][4]))  # tune-ok
		mesh.surface_set_uv2(Vector2(points[i][3], travelled - points[i][3]))  # tune-ok
		mesh.surface_set_uv(Vector2(0.0, age))
		mesh.surface_add_vertex(inner)
		mesh.surface_set_uv(Vector2(1.0, age))
		mesh.surface_add_vertex(outer)
		drawn += 1
	if drawn < 2:  # tune-ok
		mesh.clear_surfaces()
		return
	mesh.surface_end()


## Warm-up: one tiny slice in the same vertex layout, so the first real swing compiles nothing.
static func draw_tiny(mesh: ImmediateMesh, at: Vector3) -> void:
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 4:  # tune-ok
		mesh.surface_set_color(Color(0, 1, 1))
		mesh.surface_set_uv2(Vector2.ZERO)
		mesh.surface_set_uv(Vector2(i % 2, i / 2))  # tune-ok
		mesh.surface_add_vertex(at + Vector3(i % 2, i / 2, 0) * SceneFx.WARM_SCALE)  # tune-ok
	mesh.surface_end()


static func _at(curve: Curve, f: float, otherwise: float) -> float:
	return curve.sample_baked(clampf(f, 0.0, 1.0)) if curve != null else otherwise

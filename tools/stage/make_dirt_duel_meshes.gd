extends SceneTree
## Builds the meshes of the dirt_duel arena (ground with far cliffs, broken pillars, walls, rocks, grass) and saves
## them in assets/stages/dirt_duel/*.res. Colours are painted into the vertices: light worn edges, cool dark feet.
## Run after a change of shape: tools/godot.sh headless -s res://tools/stage/make_dirt_duel_meshes.gd
## Each thing stands with its origin at its foot. The textures: tools/stage/paint_dirt_duel.py.

const OUT := "res://assets/stages/dirt_duel"
const ENEMIES := Vector2(6.6, -6.2)   # the ground stays flat around here and around the middle
const FLAT := 25.0
const STONE := Color(0.66, 0.57, 0.50)
const STONE_COOL := Color(0.40, 0.35, 0.44)
const STONE_EDGE := Color(0.90, 0.80, 0.67)
const EARTH := [Color(0.31, 0.215, 0.20), Color(0.40, 0.275, 0.23), Color(0.50, 0.36, 0.28)]
const CLIFF := [Color(0.58, 0.33, 0.27), Color(0.70, 0.47, 0.37), Color(0.48, 0.28, 0.28), Color(0.76, 0.56, 0.44)]

var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _far := Vector2.ZERO        # UV2 for what is being built: cliff or not, haze


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_noise.frequency = 0.03
	_noise.seed = 4
	_ground()
	_cliffs()
	_aqueduct()
	_save("ground")
	_rng.seed = 11
	_plinth()
	_column(Vector3(0, 1.15, 0), 5, 0.86, 1.45)
	_save("pillar_tall")
	_plinth()
	_column(Vector3(0, 1.15, 0), 1, 0.86, 1.3)
	_save("pillar_stub")
	for i in 3:
		var at := Vector3(i * 1.85 - 1.9, 0.80, _rng.randf_range(-0.25, 0.25))
		_drum(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.2, 0.2)) * Basis(Vector3.RIGHT, i * 1.1) * Basis(Vector3.BACK, PI / 2), at + Vector3(0.75, 0, 0)), 0.84, 0.80, 1.5, i == 2)
	_save("pillar_fallen")
	_gate()
	_save("gate")
	_wall(6.0, 2.6, 0.7)
	_save("wall_long")
	_wall(3.2, 1.3, 0.4)
	_save("wall_short")
	_rock(Vector3(0, 0.55, 0), Vector3(1.5, 1.25, 1.2), 9, 3)
	_rock(Vector3(1.5, 0.3, 0.5), Vector3(0.8, 0.65, 0.7), 10, 3)
	_rock(Vector3(-0.9, 0.15, 1.1), Vector3(0.45, 0.4, 0.5), 12, 2)
	_save("rocks")
	_rock(Vector3(0, 0.03, 0), Vector3(0.11, 0.07, 0.09), 14, 1)
	_save("pebble")
	_tuft()
	_save("grass")
	_banner()
	_save("banner")
	print("make_dirt_duel_meshes: RESULT ok")
	quit()


# --- Building blocks ------------------------------------------------------------------------------

## One triangle facing away from `inside`. Godot draws the side whose corners run clockwise.
func _tri(a: Vector3, b: Vector3, c: Vector3, inside: Vector3, ca: Color, cb: Color, cc: Color, na := Vector3.ZERO, nb := Vector3.ZERO, nc := Vector3.ZERO) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.is_zero_approx():
		return
	if n.dot((a + b + c) / 3.0 - inside) < 0.0:
		n = -n
	else:
		var swap := b; b = c; c = swap
		var swap_c := cb; cb = cc; cc = swap_c
		var swap_n := nb; nb = nc; nc = swap_n
	for k in 3:
		var p: Vector3 = [a, b, c][k]
		var own: Vector3 = [na, nb, nc][k]
		_v.append(p)
		_n.append(own if not own.is_zero_approx() else n)
		_c.append([ca, cb, cc][k])
		var side := Vector2(p.z if absf(n.x) > absf(n.z) else p.x, -p.y)
		_uv.append(side / 16.0)
		_uv2.append(_far)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	_tri(a, b, c, inside, ca, cb, cc)
	_tri(a, c, d, inside, ca, cc, cd)


## Paint for a stone at height `y`: cool and dark at the ground, warmer up high.
func _shade(base: Color, y: float) -> Color:
	var up := clampf(0.25 + y / 1.6, 0.0, 1.0)
	var c := STONE_COOL.lerp(base, up)
	c = c.lerp(STONE_EDGE, clampf((y - 2.0) / 14.0, 0.0, 0.25))
	return c


## A block with worn, lighter edges.
func _block(at: Transform3D, size: Vector3, worn: float, base := STONE) -> void:
	var h := size / 2.0
	var k := h - Vector3.ONE * worn
	var tone := base.darkened(_rng.randf_range(0.0, 0.16)).lerp(Color(0.62, 0.50, 0.52), _rng.randf_range(0.0, 0.25))
	var mid := at.origin
	var paint := func(p: Vector3) -> Color: return _shade(tone, p.y)
	var light := func(p: Vector3) -> Color: return _shade(tone, p.y).lerp(STONE_EDGE, 0.55)
	for axis in 3:
		var u := (axis + 1) % 3
		var w := (axis + 2) % 3
		for s: float in [-1.0, 1.0]:
			var q: Array[Vector3] = []
			for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[axis] = h[axis] * s
				p[u] = k[u] * e.x
				p[w] = k[w] * e.y
				q.append(at * p)
			_quad(q[0], q[1], q[2], q[3], mid, paint.call(q[0]), paint.call(q[1]), paint.call(q[2]), paint.call(q[3]))
			for t: float in [-1.0, 1.0]:  # the edge between the sides `axis` and `u`
				var r: Array[Vector3] = []
				for e: float in [-1.0, 1.0]:
					var p1 := Vector3.ZERO; p1[axis] = h[axis] * s; p1[u] = k[u] * t; p1[w] = k[w] * e
					var p2 := Vector3.ZERO; p2[axis] = k[axis] * s; p2[u] = h[u] * t; p2[w] = k[w] * e
					r.append(at * p1); r.append(at * p2)
				_quad(r[0], r[1], r[3], r[2], mid, light.call(r[0]), light.call(r[1]), light.call(r[3]), light.call(r[2]))
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var a := at * Vector3(h.x * x, k.y * y, k.z * z)
				var b := at * Vector3(k.x * x, h.y * y, k.z * z)
				var c := at * Vector3(k.x * x, k.y * y, h.z * z)
				_tri(a, b, c, mid, light.call(a), light.call(b), light.call(c))


## One round piece of a pillar, fluted, standing on `at`. `broken`: its top is torn off.
func _drum(at: Transform3D, r0: float, r1: float, height: float, broken := false) -> void:
	const SIDES := 24
	var tone := STONE.darkened(_rng.randf_range(0.0, 0.12))
	var mid := at * Vector3(0, height / 2.0, 0)
	var tops := PackedFloat32Array()
	for i in SIDES:
		tops.append(height - (0.15 + 0.55 * (0.5 + 0.5 * sin(i * 0.52 + 1.0)) * height * 0.6 + _rng.randf() * 0.22 if broken else 0.0))
	for i in SIDES:
		var j := (i + 1) % SIDES
		var a := Vector3(cos(TAU * i / SIDES), 0, sin(TAU * i / SIDES))
		var b := Vector3(cos(TAU * j / SIDES), 0, sin(TAU * j / SIDES))
		var groove := 0.80 if i % 2 == 0 else 1.0
		var levels := [[0.0, r0 - 0.07, 0.62], [0.07, r0, groove], [0.0, r1, groove], [0.0, r1 - 0.07, 1.35]]
		for l in 3:
			var ya: Array[float] = []
			var yb: Array[float] = []
			for m in [l, l + 1]:
				ya.append(levels[m][0] if m < 2 else tops[i] - (0.07 if m == 2 else 0.0))
				yb.append(levels[m][0] if m < 2 else tops[j] - (0.07 if m == 2 else 0.0))
			var p := [at * (a * levels[l][1] + Vector3.UP * ya[0]), at * (b * levels[l][1] + Vector3.UP * yb[0]),
				at * (b * levels[l + 1][1] + Vector3.UP * yb[1]), at * (a * levels[l + 1][1] + Vector3.UP * ya[1])]
			var na := (at.basis * a).normalized()
			var nb := (at.basis * b).normalized()
			var low: float = levels[l][2]
			var high: float = levels[l + 1][2]
			var cols: Array[Color] = []
			for m in 4:
				var c := _shade(tone, p[m].y)
				var f := low if m < 2 else high
				cols.append(c.lerp(STONE_EDGE, 0.6) if f > 1.0 else Color(c.r * f, c.g * f, c.b * lerpf(f, 1.0, 0.3)))
			_tri(p[0], p[1], p[2], mid, cols[0], cols[1], cols[2], na, nb, nb)
			_tri(p[0], p[2], p[3], mid, cols[0], cols[2], cols[3], na, nb, na)
		var pa := at * (a * (r1 - 0.07) + Vector3.UP * tops[i])
		var pb := at * (b * (r1 - 0.07) + Vector3.UP * tops[j])
		var hub := at * Vector3(0, height - (height * 0.32 if broken else 0.0), 0)
		var cap := _shade(tone, hub.y).lerp(STONE_EDGE, 0.35)
		_tri(pa, pb, hub, mid, cap, cap, cap.darkened(0.12))
		_tri(at * (a * (r0 - 0.07)), at * (b * (r0 - 0.07)), at.origin, mid, tone.darkened(0.4), tone.darkened(0.4), tone.darkened(0.4))


func _plinth(at := Vector3.ZERO) -> void:
	_block(Transform3D(Basis(Vector3.UP, 0.04), at + Vector3(0, 0.2, 0)), Vector3(2.7, 0.7, 2.7), 0.09)
	_block(Transform3D(Basis(Vector3.UP, -0.02), at + Vector3(0, 0.75, 0)), Vector3(2.2, 0.45, 2.2), 0.07)
	_drum(Transform3D(Basis.IDENTITY, at + Vector3(0, 0.95, 0)), 1.08, 1.0, 0.24)


func _column(foot: Vector3, drums: int, radius: float, tall: float, whole := false) -> void:
	var y := 0.0
	for i in drums:
		var r := radius - i * 0.018
		var slip := Vector3(_rng.randf_range(-0.04, 0.04), y, _rng.randf_range(-0.04, 0.04))
		_drum(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), foot + slip), r, r - 0.018, tall, i == drums - 1 and not whole)
		y += tall


## Two pillars that still carry a beam, broken off on one side.
func _gate() -> void:
	for x: float in [-2.9, 2.9]:
		_plinth(Vector3(x, 0, 0))
		_column(Vector3(x, 1.15, 0), 5, 0.82, 1.35, true)
		_block(Transform3D(Basis.IDENTITY, Vector3(x, 8.05, 0)), Vector3(2.1, 0.35, 2.1), 0.08)
	_block(Transform3D(Basis(Vector3.BACK, 0.012), Vector3(-0.45, 8.75, 0)), Vector3(7.8, 1.0, 1.7), 0.1)
	_block(Transform3D(Basis(Vector3.BACK, -0.02), Vector3(-1.2, 9.52, 0)), Vector3(6.6, 0.5, 2.1), 0.08)
	_block(Transform3D(Basis(Vector3.BACK, 0.05), Vector3(-2.7, 10.1, 0.1)), Vector3(1.9, 0.62, 1.5), 0.09)
	_block(Transform3D(Basis.from_euler(Vector3(0.2, 0.5, 0.33)), Vector3(1.5, 0.35, 1.9)), Vector3(1.8, 0.9, 1.3), 0.1)


## Courses of big blocks, high at one end and broken down to the other.
func _wall(length: float, high: float, low: float) -> void:
	const COURSE := 0.62
	var y := 0.0
	var row := 0
	while y < high:
		var x := -length / 2.0 - (0.35 if row % 2 == 1 else 0.0)
		while x < length / 2.0:
			var wide := _rng.randf_range(0.95, 1.5)
			var there := (x + wide / 2.0 + length / 2.0) / length
			var top := lerpf(high, low, clampf(there * 1.15, 0.0, 1.0)) + _rng.randf_range(-0.25, 0.25)
			if row == 0 or y + COURSE * 0.6 < top:
				var turn := Basis.from_euler(Vector3(_rng.randf_range(-0.02, 0.02), _rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.02, 0.02)))
				_block(Transform3D(turn, Vector3(x + wide / 2.0, y + COURSE * 0.42, _rng.randf_range(-0.05, 0.05))), Vector3(wide - 0.03, COURSE - 0.02, 0.95), 0.07)
			x += wide
		y += COURSE
		row += 1
	_block(Transform3D(Basis.from_euler(Vector3(0.1, 0.7, 0.24)), Vector3(length * 0.42, 0.2, 1.2)), Vector3(1.1, 0.6, 0.85), 0.08)


## A stone cut by flat planes, like a painter's rock: clear facets with light edges.
func _rock(at: Vector3, size: Vector3, planes: int, level: int) -> void:
	var cuts: Array[Vector4] = []
	for i in planes:
		var y := 1.0 - 2.0 * (i + 0.5) / planes
		var turn := i * 2.39996 + _rng.randf_range(-0.4, 0.4)
		var n := Vector3(sqrt(1.0 - y * y) * cos(turn), y + _rng.randf_range(-0.15, 0.15), sqrt(1.0 - y * y) * sin(turn)).normalized()
		cuts.append(Vector4(n.x, n.y, n.z, _rng.randf_range(0.72, 1.0)))
	var ico := SphereMesh.new()
	ico.radial_segments = 8 * int(pow(2, level - 1))
	ico.rings = 4 * int(pow(2, level - 1))
	var arrays := ico.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var pts: Array[Vector3] = []
	var cols: Array[Color] = []
	var tone := STONE.lerp(Color(0.55, 0.42, 0.38), _rng.randf_range(0.2, 0.6))
	for p in verts:
		var d := p.normalized()
		var near := 9.0
		var second := 9.0
		for cut in cuts:
			var facing := d.dot(Vector3(cut.x, cut.y, cut.z))
			if facing > 0.05:
				var r := cut.w / facing
				if r < near:
					second = near
					near = r
				elif r < second:
					second = r
		near = minf(near, 1.25)
		var q := at + d * near * size
		pts.append(q)
		var edge := 1.0 - smoothstep(0.0, 0.14, second - near)
		cols.append(_shade(tone, q.y * 1.4 / maxf(size.y, 0.3)).lerp(STONE_EDGE, edge * 0.45 * clampf(d.y + 0.6, 0.0, 1.0)))
	for i in range(0, index.size(), 3):
		_tri(pts[index[i]], pts[index[i + 1]], pts[index[i + 2]], at, cols[index[i]], cols[index[i + 1]], cols[index[i + 2]])


## A dry tuft: bent blades, dark at the root, straw at the tip. Drawn from both sides by its material.
func _tuft() -> void:
	for i in 15:
		var turn := Basis(Vector3.UP, TAU * i / 15.0 + _rng.randf_range(-0.3, 0.3))
		var tall := _rng.randf_range(0.16, 0.29)
		var lean := _rng.randf_range(0.05, 0.22)
		var wide := _rng.randf_range(0.018, 0.03)
		var root := turn * Vector3(_rng.randf_range(0.0, 0.07), 0, 0)
		var straw := Color(0.86, 0.70, 0.42).lerp(Color(0.70, 0.62, 0.38), _rng.randf())
		var last: Array[Vector3] = []
		var last_c := Color(0.42, 0.31, 0.21)
		for s in 4:
			var t := s / 3.0
			var p := root + turn * Vector3(lean * t * t, tall * (t - 0.12 * t * t), 0)
			var side := turn * Vector3(0, 0, wide * (1.0 - t * 0.95))
			var c := Color(0.42, 0.31, 0.21).lerp(straw, sqrt(t))
			if s > 0:
				var up := Vector3.UP
				_tri(last[0], last[1], p + side, root - turn.x, last_c, last_c, c, up, up, up)
				_tri(last[0], p + side, p - side, root - turn.x, last_c, c, c, up, up, up)
			last = [p - side, p + side]
			last_c = c


## A tall pole with a torn cloth: the one cool colour of the arena.
func _banner() -> void:
	_block(Transform3D(Basis(Vector3.UP, 0.4), Vector3(0, 0.15, 0)), Vector3(1.1, 0.6, 1.1), 0.09)
	_block(Transform3D(Basis(Vector3.UP, 0.1), Vector3(0, 3.6, 0)), Vector3(0.16, 7.0, 0.16), 0.03, Color(0.36, 0.27, 0.25))
	_block(Transform3D(Basis(Vector3.BACK, 0.03), Vector3(0.75, 6.75, 0)), Vector3(2.1, 0.12, 0.12), 0.03, Color(0.36, 0.27, 0.25))
	const ACROSS := 8
	const DOWN := 9
	var p: Array = []
	for y in DOWN + 1:
		var line: Array[Vector3] = []
		for x in ACROSS + 1:
			var u := x / float(ACROSS)
			var v := y / float(DOWN)
			var tear := 3.6 + 0.9 * sin(u * 9.0) * sin(u * 23.0 + 1.0) - 0.9 * u
			line.append(Vector3(0.14 + u * 1.55 - 0.12 * v * u, 6.7 + 0.03 * u - v * tear, 0.16 * sin(u * 6.0 + v * 2.2) * (0.3 + v) + 0.25 * v * v))
		p.append(line)
	for y in DOWN:
		for x in ACROSS:
			var c := Color(0.27, 0.40, 0.47).lerp(Color(0.20, 0.26, 0.38), y / float(DOWN))
			if x == 1 or x == ACROSS - 2:
				c = c.lerp(Color(0.80, 0.68, 0.48), 0.7)
			var mid: Vector3 = (p[y][x] + p[y + 1][x + 1]) / 2.0
			for face: float in [-1.0, 1.0]:
				_quad(p[y][x], p[y][x + 1], p[y + 1][x + 1], p[y + 1][x], mid + Vector3(0, 0, face), c, c, c, c)


# --- The ground and what stands far away ----------------------------------------------------------

func _height(p: Vector2) -> float:
	var off := maxf(minf(p.length(), p.distance_to(ENEMIES)) - FLAT, 0.0)
	return 2.4 * smoothstep(0.0, 26.0, off) + 2.6 * (_noise.get_noise_2dv(p * 1.4) + 0.25) * smoothstep(3.0, 35.0, off) - 5.0 * smoothstep(60.0, 140.0, off)


func _ground() -> void:
	const AROUND := 96
	const STEPS := [0.0, 8.0, 16.0, 21.0, 25.0, 28.0, 31.0, 34.0, 37.0, 41.0, 45.0, 50.0, 56.0, 63.0, 72.0, 84.0, 100.0, 125.0, 160.0, 210.0]
	var paint := func(p: Vector3) -> Color:
		var t := clampf(0.5 + _noise.get_noise_2d(p.x * 3.0, p.z * 3.0) * 1.3, 0.0, 1.0)
		var c: Color = EARTH[0].lerp(EARTH[1], t * 2.0) if t < 0.5 else EARTH[1].lerp(EARTH[2], t * 2.0 - 1.0)
		return c.lerp(Color(0.52, 0.42, 0.27), clampf(_noise.get_noise_2d(p.x * 1.7 + 90.0, p.z * 1.7) * 2.0, 0.0, 0.6))
	var spot := func(r: float, i: int) -> Vector3:
		var p := Vector2.from_angle(TAU * i / AROUND) * r
		return Vector3(p.x, _height(p), p.y)
	var up := func(p: Vector3) -> Vector3:
		var q := Vector2(p.x, p.z)
		return Vector3(_height(q - Vector2(0.5, 0)) - _height(q + Vector2(0.5, 0)), 1.0, _height(q - Vector2(0, 0.5)) - _height(q + Vector2(0, 0.5))).normalized()
	for s in STEPS.size() - 1:
		for i in AROUND:
			var q: Array[Vector3] = [spot.call(STEPS[s], i), spot.call(STEPS[s], i + 1), spot.call(STEPS[s + 1], i + 1), spot.call(STEPS[s + 1], i)]
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var from := _v.size()
				_tri(q[t[0]], q[t[1]], q[t[2]], (q[0] + q[2]) / 2.0 + Vector3.DOWN * 50.0, paint.call(q[t[0]]), paint.call(q[t[1]]), paint.call(q[t[2]]), up.call(q[t[0]]), up.call(q[t[1]]), up.call(q[t[2]]))
				for k in range(from, _v.size()):
					_uv2[k] = Vector2(0, 0.92 * smoothstep(24.0, 125.0, Vector2(_v[k].x, _v[k].z).length()))


## Table mountains all round, in layers of red and pale rock, paler the farther they are.
func _cliffs() -> void:
	_rng.seed = 21
	for i in 26:
		var far := i % 2 == 1
		var angle := TAU * i / 26.0 + _rng.randf_range(-0.09, 0.09)
		var dist := _rng.randf_range(125.0, 155.0) if far else _rng.randf_range(72.0, 96.0)
		var tall := _rng.randf_range(20.0, 36.0) if far else _rng.randf_range(6.0, 16.0)
		var wide := _rng.randf_range(14.0, 26.0) if far else _rng.randf_range(7.0, 14.0)
		_far = Vector2(1, _rng.randf_range(0.76, 0.84) if far else _rng.randf_range(0.42, 0.56))
		_mesa(Vector3(cos(angle) * dist, -5.0, sin(angle) * dist), wide, tall + 5.0, i)


func _mesa(at: Vector3, wide: float, tall: float, number: int) -> void:
	const SIDES := 22
	const LAYERS := [[1.55, 0.0], [1.18, 0.20], [1.04, 0.34], [1.0, 0.56], [0.90, 0.60], [0.86, 0.80], [0.76, 0.84], [0.72, 0.97], [0.62, 1.0]]
	var rings: Array = []
	for l in LAYERS.size():
		var line: Array[Vector3] = []
		for i in SIDES:
			var a := TAU * i / SIDES
			var bump := 1.0 + 0.42 * _noise.get_noise_2d(cos(a) * 34.0 + number * 57.0, sin(a) * 34.0) + 0.16 * _noise.get_noise_2d(i * 40.0 + number * 9.0, l * 9.0)
			var rise := 1.0 + 0.10 * _noise.get_noise_2d(cos(a) * 25.0, number * 31.0 + sin(a) * 25.0)
			line.append(at + Vector3(cos(a) * wide * LAYERS[l][0] * bump, tall * LAYERS[l][1] * rise, sin(a) * wide * LAYERS[l][0] * bump * 0.8))
		rings.append(line)
	for l in LAYERS.size() - 1:
		var ledge: bool = l in [4, 6, 8]
		var c: Color = CLIFF[(l + number) % 4] if not ledge else CLIFF[3].lightened(0.1)
		for i in SIDES:
			var j := (i + 1) % SIDES
			var tone := c.darkened(0.08 * float((i * 7 + number) % 3))
			_quad(rings[l][i], rings[l][j], rings[l + 1][j], rings[l + 1][i], at + Vector3.UP * tall * 0.2, tone.darkened(0.12), tone.darkened(0.12), tone, tone)
	var top := at + Vector3.UP * tall
	for i in SIDES:
		_tri(rings[-1][i], rings[-1][(i + 1) % SIDES], top, at, CLIFF[3], CLIFF[3], CLIFF[3])


## A long broken water bridge, far behind the enemies.
func _aqueduct() -> void:
	_far = Vector2(1, 0.62)
	const BAY := 7.0
	const ARC := 10
	var way := Basis(Vector3.UP, deg_to_rad(-30.0))
	var foot := Vector3(82, -5.0, -62)
	for i in 10:
		var at := Transform3D(way, foot + way * Vector3((i - 5) * BAY, 0, 0))
		var tall: float = [15.0, 15.0, 9.0, 15.0, 15.0, 15.0, 15.0, 6.0, 12.0, 15.0][i]
		_block(at * Transform3D(Basis.IDENTITY, Vector3(0, tall / 2.0, 0)), Vector3(1.9, tall, 2.4), 0.12, CLIFF[1])
		if i in [1, 2, 6, 7, 9]:
			continue
		for s in ARC:
			var a0 := PI * s / ARC
			var a1 := PI * (s + 1) / ARC
			var half := (BAY - 1.9) / 2.0
			for z: float in [-1.0, 1.0]:
				var low0 := at * Vector3(BAY / 2.0 - cos(a0) * half, 11.0 + sin(a0) * half, z)
				var low1 := at * Vector3(BAY / 2.0 - cos(a1) * half, 11.0 + sin(a1) * half, z)
				var up0 := at * Vector3(BAY / 2.0 - cos(a0) * half, 15.0, z)
				var up1 := at * Vector3(BAY / 2.0 - cos(a1) * half, 15.0, z)
				_quad(low0, low1, up1, up0, at * Vector3(BAY / 2.0, 13.0, 0), CLIFF[1], CLIFF[1], CLIFF[3], CLIFF[3])
		_block(at * Transform3D(Basis.IDENTITY, Vector3(BAY / 2.0, 15.5, 0)), Vector3(BAY + 1.8, 1.0, 2.9), 0.12, CLIFF[3])
	_far = Vector2.ZERO


func _save(file: String) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	if file == "ground":
		arrays[Mesh.ARRAY_TEX_UV] = _uv
		arrays[Mesh.ARRAY_TEX_UV2] = _uv2
	var plain := ArrayMesh.new()
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var tool := SurfaceTool.new()
	tool.create_from(plain, 0)
	tool.index()
	var mesh := tool.commit()
	mesh.resource_name = file
	var error := ResourceSaver.save(mesh, "%s/%s.res" % [OUT, file], ResourceSaver.FLAG_COMPRESS)
	print("%s: %d triangles, box %s, saved %s" % [file, _v.size() / 3, mesh.get_aabb(), error_string(error)])
	_v.clear(); _n.clear(); _c.clear(); _uv.clear(); _uv2.clear()

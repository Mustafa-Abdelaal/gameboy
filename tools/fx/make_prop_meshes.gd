extends SceneTree
## Builds the simple meshes of Alice's things (orb, sigil, bomb) and saves them in assets/props/alice/*.res.
## The scenes that use them, with colours and movement: content/presentation/props/alice_*.tscn.
## Run after a change of shape: tools/godot.sh headless -s res://tools/fx/make_prop_meshes.gd
## Every thing is 1 m wide around its middle and lies flat (its axis is Y). The shaders (game/battle/prop_fx/)
## read: UV.x = the angle of a ring's segment (for the six-sided bend), COLOR = a loose piece's middle and its own
## number, TANGENT = the smoothed normal (for the ink line).

const OUT := "res://assets/props/alice"
const ROUND := 72  # segments of a ring: a multiple of 6, so a six-sided frame has true corners
const UP := Vector3.UP
## Angular signs of straight strokes, on a field 2 wide and 2 high. None has a closed triangle: two of those over
## each other would make a six-pointed star, which reads as a religious symbol.
const SIGNS := [
	[[-0.6, 0.9, 0.6, 0.9], [0, 0.9, 0, -0.9], [-0.6, -0.9, 0.1, -0.9]],
	[[-0.6, 0.8, 0, 0], [0, 0, 0.6, 0.8], [0, 0, 0, -0.9], [-0.4, -0.9, 0.4, -0.9]],
	[[-0.6, 0.9, -0.6, -0.2], [-0.6, -0.2, 0.6, -0.2], [0.6, 0.4, 0.6, -0.9]],
	[[-0.7, -0.9, 0.7, -0.9], [-0.5, -0.35, 0.5, -0.35], [0, -0.35, 0, 0.9]],
	[[-0.6, -0.9, 0.1, 0.9], [0.1, 0.9, 0.6, 0.4], [-0.3, 0, 0.4, -0.2]],
	[[0, -0.9, 0, 0.9], [0, 0.9, 0.7, 0.4], [0, 0.3, 0.7, -0.2]],
	[[0.5, -0.9, 0.5, 0.9], [0.5, 0.9, -0.5, 0.2], [-0.5, 0.2, -0.5, -0.5]],
	[[-0.6, 0.9, 0.6, 0.3], [0.6, 0.3, -0.6, -0.3], [-0.6, -0.3, -0.6, -0.9]],
]

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _c := PackedColorArray()
var _place := Transform3D.IDENTITY  # where the next parts go
var _angle := -1.0  # UV.x of the next parts (a share of a turn), -1: their own
var _mesh: ArrayMesh


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_orb()
	_sigil()
	_bomb()
	print("make_prop_meshes: RESULT ok")
	quit()


# --- The things ----------------------------------------------------------------------------------

func _orb() -> void:
	_begin()
	_ball(0.25, 48)
	_close()
	_save("orb_glass")
	# The little clockwork that holds the ball: a cap and an axle at each pole.
	_begin()
	for side: float in [1.0, -1.0]:
		_place = Transform3D(Basis(Vector3.RIGHT, 0.0 if side > 0.0 else PI), Vector3.ZERO)
		_lathe([[0.0, 0.225], [0.105, 0.225], [0.105, 0.24], [0.05, 0.262], [0.04, 0.29], [0.04, 0.32], [0.0, 0.335]], 24)
	_place = Transform3D.IDENTITY
	_close()
	_save("orb_caps")
	_begin()
	_band(0.468, 0.41, 0.075, 0.012)
	for i in 14:
		_box_at((i + 0.5) / 14.0, 0.476, 0.0, Vector3(0.048, 0.05, 0.06))
	_close()
	_save("orb_gear")
	_begin()
	_band(0.39, 0.34, 0.06, 0.01)
	for i in 6:
		_box_at(i / 6.0, 0.366, 0.0, Vector3(0.06, 0.075, 0.05))
	_close()
	_save("orb_ring")
	_begin()
	_band(0.322, 0.28, 0.05, 0.009)
	for i in 12:
		_box_at((i + 0.5) / 12.0, 0.302, 0.0, Vector3(0.03, 0.065, 0.03))
	_close()
	_save("orb_ring_small")
	# The glass breaks into flat splinters.
	_begin()
	for i in 14:
		var at := _on_ball(i, 14) * 0.24
		_piece(at, i / 14.0, func() -> void:
			_place = Transform3D(_facing(at), at)
			_prism([Vector2(-0.075, -0.045), Vector2(0.06, -0.07), Vector2(0.05, 0.03), Vector2(-0.02, 0.09)], 0.02))
	_close()
	_save("orb_splinters")


func _sigil() -> void:
	# The big frame: a double six-sided band with heavy corners and pairs of ticks, as in magic_circle.
	_begin()
	_band(0.5, 0.445, 0.05, 0.014)
	for i in 6:
		_box_at(i / 6.0, 0.468, 0.0, Vector3(0.085, 0.085, 0.09))
		for side: float in [-1.0, 1.0]:
			_box_at((i + 0.5) / 6.0, 0.408, 0.0, Vector3(0.045, 0.035, 0.022), side * 0.035)
	_close()
	_save("sigil_frame")
	_begin()
	_band(0.482, 0.463, 0.054, 0.002)
	_close()
	_save("sigil_frame_line")
	# The clockwork wheel.
	_begin()
	_band(0.375, 0.335, 0.045, 0.011)
	for i in 16:
		_box_at((i + 0.5) / 16.0, 0.393, 0.0, Vector3(0.045, 0.036, 0.055))
	_close()
	_save("sigil_wheel")
	_begin()
	_band(0.361, 0.349, 0.049, 0.002)
	_close()
	_save("sigil_wheel_line")
	_begin()
	_band(0.262, 0.23, 0.035, 0.009)
	for i in 6:
		_box_at(i / 6.0, 0.243, 0.0, Vector3(0.045, 0.05, 0.045))
	_close()
	_save("sigil_inner")
	# Signs lying in the gap between wheel and inner frame.
	_begin()
	for i in 12:
		var a := TAU * i / 12.0
		_place = Transform3D(Basis(UP, -a) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.BACK, -PI / 2.0), Vector3(cos(a), 0.0, sin(a)) * 0.297)
		_sign(i, 0.026, 0.012)
	_place = Transform3D.IDENTITY
	_close()
	_save("sigil_signs")
	# The heart: the clockwork of magic_circle, two hexagons turned against each other that never touch, a small
	# cog in them and a stone.
	_begin()
	for ring: Vector2 in [Vector2(0.185, 0.0), Vector2(0.14, TAU / 18.0)]:  # to a corner, turned by
		for i in 6:
			var a := ring.y + TAU * i / 6.0
			var b := a + TAU / 6.0
			_bar(Vector3(cos(a), 0, sin(a)) * ring.x, Vector3(cos(b), 0, sin(b)) * ring.x, 0.014, 0.012)
	_band(0.09, 0.072, 0.02, 0.003)
	for i in 10:
		_box_at((i + 0.5) / 10.0, 0.095, 0.0, Vector3(0.018, 0.016, 0.024))
	_close()
	_save("sigil_clockwork")
	_begin()
	_lathe([[0.0, -0.07], [0.06, 0.0], [0.0, 0.07]], 6)
	_close()
	_save("sigil_stone")
	# What it breaks into: pieces of the frames, and signs that fly free.
	_begin()
	for i in 15:
		var a := TAU * (i + 0.5) / 15.0
		var high: float = [0.0, 0.16, -0.16][i % 3]
		var at := Vector3(cos(a) * 0.46, high, sin(a) * 0.46)
		_piece(at, fposmod(i * 0.381, 1.0), func() -> void:
			_place = Transform3D(Basis(UP, -a - PI / 2.0), at)
			var long: float = [0.13, 0.085, 0.055][(i * 7) % 3]  # a splinter of a frame: broad at one end, sharp at the other
			_prism([Vector2(-long, 0.0), Vector2(long * 0.6, -0.03), Vector2(long, 0.0), Vector2(long * 0.45, 0.03)], 0.028))
	_close()
	for i in 16:
		var a := TAU * i / 16.0
		var at := Vector3(cos(a) * 0.42, [0.08, -0.09, 0.2, -0.02][i % 4], sin(a) * 0.4)
		_piece(at, fposmod(0.17 + i * 0.618, 1.0), func() -> void:
			_place = Transform3D(Basis(UP, -a - PI / 2.0), at)
			_sign(i, 0.075, 0.016))
	_close()
	_save("sigil_shards")


func _bomb() -> void:
	const R := 0.4
	_begin()
	_ball(R, 64)
	_close()
	_save("bomb_shell")
	# Belts: one round the middle, two from pole to pole. Gold edges; the glowing strip lies between them.
	_begin()
	var belts: Array[Basis] = [Basis.IDENTITY, Basis(UP, PI / 4.0) * Basis(Vector3.RIGHT, PI / 2.0), Basis(UP, -PI / 4.0) * Basis(Vector3.RIGHT, PI / 2.0)]
	for belt in belts:
		_place = Transform3D(belt, Vector3.ZERO)
		for side: float in [-1.0, 1.0]:
			_lathe(_loop_profile(R + 0.028, R - 0.02, 0.026, 0.008, side * 0.032), ROUND)
	for i in 4:  # plates where the belts cross
		var a := PI / 4.0 + PI / 2.0 * i
		_place = Transform3D(_facing(Vector3(cos(a), 0, sin(a))), Vector3(cos(a), 0, sin(a)) * (R + 0.012))
		_prism(_corners(4, 0.082, PI / 4.0), 0.05)
		_place = _place.translated_local(Vector3(0, 0, 0.03))
		_prism(_corners(6, 0.03), 0.02)
	# The cap with its neck, the foot, and the four steam valves.
	_place = Transform3D.IDENTITY
	_lathe([[0.0, R - 0.03], [0.155, R - 0.03], [0.155, R + 0.012], [0.13, R + 0.034], [0.07, R + 0.04], [0.07, R + 0.075], [0.085, R + 0.082], [0.085, R + 0.105], [0.0, R + 0.112]], 24)
	_place = Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO)
	_lathe([[0.0, R - 0.03], [0.14, R - 0.03], [0.14, R + 0.012], [0.11, R + 0.035], [0.0, R + 0.035]], 24)
	for i in 4:
		var dir := _valve(i)
		_place = Transform3D(_facing(dir) * Basis(Vector3.RIGHT, PI / 2.0), dir * (R - 0.02))
		_lathe([[0.0, 0.0], [0.05, 0.0], [0.05, 0.035], [0.032, 0.045], [0.032, 0.075], [0.045, 0.08], [0.045, 0.1], [0.0, 0.1]], 12)
	# The rims of the two dials.
	for side: float in [1.0, -1.0]:
		_place = Transform3D(Basis(UP, 0.0 if side > 0.0 else PI) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, side * (R - 0.02)))
		_lathe([[0.108, 0.0], [0.135, 0.0], [0.135, 0.05], [0.122, 0.064], [0.108, 0.05]], 32, true)
	_place = Transform3D.IDENTITY
	_close()
	for belt in belts:
		_place = Transform3D(belt, Vector3.ZERO)
		_lathe(_loop_profile(R + 0.016, R - 0.02, 0.04, 0.002), ROUND)
	_place = Transform3D.IDENTITY
	_close()
	_save("bomb_belts")
	# Dial faces: cream, a red last third, dark marks. Three surfaces; the needles are a mesh of their own.
	_begin()
	for side: float in [1.0, -1.0]:
		_place = Transform3D(Basis(UP, 0.0 if side > 0.0 else PI), Vector3(0, 0, side * (R + 0.02)))
		_prism(_corners(32, 0.11), 0.01)
	_close()
	for side: float in [1.0, -1.0]:
		_place = Transform3D(Basis(UP, 0.0 if side > 0.0 else PI), Vector3(0, 0, side * (R + 0.024)))
		for i in 6:
			_fan_part(-0.72 + i * 0.12, 0.12, 0.055, 0.1, 0.008)
	_close()
	for side: float in [1.0, -1.0]:
		_place = Transform3D(Basis(UP, 0.0 if side > 0.0 else PI), Vector3(0, 0, side * (R + 0.026)))
		for i in 7:
			_fan_part(-0.78 + (6 - i) * 0.785 - 0.03, 0.06, 0.075, 0.1, 0.009)
	_place = Transform3D.IDENTITY
	_close()
	_save("bomb_dials")
	_begin()
	_prism([Vector2(-0.012, -0.025), Vector2(0.012, -0.025), Vector2(0.0, 0.088)], 0.012)
	_prism(_corners(12, 0.02), 0.022)
	_close()
	_save("bomb_needle")
	# The winding key: a stem and two long loops, like a rabbit's ears.
	_begin()
	_lathe([[0.0, 0.0], [0.03, 0.0], [0.03, 0.1], [0.0, 0.11]], 12)
	for side: float in [-1.0, 1.0]:
		var ear := Basis(Vector3.BACK, -side * 0.42) * Basis.from_scale(Vector3(0.62, 1.0, 1.0)) * Basis(Vector3.RIGHT, PI / 2.0)
		_place = Transform3D(ear, Vector3(side * 0.062, 0.185, 0))
		_lathe(_loop_profile(0.115, 0.072, 0.04, 0.012), 32)
	_place = Transform3D.IDENTITY
	_close()
	_save("bomb_key")
	# A ring of signs between two thin hoops.
	_begin()
	for side: float in [-1.0, 1.0]:
		_lathe(_loop_profile(0.505, 0.488, 0.014, 0.003, side * 0.066), ROUND)
	_close()
	for i in 14:
		var a := TAU * i / 14.0
		_place = Transform3D(Basis(UP, -a - PI / 2.0) * Basis(UP, PI), Vector3(cos(a), 0, sin(a)) * 0.497)
		_sign(i, 0.044, 0.01)
	_place = Transform3D.IDENTITY
	_close()
	_save("bomb_signs")
	# One puff of steam, along +Y: a cloud of balls, small at the valve.
	_begin()
	for puff: Array in [[0.0, 0.06, 0.05], [0.015, 0.17, 0.075], [-0.03, 0.32, 0.1], [0.05, 0.47, 0.115], [-0.07, 0.6, 0.125], [0.1, 0.72, 0.13], [-0.03, 0.83, 0.17]]:
		_place = Transform3D(Basis.IDENTITY, Vector3(puff[0], puff[1], puff[0] * 0.6))
		_ball(puff[2], 14)
	_place = Transform3D.IDENTITY
	_close()
	_save("steam_puff")


## The direction of steam valve `i`: over the belt, between the belts from pole to pole.
func _valve(i: int) -> Vector3:
	var a := PI / 2.0 * i
	return Vector3(cos(a) * 0.72, 0.69, sin(a) * 0.72).normalized()


# --- Parts ---------------------------------------------------------------------------------------

## A flat ring with bevelled edges: metres from the middle to its outer and inner edge, its height, the bevel.
func _band(outer: float, inner: float, high: float, bevel: float) -> void:
	_lathe(_loop_profile(outer, inner, high, bevel), ROUND)


func _loop_profile(outer: float, inner: float, high: float, bevel: float, at := 0.0) -> Array:
	var h := high / 2.0
	return [[inner + bevel, at - h], [outer - bevel, at - h], [outer, at - h + bevel], [outer, at + h - bevel],
			[outer - bevel, at + h], [inner + bevel, at + h], [inner, at + h - bevel], [inner, at - h + bevel], [inner + bevel, at - h]]


## Turns a line of [distance from the axis, height] points round Y, outside to the right of the way the line runs.
func _lathe(points: Array, segments: int, closed := false, smooth := false) -> void:
	var line := points.duplicate()
	if closed:
		line.append(points[0])
	var normals: Array[Vector2] = []
	for i in line.size() - 1:
		normals.append(Vector2(line[i + 1][1] - line[i][1], -(line[i + 1][0] - line[i][0])).normalized())
	for i in line.size() - 1:
		var from := normals[i]
		var to := normals[i]
		if smooth:
			from = (normals[maxi(i - 1, 0)] + normals[i]).normalized()
			to = (normals[i] + normals[mini(i + 1, normals.size() - 1)]).normalized()
		for s in segments:
			var a := TAU * s / segments
			var b := TAU * (s + 1) / segments
			var corners: Array = []
			for item: Array in [[line[i], a, from], [line[i + 1], a, to], [line[i + 1], b, to], [line[i], b, from]]:
				var out := Vector3(cos(item[1]), 0, sin(item[1]))
				corners.append([out * item[0][0] + UP * item[0][1], out * item[2].x + UP * item[2].y,
						Vector2((s + 0.5) / segments if not smooth else item[1] / TAU, (item[0][1] if smooth else 0.5))])
			_quad(corners)


## A smooth ball; UV.y runs from the bottom (0) to the top (1), UV.x round it.
func _ball(radius: float, segments: int) -> void:
	var rows := segments / 2
	for r in rows:
		for s in segments:
			var corners: Array = []
			for item: Array in [[r, s], [r + 1, s], [r + 1, s + 1], [r, s + 1]]:
				var down: float = PI * item[0] / rows
				var a: float = TAU * item[1] / segments
				var dir := Vector3(sin(down) * cos(a), -cos(down), sin(down) * sin(a))
				corners.append([dir * radius, dir, Vector2(item[1] / float(segments), item[0] / float(rows))])
			_quad(corners)


## A block standing at `turn` (a share of a turn) on a ring: its size out, up and along the ring.
func _box_at(turn: float, out: float, up: float, size: Vector3, along := 0.0) -> void:
	var a := TAU * turn
	var keep := _place
	_place = _place * Transform3D(Basis(UP, -a), Vector3(cos(a), 0, sin(a)) * out + UP * up + Vector3(-sin(a), 0, cos(a)) * along)
	_angle = fposmod(turn, 1.0)
	if along == 0.0 and is_equal_approx(fposmod(turn * 6.0, 1.0), 0.0):
		_angle = -1.0  # on a corner: each end bends to its own side
	_box(size)
	_angle = -1.0
	_place = keep


func _box(size: Vector3) -> void:
	var h := size / 2.0
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var w := Vector3.ZERO
			w[(axis + 2) % 3] = h[(axis + 2) % 3]
			var m := n * h[axis]
			_quad([[m - u - w, n, Vector2.ZERO], [m + u - w, n, Vector2.ZERO], [m + u + w, n, Vector2.ZERO], [m - u + w, n, Vector2.ZERO]])


func _bar(from: Vector3, to: Vector3, wide: float, thick: float) -> void:
	var keep := _place
	var along := (to - from).normalized()
	_place = _place * Transform3D(Basis(along, UP, along.cross(UP)), (from + to) / 2.0)
	_box(Vector3(from.distance_to(to) + wide, thick, wide))
	_place = keep


## A flat plate: its outline in X and Y (convex, any direction), `thick` along Z.
func _prism(outline: Array, thick: float) -> void:
	var h := Vector3(0, 0, thick / 2.0)
	var middle := Vector2.ZERO
	for p: Vector2 in outline:
		middle += p / outline.size()
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var side := (b - a).orthogonal().normalized()
		if side.dot((a + b) / 2.0 - middle) < 0.0:
			side = -side
		var n := Vector3(side.x, side.y, 0)
		var a3 := Vector3(a.x, a.y, 0)
		var b3 := Vector3(b.x, b.y, 0)
		var m3 := Vector3(middle.x, middle.y, 0)
		_quad([[a3 - h, n, Vector2.ZERO], [b3 - h, n, Vector2.ZERO], [b3 + h, n, Vector2.ZERO], [a3 + h, n, Vector2.ZERO]])
		for s: float in [-1.0, 1.0]:
			var z := Vector3(0, 0, s)
			_triangle([m3 + h * s, z, Vector2.ZERO], [a3 + h * s, z, Vector2.ZERO], [b3 + h * s, z, Vector2.ZERO])


## A piece of a flat ring in X and Y: from `angle`, `wide` radians, between two distances.
func _fan_part(angle: float, wide: float, inner: float, outer: float, thick: float) -> void:
	var a := Vector2.from_angle(angle)
	var b := Vector2.from_angle(angle + wide)
	_prism([a * inner, a * outer, b * outer, b * inner], thick)


func _corners(count: int, radius: float, turn := 0.0) -> Array:
	return range(count).map(func(i: int) -> Vector2: return Vector2.from_angle(turn + TAU * i / count) * radius)


## Sign number `which`, `half` metres from its middle to its edge, facing +Z.
func _sign(which: int, half: float, thick: float) -> void:
	var keep := _place
	for stroke: Array in SIGNS[which % SIGNS.size()]:
		var a := Vector2(stroke[0], stroke[1]) * half
		var b := Vector2(stroke[2], stroke[3]) * half
		var along := (b - a).normalized()
		var side := along.orthogonal() * half * 0.13
		a -= along * half * 0.1
		b += along * half * 0.1
		_prism([a - side, b - side, b + side, a + side], thick)
	_place = keep


## Everything `build` adds is one loose piece around `middle`.
func _piece(middle: Vector3, number: float, build: Callable) -> void:
	var from := _v.size()
	build.call()
	_place = Transform3D.IDENTITY
	for i in range(from, _v.size()):
		_c[i] = Color(middle.x * 0.5 + 0.5, middle.y * 0.5 + 0.5, middle.z * 0.5 + 0.5, number)


## Point `i` of `count` spread evenly over a ball of 1 m.
func _on_ball(i: int, count: int) -> Vector3:
	var y := 1.0 - 2.0 * (i + 0.5) / count
	var a := i * 2.39996
	return Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))


## +Z along `dir`.
func _facing(dir: Vector3) -> Basis:
	return Basis.looking_at(dir, UP if absf(dir.y) < 0.99 else Vector3.RIGHT, true)


# --- Triangles -----------------------------------------------------------------------------------

func _quad(c: Array) -> void:
	_triangle(c[0], c[1], c[2])
	_triangle(c[0], c[2], c[3])


## Each corner is [place, normal, uv].
func _triangle(a: Array, b: Array, c: Array) -> void:
	var points: Array[Vector3] = [_place * (a[0] as Vector3), _place * (b[0] as Vector3), _place * (c[0] as Vector3)]
	var face := (points[1] - points[0]).cross(points[2] - points[0])
	if face.length() < 1e-9:
		return
	var turn := _place.basis.inverse().transposed()
	var order := [0, 1, 2]
	if face.dot(turn * (a[1] as Vector3 + b[1] as Vector3 + c[1] as Vector3)) > 0.0:
		order = [0, 2, 1]  # Godot draws the side whose corners run clockwise
	var middle := (points[0] + points[1] + points[2]) / 3.0
	for i: int in order:
		var corner: Array = [a, b, c][i]
		_v.append(points[i])
		_n.append((turn * (corner[1] as Vector3)).normalized())
		var uv: Vector2 = corner[2]
		if uv == Vector2.ZERO:
			uv.x = _angle if _angle >= 0.0 else fposmod(atan2(middle.z, middle.x) / TAU, 1.0)
		_uv.append(uv)
		_c.append(Color(0.5, 0.5, 0.5, 0.0))


func _begin() -> void:
	_mesh = ArrayMesh.new()
	_place = Transform3D.IDENTITY


## What was added since the last time becomes one surface.
func _close() -> void:
	var sums := {}
	for i in _v.size():
		var key := _v[i].snappedf(0.0005)
		sums[key] = (sums.get(key, []) as Array) + [_n[i]]
	var smooth := {}
	for key: Vector3 in sums:
		var seen: Array[Vector3] = []  # each direction once, however many triangles share it
		for n: Vector3 in sums[key]:
			if not seen.any(func(m: Vector3) -> bool: return m.dot(n) > 0.99):
				seen.append(n)
		var sum := Vector3.ZERO
		for n in seen:
			sum += n
		smooth[key] = sum.normalized() if sum.length() > 0.01 else seen[0]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _v.size():
		var t: Vector3 = smooth[_v[i].snappedf(0.0005)]
		tool.set_normal(_n[i])
		tool.set_uv(_uv[i])
		tool.set_color(_c[i])
		tool.set_tangent(Plane(t.x, t.y, t.z, 1.0))
		tool.add_vertex(_v[i])
	tool.index()
	tool.commit(_mesh)
	_v.clear()
	_n.clear()
	_uv.clear()
	_c.clear()


func _save(mesh_name: String) -> void:
	var count := 0
	for s in _mesh.get_surface_count():
		count += _mesh.surface_get_array_index_len(s) / 3
	var error := ResourceSaver.save(_mesh, "%s/%s.res" % [OUT, mesh_name], ResourceSaver.FLAG_COMPRESS)
	print("%s: %d triangles, %s, %s" % [mesh_name, count, _mesh.get_aabb().size, error_string(error)])

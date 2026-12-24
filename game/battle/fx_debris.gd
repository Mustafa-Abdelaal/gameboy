class_name FxDebris
extends RefCounted
## The pieces of one DEBRIS layer. Their whole way is worked out once, when they are thrown: up, down, a bounce or two,
## a last roll, and lying there until they sink. After that a piece is only looked up by time, so slow motion, a frozen
## hit and a second run give the same picture. All lengths are the layer's own metres (size M); the node carries the size.
## Also draws the puffs a WAKE layer lets the pieces leave behind. Presentation only: nothing here hits anybody.

const GOLDEN := 2.39996  # radians between two neighbours, so any number of pieces spreads evenly  # tune-ok
const TINY := 0.001  # never a zero scale  # tune-ok
const FLOATS := 20  # one piece in the buffer: 12 of its place, 4 colour, 4 of its own  # tune-ok
const ROCK_SIDES := 6  # tune-ok
const SEED := 7  # the shape of the meshes: any number, always the same  # tune-ok


class Piece:
	var size := Vector3.ONE
	var turn := Basis.IDENTITY
	var axis := Vector3.RIGHT
	var angle := 0.0  # how far it tumbles until it rests; whole half turns, so it comes to lie flat
	var lean := 0.0  # it starts tipped by this much
	var life := 1.0
	var shade := 0.5  # tune-ok
	var starts := PackedFloat32Array()  # when each flight begins
	var spots := PackedVector3Array()
	var speeds := PackedVector3Array()
	var lands_at := 0.0  # its first touch of the floor
	var rolls_from := 0.0
	var rests_at := 0.0
	var heaved := false


var layer: SceneFxRampLayer
var pieces: Array[Piece] = []
var _floor := 0.0
var _to_hero := Vector3.ZERO


## `to_hero`: the way to the attacker, as the pieces see it (SceneFxRampLayer.hero_gap_degrees). Zero = nobody to spare.
func _init(from: SceneFxRampLayer, count: int, floor_at: float, rng: RandomNumberGenerator, to_hero := Vector3.ZERO) -> void:
	layer = from
	_to_hero = to_hero
	_floor = floor_at
	for i in count:
		pieces.append(_heave(i, count, rng) if layer.heaves else _throw(i, count, rng))


## Piece 0 is the biggest; `size_bias` makes most of the others small.
func _shape(i: int, count: int, rng: RandomNumberGenerator) -> Piece:
	var p := Piece.new()
	var share := pow(1.0 - (i + rng.randf() * 0.5) / count, layer.size_bias)  # tune-ok
	var wide := layer.spark_size * lerpf(layer.bit_size_min, 1.0, share)
	var uneven := layer.uneven
	p.size = Vector3(rng.randf_range(1.0 - uneven, 1.0), rng.randf_range(1.0 - uneven, 1.0), rng.randf_range(1.0 - uneven, 1.0)) * wide
	p.shade = rng.randf()
	p.life = layer.life * (1.0 - layer.bit_life_spread * rng.randf())
	return p


func _throw(i: int, count: int, rng: RandomNumberGenerator) -> Piece:
	var p := _shape(i, count, rng)
	var around := i * GOLDEN + rng.randf_range(-0.5, 0.5)  # tune-ok
	if layer.hero_gap_degrees > 0.0 and not _to_hero.is_zero_approx():
		if absf(angle_difference(around, atan2(_to_hero.x, _to_hero.z))) < deg_to_rad(layer.hero_gap_degrees):
			around += PI
	var lean := deg_to_rad(layer.spark_spread_degrees) * sqrt(rng.randf())
	var out := Vector3(sin(around), 0.0, cos(around))
	var way := (out * sin(lean) + Vector3.UP * cos(lean)).normalized()
	way = Basis(Quaternion(Vector3.UP, layer.bit_direction.normalized())) * way if not layer.bit_direction.normalized().is_equal_approx(Vector3.DOWN) else -way
	var speed := layer.spark_speed * rng.randf_range(layer.spark_speed_min_share, 1.0)
	var at := out * layer.spark_emit_radius * lerpf(sqrt(rng.randf()), 1.0, layer.emit_ring)
	var low := _floor + p.size.y * 0.5 * layer.lies_at  # tune-ok
	at.y = maxf(at.y, low)
	var v := way * speed
	var t := (1.0 - layer.spark_explosiveness) * layer.life * rng.randf()
	p.life = maxf(p.life - t, TINY) + t
	p.starts.append(t)
	p.spots.append(at)
	p.speeds.append(v)
	for bounce in layer.bounces + 1:
		var g := layer.spark_gravity
		var air := (v.y + sqrt(maxf(v.y * v.y + 2.0 * g * (at.y - low), 0.0))) / g  # tune-ok
		at += v * air + Vector3.DOWN * g * air * air * 0.5  # tune-ok
		at.y = low
		t += air
		if bounce == 0:
			p.lands_at = t
		var up := (g * air - v.y) * layer.bounce_height * rng.randf_range(0.7, 1.0)  # tune-ok
		var keeps := layer.bounce_speed * rng.randf_range(0.7, 1.0)  # tune-ok
		v = Vector3(v.x * keeps, up, v.z * keeps)
		if bounce == layer.bounces or up < layer.bounce_least:
			break
		p.starts.append(t)
		p.spots.append(at)
		p.speeds.append(v)
	v.y = 0.0
	p.rolls_from = t
	p.rests_at = t + layer.roll_seconds * rng.randf_range(0.6, 1.0)  # tune-ok
	p.starts.append(t)
	p.spots.append(at)
	p.speeds.append(v)
	var level := Vector3(p.speeds[0].x, 0.0, p.speeds[0].z)
	p.axis = Vector3.UP.cross(level).normalized() if level.length() > TINY else Vector3.RIGHT
	p.turn = Basis(Vector3.UP, rng.randf() * TAU)
	p.angle = roundf(deg_to_rad(layer.bit_tumble) * rng.randf_range(0.5, 1.0) * p.rests_at / PI) * PI  # tune-ok
	p.lean = rng.randf_range(-1.0, 1.0)
	return p


## A plate of the ground on the rim of a crater: pushed up at its inner edge, a bit too far, then it stays like that.
func _heave(i: int, count: int, rng: RandomNumberGenerator) -> Piece:
	var p := _shape(i, count, rng)
	p.heaved = true
	var around := (i * GOLDEN if layer.heave_loose else (i + rng.randf_range(-0.3, 0.3)) * TAU / count)  # tune-ok
	var out := Vector3(sin(around), 0.0, cos(around))
	p.axis = Vector3.UP.cross(out)
	p.turn = Basis(Vector3.UP, around + rng.randf_range(-0.35, 0.35))  # tune-ok
	p.angle = -deg_to_rad(rng.randf_range(layer.heave_tilt.x, layer.heave_tilt.y))
	var far := layer.spark_emit_radius * (rng.randf_range(0.86, 1.14) if not layer.heave_loose else sqrt(rng.randf_range(0.05, 1.0)))  # tune-ok
	p.spots.append(out * far + Vector3.UP * _floor)
	p.speeds.append(Vector3.UP * layer.heave_height * rng.randf_range(0.5, 1.0))  # how high it comes  # tune-ok
	p.starts.append((1.0 - layer.spark_explosiveness) * layer.life * rng.randf())
	p.lands_at = p.starts[0]
	p.rests_at = p.starts[0] + layer.heave_seconds
	return p


## Where the middle of `p` is at `t` seconds.
func spot_of(p: Piece, t: float) -> Vector3:
	if p.heaved:
		var up := _past(clampf((t - p.starts[0]) / layer.heave_seconds, 0.0, 1.0))
		return p.spots[0] + p.speeds[0] * up + Vector3.DOWN * p.size.y * (1.0 - up)
	var last := p.starts.size() - 1
	if t >= p.rolls_from:
		var whole := maxf(p.rests_at - p.rolls_from, TINY)
		var rolled := minf(t - p.rolls_from, whole)
		return p.spots[last] + p.speeds[last] * (rolled - rolled * rolled / (2.0 * whole))  # tune-ok
	var i := last - 1
	while i > 0 and t < p.starts[i]:
		i -= 1
	var u := maxf(t - p.starts[i], 0.0)
	return p.spots[i] + p.speeds[i] * u + Vector3.DOWN * layer.spark_gravity * u * u * 0.5  # tune-ok


func speed_of(p: Piece, t: float) -> Vector3:
	if p.heaved or t >= p.rests_at:
		return Vector3.ZERO
	var last := p.starts.size() - 1
	if t >= p.rolls_from:
		return p.speeds[last] * (1.0 - (t - p.rolls_from) / maxf(p.rests_at - p.rolls_from, TINY))
	var i := last - 1
	while i > 0 and t < p.starts[i]:
		i -= 1
	return p.speeds[i] + Vector3.DOWN * layer.spark_gravity * maxf(t - p.starts[i], 0.0)


## 0 to 1 and a bit past it on the way (the plate is thrown up too far and sinks back).
func _past(f: float) -> float:
	var back := f - 1.0
	return 1.0 + back * back * ((layer.heave_past + 1.0) * back + layer.heave_past)


## How far `p` has gone at `t`: 0 it is all there, 1 it is away.
func leaving(p: Piece, t: float) -> float:
	var stays := p.life * (1.0 - layer.leave_share)
	return clampf((t - stays) / maxf(p.life - stays, TINY), 0.0, 1.0)


func place(p: Piece, t: float) -> Transform3D:
	var at := spot_of(p, t)
	var gone := leaving(p, t)
	if t < p.starts[0] or gone >= 1.0:
		return Transform3D(Basis.from_scale(Vector3.ONE * TINY), at)
	var size := p.size
	match layer.chunk:
		SceneFxRampLayer.Chunk.SPARK:
			var v := speed_of(p, t)
			var long := size.x * (1.0 + layer.bit_stretch * v.length() / layer.spark_speed)
			var thin := size.x * SceneFxRamp._at(layer.size_curve, t / p.life, 1.0) * (1.0 - gone)
			var along := v.normalized() if v.length() > TINY else Vector3.UP
			return Transform3D(Basis(Vector3(maxf(thin, TINY), 0, 0), along * maxf(long * (1.0 - gone), TINY), Vector3(0, 0, maxf(thin, TINY))), at)
		SceneFxRampLayer.Chunk.DROP:
			if t >= p.lands_at:  # it bursts into a flat spot
				var flat := lerpf(1.0, layer.splat, minf((t - p.lands_at) / 0.06, 1.0)) * (1.0 - gone)  # tune-ok
				return Transform3D(p.turn * Basis.from_scale(Vector3(maxf(size.x * flat, TINY), maxf(size.y * 0.12, TINY), maxf(size.z * flat, TINY))), Vector3(at.x, _floor + size.y * 0.04, at.z))  # tune-ok
			var v := speed_of(p, t)
			var pulled := 1.0 + layer.bit_stretch * v.length() / layer.spark_speed
			var ahead := v.normalized() if v.length() > TINY else Vector3.UP
			var side := ahead.cross(Vector3.RIGHT if absf(ahead.x) < 0.9 else Vector3.BACK).normalized()  # tune-ok
			return Transform3D(Basis(side, ahead, side.cross(ahead)) * Basis.from_scale(Vector3(size.x, size.y * pulled, size.z)), at)
	var f := clampf((t - p.starts[0]) / maxf(p.rests_at - p.starts[0], TINY), 0.0, 1.0)
	var basis := p.turn
	if p.heaved:
		basis = Basis(p.axis, p.angle * _past(f)) * basis
	else:
		var left := 1.0 - f
		basis = Basis(p.axis, p.angle * (1.0 - pow(left, 1.6)) + p.lean * left) * basis  # tune-ok
	at.y -= size.length() * gone * gone  # it sinks into the ground it lies on
	return Transform3D(basis * Basis.from_scale(size * (1.0 - 0.4 * gone)), at)  # tune-ok


## All pieces at `t` as the buffer of a MultiMesh.
func buffer(t: float, turn_speed: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(pieces.size() * FLOATS)
	var glows := layer.chunk == SceneFxRampLayer.Chunk.SPARK
	for i in pieces.size():
		var p := pieces[i]
		var f := clampf(t / p.life, 0.0, 1.0)
		var heat := maxf(1.0 - t / layer.hot_seconds, 0.0) if layer.hot_seconds > 0.0 else 0.0
		var whole := 1.0 - SceneFxRamp._at(layer.erode_curve, f, 0.0) if glows else 1.0
		write(out, i, place(p, t), whole, Vector4(turn_speed * t, f, 0.0, 0.0) if glows else Vector4(heat * (1.0 - 0.4 * p.shade), p.shade, 0.0, 0.0))  # tune-ok
	return out


static func write(out: PackedFloat32Array, i: int, at: Transform3D, alpha: float, own: Vector4) -> void:
	var n := i * FLOATS
	var b := at.basis
	for row in 3:  # tune-ok
		out[n + row * 4] = b.x[row]  # tune-ok
		out[n + row * 4 + 1] = b.y[row]  # tune-ok
		out[n + row * 4 + 2] = b.z[row]  # tune-ok
		out[n + row * 4 + 3] = at.origin[row]  # tune-ok
	out[n + 12] = 1.0  # tune-ok
	out[n + 13] = 1.0  # tune-ok
	out[n + 14] = 1.0  # tune-ok
	out[n + 15] = alpha  # tune-ok
	out[n + 16] = own.x  # tune-ok
	out[n + 17] = own.y  # tune-ok
	out[n + 18] = own.z  # tune-ok
	out[n + 19] = own.w  # tune-ok


## A MultiMesh for `count` pieces of `mesh`.
static func many(mesh: Mesh, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	return mm


## The shape of a piece, about 1 m in every direction.
static func mesh_of(chunk: SceneFxRampLayer.Chunk) -> Mesh:
	match chunk:
		SceneFxRampLayer.Chunk.SPARK:
			return QuadMesh.new()
		SceneFxRampLayer.Chunk.DROP:
			return _lump([[0.5, 0.0], [0.25, 0.44], [-0.25, 0.44], [-0.5, 0.0]], 8, 0.0, false)  # tune-ok
		SceneFxRampLayer.Chunk.PLATE:
			return _lump([[0.16, 0.0], [0.16, 0.47], [-0.16, 0.38], [-0.16, 0.0]], ROCK_SIDES, 0.22, true)  # tune-ok
		SceneFxRampLayer.Chunk.SPLINTER:
			return _lump([[0.5, 0.0], [0.42, 0.1], [-0.2, 0.17], [-0.5, 0.0]], 4, 0.3, true)  # tune-ok
	return _lump([[0.5, 0.0], [0.42, 0.3], [-0.12, 0.5], [-0.5, 0.26], [-0.5, 0.0]], ROCK_SIDES, 0.2, true)  # tune-ok


## Rings of corners ([height, radius] from the top down), knocked about by `rough`, every face flat.
static func _lump(rings: Array, sides: int, rough: float, flat: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var corners: Array[PackedVector3Array] = []
	for ring: Array in rings:
		var row := PackedVector3Array()
		for s in sides:
			var a := (s + rng.randf_range(-rough, rough)) * TAU / sides
			var r: float = ring[1] * (1.0 + rng.randf_range(-rough, rough))
			row.append(Vector3(sin(a) * r, ring[0] * (1.0 + rng.randf_range(-rough, rough) * 0.5), cos(a) * r))  # tune-ok
		corners.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1 if flat else 0)
	for n in corners.size() - 1:
		var above := corners[n]
		var below := corners[n + 1]
		for s in sides:
			var e := (s + 1) % sides
			if rings[n][1] <= 0.0:
				_triangle(st, [above[e], below[e], below[s]], [true, false, false])  # a lid: only its rim is an edge
			elif rings[n + 1][1] <= 0.0:
				_triangle(st, [below[s], above[s], above[e]], [true, false, false])
			else:  # a side: two triangles, and the line between them is no edge
				_triangle(st, [above[s], above[e], below[s]], [false, true, true])
				_triangle(st, [above[e], below[e], below[s]], [true, false, true])
	st.generate_normals()
	return st.commit()


## `real[i]`: the edge across from corner i is an edge of the piece.
static func _triangle(st: SurfaceTool, at: Array, real: Array) -> void:
	for i in 3:  # tune-ok
		var from_edge := Vector3.ZERO
		from_edge[i] = 1.0
		for k in 3:  # tune-ok
			if not real[k]:
				from_edge[k] = 1.0
		st.set_color(Color(from_edge.x, from_edge.y, from_edge.z))
		st.add_vertex(at[i])

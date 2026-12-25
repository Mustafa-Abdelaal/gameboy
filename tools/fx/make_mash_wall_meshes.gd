extends SceneTree
## Builds the two shapes of Mash's ultimate "Snowflake Wall" and saves them in assets/effects/mash/*.res:
## `mash_castle` (the white castle wall behind the squad) and `mash_barrier` (the curved sheet of light in front of it).
## Run after a change of shape: tools/godot.sh headless -s res://tools/fx/make_mash_wall_meshes.gd
##
## Metres; the middle is Mash's feet, +Z the way she faces. What each vertex carries is read by
## game/battle/gravity_fx_castle.gdshader: UV = metres along the face, UV2 = (when its part rises 0 to 1, how high the
## part is), COLOR.r = what it is made of (the list below), COLOR.g = how far into a shadowed corner, COLOR.b = a number per part.

const OUT := "res://assets/effects/mash"
const STONE := 0.0
const TRIM := 0.25
const ROOF := 0.5
const GOLD := 0.75
const LIGHT := 1.0

const ROUND := 20           # sides of a tower
const BARRIER_HALF := 8.0   # metres to each side
const BARRIER_HIGH := 6.4
const BARRIER_BEND := 13.0  # radius of its curve
const BARRIER_AHEAD := 2.3  # metres in front of her

var _st: SurfaceTool
var _delay := 0.0
var _high := 1.0
var _number := 0.0
var _at := Transform3D.IDENTITY
var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_rng.seed = 5
	_castle()
	_barrier()
	print("make_mash_wall_meshes: RESULT ok")
	quit()


# --- The castle ---------------------------------------------------------------------------------

func _castle() -> void:
	_begin()
	# The gatehouse, straight behind her.
	_part(Vector3(0, 0, -9.2), 0.0, 0.0, 8.6)
	_gatehouse()
	for side: float in [-1.0, 1.0]:
		_part(Vector3(side * 3.3, 0, -8.6), 0.0, 0.06, 13.6)
		_tower(1.25, 9.2, 4.4)
		_part(Vector3(side * 4.4, 0, -9.4), 0.0, 0.14, 6.4)
		_wall(side, 5.6, 5.6)
		_part(Vector3(side * 10.9, 0, -9.2), 0.0, 0.26, 12.4)
		_tower(1.45, 8.0, 4.4)
		# The wings come forward, round the squad.
		_part(Vector3(side * 11.9, 0, -8.9), side * -24.0, 0.36, 5.8)
		_wall(side, 5.2, 5.0)
		_part(Vector3(side * 17.6, 0, -6.4), 0.0, 0.48, 13.8)
		_tower(1.7, 8.8, 5.0)
		# The keep behind the wall: higher and thinner the nearer to the middle.
		_part(Vector3(side * 6.4, 0, -13.6), 0.0, 0.3, 15.4)
		_tower(1.05, 11.0, 4.4)
		_part(Vector3(side * 2.3, 0, -14.6), 0.0, 0.22, 17.0)
		_tower(0.8, 13.0, 4.0)
		_part(Vector3(side * 14.2, 0, -12.8), 0.0, 0.42, 12.6)
		_tower(0.9, 9.0, 3.6)
	_part(Vector3(0, 0, -16.0), 0.0, 0.16, 20.5)
	_box(Vector3(-3.4, 0, -1.4), Vector3(3.4, 11.4, 1.4), STONE, true)
	_cornice(3.4, 1.4, 11.4)
	_crenels(3.4, 1.4, 11.7, 9)
	_tower(1.7, 14.4, 6.1)
	_windows_flat(3, 1.6, 8.6, 1.41, 0.34, 1.5)
	_save("mash_castle")


func _gatehouse() -> void:
	var w := 2.5
	var d := 1.5
	var h := 7.6
	_box(Vector3(-w, 0, -d), Vector3(w, h, d), STONE, true)
	_cornice(w, d, h)
	_crenels(w, d, h + 0.3, 7)
	# The gate: a pointed arch in steps, each set back, and light inside.
	_arch(1.55, 4.9, d + 0.22, TRIM)
	_arch(1.3, 4.6, d + 0.26, GOLD)
	_arch(1.2, 4.48, d + 0.30, LIGHT)
	for i in 5:     # the bars of the gate
		var x := -0.8 + i * 0.4
		_box(Vector3(x - 0.05, 0, d + 0.3), Vector3(x + 0.05, 3.9 - absf(x) * 1.3, d + 0.36), TRIM, false)
	# The round table's sign over the gate: a disc with a cross, like her shield.
	_disc(Vector3(0, 6.15, d + 0.06), 0.86, 0.12, TRIM)
	_disc(Vector3(0, 6.15, d + 0.1), 0.7, 0.12, GOLD)
	_disc(Vector3(0, 6.15, d + 0.14), 0.6, 0.12, TRIM)
	_box(Vector3(-0.1, 5.3, d + 0.2), Vector3(0.1, 7.1, d + 0.34), LIGHT, false)
	_box(Vector3(-0.72, 6.25, d + 0.2), Vector3(0.72, 6.43, d + 0.34), LIGHT, false)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 2.05 - 0.22, 0, d), Vector3(side * 2.05 + 0.22, h - 0.7, d + 0.34), TRIM, true)


## A wall from here on to one side, `long` metres.
func _wall(side: float, long: float, h: float) -> void:
	var middle := side * long * 0.5
	var keep := _at
	_at = _at * Transform3D(Basis.IDENTITY, Vector3(middle, 0, 0))
	var w := long * 0.5
	_box(Vector3(-w, 0, -0.7), Vector3(w, h, 0.7), STONE, true)
	_box(Vector3(-w, 0, 0.7), Vector3(w, 0.9, 1.0), TRIM, true)          # the foot
	_cornice(w, 0.7, h)
	_crenels(w, 0.7, h + 0.3, int(round(long / 0.8)))
	var bays := maxi(int(round(long / 1.9)), 2)
	for i in bays + 1:
		var x := -w + long * i / bays
		if i > 0 and i < bays:
			_box(Vector3(x - 0.2, 0.9, 0.7), Vector3(x + 0.2, h - 0.5, 1.02), TRIM, true)
		if i < bays:                                                      # a blind arch with a narrow window in each bay
			var c := x + long / bays * 0.5
			_window(Vector3(c, h * 0.42, 0.72), 0.17, 1.35)
	_at = keep


## A round tower: foot, shaft with two bands, a wider crown on brackets, battlements, a pointed roof with a gold ball.
func _tower(r: float, h: float, roof: float) -> void:
	_ring(r * 1.22, r * 1.1, 0.0, 0.9, TRIM)
	_ring(r * 1.1, r * 1.0, 0.9, 1.15, TRIM)
	_ring(r, r * 0.95, 1.15, h - 1.5, STONE)
	_band(r * 1.04, h * 0.52, 0.16, GOLD)
	_ring(r * 0.95, r * 1.2, h - 1.5, h - 0.95, TRIM)       # the brackets, leaning out
	_ring(r * 1.2, r * 1.2, h - 0.95, h - 0.1, STONE)
	_band(r * 1.24, h - 0.98, 0.14, GOLD)
	_cap(r * 1.2, h - 0.1, TRIM)
	var teeth := maxi(int(round(r * 8.0)), 8)
	for i in teeth:
		var keep := _at
		_at = _at * Transform3D(Basis(Vector3.UP, TAU * i / teeth), Vector3.ZERO)
		var half := PI * r * 1.2 / teeth * 0.56
		_box(Vector3(-half, h - 0.1, r * 1.2 - 0.22), Vector3(half, h + 0.42, r * 1.2 + 0.03), TRIM, false)
		_at = keep
	_ring(r * 0.94, r * 0.94, h - 0.1, h + 0.55, STONE)
	_ring(r * 1.1, r * 0.62, h + 0.5, h + 0.5 + roof * 0.3, ROOF)     # the roof bends inward, like a witch's hat
	_ring(r * 0.62, r * 0.27, h + 0.5 + roof * 0.3, h + 0.5 + roof * 0.66, ROOF)
	_ring(r * 0.27, 0.02, h + 0.5 + roof * 0.66, h + 0.5 + roof, ROOF)
	_band(r * 1.12, h + 0.46, 0.1, GOLD)
	_ring(0.03, 0.12, h + 0.45 + roof, h + 0.6 + roof, GOLD)
	_ring(0.12, 0.0, h + 0.6 + roof, h + 1.15 + roof, GOLD)
	for i in 3:                                              # windows round the front
		var keep := _at
		_at = _at * Transform3D(Basis(Vector3.UP, deg_to_rad(-48.0 + 48.0 * i)), Vector3.ZERO)
		_window(Vector3(0, h * (0.66 if i == 1 else 0.36), r * 0.985), minf(r * 0.12, 0.16), 1.15)
		_at = keep


func _windows_flat(count: int, gap: float, y: float, z: float, half: float, high: float) -> void:
	for i in count:
		_window(Vector3((i - (count - 1) * 0.5) * gap, y, z), half, high)


## A narrow pointed window of light in a pale frame. `at` is the middle of its sill.
func _window(at: Vector3, half: float, high: float) -> void:
	var keep := _at
	_at = _at * Transform3D(Basis.IDENTITY, Vector3(at.x, at.y, 0))
	_arch(half + 0.09, high + 0.13, at.z + 0.05, TRIM)
	_arch(half, high, at.z + 0.09, LIGHT)
	_at = keep


# --- Building blocks ----------------------------------------------------------------------------

func _begin() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func _part(at: Vector3, turn_degrees: float, delay: float, high: float) -> void:
	_at = Transform3D(Basis(Vector3.UP, deg_to_rad(turn_degrees)), at)
	_delay = delay
	_high = high
	_number = _rng.randf()


func _corner(p: Vector3, n: Vector3, uv: Vector2, tone: float, shade: float) -> void:
	_st.set_color(Color(tone, shade, _number))
	_st.set_uv(uv)
	_st.set_uv2(Vector2(_delay, _high))
	_st.set_normal(_at.basis * n)
	_st.add_vertex(_at * p)


## Four corners, going round clockwise as seen from the front.
func _four(p: Array[Vector3], n: Array[Vector3], uv: Array[Vector2], tone: float, shade: Array[float]) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		_corner(p[i], n[i], uv[i], tone, shade[i])


## A box without its bottom. `corner`: its lower part is a little darker, where it meets the ground.
func _box(a: Vector3, b: Vector3, tone: float, corner: bool) -> void:
	var low := 1.0 if corner else 0.3
	for side: Array in [[Vector3.BACK, Vector3(a.x, 0, b.z), Vector3(b.x, 0, b.z)], [Vector3.FORWARD, Vector3(b.x, 0, a.z), Vector3(a.x, 0, a.z)],
			[Vector3.RIGHT, Vector3(b.x, 0, b.z), Vector3(b.x, 0, a.z)], [Vector3.LEFT, Vector3(a.x, 0, a.z), Vector3(a.x, 0, b.z)]]:
		var n: Vector3 = side[0]
		var l: Vector3 = side[1]
		var r: Vector3 = side[2]
		var u0 := l.x + l.z
		var u1 := u0 + l.distance_to(r)
		var up_a := Vector3.UP * a.y
		var up_b := Vector3.UP * b.y
		_four([l + up_a, l + up_b, r + up_b, r + up_a], [n, n, n, n], [Vector2(u0, a.y), Vector2(u0, b.y), Vector2(u1, b.y), Vector2(u1, a.y)], tone, [low, 0.0, 0.0, low])
	_four([Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z)], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP],
			[Vector2(a.x, 0), Vector2(a.x, 1), Vector2(b.x, 1), Vector2(b.x, 0)], tone, [0.0, 0.0, 0.0, 0.0])


## The ledge along the top of a wall, with a thin gold line under it.
func _cornice(w: float, d: float, h: float) -> void:
	_box(Vector3(-w - 0.08, h - 0.42, -d - 0.08), Vector3(w + 0.08, h - 0.3, d + 0.08), GOLD, false)
	_box(Vector3(-w - 0.16, h - 0.3, -d - 0.16), Vector3(w + 0.16, h + 0.3, d + 0.16), TRIM, false)


func _crenels(w: float, d: float, h: float, count: int) -> void:
	var pitch := 2.0 * w / count
	for i in count:
		var x := -w + pitch * (i + 0.5)
		for z: float in [d - 0.05, -d + 0.05]:
			_box(Vector3(x - pitch * 0.29, h, z - 0.18), Vector3(x + pitch * 0.29, h + 0.62, z + 0.18), TRIM, false)
			_box(Vector3(x - pitch * 0.34, h + 0.62, z - 0.23), Vector3(x + pitch * 0.34, h + 0.72, z + 0.23), TRIM, false)


## A piece of a round wall from height y0 to y1, its radius going from r0 to r1.
func _ring(r0: float, r1: float, y0: float, y1: float, tone: float) -> void:
	var lean := (r0 - r1) / maxf(y1 - y0, 0.001)
	var low := 1.0 if y0 <= 0.0 else 0.35
	for i in ROUND:
		var a := TAU * i / ROUND
		var b := TAU * (i + 1) / ROUND
		var ua := Vector3(sin(a), 0, cos(a))
		var ub := Vector3(sin(b), 0, cos(b))
		var na := (ua + Vector3.UP * lean).normalized()
		var nb := (ub + Vector3.UP * lean).normalized()
		var arc := maxf(r0, r1) * TAU / ROUND
		_four([ua * r0 + Vector3.UP * y0, ua * r1 + Vector3.UP * y1, ub * r1 + Vector3.UP * y1, ub * r0 + Vector3.UP * y0], [na, na, nb, nb],
				[Vector2(arc * i, y0), Vector2(arc * i, y1), Vector2(arc * (i + 1), y1), Vector2(arc * (i + 1), y0)], tone, [low, 0.0, 0.0, low])


func _band(r: float, y: float, high: float, tone: float) -> void:
	_ring(r, r, y, y + high, tone)
	_cap(r, y + high, tone)


func _cap(r: float, y: float, tone: float) -> void:
	for i in ROUND:
		var a := TAU * i / ROUND
		var b := TAU * (i + 1) / ROUND
		_fan([Vector3(0, y, 0), Vector3(sin(b) * r, y, cos(b) * r), Vector3(sin(a) * r, y, cos(a) * r)], Vector3.UP, tone)


func _fan(p: Array[Vector3], n: Vector3, tone: float) -> void:
	for v in p:
		_corner(v, n, Vector2(v.x, v.y), tone, 0.0)


## A flat disc looking forward, `deep` metres of rim behind it.
func _disc(at: Vector3, r: float, deep: float, tone: float) -> void:
	var sides := 32
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var pa := at + Vector3(sin(a), cos(a), 0) * r
		var pb := at + Vector3(sin(b), cos(b), 0) * r
		_fan([at, pa, pb], Vector3.BACK, tone)
		var n := Vector3(sin(a), cos(a), 0)
		var back := Vector3(0, 0, -deep)
		_four([pa, pa + back, pb + back, pb], [n, n, n, n], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], tone, [0.0, 0.0, 0.0, 0.0])


## A pointed arch standing on the ground of the part, looking forward from depth `z`.
func _arch(half: float, high: float, z: float, tone: float) -> void:
	var spring := maxf(high - half * 1.7, 0.0)      # where the straight sides end
	var line: Array[Vector3] = [Vector3(-half, 0, z), Vector3(-half, spring, z)]
	var steps := 7
	for i in range(1, steps + 1):                   # two arcs that meet in a point
		var u := float(i) / steps
		line.append(Vector3(-half * (1.0 - pow(u, 1.7)), spring + (high - spring) * sin(u * PI * 0.5), z))
	for i in range(line.size() - 2, -1, -1):
		line.append(Vector3(-line[i].x, line[i].y, z))
	var middle := Vector3(0, high * 0.4, z)
	for i in line.size() - 1:
		_fan([middle, line[i], line[i + 1]], Vector3.BACK, tone)
		var out := (line[i + 1] - line[i]).cross(Vector3.BACK).normalized() * -1.0
		var back := Vector3(0, 0, -0.3)
		_four([line[i], line[i] + back, line[i + 1] + back, line[i + 1]], [out, out, out, out], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], tone, [0.0, 0.0, 0.0, 0.0])
	_fan([middle, line[-1], line[0]], Vector3.BACK, tone)


# --- The barrier --------------------------------------------------------------------------------

## A sheet that curves back round the squad. UV = metres to the side (along the curve) and up.
func _barrier() -> void:
	_begin()
	_part(Vector3.ZERO, 0.0, 0.0, BARRIER_HIGH)
	var columns := 48
	var rows := 4
	for c in columns:
		for r in rows:
			var p: Array[Vector3] = []
			var n: Array[Vector3] = []
			var uv: Array[Vector2] = []
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
				var x := lerpf(-BARRIER_HALF, BARRIER_HALF, float(c + corner.x) / columns)
				var y := BARRIER_HIGH * float(r + corner.y) / rows
				var angle := x / BARRIER_BEND
				var out := Vector3(sin(angle), 0, cos(angle))
				p.append(out * BARRIER_BEND + Vector3(0, y, BARRIER_AHEAD - BARRIER_BEND))
				n.append(out)
				uv.append(Vector2(x, y))
			_four(p, n, uv, LIGHT, [0.0, 0.0, 0.0, 0.0])
	_save("mash_barrier")


func _save(mesh_name: String) -> void:
	_st.index()
	var mesh := _st.commit()
	var path := OUT.path_join(mesh_name + ".res")
	if ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS) != OK:
		printerr("make_mash_wall_meshes: could not save %s" % path)
	print("%s: %d triangles, box %s" % [path, mesh.surface_get_array_index_len(0) / 3, mesh.get_aabb()])

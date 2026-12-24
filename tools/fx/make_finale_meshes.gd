extends "res://tools/fx/make_prop_meshes.gd"
## Builds the meshes of the things in Alice's ultimate and saves them in assets/props/alice/finale_*.res: the wax-seal
## star, the grand grimoire with its astrolabe halo, and the loose paper that flies about and snows down.
## Scenes: content/presentation/props/alice_seal.tscn, alice_grimoire_grand.tscn and stage_sets/pages.tscn.
## Run after a change of shape: tools/godot.sh headless -s res://tools/fx/make_finale_meshes.gd
##
## The seal is 1 m wide and lies flat, its face up. The book is 1 m wide, stands upright and is open to +Z.

const FLAT := Basis(Vector3.RIGHT, -PI / 2.0)  # what was drawn in X and Y lies on the floor, its front up
const BACK_SIDE := Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0))  # the same from below, its points in the same places

var _rng := RandomNumberGenerator.new()
var _way := PackedFloat32Array()   # CUSTOM0 of loose paper: where to it flies (metres), and its own number
var _spin := PackedFloat32Array()  # CUSTOM1: its turning axis, times how often it turns
var _kind := PackedFloat32Array()  # CUSTOM2: tone, kind, when it starts, when it is gone (shares of the whole time)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_rng.seed = 11
	_seal()
	_book()
	_halo()
	_pages()
	print("make_finale_meshes: RESULT ok")
	quit()


# --- The wax seal --------------------------------------------------------------------------------

func _seal() -> void:
	var star := _soft(_star(0.53, 0.275), 3)
	var wax := PackedVector2Array()
	for p in star:  # poured wax is never quite even
		var a := p.angle()
		wax.append(p * (1.0 + 0.018 * sin(a * 7.0 + 1.0) + 0.012 * sin(a * 13.0)))
	_begin()
	for side: float in [1.0, -1.0]:
		_place = Transform3D(FLAT if side > 0.0 else BACK_SIDE, Vector3.ZERO)
		_loft(wax, [[1.0, 0.0], [0.99, 0.03], [0.95, 0.06], [0.89, 0.07], [0.83, 0.06], [0.8, 0.03]])
	_close()
	for side: float in [1.0, -1.0]:  # the stamped field, lower than the rim
		_place = Transform3D(FLAT if side > 0.0 else BACK_SIDE, Vector3.ZERO)
		_loft(wax, [[0.8, 0.03], [0.0, 0.03]])
	_close()
	_save("finale_seal_wax")
	_begin()
	for side: float in [1.0, -1.0]:
		_place = Transform3D(FLAT if side > 0.0 else BACK_SIDE, Vector3.ZERO)
		_ribbon(star, 0.745, 0.7, 0.03, 0.05)
		for i in 5:  # a small cut stone in each point, a tooth in each hollow
			var out := Vector2.from_angle(PI / 2.0 + TAU * i / 5.0)
			_spike(out * 0.29, 0.03, 0.075)
			var hollow := Vector2.from_angle(PI / 2.0 + TAU * (i + 0.5) / 5.0)
			_stroke(hollow * 0.165, hollow * 0.195, 0.03, 0.045)
		_ribbon(PackedVector2Array(_corners(48, 0.155)), 1.0, 0.86, 0.03, 0.055)
		_loft(_star(0.105, 0.046), [[1.0, 0.03], [0.82, 0.06], [0.0, 0.085]])
	_close()
	_save("finale_seal_gold")
	# What it presses into the floor, and the wax that is squeezed out.
	_begin()
	_place = Transform3D(FLAT, Vector3.ZERO)
	_ribbon(star, 1.06, 1.02, 0.0, 0.004)
	_ribbon(star, 0.78, 0.7, 0.0, 0.004)
	_ribbon(PackedVector2Array(_corners(48, 0.155)), 1.0, 0.86, 0.0, 0.004)
	for i in 5:
		var a := PI / 2.0 + TAU * (i + 0.5) / 5.0
		_stroke(Vector2.from_angle(a) * 0.34, Vector2.from_angle(a) * 0.52, 0.0, 0.004, 0.014)
	_close()
	_save("finale_seal_mark")
	_begin()
	_place = Transform3D(FLAT, Vector3.ZERO)
	var blobs := PackedVector2Array()
	for i in 90:
		var a := TAU * i / 90.0
		var star_out := star[posmod(roundi(i * star.size() / 90.0), star.size())]
		blobs.append(star_out.normalized() * (star_out.length() * 0.9 + 0.11 + 0.035 * sin(a * 9.0) + 0.025 * sin(a * 17.0 + 2.0)))
	_loft(blobs, [[1.0, 0.0], [0.97, 0.022], [0.9, 0.032], [0.0, 0.03]])
	_close()
	_save("finale_seal_splash")
	# The pieces: each half of a point is cut twice across, none alike.
	_begin()
	var points := _star(0.52, 0.27)
	var number := 0
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var cuts_a := [0.0, 0.3 + 0.12 * sin(i * 2.0), 0.68 + 0.1 * sin(i * 3.1), 1.0]
		var cuts_b := [0.0, 0.34 + 0.14 * sin(i * 1.7 + 1.0), 0.7 + 0.12 * sin(i * 2.3 + 2.0), 1.0]
		for k in 3:
			var shape: Array = [a * cuts_a[k], a * cuts_a[k + 1], b * cuts_b[k + 1], b * cuts_b[k]] if k > 0 else [Vector2.ZERO, a * cuts_a[1], b * cuts_b[1]]
			_loose(shape, 0.075, number)
			number += 1
	_close()
	for i in 20:
		var at := Vector2.from_angle(TAU * i / 20.0 + 0.1) * (0.2 + 0.2 * fposmod(i * 0.618, 1.0))
		var long: float = [0.07, 0.045, 0.03][i % 3]
		var along := Vector2.from_angle(i * 2.4)
		_loose([at - along * long, at + along.orthogonal() * long * 0.25, at + along * long, at - along.orthogonal() * long * 0.25], 0.02, i * 7)
	_close()
	_save("finale_seal_shards")


## A loose flat piece of the seal.
func _loose(shape: Array, thick: float, number: int) -> void:
	var middle := Vector2.ZERO
	for p: Vector2 in shape:
		middle += p / shape.size()
	var at := FLAT * Vector3(middle.x, middle.y, 0.0)
	_piece(at, fposmod(number * 0.381966, 1.0), func() -> void:
		_place = Transform3D(FLAT, at)
		_prism(shape.map(func(p: Vector2) -> Vector2: return (p - middle) * 0.98), thick))


# --- The grimoire --------------------------------------------------------------------------------

func _book() -> void:
	# One half of the open book, hinged at x = 0, its page to +Z. The left half is the same thing mirrored (_mirror).
	const WIDE := 0.5
	const HALF := 0.36
	_begin()
	_plate([Vector2(0.0, -HALF), Vector2(WIDE, -HALF), Vector2(WIDE, HALF), Vector2(0.0, HALF)], -0.03, 0.022)
	_close()
	_save("finale_book_cover")
	_begin()
	for y: float in [-HALF, HALF]:  # the gold trim round the cover
		_place = Transform3D(Basis.IDENTITY, Vector3(WIDE / 2.0, y, -0.03))
		_box(Vector3(WIDE + 0.02, 0.016, 0.034))
	_place = Transform3D(Basis.IDENTITY, Vector3(WIDE, 0.0, -0.03))
	_box(Vector3(0.016, HALF * 2.0 + 0.016, 0.034))
	for s: float in [-1.0, 1.0]:
		var c := Vector2(WIDE + 0.014, s * (HALF + 0.014))
		_place = Transform3D.IDENTITY
		_plate([c, c + Vector2(-0.15, 0.0), c + Vector2(-0.115, -s * 0.03), c + Vector2(-0.075, -s * 0.03), c + Vector2(-0.03, -s * 0.075),
				c + Vector2(-0.03, -s * 0.115), c + Vector2(0.0, -s * 0.15)], -0.012, 0.012)
		_place = Transform3D(Basis.IDENTITY, Vector3(c.x - 0.024, c.y - s * 0.024, 0.0))
		_loft(PackedVector2Array(_corners(8, 0.017)), [[1.0, 0.0], [0.6, 0.014], [0.0, 0.016]])
	_place = Transform3D(Basis.IDENTITY, Vector3(WIDE + 0.008, 0.0, -0.02))  # a clasp at the edge
	_plate([Vector2(-0.02, -0.06), Vector2(0.02, -0.035), Vector2(0.02, 0.035), Vector2(-0.02, 0.06)], 0.0, 0.03)
	_close()
	_save("finale_book_trim")
	# The pile of pages: rounded towards the fold, its edges in cream, the open page dark as a night sky.
	_begin()
	for layer in 3:
		_page_block(0.465 - layer * 0.008, HALF - 0.03 - layer * 0.006, -0.016 + layer * 0.014, 0.012)
	_close()
	_save("finale_book_paper")
	_begin()
	_sheet(0.012, 0.443, -HALF + 0.05, HALF - 0.05, 0.004)
	_close()
	_save("finale_book_page")
	# Drawn on the page in gold: a double frame, a night chart, written lines.
	_begin()
	for frame: Array in [[0.045, 0.425, HALF - 0.07, 0.005], [0.057, 0.413, HALF - 0.082, 0.0022]]:
		_on_page(PackedVector2Array([Vector2(frame[0], -frame[2]), Vector2(frame[1], -frame[2]), Vector2(frame[1], frame[2]), Vector2(frame[0], frame[2]), Vector2(frame[0], -frame[2])]), frame[3])
	for r: float in [0.075, 0.066, 0.034]:
		_on_page(_ring_line(Vector2(0.345, 0.17), r, 28), 0.003 if r != 0.066 else 0.0015)
	_on_page(_closed(_moved(_star(0.06, 0.025), Vector2(0.345, 0.17))), 0.0025)
	for row in 9:
		var to: float = [0.395, 0.385, 0.33][row % 3]
		_on_page(PackedVector2Array([Vector2(0.285, 0.05 - row * 0.034), Vector2(to, 0.05 - row * 0.034)]), 0.0032)
	for i in 5:  # a constellation down the inner side
		var stars := [Vector2(0.09, 0.24), Vector2(0.18, 0.18), Vector2(0.11, 0.05), Vector2(0.2, -0.08), Vector2(0.12, -0.22)]
		if i < 4:
			_on_page(PackedVector2Array([stars[i], stars[i + 1]]), 0.0016)
		_on_page(_closed(_moved(_star(0.014, 0.005), stars[i])), 0.004)
	_close()
	_save("finale_book_lines")
	for part in ["cover", "trim", "paper", "page", "lines"]:
		_mirror("finale_book_" + part)
	_begin()
	_place = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.045))  # the back of the book with its bands
	_box(Vector3(0.05, HALF * 2.0 + 0.02, 0.03))
	for y: float in [-0.3, -0.17, 0.17, 0.3]:
		_place = Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.045))
		_box(Vector3(0.062, 0.022, 0.044))
	for y: float in [-1.0, 1.0]:
		_place = Transform3D(Basis.IDENTITY, Vector3(0.0, y * (HALF + 0.02), -0.02))
		_plate([Vector2(-0.05, -y * 0.02), Vector2(0.05, -y * 0.02), Vector2(0.0, y * 0.075)], 0.0, 0.03)
	_close()
	_save("finale_book_spine")


## Saves the mirror image (left and right swapped) of a saved mesh as `<mesh_name>_left`: a node scaled by -1 would
## turn its faces inside out for the shaders.
func _mirror(mesh_name: String) -> void:
	var from: ArrayMesh = load("%s/%s.res" % [OUT, mesh_name])
	var to := ArrayMesh.new()
	for surface in from.get_surface_count():
		var data := from.surface_get_arrays(surface)
		for list: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
			var points: PackedVector3Array = data[list]
			for i in points.size():
				points[i].x = -points[i].x
			data[list] = points
		var tangents: PackedFloat32Array = data[Mesh.ARRAY_TANGENT]
		for i in range(0, tangents.size(), 4):
			tangents[i] = -tangents[i]
		data[Mesh.ARRAY_TANGENT] = tangents
		var order := PackedInt32Array() if data[Mesh.ARRAY_INDEX] == null else data[Mesh.ARRAY_INDEX] as PackedInt32Array
		if order.is_empty():
			order = PackedInt32Array(range((data[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		for i in range(0, order.size(), 3):
			var keep := order[i]
			order[i] = order[i + 1]
			order[i + 1] = keep
		data[Mesh.ARRAY_INDEX] = order
		to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	print("%s_left: %s" % [mesh_name, error_string(ResourceSaver.save(to, "%s/%s_left.res" % [OUT, mesh_name], ResourceSaver.FLAG_COMPRESS))])


## How far the open page stands out at distance `x` from the fold.
func _swell(x: float) -> float:
	return 0.018 + 0.032 * sin(clampf(x / 0.46, 0.0, 1.0) * PI * 0.85 + 0.25)


func _sheet(from: float, to: float, low: float, high: float, lift: float) -> void:
	_place = Transform3D.IDENTITY
	for i in 10:
		var x0 := lerpf(from, to, i / 10.0)
		var x1 := lerpf(from, to, (i + 1) / 10.0)
		_face(PackedVector2Array([Vector2(x0, low), Vector2(x1, low), Vector2(x1, high), Vector2(x0, high)]),
				PackedFloat32Array([_swell(x0) + lift, _swell(x1) + lift, _swell(x1) + lift, _swell(x0) + lift]))


func _page_block(wide: float, half: float, at: float, thick: float) -> void:
	_place = Transform3D(Basis.IDENTITY, Vector3(wide / 2.0, 0.0, at + 0.006))
	_box(Vector3(wide, half * 2.0, thick * 0.85))
	if at > 0.0:
		_sheet(0.0, wide, -half, half, 0.0)


## A gold line on the bent page.
func _on_page(line: PackedVector2Array, wide: float) -> void:
	_place = Transform3D.IDENTITY
	for i in line.size() - 1:
		var steps := maxi(1, ceili(absf(line[i + 1].x - line[i].x) / 0.05))
		for k in steps:
			var a := line[i].lerp(line[i + 1], float(k) / steps)
			var b := line[i].lerp(line[i + 1], float(k + 1) / steps)
			var side := (b - a).normalized().orthogonal() * wide / 2.0
			var along := (b - a).normalized() * wide * 0.4
			var c := PackedVector2Array([a - side - along, b - side + along, b + side + along, a + side - along])
			var z := PackedFloat32Array()
			for p in c:
				z.append(_swell(p.x) + 0.007)
			_face(c, z)


# --- The halo --------------------------------------------------------------------------------------

func _halo() -> void:
	# Upright rings, 1 m wide, front to +Z. The head goes in front of the middle.
	_begin()
	_place = Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.012))
	_loft(PackedVector2Array(_corners(64, 0.43)), [[1.0, 0.0], [0.0, 0.0]])
	_close()
	_save("finale_halo_night")
	_begin()
	_upright_band(0.47, 0.425, 0.03, 0.008)
	for i in 60:
		var out := Vector2.from_angle(TAU * i / 60.0)
		_place = Transform3D.IDENTITY
		_stroke(out * (0.40 if i % 5 else 0.385), out * 0.415, 0.0, 0.008, 0.004 if i % 5 else 0.007)
	for i in 5:  # five teacups ride on the outer ring
		var a := PI / 2.0 + TAU * (i + 0.5) / 5.0
		_cup(Transform3D(Basis(Vector3.BACK, a - PI / 2.0), Vector3(cos(a), sin(a), 0.0) * 0.478))
	for i in 5:
		var a := PI / 2.0 + TAU * i / 5.0
		_place = Transform3D(Basis(Vector3.BACK, a - PI / 2.0), Vector3(cos(a), sin(a), 0.0) * 0.47)
		_plate([Vector2(-0.03, 0.0), Vector2(0.03, 0.0), Vector2(0.0, 0.1)], 0.0, 0.022)
	_close()
	_save("finale_halo_outer")
	_begin()
	_upright_band(0.365, 0.34, 0.024, 0.006)
	for i in 30:
		var a := TAU * i / 30.0
		_place = Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0.0) * 0.372)
		_box(Vector3(0.022, 0.032, 0.02))
	for i in 5:  # the pointers of an astrolabe: bent blades that name the stars
		var a := TAU * i / 5.0
		_place = Transform3D(Basis(Vector3.BACK, a), Vector3.ZERO)
		_plate([Vector2(0.345, -0.03), Vector2(0.345, 0.03), Vector2(0.235, 0.05)], 0.004, 0.01)
	_close()
	_save("finale_halo_gear")
	_begin()
	_place = Transform3D(Basis.IDENTITY, Vector3(0.07, 0.0, 0.0))  # the ring of the sun's way: off the middle
	_upright_band(0.29, 0.272, 0.016, 0.004)
	_place = Transform3D.IDENTITY
	for i in 12:
		var a := TAU * i / 12.0
		_stroke(Vector2(0.07, 0) + Vector2.from_angle(a) * 0.245, Vector2(0.07, 0) + Vector2.from_angle(a) * 0.272, 0.0, 0.006, 0.006)
	_close()
	_save("finale_halo_sun")
	_begin()
	_place = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0))
	_ribbon(PackedVector2Array(_corners(72, 0.448)), 1.0, 0.985, 0.0, 0.018)
	_ribbon(PackedVector2Array(_corners(72, 0.32)), 1.0, 0.985, -0.006, -0.002)
	for i in 14:
		var a := TAU * i * 0.381966
		var far := 0.2 + 0.19 * fposmod(i * 0.618, 1.0)
		_loft(_moved(_star(0.016 if i % 3 else 0.026, 0.006 if i % 3 else 0.009), Vector2.from_angle(a) * far), [[1.0, -0.006], [1.0, -0.004]])
		_face(_moved(_star(0.016 if i % 3 else 0.026, 0.006 if i % 3 else 0.009), Vector2.from_angle(a) * far), PackedFloat32Array(), -0.004)
	_close()
	_save("finale_halo_stars")


## A small cup with a saucer and a handle, standing on y = 0.
func _cup(at: Transform3D) -> void:
	_place = at
	_plate([Vector2(-0.045, 0.0), Vector2(0.045, 0.0), Vector2(0.032, 0.012), Vector2(-0.032, 0.012)], 0.0, 0.03)
	_plate([Vector2(-0.016, 0.014), Vector2(0.016, 0.014), Vector2(0.032, 0.036), Vector2(0.036, 0.064), Vector2(-0.036, 0.064), Vector2(-0.032, 0.036)], 0.0, 0.03)
	_place = at
	for i in 5:
		var a := -PI / 2.0 + PI * i / 5.0
		var b := a + PI / 5.0
		_stroke(Vector2(0.034, 0.042) + Vector2.from_angle(a) * 0.017, Vector2(0.034, 0.042) + Vector2.from_angle(b) * 0.017, -0.004, 0.006, 0.008)


func _upright_band(outer: float, inner: float, deep: float, bevel: float) -> void:
	var keep := _place
	_place = keep * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	_band(outer, inner, deep, bevel)
	_place = keep


# --- The loose paper ------------------------------------------------------------------------------

enum { PAPER, PAPER_EDGE, WRITING, PETAL, PETAL_CORE, GLASS_RED, GLASS_GOLD, GLASS_NIGHT, EMBER, CONFETTI, CONFETTI_PALE, ASH }
enum { PAGE, LEAF, SHARD, SPARK }

func _pages() -> void:
	# Thrown out of the middle by the blow. `way` is where a piece would come to rest.
	_begin()
	for i in 44:
		var a := TAU * i * 0.381966
		var up := _rng.randf_range(0.8, 5.2)
		_scrap(PAGE, Vector3(cos(a), 0, sin(a)) * _rng.randf_range(3.0, 9.5) + UP * up, _rng.randf_range(0.6, 1.4), 0.0, _rng.randf_range(0.8, 1.0))
		var s: float = [0.52, 0.36, 0.24][i % 3]
		var h := s * 1.35
		_flat(_grid_page(s + 0.03, h + 0.03), PAPER_EDGE, 0.0)
		_flat(_grid_page(s, h), PAPER, 0.004)
		_flat(_grid_page(s, h), PAPER, -0.004)
		for row in 5:
			var y := h * (0.32 - row * 0.15)
			_flat([PackedVector2Array([Vector2(-s * 0.36, y - 0.008), Vector2(s * (0.36 if row % 3 != 2 else 0.1), y - 0.008), Vector2(s * (0.36 if row % 3 != 2 else 0.1), y + 0.008), Vector2(-s * 0.36, y + 0.008)])], WRITING, 0.009)
	for i in 84:
		var a := TAU * i * 0.381966 + 0.7
		_scrap(LEAF, Vector3(cos(a), 0, sin(a)) * _rng.randf_range(1.5, 8.0) + UP * _rng.randf_range(0.6, 6.0), _rng.randf_range(0.8, 2.2), _rng.randf_range(0.0, 0.05), _rng.randf_range(0.6, 0.98))
		var s: float = [0.17, 0.11, 0.075][i % 3]
		_flat(_petal(s), PETAL, 0.0)
	for i in 72:
		var a := TAU * i * 0.381966 + 1.9
		_scrap(SHARD, Vector3(cos(a), 0, sin(a)) * _rng.randf_range(4.0, 11.0) + UP * _rng.randf_range(0.3, 4.5), _rng.randf_range(1.0, 3.0), 0.0, _rng.randf_range(0.35, 0.7))
		var s: float = [0.42, 0.24, 0.13][0 if i % 9 == 0 else (1 if i % 3 == 0 else 2)]
		var shape := PackedVector2Array([Vector2(-s, -s * 0.1), Vector2(-s * 0.1, -s * _rng.randf_range(0.2, 0.4)), Vector2(s, s * 0.05), Vector2(s * 0.1, s * _rng.randf_range(0.2, 0.45))])
		_flat([shape], PETAL_CORE, 0.0)
		for side: float in [-0.004, 0.004]:
			_flat([_scaled(shape, 0.8)], [GLASS_RED, GLASS_GOLD, GLASS_NIGHT, GLASS_RED][i % 4], side)
	for i in 70:
		var a := TAU * i * 0.381966 + 0.2
		_scrap(SPARK, Vector3(cos(a), 0, sin(a)) * _rng.randf_range(1.0, 7.0) + UP * _rng.randf_range(1.0, 7.0), _rng.randf_range(1.0, 2.0), _rng.randf_range(0.0, 0.08), _rng.randf_range(0.4, 0.8))
		var s := _rng.randf_range(0.02, 0.045)
		_flat([PackedVector2Array([Vector2(0, -s), Vector2(s * 0.6, 0), Vector2(0, s), Vector2(-s * 0.6, 0)])], EMBER, 0.0)
	_save_loose("finale_pages_burst")
	# The quiet snowfall: `way` is where a piece is half way through its fall.
	_begin()
	for i in 480:
		var a := TAU * i * 0.381966
		var out := 11.0 * sqrt((i + 0.5) / 480.0)
		var from := _rng.randf_range(0.0, 0.45)
		_scrap(LEAF, Vector3(cos(a) * out, _rng.randf_range(0.4, 4.6), sin(a) * out + 1.5), _rng.randf_range(0.5, 1.6), from, minf(from + _rng.randf_range(0.45, 0.6), 1.0))
		if i % 4 == 0:
			var s := _rng.randf_range(0.025, 0.05)
			_flat([PackedVector2Array([Vector2(-s, -s * 0.3), Vector2(s * 0.2, -s), Vector2(s, s * 0.2), Vector2(-s * 0.1, s)])], ASH, 0.0)
		elif i % 4 == 1:
			var s: float = [0.15, 0.115, 0.085][i % 3]
			_flat(_petal(s), PETAL, 0.0)
		elif i % 12 == 2:
			var s := _rng.randf_range(0.11, 0.17)
			_flat(_grid_page(s, s * 1.35), PAPER, 0.0)
		else:
			var s: float = [0.075, 0.055, 0.04][i % 3]
			_flat([PackedVector2Array([Vector2(-s, -s * 0.55), Vector2(s, -s * 0.55), Vector2(s, s * 0.55), Vector2(-s, s * 0.55)])], CONFETTI if i % 3 else CONFETTI_PALE, 0.0)
	_save_loose("finale_pages_snow")


## One petal of a blossom: a narrow foot, wide near the top, one notch between two round lobes. In strips from foot to
## top, so the shader can curl it.
func _petal(s: float) -> Array:
	var out := []
	var ys: Array[float] = [-1.0, -0.7, -0.3, 0.15, 0.5, 0.72]
	var wide: Array[float] = [0.05, 0.24, 0.48, 0.64, 0.66, 0.58]
	for i in ys.size() - 1:
		out.append(PackedVector2Array([Vector2(-wide[i], ys[i]) * s, Vector2(wide[i], ys[i]) * s, Vector2(wide[i + 1], ys[i + 1]) * s, Vector2(-wide[i + 1], ys[i + 1]) * s]))
	for side: float in [-1.0, 1.0]:
		out.append(PackedVector2Array([Vector2(0, 0.72) * s, Vector2(side * 0.58, 0.72) * s, Vector2(side * 0.45, 0.92) * s, Vector2(side * 0.27, 1.0) * s, Vector2(side * 0.1, 0.92) * s]))
	return out


## A page as strips, so the shader can bend it.
func _grid_page(wide: float, high: float) -> Array:
	var out := []
	for i in 4:
		var y0 := high * (i / 4.0 - 0.5)
		var y1 := high * ((i + 1) / 4.0 - 0.5)
		out.append(PackedVector2Array([Vector2(-wide / 2, y0), Vector2(wide / 2, y0), Vector2(wide / 2, y1), Vector2(-wide / 2, y1)]))
	return out


var _now: Array = []

## The next loose piece: its kind, where to, how often it turns, and its own start and end (shares of the time).
func _scrap(kind: int, way: Vector3, turns: float, from: float, to: float) -> void:
	var axis := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized() * turns
	_now = [way, _rng.randf(), axis, kind, from, to]


func _flat(shapes: Array, tone: int, z: float) -> void:
	for shape: PackedVector2Array in shapes:
		for i in shape.size() - 2:
			for p: Vector2 in [shape[0], shape[i + 1], shape[i + 2]]:
				_v.append(Vector3(p.x, p.y, z))
				_way.append_array([_now[0].x, _now[0].y, _now[0].z, _now[1]])
				_spin.append_array([_now[2].x, _now[2].y, _now[2].z, 0.0])
				_kind.append_array([tone, _now[3], _now[4], _now[5]])


func _save_loose(mesh_name: String) -> void:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	var normals := PackedVector3Array()
	normals.resize(_v.size())
	normals.fill(Vector3.BACK)
	data[Mesh.ARRAY_VERTEX] = _v
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_CUSTOM0] = _way
	data[Mesh.ARRAY_CUSTOM1] = _spin
	data[Mesh.ARRAY_CUSTOM2] = _kind
	var floats := Mesh.ARRAY_CUSTOM_RGBA_FLOAT
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {},
			floats << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | floats << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT | floats << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	_mesh.custom_aabb = AABB(Vector3(-14, -1, -14), Vector3(28, 12, 28))
	var error := ResourceSaver.save(_mesh, "%s/%s.res" % [OUT, mesh_name], ResourceSaver.FLAG_COMPRESS)
	print("%s: %d triangles, %s" % [mesh_name, _v.size() / 3, error_string(error)])
	for list in [_v, _way, _spin, _kind]:
		list.clear()


# --- Shapes ---------------------------------------------------------------------------------------

func _star(outer: float, inner: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 10:
		out.append(Vector2.from_angle(PI / 2.0 + TAU * i / 10.0) * (outer if i % 2 == 0 else inner))
	return out


## The outline with its corners cut round, `times` over.
func _soft(shape: PackedVector2Array, times: int) -> PackedVector2Array:
	for t in times:
		var next := PackedVector2Array()
		for i in shape.size():
			var a := shape[i]
			var b := shape[(i + 1) % shape.size()]
			next.append(a.lerp(b, 0.22))
			next.append(a.lerp(b, 0.78))
		shape = next
	return shape


func _moved(shape: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return PackedVector2Array(Array(shape).map(func(p: Vector2) -> Vector2: return p + by))


func _scaled(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	return PackedVector2Array(Array(shape).map(func(p: Vector2) -> Vector2: return p * by))


func _closed(shape: PackedVector2Array) -> PackedVector2Array:
	return shape + PackedVector2Array([shape[0]])


func _ring_line(at: Vector2, radius: float, count: int) -> PackedVector2Array:
	return _closed(_moved(PackedVector2Array(_corners(count, radius)), at))


## The outline at several sizes and heights ([share of its size, z], outside first), joined to one surface.
func _loft(shape: PackedVector2Array, profile: Array) -> void:
	var middle := Vector2.ZERO
	for p in shape:
		middle += p / shape.size()
	for k in profile.size() - 1:
		var s0: float = profile[k][0]
		var s1: float = profile[k + 1][0]
		for i in shape.size():
			var a := shape[i] - middle
			var b := shape[(i + 1) % shape.size()] - middle
			var c := [Vector3(a.x * s0, a.y * s0, profile[k][1]), Vector3(b.x * s0, b.y * s0, profile[k][1]),
					Vector3(b.x * s1, b.y * s1, profile[k + 1][1]), Vector3(a.x * s1, a.y * s1, profile[k + 1][1])]
			for j in 4:
				c[j] += Vector3(middle.x, middle.y, 0.0)
			var n: Vector3 = (c[2] - c[0]).cross(c[3] - c[1]).normalized()
			if n.is_zero_approx():
				n = Vector3.BACK
			_quad([[c[0], n, Vector2.ZERO], [c[1], n, Vector2.ZERO], [c[2], n, Vector2.ZERO], [c[3], n, Vector2.ZERO]])


## A raised line along an outline, between two of its sizes.
func _ribbon(shape: PackedVector2Array, outer: float, inner: float, low: float, high: float) -> void:
	_loft(shape, [[outer, low], [outer - (outer - inner) * 0.2, high], [inner + (outer - inner) * 0.2, high], [inner, low]])


## A straight raised line.
func _stroke(a: Vector2, b: Vector2, low: float, high: float, wide := 0.02) -> void:
	var side := (b - a).normalized().orthogonal() * wide / 2.0
	_loft(PackedVector2Array([a + side, b + side, b - side, a - side]), [[1.0, low], [1.0, high], [0.0, high]])


## A cut stone.
func _spike(at: Vector2, radius: float, high: float) -> void:
	_loft(_moved(PackedVector2Array(_corners(4, radius)), at), [[1.0, 0.03], [0.5, high], [0.0, high]])


## A flat plate at height `z` over the place, drawn like _prism.
func _plate(outline: Array, z: float, thick: float) -> void:
	var keep := _place
	_place = _place * Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
	_prism(outline, thick)
	_place = keep


## A flat face to +Z: a fan round its middle, with a height for each corner.
func _face(shape: PackedVector2Array, heights := PackedFloat32Array(), z := 0.0) -> void:
	var middle := Vector3.ZERO
	var points: Array[Vector3] = []
	for i in shape.size():
		points.append(Vector3(shape[i].x, shape[i].y, heights[i] if not heights.is_empty() else z))
		middle += points[i] / shape.size()
	for i in points.size():
		var b := points[(i + 1) % points.size()]
		var n := (points[i] - middle).cross(b - middle).normalized()
		n = n if n.z >= 0.0 else -n
		_triangle([middle, n, Vector2.ZERO], [points[i], n, Vector2.ZERO], [b, n, Vector2.ZERO])

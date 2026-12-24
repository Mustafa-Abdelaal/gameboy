extends SceneTree
## Builds the paper meshes of Alice's pop-up storybook arena and saves them in assets/props/storybook/*.res.
## The scene that uses them, with colours and movement: content/presentation/stage_sets/storybook.tscn.
## Run after a change of shape: tools/godot.sh headless -s res://tools/fx/make_storybook_meshes.gd
##
## The arena stands around the enemies: its middle is between them, +Z points to the hero, metres. Everything is a flat
## card: an outline, a tone (a number in the material's list) and a depth before its panel. Every card is cut along
## the same cracks, so the arena can break into pieces. What each vertex carries is written in the shader
## (game/battle/stage_sets/storybook_paper.gdshader).

const OUT := "res://assets/props/storybook"
enum { CREAM, CREAM_DARK, CRIMSON, CRIMSON_DARK, GOLD, GOLD_DARK, SILVER, SLATE, SLATE_DARK, NAVY, INK, WINDOW, ETCH, ETCH_RED, STAR, BACK, SKY_1, SKY_2, SKY_3, ROSE }
const DOME := 17.0          # metres from the middle to the sky
const DOME_AT := Vector3(0, 0, 2.5)
const NEVER := 1.5          # a crack that only shows when everything breaks

var _rng := RandomNumberGenerator.new()
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _custom: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
# The panel being built.
var _at: Transform3D            # x to the right, y up, z to the front
var _delay := 0.0
var _fold := 0.0
var _high := 1.0
var _cells: Array[Dictionary] = []  # {shape: PackedVector2Array, middle: Vector2, number: float}
var _gear := Vector3.ZERO       # middle and speed of the gear being drawn
var _count := 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_rng.seed = 7
	_floor()
	_save("storybook_floor")
	_walls()
	_save("storybook_walls")
	_sky()
	_save("storybook_sky")
	print("make_storybook_meshes: RESULT ok")
	quit()


# --- The floor: an open book on a dark table ----------------------------------------------------

func _floor() -> void:
	_at = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, 0.012, 0))  # up on the page = away from the hero
	_fold = 0.0
	_high = 1.0
	var table := _circle(DOME + 0.5, 40)
	_cut(Rect2(-18, -18, 36, 36), 100)
	for cell in _cells:
		cell["delay"] = clampf(cell["middle"].length() / DOME, 0.0, 1.0) * 0.55
	_card(table, NAVY, 0.0)
	for r: float in [16.2, 15.6]:
		_hoop(Vector2.ZERO, r, 0.05, GOLD_DARK, 0.004, 48)
	# The cover, its gold edge, the pile of pages and the two open pages.
	var cover := _rect(-10.6, -12.2, 21.2, 20.6)
	_card(_moved(cover, Vector2(0.25, -0.3)), INK, 0.004)
	_card(cover, GOLD, 0.008)
	_card(_inset(cover, 0.16), CRIMSON, 0.012)
	for corner in [Vector2(-10.6, -12.2), Vector2(10.6, -12.2), Vector2(10.6, 8.4), Vector2(-10.6, 8.4)]:
		var s := Vector2(signf(-corner.x), 1.0 if corner.y < 0.0 else -1.0)
		_card(PackedVector2Array([corner, corner + Vector2(2.0 * s.x, 0), corner + Vector2(0, 2.0 * s.y)]), GOLD, 0.015)
	for side: float in [-1.0, 1.0]:
		var page := _rect(0.0 if side > 0.0 else -9.9, -11.5, 9.9, 19.2)
		_card(page, GOLD_DARK, 0.018)
		var top := _rect(0.12 if side > 0.0 else -9.6, -11.3, 9.48, 18.8)
		_card(top, ROSE, 0.022)
		_card(_rect(0.0 if side > 0.0 else -0.55, -11.3, 0.55, 18.8), GOLD_DARK, 0.026)  # the shadow in the fold of the book
		var frame := _rect(0.95 if side > 0.0 else -9.15, -10.8, 8.2, 17.8)
		_frame(frame, 0.09, GOLD, 0.03)
		_frame(_inset(frame, 0.22), 0.035, CRIMSON, 0.03)
	# Written lines and a small picture on the pages, as in a real book.
	for side: float in [-1.0, 1.0]:
		for row in 7:
			for block: Array in [[-10.0, 1.0], [5.0, -1.0]]:
				var y: float = block[0] + row * 0.42 * block[1]
				if block[0] > 0.0 and row > 1:
					continue
				var from := 1.7 if row else 2.6
				_line(Vector2(side * from, y), Vector2(side * (8.4 if row % 3 != 2 else 6.6), y), 0.1, CRIMSON_DARK, 0.03)
		_card(_moved(_star(0.4, 0.17, 5), Vector2(side * 2.0, -10.0)), CRIMSON, 0.031)
	# The night map under the enemies: dark, with the seal glowing on it.
	_card(_circle(6.15, 48), GOLD, 0.031)
	_card(_circle(5.98, 48), CRIMSON_DARK, 0.032)
	_card(_circle(5.2, 48), SLATE_DARK, 0.033)
	_hoop(Vector2.ZERO, 5.62, 0.05, ETCH, 0.038, 48)
	_hoop(Vector2.ZERO, 5.2, 0.1, GOLD, 0.036, 48)
	for i in 40:
		var a := TAU * i / 40.0
		_line(Vector2.from_angle(a) * 5.34, Vector2.from_angle(a) * (5.5 if i % 4 else 5.9), 0.06, GOLD, 0.036)
	for i in 5:
		_card(_moved(_star(0.5, 0.21, 5), Vector2.from_angle(TAU * (i + 0.5) / 5.0 + PI / 2.0) * 4.0), GOLD, 0.036)
	_card(_star(5.05, 1.95, 5), CRIMSON_DARK, 0.034)
	_path(_star(5.05, 1.95, 5), 0.1, ETCH, 0.038)
	_hoop(Vector2.ZERO, 1.7, 0.07, ETCH, 0.038, 32)
	_hoop(Vector2.ZERO, 1.45, 0.03, ETCH, 0.038, 32)
	_cracks(_circle(DOME, 40), 0.022, 0.045)


# --- The walls ----------------------------------------------------------------------------------

func _walls() -> void:
	# Low in front, the great border planes behind them, the castle and the far hills over everything.
	for side: float in [-1.0, 1.0]:
		_panel(30.0 * side, 14.0, 0.5, 2.2, 0.0, 4.0)
		_clouds(2.9, 0.9, 2)
		_panel(58.0 * side, 9.2, 0.42, 5.4, 2.6, 5.0)
		_plane(3.4, 5.4, 0 if side < 0.0 else 1)
		_panel(92.0 * side, 8.0, 0.36, 6.2, 3.0, 6.0)
		_plane(3.7, 6.2, 2 if side < 0.0 else 3)
		_panel(127.0 * side, 8.4, 0.3, 7.0, 3.4, 6.0)
		_plane(3.9, 7.0, 4 if side < 0.0 else 5)
		_panel(74.0 * side, 7.4, 0.2, 2.9, 0.0, 3.0)
		_trees(3 if side < 0.0 else 2, side)
		_panel(110.0 * side, 7.0, 0.16, 3.4, 0.0, 3.0)
		if side < 0.0:
			_clockwork()
		else:
			_trees(3, side)
		_panel(143.0 * side, 7.3, 0.12, 3.0, 0.0, 3.0)
		_clouds(2.4, 0.9, 1)
		_panel(108.0 * side, 11.8, 0.5, 8.6, 4.0, 6.0)
		_hills(7.0, 8.6, side)
		_panel(68.0 * side, 12.4, 0.52, 7.0, 0.0, 6.0)
		_hills(7.0, 7.0, -side)
	_panel(180.0, 6.9, 0.1, 3.6, 0.0, 5.0)
	_gatehouse()
	_panel(180.0, 8.8, 0.28, 8.8, 4.2, 9.0)
	_castle()
	_panel(180.0, 11.0, 0.46, 11.2, 5.2, 8.0)
	_spires()
	_panel(180.0, 13.0, 0.54, 7.0, 0.0, 6.0)
	_hills(10.0, 7.0, 1.0)


## A thin upright page with a gold and a silver border, an etched seal and a constellation.
func _plane(wide: float, high: float, which: int) -> void:
	var shape := PackedVector2Array([Vector2(-wide / 2, 0), Vector2(wide / 2, 0), Vector2(wide / 2, high * 0.8), Vector2(wide * 0.3, high * 0.92),
			Vector2(0, high), Vector2(-wide * 0.3, high * 0.92), Vector2(-wide / 2, high * 0.8)])
	_card(_moved(shape, Vector2(0.14, -0.1)), INK, -0.05)
	_card(shape, GOLD, 0.0)
	_card(_inset(shape, 0.11), SLATE_DARK, 0.02)
	_card(_inset(shape, 0.17), SILVER, 0.03)
	var inside := _inset(shape, 0.24)
	_card(inside, CRIMSON_DARK if which % 2 == 0 else SLATE, 0.04)
	# A lower field in the lighter tone, cut off slantwise: one clear light and one clear dark area.
	var low := Geometry2D.intersect_polygons(inside, PackedVector2Array([Vector2(-9, -1), Vector2(9, -1), Vector2(9, high * 0.3), Vector2(-9, high * 0.42)]))
	for part in low:
		_card(part, CRIMSON if which % 2 == 0 else SLATE_DARK, 0.05)
	var at := Vector2(0, high * 0.56)
	var r := wide * 0.31
	_hoop(at, r, 0.08, ETCH, 0.08, 36)
	_hoop(at, r * 0.86, 0.035, ETCH, 0.08, 36)
	match which % 3:
		0:
			_path(_moved(_star(r * 0.8, r * 0.33, 5), at), 0.06, ETCH, 0.08)
		1:
			for i in 3:
				_path(_moved(_turned(_rect(-r * 0.42, -r * 0.42, r * 0.84, r * 0.84), i * PI / 6.0), at), 0.045, ETCH, 0.08)
		2:
			for i in 8:
				var way := Vector2.from_angle(TAU * i / 8.0)
				_line(at + way * r * 0.25, at + way * r * (0.78 if i % 2 == 0 else 0.55), 0.055, ETCH, 0.08)
			_hoop(at, r * 0.25, 0.05, ETCH, 0.08, 16)
	for i in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		_line(at + way * r * 1.08, at + way * r * (1.2 if i % 3 else 1.32), 0.05, ETCH, 0.08)
	# The constellation: stars joined by lines, below the seal.
	var last := Vector2.INF
	for i in 5:
		var star := Vector2(lerpf(-0.36, 0.36, i / 4.0) * wide, high * (0.13 + 0.12 * absf(sin(i * 2.1 + which))))
		if last != Vector2.INF:
			_line(last, star, 0.03, ETCH, 0.08)
		_card(_moved(_star(0.2 if i % 2 else 0.14, 0.07, 5), star), STAR, 0.09)
		last = star
	_cracks(shape, 0.02, 0.1)


func _castle() -> void:
	var wall := PackedVector2Array([Vector2(-4.4, 0), Vector2(4.4, 0), Vector2(4.4, 3.3)])
	for i in 9:  # battlements
		var x := 4.4 - i * 0.98
		wall.append_array([Vector2(x, 3.8), Vector2(x - 0.5, 3.8), Vector2(x - 0.5, 3.3), Vector2(x - 0.98, 3.3)])
	wall.append(Vector2(-4.4, 3.3))
	_paper(wall, CREAM, GOLD, 0.0)
	_card(_rect(-4.25, 0, 8.5, 1.0), CREAM_DARK, 0.05)
	_line(Vector2(-4.25, 1.0), Vector2(4.25, 1.0), 0.06, GOLD, 0.06)
	for x: float in [-3.2, -1.9, 1.9, 3.2]:
		_window(Vector2(x, 1.9), 0.4, 0.8, 0.06)
	for tower: Array in [[-3.6, 1.7, 5.0, 2.1, 0.12], [3.6, 1.7, 5.4, 2.1, 0.12], [-1.55, 1.3, 5.9, 1.9, 0.2], [1.6, 1.3, 5.5, 1.9, 0.2]]:
		_tower(tower[0], tower[1], tower[2], tower[3], tower[4])
	# The clock over the gate: a gear that turns.
	_tower(0.0, 2.3, 5.6, 2.9, 0.3)
	var at := Vector2(0, 4.5)
	_card(_moved(_circle(0.98, 28), at), GOLD, 0.42)
	_card(_moved(_circle(0.86, 28), at), CREAM, 0.44)
	_wheel(at, 0.66, 10, CRIMSON, 0.05, 0.46)
	_hoop(at, 0.78, 0.03, ETCH, 0.48, 28)
	_cracks(_rect(-4.3, 0, 8.6, 8.4), 0.018, 0.52)
	_card(_moved(_star(0.4, 0.17, 5), at), GOLD, 0.5)


func _gatehouse() -> void:
	for x: float in [-3.9, 3.9]:
		var fence := PackedVector2Array([Vector2(x - 1.5, 0), Vector2(x + 1.5, 0), Vector2(x + 1.5, 1.1), Vector2(x + 0.75, 1.5), Vector2(x, 1.1), Vector2(x - 0.75, 1.5), Vector2(x - 1.5, 1.1)])
		_paper(fence, SLATE, SILVER, 0.0)
		_line(Vector2(x - 1.3, 0.55), Vector2(x + 1.3, 0.55), 0.05, ETCH, 0.06)
	for x: float in [-1.95, 1.95]:
		_tower(x, 1.05, 2.2, 1.35, 0.1)
	var arch := PackedVector2Array([Vector2(-1.5, 0), Vector2(-1.0, 0)])
	for i in 9:
		arch.append(Vector2.from_angle(PI - PI * i / 8.0) * 1.0 + Vector2(0, 1.1))
	arch.append_array([Vector2(1.0, 0), Vector2(1.5, 0), Vector2(1.5, 2.5), Vector2(0, 3.0), Vector2(-1.5, 2.5)])
	_paper(arch, CRIMSON, GOLD, 0.0)
	_card(_moved(_star(0.26, 0.11, 5), Vector2(0, 2.5)), STAR, 0.08)


func _spires() -> void:
	for spire: Array in [[0.0, 1.7, 8.3, 2.9, 0.3], [-2.6, 1.3, 6.6, 2.4, 0.2], [2.7, 1.3, 7.2, 2.4, 0.2], [-4.6, 1.1, 5.2, 2.0, 0.1], [4.7, 1.1, 4.9, 2.0, 0.1]]:
		var x: float = spire[0]
		var w: float = spire[1]
		var body := _rect(x - w / 2, 0, w, spire[2])
		_paper(body, SLATE, SILVER, spire[4])
		_card(_rect(x + w * 0.1, 0.05, w * 0.34, spire[2] - 0.1), SLATE_DARK, spire[4] + 0.05)
		_roof(x, w, spire[2], spire[3], CRIMSON_DARK, CRIMSON, spire[4] + 0.06)
		_window(Vector2(x - w * 0.12, spire[2] - 1.1), 0.26, 0.6, spire[4] + 0.07)


func _tower(x: float, w: float, h: float, roof: float, depth: float) -> void:
	_paper(_rect(x - w / 2, 0, w, h), CREAM, GOLD, depth)
	_card(_rect(x + w * 0.12, 0.05, w * 0.33, h - 0.1), CREAM_DARK, depth + 0.04)
	_paper(_rect(x - w * 0.6, h - 0.4, w * 1.2, 0.4), CRIMSON, GOLD, depth + 0.05)
	_roof(x, w, h, roof, CRIMSON, ROSE, depth + 0.07)
	_window(Vector2(x - w * 0.1, h - 1.25), w * 0.24, w * 0.5, depth + 0.06)


func _roof(x: float, w: float, h: float, roof: float, dark: int, lit: int, depth: float) -> void:
	_paper(PackedVector2Array([Vector2(x - w * 0.68, h), Vector2(x + w * 0.68, h), Vector2(x, h + roof)]), dark, GOLD, depth)
	_card(PackedVector2Array([Vector2(x - w * 0.5, h + 0.12), Vector2(x - w * 0.05, h + 0.12), Vector2(x - 0.02, h + roof * 0.84)]), lit, depth + 0.04)
	_card(PackedVector2Array([Vector2(x, h + roof - 0.1), Vector2(x, h + roof + 0.75), Vector2(x + 0.6, h + roof + 0.52), Vector2(x + 0.05, h + roof + 0.32)]), GOLD, depth + 0.03)


## A lit window with a round top and a cross of gold.
func _window(at: Vector2, w: float, h: float, depth: float) -> void:
	for ring: Array in [[0.06, GOLD, 0.0], [0.0, WINDOW, 0.02]]:
		var g: float = ring[0]
		var shape := PackedVector2Array([at + Vector2(-w / 2 - g, -h / 2 - g), at + Vector2(w / 2 + g, -h / 2 - g)])
		for i in 7:
			shape.append(at + Vector2(0, h / 2) + Vector2.from_angle(PI * i / 6.0) * (w / 2 + g))
		_card(shape, ring[1], depth + ring[2])
	_line(at + Vector2(0, -h / 2), at + Vector2(0, h / 2 + w / 2), 0.045, GOLD_DARK, depth + 0.03)


## Trees like cut from paper: stacked triangles, or a round crown with a curl.
func _trees(count: int, side: float) -> void:
	for i in count:
		var x := (i - (count - 1) / 2.0) * 1.45
		var high := 2.7 - 0.75 * (i % 2)
		var depth := 0.12 * (i % 2)
		_card(_rect(x - 0.09, 0, 0.18, 0.7), GOLD_DARK, depth)
		if (i + int(side)) % 3 == 0:
			var at := Vector2(x, high - 0.75)
			_paper(_moved(_circle(0.78, 22), at), CRIMSON, GOLD, depth + 0.02)
			_card(_moved(_circle(0.52, 18), at + Vector2(-0.12, 0.12)), ROSE, depth + 0.06)
			_card(_moved(_circle(0.4, 18), at + Vector2(-0.05, 0.05)), CRIMSON, depth + 0.08)
		else:
			for k in 3:
				var low := 0.45 + k * (high - 0.6) * 0.29
				var w := 0.78 - k * 0.17
				var top := low + (high - 0.45) * 0.44
				_paper(PackedVector2Array([Vector2(x - w, low), Vector2(x + w, low), Vector2(x, top)]), SLATE if k % 2 == 0 else SLATE_DARK, GOLD, depth + 0.03 + k * 0.05)
				_card(PackedVector2Array([Vector2(x - w * 0.72, low + 0.08), Vector2(x - w * 0.12, low + 0.08), Vector2(x - 0.02, top - 0.16)]), SILVER, depth + 0.06 + k * 0.05)


func _clockwork() -> void:
	_card(_rect(-1.9, 0, 3.8, 0.35), GOLD_DARK, 0.0)
	_wheel(Vector2(-0.75, 1.35), 1.2, 14, GOLD, 0.06, 0.05)
	_wheel(Vector2(1.0, 0.95), 0.8, 10, CRIMSON, -0.084, 0.12)
	_wheel(Vector2(0.62, 2.45), 0.72, 9, SILVER, -0.093, 0.18)


## One gear: teeth, a rim and spokes, turning `speed` times a second.
func _wheel(at: Vector2, r: float, teeth: int, tone: int, speed: float, depth: float) -> void:
	_gear = Vector3(at.x, at.y, speed)
	var cells := _cells
	_cells = []
	for i in 3:
		var part := PackedVector2Array([at])
		for k in 9:
			part.append(at + Vector2.from_angle(TAU * (i + k / 8.0) / 3.0) * r * 1.6)
		_cells.append({"shape": part, "middle": at + Vector2.from_angle(TAU * (i + 0.5) / 3.0) * r * 0.5, "number": _rng.randf()})
	var shape := PackedVector2Array()
	for i in teeth:
		for step: Array in [[-0.28, 0.84], [-0.18, 1.0], [0.18, 1.0], [0.28, 0.84]]:
			shape.append(at + Vector2.from_angle(TAU * (i + step[0]) / teeth) * r * step[1])
	_card(shape, INK if tone != GOLD else GOLD_DARK, depth)
	_card(_inset(shape, 0.05), tone, depth + 0.015)
	_card(_moved(_circle(r * 0.62, 24), at), SLATE_DARK, depth + 0.03)
	for i in 5:
		_line(at, at + Vector2.from_angle(TAU * i / 5.0) * r * 0.66, r * 0.13, tone, depth + 0.04)
	_card(_moved(_circle(r * 0.22, 16), at), GOLD_DARK if tone == GOLD else GOLD, depth + 0.05)
	_gear = Vector3.ZERO
	_cells = cells


func _clouds(half: float, r: float, which: int) -> void:
	for layer in 2:
		var tones: Array = [[SLATE, SILVER], [CREAM, GOLD]] if which == 0 else ([[CRIMSON_DARK, GOLD], [CREAM, GOLD]] if which == 1 else [[NAVY, GOLD_DARK], [SLATE, SILVER]])
		var shape := _rect(-half + layer * 0.5, 0, half * 2.0 - layer * 1.3, r * 0.5)
		for i in 5:
			var share := i / 4.0
			var ball := _moved(_circle(r * [0.62, 0.95, 1.2, 0.85, 0.6][(i + layer) % 5], 20), Vector2(lerpf(-half * 0.75, half * 0.7, share), r * (0.62 if layer == 0 else 0.25) + 0.25))
			var joined := Geometry2D.merge_polygons(shape, ball)
			if not joined.is_empty():
				shape = joined[0]
		for part in Geometry2D.intersect_polygons(shape, _rect(-half * 2, 0, half * 4, 9)):
			_paper(part, tones[layer][0], tones[layer][1], layer * 0.15)


func _hills(half: float, high: float, way: float) -> void:
	for layer in 2:
		var top := high * (1.0 - 0.34 * layer)
		var shape := PackedVector2Array([Vector2(half, 0)])
		for i in 29:
			var x := lerpf(half, -half, i / 28.0)
			shape.append(Vector2(x, top * (0.42 + 0.58 * absf(sin(i * 0.29 * way + layer * 1.3 + 0.6)) * (0.7 + 0.3 * sin(i * 0.4)))))
		shape.append(Vector2(-half, 0))
		_paper(shape, NAVY if layer == 0 else SLATE_DARK, GOLD_DARK if layer == 0 else SILVER, layer * 0.12, 0.05)


# --- The sky ------------------------------------------------------------------------------------

## A dome of flat faces that meet edge to edge, with stars, constellations and a clock moon behind the hero.
func _sky() -> void:
	const COUNT := 74
	var spots: Array[Vector3] = []
	for i in COUNT:
		var y := lerpf(1.0, -0.12, (i + 0.5) / COUNT)
		var a := i * 2.39996
		var dir := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		spots.append((dir + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * 0.09).normalized())
	_high = 1.0
	_fold = 0.0
	_cells = []
	var faces: Array = []
	for i in COUNT:
		var side := spots[i].cross(Vector3.UP if absf(spots[i].y) < 0.95 else Vector3.RIGHT).normalized()
		var at := Transform3D(Basis(side, (-spots[i]).cross(side), -spots[i]), spots[i] * DOME + DOME_AT)
		var face := _rect(-9, -9, 18, 18)
		for j in COUNT + 1:
			if j == i:
				continue
			var other := spots[j] if j < COUNT else Vector3.DOWN
			var limit := DOME if j < COUNT else 0.6
			# Keep the points x on this face with x . other <= limit.
			var way := Vector2(at.basis.x.dot(other), at.basis.y.dot(other))
			var room := limit - (at.origin - DOME_AT).dot(other)
			if way.length() < 0.001:
				continue
			face = _clip(face, way.normalized(), room / way.length())
			if face.size() < 3:
				break
		if face.size() >= 3:
			faces.append([at, face, i])
	# The edges as a net, so the cracks can run along them from a place behind the hero.
	var start := DOME_AT + Vector3(0.25, 0.55, 0.8).normalized() * DOME
	var reached := _race(faces, start)
	for item: Array in faces:
		_at = item[0]
		var face: PackedVector2Array = item[1]
		var middle := Vector2.ZERO
		for p in face:
			middle += p / face.size()
		_delay = 0.3 + 0.38 * clampf(_at.origin.y / DOME, 0.0, 1.0)
		var number := _rng.randf()
		_cells = []
		_splinter(face, middle)
		var low := _at.origin.y / DOME
		var tone := SKY_1 if low > 0.62 else (SKY_2 if low > 0.3 else SKY_3)
		_card(face, tone, 0.0)
		# A lighter fold on one side of the face: paper that was folded.
		var half := _clip(face, Vector2.from_angle(number * TAU), Vector2.from_angle(number * TAU).dot(middle))
		if half.size() >= 3 and number > 0.45:
			_card(half, mini(tone + 1, SKY_3) if tone != SKY_3 else SKY_2, 0.03)
		_edges(face, middle, reached)
		for cell in _cells:  # the lines inside the face show only as it breaks
			var part: PackedVector2Array = cell["shape"]
			var side := (part[1] - part[0]).normalized().orthogonal() * 0.03
			_polygon(PackedVector2Array([part[0] - side, part[1] - side, part[1] + side, part[0] + side]), 0, 0.05, cell, [NEVER, NEVER, NEVER, NEVER])
	_heaven()


## Stars, constellations and the moon: they hang before the sky, each a piece of its own.
func _heaven() -> void:
	var figures := [
		[[28, 20], [36, 31], [47, 28], [55, 40], [44, 50], [36, 31]],
		[[-32, 24], [-41, 35], [-37, 48], [-52, 54], [-60, 42], [-41, 35]],
		[[-10, 62], [8, 68], [22, 60], [30, 72]],
		[[100, 25], [112, 38], [126, 33], [138, 46], [124, 55]],
		[[-95, 22], [-108, 36], [-120, 30], [-133, 44], [-118, 56], [-108, 36]],
		[[165, 40], [178, 52], [-168, 46], [-158, 58]],
	]
	for figure: Array in figures:
		var last := Vector3.INF
		for i in figure.size():
			var p := _on_sky(figure[i][0], figure[i][1])
			if last != Vector3.INF:
				_hang((last + p) / 2.0, 0.0)
				var along := _at.basis.inverse() * (p - last)
				_line(Vector2(-along.x, -along.y) / 2.0 * 0.95, Vector2(along.x, along.y) / 2.0 * 0.95, 0.045, ETCH, 0.0)
			last = p
			if i < 5:
				_hang(p, 0.1)
				_card(_star(0.52 if i % 2 == 0 else 0.34, 0.15, 5), STAR, 0.1)
	for i in 34:
		_hang(_on_sky(_rng.randf_range(-180, 180), _rng.randf_range(14, 80)), 0.05)
		_card(_star(_rng.randf_range(0.1, 0.24), 0.05, 4), STAR, 0.0)
	# The moon is a clock face, high behind the hero as seen from between the enemies.
	_hang(_on_sky(0, 36), 0.0)
	var parts: Array[Dictionary] = []
	for i in 6:
		var part := PackedVector2Array([Vector2.ZERO])
		for k in 5:
			part.append(Vector2.from_angle(TAU * (i + k / 4.0) / 6.0) * 12.0)
		parts.append({"shape": part, "middle": Vector2.from_angle(TAU * (i + 0.5) / 6.0) * 2.2, "number": _rng.randf()})
	_cells = parts
	_card(_circle(4.7, 40), GOLD, 0.15)
	_card(_circle(4.45, 40), CRIMSON_DARK, 0.2)
	_hoop(Vector2.ZERO, 4.1, 0.07, ETCH, 0.25, 40)
	_hoop(Vector2.ZERO, 3.2, 0.07, ETCH, 0.25, 40)
	for i in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		_line(way * 3.35, way * (3.98 if i % 3 == 0 else 3.7), 0.14 if i % 3 == 0 else 0.07, GOLD, 0.25)
	_card(_circle(3.0, 36), CRIMSON, 0.22)
	_path(_star(2.75, 1.1, 5), 0.09, ETCH, 0.27)
	for i in 7:
		var from := Vector2.ZERO
		var way := TAU * (i + 0.3) / 7.0
		for k in 7:
			var to := from + Vector2.from_angle(way + sin(i * 5.0 + k * 2.6) * 0.7) * 0.72
			var side := (to - from).normalized().orthogonal() * lerpf(0.045, 0.015, k / 6.0)
			_polygon(PackedVector2Array([from - side, to - side * 0.8, to + side * 0.8, from + side]), 0, 0.33, parts[i % 6],
					[k * 0.05, (k + 1) * 0.05, (k + 1) * 0.05, k * 0.05])
			from = to
	for i in 3:
		var hang := _on_sky([-27, 29, 13][i], [24, 30, 58][i])
		_hang(hang, 0.0)
		_wheel(Vector2.ZERO, [1.5, 1.2, 0.8][i], [12, 10, 8][i], [GOLD, SILVER, GOLD][i], [0.05, -0.06, 0.08][i], 0.3)


func _on_sky(turn: float, up: float) -> Vector3:
	var a := deg_to_rad(turn)
	var e := deg_to_rad(up)
	return DOME_AT + Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)) * (DOME - 0.9)


## A thing in the sky that faces the middle, one loose piece.
func _hang(at: Vector3, depth: float) -> void:
	var front := (DOME_AT + Vector3.UP * 2.0 - at).normalized()
	var side := Vector3.UP.cross(front).normalized()
	_at = Transform3D(Basis(side, front.cross(side), front), at + front * depth)
	_delay = _rng.randf_range(0.5, 0.7)
	_cells = [{"shape": _rect(-20, -20, 40, 40), "middle": Vector2.ZERO, "number": _rng.randf()}]


## How far (0 to 1) along the net of edges each corner of the sky is from `start`, and which edges a crack takes.
func _race(faces: Array, start: Vector3) -> Dictionary:
	var next := {}
	for item: Array in faces:
		var face: PackedVector2Array = item[1]
		for i in face.size():
			var a := _corner(item[0], face[i])
			var b := _corner(item[0], face[(i + 1) % face.size()])
			if a != b:
				next.get_or_add(a, {})[b] = true
				next.get_or_add(b, {})[a] = true
	var from: Vector3 = next.keys()[0]
	for p: Vector3 in next:
		if p.distance_to(start) < from.distance_to(start):
			from = p
	var far := {from: 0.0}
	var came := {}
	var open: Array = [from]
	while not open.is_empty():
		open.sort_custom(func(a: Vector3, b: Vector3) -> bool: return far[a] < far[b])
		var p: Vector3 = open.pop_front()
		for q: Vector3 in next[p]:
			var way: float = far[p] + p.distance_to(q)
			if way < far.get(q, INF) - 0.001:
				far[q] = way
				came[q] = p
				if not open.has(q):
					open.append(q)
	var most := 0.0
	for p: Vector3 in far:
		most = maxf(most, far[p])
	return {"far": far, "came": came, "most": most}


func _corner(at: Transform3D, p: Vector2) -> Vector3:
	return (at * Vector3(p.x, p.y, 0)).snappedf(0.05)


## Half a crack along every edge of a face, jagged the same way as on the face beside it.
func _edges(face: PackedVector2Array, middle: Vector2, reached: Dictionary) -> void:
	for i in face.size():
		var a := face[i]
		var b := face[(i + 1) % face.size()]
		var ka := _corner(_at, a)
		var kb := _corner(_at, b)
		if ka == kb:
			continue
		var taken: bool = reached.came.get(ka) == kb or reached.came.get(kb) == ka
		var fa := pow(reached.far[ka] / reached.most, 0.8)  # they start fast and in full view
		var fb := pow(reached.far[kb] / reached.most, 0.8)
		if not taken:
			fa = NEVER
			fb = NEVER
		var inward := (middle - (a + b) / 2.0)
		inward = (inward - inward.project(b - a)).normalized()
		var width := lerpf(0.05, 0.02, clampf(minf(fa, fb), 0.0, 1.0))
		var steps := 5
		var flip := ka < kb
		for k in steps:
			var s0 := float(k) / steps
			var s1 := float(k + 1) / steps
			var j0 := _jag(k if flip else steps - k, steps, ka, kb) * (1.0 if flip else -1.0)
			var j1 := _jag(k + 1 if flip else steps - k - 1, steps, ka, kb) * (1.0 if flip else -1.0)
			var p0 := a.lerp(b, s0) + inward * j0
			var p1 := a.lerp(b, s1) + inward * j1
			_polygon(PackedVector2Array([p0 - inward * width, p1 - inward * width, p1 + inward * width, p0 + inward * width]),
					0, 0.06, _nearest((p0 + p1) / 2.0), [lerpf(fa, fb, s0), lerpf(fa, fb, s1), lerpf(fa, fb, s1), lerpf(fa, fb, s0)])


func _nearest(p: Vector2) -> Dictionary:
	var best := _cells[0]
	for cell in _cells:
		if p.distance_to(cell["middle"]) < p.distance_to(best["middle"]):
			best = cell
	return best


func _jag(k: int, steps: int, a: Vector3, b: Vector3) -> float:
	if k == 0 or k == steps:
		return 0.0
	var sum := absf(a.x + b.x) * 3.1 + absf(a.y + b.y) * 5.7 + absf(a.z + b.z) * 7.3
	return sin(sum + k * 2.4) * 0.32


# --- Panels and cards ---------------------------------------------------------------------------

## Starts a panel standing `out` metres from the middle at `turn` degrees (0 = the hero's side), facing the middle.
func _panel(turn: float, out: float, delay: float, high: float, fold: float, wide: float) -> void:
	var dir := Vector3(sin(deg_to_rad(turn)), 0, cos(deg_to_rad(turn)))
	_at = Transform3D(Basis(Vector3.UP.cross(-dir), Vector3.UP, -dir), dir * out)
	_delay = delay
	_fold = fold
	_high = high
	_cut(Rect2(-wide * 1.1, -0.5, wide * 2.2, high + 2.5), clampi(int(wide * high / 5.0), 5, 18))


## Cuts the field into `count` cells with straight borders: the pieces it will break into.
func _cut(field: Rect2, count: int) -> void:
	var spots: Array[Vector2] = []
	while spots.size() < count:
		var best := Vector2.ZERO
		var room := -1.0
		for k in 5:
			var p := field.position + Vector2(_rng.randf(), _rng.randf()) * field.size
			var near := INF
			for q in spots:
				near = minf(near, p.distance_to(q))
			if near > room:
				room = near
				best = p
		spots.append(best)
	_cells = []
	for i in count:
		var shape := _rect(field.position.x, field.position.y, field.size.x, field.size.y)
		for j in count:
			if j != i:
				var way := (spots[j] - spots[i]).normalized()
				shape = _clip(shape, way, way.dot((spots[i] + spots[j]) / 2.0))
		if shape.size() >= 3:
			_splinter(shape, spots[i])


## Cuts one cell into pointed splinters of different sizes: all lines run to one point inside it.
func _splinter(shape: PackedVector2Array, middle: Vector2) -> void:
	var tip := middle.lerp(shape[_rng.randi() % shape.size()], _rng.randf_range(0.1, 0.55))
	var i := 0
	while i < shape.size():
		var part := PackedVector2Array([tip, shape[i]])
		for k in (1 if _rng.randf() < 0.65 else 2):
			if i < shape.size():
				i += 1
				part.append(shape[i % shape.size()])
		_cells.append({"shape": part, "middle": (tip + shape[(i - 1) % shape.size()] + shape[i % shape.size()]) / 3.0, "number": _rng.randf()})


## A card with a dark shadow behind it, a metal edge and paper on top.
func _paper(shape: PackedVector2Array, tone: int, edge: int, depth: float, rim := 0.07) -> void:
	_card(_moved(shape, Vector2(0.1, -0.08)), INK, depth - 0.03)
	_card(shape, edge, depth)
	_card(_inset(shape, rim), tone, depth + 0.015)


func _card(shape: PackedVector2Array, tone: int, depth: float) -> void:
	if shape.size() < 3:
		return
	for cell in _cells:
		for part in Geometry2D.intersect_polygons(shape, cell["shape"]):
			_polygon(part, tone, depth, cell)


func _line(a: Vector2, b: Vector2, wide: float, tone: int, depth: float) -> void:
	var side := (b - a).normalized().orthogonal() * wide / 2.0
	_card(PackedVector2Array([a - side, b - side, b + side, a + side]), tone, depth)


## A line along a closed shape.
func _path(shape: PackedVector2Array, wide: float, tone: int, depth: float) -> void:
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var on := (b - a).normalized() * wide * 0.4
		_line(a - on, b + on, wide, tone, depth)


func _frame(shape: PackedVector2Array, wide: float, tone: int, depth: float) -> void:
	_path(shape, wide, tone, depth)


func _hoop(at: Vector2, r: float, wide: float, tone: int, depth: float, steps: int) -> void:
	for i in steps:
		var a := Vector2.from_angle(TAU * i / steps)
		var b := Vector2.from_angle(TAU * (i + 1) / steps)
		_card(PackedVector2Array([at + a * (r - wide / 2), at + a * (r + wide / 2), at + b * (r + wide / 2), at + b * (r - wide / 2)]), tone, depth)


## Cracks along the borders of the pieces, inside `shape`. Some show before it breaks, the others as it breaks.
func _cracks(shape: PackedVector2Array, half: float, depth: float) -> void:
	for cell in _cells:
		var border: PackedVector2Array = cell["shape"]
		var middle := Vector2.ZERO
		for p in border:
			middle += p / border.size()
		for i in border.size():
			var a := border[i]
			var b := border[(i + 1) % border.size()]
			var early := fposmod(sin((a + b).x * 3.3 + (a + b).y * 5.1) * 43.7, 1.0) < 0.3
			var inward := middle - a
			inward = (inward - inward.project(b - a)).normalized() * half
			for part in Geometry2D.intersect_polygons(PackedVector2Array([a, b, b + inward, a + inward]), shape):
				var orders: Array = []
				for p in part:
					orders.append(0.2 + 0.8 * clampf(p.length() / DOME, 0.0, 1.0) if early else NEVER)
				_polygon(part, 0, depth, cell, orders)


func _polygon(shape: PackedVector2Array, tone: int, depth: float, cell: Dictionary, orders: Array = []) -> void:
	var corners := Geometry2D.triangulate_polygon(shape)
	var middle: Vector2 = cell["middle"]
	var piece := _at * Vector3(middle.x, middle.y, 0)
	var gear := _at * Vector3(_gear.x, _gear.y, 0)
	var hinge := _at.origin
	var glow := 1.0 if tone in [ETCH, ETCH_RED, STAR, WINDOW] and orders.is_empty() else 0.0
	for t in range(0, corners.size(), 3):
		var three := [corners[t], corners[t + 1], corners[t + 2]]
		if (shape[three[1]] - shape[three[0]]).cross(shape[three[2]] - shape[three[0]]) > 0.0:
			three = [three[0], three[2], three[1]]  # Godot draws the side whose corners run clockwise
		for i: int in three:
			_v.append(_at * Vector3(shape[i].x, shape[i].y, depth))
			_n.append(_at.basis.z)
			_uv.append(Vector2(0.0 if orders.is_empty() else 1.0, glow))
			_custom[0].append_array([hinge.x, hinge.y, hinge.z, cell.get("delay", _delay)])
			_custom[1].append_array([piece.x, piece.y, piece.z, cell["number"]])
			_custom[2].append_array([gear.x, gear.y, gear.z, _gear.z])
			_custom[3].append_array([_fold, 0.0 if orders.is_empty() else orders[i], tone, _high])


# --- Shapes -------------------------------------------------------------------------------------

func _rect(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])


func _circle(r: float, steps: int) -> PackedVector2Array:
	return PackedVector2Array(range(steps).map(func(i: int) -> Vector2: return Vector2.from_angle(TAU * i / steps) * r))


func _star(outer: float, inner: float, points: int) -> PackedVector2Array:
	return PackedVector2Array(range(points * 2).map(func(i: int) -> Vector2:
		return Vector2.from_angle(PI / 2.0 + PI * i / points) * (outer if i % 2 == 0 else inner)))


func _moved(shape: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * shape


func _turned(shape: PackedVector2Array, angle: float) -> PackedVector2Array:
	return Transform2D(angle, Vector2.ZERO) * shape


func _inset(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	var parts := Geometry2D.offset_polygon(shape, -by, Geometry2D.JOIN_MITER)
	var best := PackedVector2Array()
	for part in parts:
		if part.size() > best.size():
			best = part
	return best


## The part of a convex shape with p . way <= limit.
func _clip(shape: PackedVector2Array, way: Vector2, limit: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var da := a.dot(way) - limit
		var db := b.dot(way) - limit
		if da <= 0.0:
			out.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


func _save(mesh_name: String) -> void:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _v
	data[Mesh.ARRAY_NORMAL] = _n
	data[Mesh.ARRAY_TEX_UV] = _uv
	var format := 0
	for i in 4:
		data[Mesh.ARRAY_CUSTOM0 + i] = _custom[i]
		format |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + i * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {}, format)
	mesh.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 45, 80))  # pieces fly far beyond the standing arena
	var error := ResourceSaver.save(mesh, "%s/%s.res" % [OUT, mesh_name], ResourceSaver.FLAG_COMPRESS)
	print("%s: %d triangles, %s" % [mesh_name, _v.size() / 3, error_string(error)])
	_v.clear()
	_n.clear()
	_uv.clear()
	for list in _custom:
		list.clear()

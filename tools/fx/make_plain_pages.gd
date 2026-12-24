extends "res://tools/fx/make_finale_meshes.gd"
## The loose paper of the set stage_sets/pages_plain.tscn: nothing but torn pages of a comic magazine (panel frames,
## no words, no marks) and torn scraps of them. Saves assets/props/shared/pages_plain_*.res.
## Run after a change of shape: tools/godot.sh headless -s res://tools/fx/make_plain_pages.gd

const PLAIN_OUT := "res://assets/props/shared"
## Tones of loose_paper.gdshader that this set's two materials colour: paper, its edge, ink, grey paper.
const GREY := ASH


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(PLAIN_OUT)
	_rng.seed = 7
	# Thrown out of the middle by the blow.
	_begin()
	for i in 56:
		var a := TAU * i * 0.381966
		_scrap(PAGE, Vector3(cos(a), 0, sin(a)) * _rng.randf_range(2.5, 9.5) + UP * _rng.randf_range(0.8, 5.2), _rng.randf_range(0.6, 1.4), 0.0, _rng.randf_range(0.8, 1.0))
		_comic_page([0.56, 0.42, 0.3][i % 3], i)
	for i in 150:
		var a := TAU * i * 0.381966 + 0.7
		_scrap(LEAF, Vector3(cos(a), 0, sin(a)) * _rng.randf_range(1.0, 9.0) + UP * _rng.randf_range(0.5, 6.0), _rng.randf_range(0.8, 2.4), _rng.randf_range(0.0, 0.05), _rng.randf_range(0.5, 0.98))
		_torn_bit([0.16, 0.1, 0.065][i % 3], GREY if i % 4 == 0 else PAPER)
	_save_loose("pages_plain_burst")
	# The quiet fall afterwards.
	_begin()
	for i in 460:
		var a := TAU * i * 0.381966
		var out := 11.0 * sqrt((i + 0.5) / 460.0)
		var from := _rng.randf_range(0.0, 0.45)
		_scrap(LEAF, Vector3(cos(a) * out, _rng.randf_range(0.4, 4.6), sin(a) * out + 1.5), _rng.randf_range(0.5, 1.6), from, minf(from + _rng.randf_range(0.45, 0.6), 1.0))
		if i % 4 == 0:
			_comic_page(_rng.randf_range(0.18, 0.3), i)
		else:
			_torn_bit([0.09, 0.065, 0.045][i % 3], GREY if i % 5 == 0 else PAPER)
	_save_loose("pages_plain_snow")
	print("make_plain_pages: RESULT ok")
	quit()


## A page torn out: straight at the top and one side, ragged where it left the book, with a few comic panels.
func _comic_page(wide: float, number: int) -> void:
	var high := wide * 1.4
	var paper := GREY if number % 5 == 0 else PAPER
	var left: Array[float] = []
	var right: Array[float] = []
	for i in 9:
		left.append(-wide / 2.0 + wide * _rng.randf_range(0.0, 0.14))
		right.append(wide / 2.0 - wide * _rng.randf_range(0.0, 0.025))
	for i in 8:
		var y0 := high * (i / 8.0 - 0.5)
		var y1 := high * ((i + 1) / 8.0 - 0.5)
		var strip := PackedVector2Array([Vector2(left[i], y0), Vector2(right[i], y0), Vector2(right[i + 1], y1), Vector2(left[i + 1], y1)])
		_flat([strip], paper, 0.0)
	# Panels as boxes [left, low, right, top] in shares of the page: three layouts, and one panel filled grey.
	var layouts := [
		[[-0.32, 0.12, 0.42, 0.43], [-0.32, -0.14, 0.02, 0.08], [0.08, -0.14, 0.42, 0.08], [-0.32, -0.43, 0.42, -0.18]],
		[[0.06, 0.05, 0.42, 0.43], [-0.32, 0.05, 0.0, 0.43], [-0.32, -0.43, 0.42, 0.0]],
		[[-0.32, 0.22, 0.42, 0.43], [-0.32, -0.2, 0.14, 0.17], [0.19, -0.2, 0.42, 0.17], [-0.32, -0.43, -0.02, -0.25], [0.04, -0.43, 0.42, -0.25]]]
	var panels: Array = layouts[number % layouts.size()]
	var line := maxf(wide * 0.022, 0.005)
	for side: float in [-1.0, 1.0]:
		for n in panels.size():
			var p: Array = panels[n]
			var a := Vector2(p[0] * wide, p[1] * high)
			var b := Vector2(p[2] * wide, p[3] * high)
			if n == number % panels.size():
				_box_shape(a, b, GREY, side * 0.004)
			for y: float in [a.y, b.y - line]:
				_box_shape(Vector2(a.x, y), Vector2(b.x, y + line), WRITING, side * 0.008)
			for x: float in [a.x, b.x - line]:
				_box_shape(Vector2(x, a.y), Vector2(x + line, b.y), WRITING, side * 0.008)


## A flat box in short steps from foot to top, so that it bends with the page.
func _box_shape(a: Vector2, b: Vector2, tone: int, z: float) -> void:
	var steps := maxi(1, ceili((b.y - a.y) / 0.06))
	for i in steps:
		var y0 := lerpf(a.y, b.y, float(i) / steps)
		var y1 := lerpf(a.y, b.y, float(i + 1) / steps)
		_flat([PackedVector2Array([Vector2(a.x, y0), Vector2(b.x, y0), Vector2(b.x, y1), Vector2(a.x, y1)])], tone, z)


## A small piece with a ragged outline.
func _torn_bit(s: float, tone: int) -> void:
	var shape := PackedVector2Array()
	for i in 7:
		shape.append(Vector2.from_angle(TAU * i / 7.0) * s * _rng.randf_range(0.45, 1.0) * Vector2(1.0, 0.75))
	_flat([shape], tone, 0.0)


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
	var error := ResourceSaver.save(_mesh, "%s/%s.res" % [PLAIN_OUT, mesh_name], ResourceSaver.FLAG_COMPRESS)
	print("%s: %d triangles, %s" % [mesh_name, _v.size() / 3, error_string(error)])
	for list in [_v, _way, _spin, _kind]:
		list.clear()

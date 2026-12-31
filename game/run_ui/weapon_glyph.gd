class_name WeaponGlyph
extends Control
## A weapon's picture: a simple drawn shape for its class (sword, gun, catalyst, shield and spear).
## Look only.

var weapon_class: StringName
var color := Color.WHITE


static func make(of: StringName, side: float, tint := Color.WHITE) -> WeaponGlyph:
	var glyph := WeaponGlyph.new()
	glyph.weapon_class = of
	glyph.color = tint
	glyph.custom_minimum_size = Vector2.ONE * side
	glyph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return glyph


func _draw() -> void:
	var s := minf(size.x, size.y)
	draw_set_transform(size / 2.0, 0.0, Vector2.ONE * s)  # tune-ok: the shapes are drawn in a square of side 1
	match weapon_class:
		&"sword":
			_shape([0.40, -0.45, 0.45, -0.40, -0.08, 0.20, -0.20, 0.08])  # tune-ok: drawing
			_shape([-0.30, 0.02, -0.02, 0.30, -0.08, 0.36, -0.36, 0.08])  # tune-ok
			_shape([-0.20, 0.16, -0.16, 0.20, -0.38, 0.45, -0.45, 0.38])  # tune-ok
		&"gun":
			_shape([-0.45, -0.25, 0.45, -0.25, 0.45, -0.02, -0.45, -0.02])  # tune-ok
			_shape([-0.40, -0.02, -0.12, -0.02, -0.22, 0.38, -0.45, 0.38])  # tune-ok
			_shape([-0.10, -0.02, 0.08, -0.02, 0.02, 0.16, -0.12, 0.16])  # tune-ok
		&"catalyst":
			draw_circle(Vector2.ZERO, 0.24, color)  # tune-ok
			draw_arc(Vector2.ZERO, 0.38, 0.0, TAU, 40, color, 0.05)  # tune-ok
			draw_circle(Vector2(0.27, -0.27), 0.08, color)  # tune-ok
		_:
			_shape([-0.34, -0.36, 0.14, -0.36, 0.14, 0.02, -0.10, 0.36, -0.34, 0.02])  # tune-ok
			_shape([0.26, -0.45, 0.36, -0.24, 0.26, -0.16, 0.16, -0.24])  # tune-ok
			_shape([0.23, -0.18, 0.29, -0.18, 0.29, 0.45, 0.23, 0.45])  # tune-ok


func _shape(xy: Array) -> void:
	var points := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append(Vector2(xy[i], xy[i + 1]))
	draw_colored_polygon(points, color)

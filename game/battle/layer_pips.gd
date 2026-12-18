class_name LayerPips
extends Control
## An enemy's shield layers as a row of small shield shapes: filled = left, dark = stripped.
## Shape keeps it apart from the slanted HP bar and the segmented energy ring.

var _hud: HudConfig
var left := 0
var most := 0


func setup(hud: HudConfig) -> void:
	_hud = hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = hud.layer_pip_size.y


func set_layers(now: int, total: int) -> void:
	left = now
	most = total
	custom_minimum_size.x = total * _hud.layer_pip_size.x + maxi(total - 1, 0) * _hud.layer_pip_gap
	queue_redraw()


func _draw() -> void:
	var pip := _hud.layer_pip_size
	var start := (size.x - custom_minimum_size.x) / 2.0  # tune-ok
	for i in most:
		var at := Vector2(start + i * (pip.x + _hud.layer_pip_gap), 0)
		var points := PackedVector2Array([at, at + Vector2(pip.x, 0), at + Vector2(pip.x, pip.y * 0.55),  # tune-ok
			at + Vector2(pip.x / 2.0, pip.y), at + Vector2(0, pip.y * 0.55)])  # tune-ok
		draw_colored_polygon(points, _hud.layer_full_color if i < left else _hud.layer_empty_color)
		points.append(points[0])
		draw_polyline(points, _hud.outline_color, 2.0, true)  # tune-ok

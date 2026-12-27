class_name AdvantageArrow
extends Control
## A green up arrow or a red down arrow with the damage multiplier ("x2", "x0.5"); nothing at x1.
## The number comes from BattleSim.matchup, this only draws it. Sizes and colours: HudConfig advantage_*.

var value := 1.0
var _hud: HudConfig
var _with_text := true


func setup(hud: HudConfig, with_text := true) -> void:
	_hud = hud
	_with_text = with_text
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	visible = false


func set_value(multiplier: float) -> void:
	if is_equal_approx(multiplier, value):
		return
	value = multiplier
	visible = not is_equal_approx(value, 1.0)
	var wide := _hud.advantage_arrow_size.x
	var high := _hud.advantage_arrow_size.y
	if _with_text:
		var text_size := get_theme_default_font().get_string_size(text(), HORIZONTAL_ALIGNMENT_LEFT, -1, HudKit.drawn_size(_hud, _hud.advantage_font_size))
		wide += _hud.advantage_gap + text_size.x
		high = maxf(high, text_size.y)
	custom_minimum_size = Vector2(wide, high)
	size = custom_minimum_size
	queue_redraw()


func text() -> String:
	return "x" + ("%.2f" % value).rstrip("0").rstrip(".")


func _draw() -> void:
	if _hud == null or not visible:
		return
	var up := value > 1.0
	var color := _hud.advantage_up_color if up else _hud.advantage_down_color
	var box := Rect2(Vector2(0.0, (size.y - _hud.advantage_arrow_size.y) / 2.0), _hud.advantage_arrow_size)  # tune-ok
	var base := box.end.y if up else box.position.y
	var tip := box.position.y if up else box.end.y
	var points := PackedVector2Array([Vector2(box.position.x, base), Vector2(box.get_center().x, tip), Vector2(box.end.x, base)])
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, _hud.outline_color, _hud.advantage_line_width, true)
	if not _with_text:
		return
	var font := get_theme_default_font()
	var font_size := HudKit.drawn_size(_hud, _hud.advantage_font_size)
	var at := Vector2(box.end.x + _hud.advantage_gap, (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0)  # tune-ok
	draw_string_outline(font, at, text(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _hud.outline_size, _hud.outline_color)
	draw_string(font, at, text(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

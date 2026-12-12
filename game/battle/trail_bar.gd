class_name TrailBar
extends Control
## A health bar with a lagging damage trail: the fill drops fast, a lighter trail behind it
## follows after a short delay (a heal fills the trail at once). Drawn by hand, so it looks
## the same in cards, enemy tags and the boss bar. Optional "now / max" text on top.

var max_value := 1.0
var fill := 1.0:
	set(v):
		fill = v
		queue_redraw()
var trail := 1.0:
	set(v):
		trail = v
		queue_redraw()
var _hud: HudConfig
var _fill_color: Color
var _back_color: Color
var _tween: Tween
## Font size of the "now / max" text drawn on the bar; 0 = no text.
var font_size := 0
var _low_warning := false
var _target := 1.0


func setup(hud: HudConfig, fill_color: Color, back_color: Color, bar_height: float, text_size := 0, low_warning := false) -> void:
	_hud = hud
	_fill_color = fill_color
	_back_color = back_color
	font_size = text_size
	_low_warning = low_warning
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = bar_height


func set_fill_color(color: Color) -> void:
	_fill_color = color
	queue_redraw()


func set_value_now(value: float, max_v: float) -> void:
	max_value = maxf(max_v, 1.0)  # tune-ok
	_target = value
	if _tween != null:
		_tween.kill()
	fill = value
	trail = value


## Moves to `value`: the fill follows quickly, the trail lags `hp_trail_delay` behind a drop.
func set_value(value: float, max_v: float) -> void:
	max_value = maxf(max_v, 1.0)  # tune-ok
	if not is_inside_tree():
		set_value_now(value, max_v)
		return
	if _tween != null:
		_tween.kill()
	var healing := value >= fill
	_target = value
	_tween = create_tween()
	_tween.tween_property(self, "fill", value, _hud.hp_fill_time)
	if healing:
		_tween.parallel().tween_property(self, "trail", value, _hud.hp_fill_time)
	else:
		_tween.tween_interval(_hud.hp_trail_delay)
		_tween.tween_property(self, "trail", value, _hud.hp_trail_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _back_color)
	var trail_w := size.x * clampf(trail / max_value, 0.0, 1.0)
	var fill_w := size.x * clampf(fill / max_value, 0.0, 1.0)
	draw_rect(Rect2(0, 0, trail_w, size.y), _hud.hp_trail_color)
	var color := _fill_color
	if _low_warning and fill / max_value <= _hud.hp_low_share:
		color = _hud.hp_low_color
	draw_rect(Rect2(0, 0, fill_w, size.y), color)
	if font_size > 0:
		var text := "%d / %d" % [int(round(_target)), int(max_value)]
		var font := get_theme_default_font()
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var at := Vector2((size.x - text_size.x) / 2.0, (size.y + text_size.y) / 2.0 - font.get_descent(font_size))  # tune-ok
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _hud.outline_size, _hud.outline_color)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _hud.text_color)

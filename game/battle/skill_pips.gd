class_name SkillPips
extends Control
## The squad's skill points as a row of diamonds (filled / empty), like Honkai: Star Rail.
## Pips that were just gained or spent pulse and flash. Colors and sizes: HudConfig.

var _hud: HudConfig
var _points := 0
var _max := 0
var _from := 0
var _to := 0
var pulse := 1.0:
	set(v):
		pulse = v
		queue_redraw()
var _tween: Tween


func setup(hud: HudConfig) -> void:
	_hud = hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_points(value: int, max_points: int, animate := true) -> void:
	var changed := value != _points
	_from = _points
	_to = value
	_points = value
	if max_points != _max:
		_max = max_points
		custom_minimum_size = Vector2(_max * (_hud.pip_size + _hud.pip_gap), _hud.pip_size * _hud.pip_pulse_scale)
	if changed and animate and is_inside_tree():
		if _tween != null:
			_tween.kill()
		pulse = 0.0
		_tween = create_tween()
		_tween.tween_property(self, "pulse", 1.0, _hud.pip_pulse_time)
	else:
		pulse = 1.0
	queue_redraw()


func _draw() -> void:
	if _hud == null:
		return
	var low := mini(_from, _to)
	var high := maxi(_from, _to)
	var step := _hud.pip_size + _hud.pip_gap
	var half := _hud.pip_size / 2.0  # tune-ok
	for i in _max:
		var center := Vector2(size.x - _max * step + _hud.pip_gap + i * step + half - _hud.pip_gap, size.y / 2.0)  # tune-ok
		var filled := i < _points
		var color := _hud.pip_filled_color if filled else _hud.pip_empty_color
		var scale_now := 1.0
		if i >= low and i < high and pulse < 1.0:
			var wave := sin(pulse * PI)
			scale_now = 1.0 + (_hud.pip_pulse_scale - 1.0) * wave
			color = color.lerp(_hud.pip_flash_color, wave)
		draw_colored_polygon(HudKit.diamond(center, half * scale_now), color)
		draw_polyline(HudKit.diamond(center, half * scale_now) + PackedVector2Array([center + Vector2(0, -half * scale_now)]), _hud.panel_border_color if not filled else _hud.pip_flash_color, 2.0, true)  # tune-ok

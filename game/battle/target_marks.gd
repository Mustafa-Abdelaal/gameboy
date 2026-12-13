class_name TargetMarks
extends Control
## Bracket corners drawn around the units an action can hit, so the target is clear at a glance:
## red corners on the units you may pick, white corners on the one Enter will hit, gold on the
## one under the mouse. The battle gives it a screen rectangle per unit every frame.

var _hud: HudConfig
var _marks: Dictionary = {}  # unit key -> Bracket


func setup(hud: HudConfig) -> void:
	_hud = hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## `rects`: unit key -> screen Rect2; `colors`: unit key -> Color (only these units get marks).
func update_marks(rects: Dictionary, colors: Dictionary) -> void:
	for key: String in _marks.keys():
		if not colors.has(key):
			_marks[key].fade_out()
			_marks.erase(key)
	for key: String in colors:
		if not rects.has(key):
			continue
		var mark: Bracket = _marks.get(key)
		if mark == null:
			mark = Bracket.new()
			mark.setup(_hud)
			add_child(mark)
			_marks[key] = mark
		mark.place(rects[key], colors[key])


func clear() -> void:
	for mark: Bracket in _marks.values():
		mark.queue_free()
	_marks.clear()


func mark_count() -> int:
	return _marks.size()


## Four L-shaped corners around a rectangle that breathe slowly in and out.
class Bracket extends Control:
	var _hud: HudConfig
	var _color := Color(1, 1, 1, 1)
	var breathe := 0.0:
		set(v):
			breathe = v
			queue_redraw()

	func setup(hud: HudConfig) -> void:
		_hud = hud
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, _hud.plate_time)
		var loop := create_tween().set_loops()
		loop.tween_property(self, "breathe", 1.0, _hud.bracket_pulse_time).set_trans(Tween.TRANS_SINE)
		loop.tween_property(self, "breathe", 0.0, _hud.bracket_pulse_time).set_trans(Tween.TRANS_SINE)

	func place(rect: Rect2, color: Color) -> void:
		position = rect.position
		size = rect.size
		_color = color
		queue_redraw()

	func fade_out() -> void:
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.0, _hud.plate_time)
		tween.tween_callback(queue_free)

	func _draw() -> void:
		var grow := breathe * _hud.bracket_pulse_amount
		var rect := Rect2(Vector2.ONE * -grow, size + Vector2.ONE * grow * 2.0)  # tune-ok
		var selected := _color.is_equal_approx(_hud.bracket_picked_color)
		var arm := _hud.bracket_selected_length if selected else _hud.bracket_length
		var w := _hud.bracket_selected_width if selected else _hud.bracket_width
		var corners := [
			[rect.position, Vector2(1, 0), Vector2(0, 1)],
			[rect.position + Vector2(rect.size.x, 0), Vector2(-1, 0), Vector2(0, 1)],
			[rect.end, Vector2(-1, 0), Vector2(0, -1)],
			[rect.position + Vector2(0, rect.size.y), Vector2(1, 0), Vector2(0, -1)]]
		for corner in corners:
			var origin: Vector2 = corner[0]
			draw_line(origin, origin + corner[1] * arm, _color, w, true)
			draw_line(origin, origin + corner[2] * arm, _color, w, true)  # tune-ok

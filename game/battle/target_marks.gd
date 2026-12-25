class_name TargetMarks
extends Control
## Marks drawn around the units an action can hit, so the target is clear at a glance. Enemies get
## square corners with a down triangle on top; allies get round side arcs with a plus on top. The
## colour says which one may be picked, which Enter will hit and which is under the mouse; the chosen enemy
## also gets a turning ring on its body and a bigger pointer. The battle gives it a screen rectangle per unit every frame.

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
			mark.ally = not key.begins_with("enemy_")
			add_child(mark)
			_marks[key] = mark
		mark.place(rects[key], colors[key])


func clear() -> void:
	for mark: Bracket in _marks.values():
		mark.queue_free()
	_marks.clear()


func mark_count() -> int:
	return _marks.size()


## One unit's mark around a rectangle; it breathes slowly in and out.
class Bracket extends Control:
	var _hud: HudConfig
	var _color := Color(1, 1, 1, 1)
	var ally := false
	var breathe := 0.0:
		set(v):
			breathe = v
			queue_redraw()

	var turn := 0.0  # how far round the chosen enemy's ring is (0 to 1); breathe redraws it every frame

	func setup(hud: HudConfig) -> void:
		_hud = hud
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, _hud.plate_time)
		var loop := create_tween().set_loops()
		loop.tween_property(self, "breathe", 1.0, _hud.bracket_pulse_time).set_trans(Tween.TRANS_SINE)
		loop.tween_property(self, "breathe", 0.0, _hud.bracket_pulse_time).set_trans(Tween.TRANS_SINE)
		create_tween().set_loops().tween_property(self, "turn", 1.0, _hud.bracket_reticle_turn_time).from(0.0)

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
		var color := _color
		if ally and color.is_equal_approx(_hud.bracket_valid_color):
			color = _hud.bracket_ally_color
		var sign_size := _hud.bracket_selected_sign_size if selected and not ally else _hud.bracket_sign_size
		var mark := Vector2(rect.get_center().x, rect.position.y - _hud.bracket_sign_gap - sign_size / 2.0)  # tune-ok
		if ally:
			_draw_ally(rect, mark, sign_size, color, w)
			return
		var pointer := PackedVector2Array([mark + Vector2(-sign_size, -sign_size) / 2.0, mark + Vector2(sign_size, -sign_size) / 2.0, mark + Vector2(0, sign_size / 2.0)])  # tune-ok
		draw_colored_polygon(pointer, color)
		draw_polyline(pointer + PackedVector2Array([pointer[0]]), _hud.bracket_edge_color, _hud.bracket_edge_width, true)
		var corners := [
			[rect.position, Vector2(1, 0), Vector2(0, 1)],
			[rect.position + Vector2(rect.size.x, 0), Vector2(-1, 0), Vector2(0, 1)],
			[rect.end, Vector2(-1, 0), Vector2(0, -1)],
			[rect.position + Vector2(0, rect.size.y), Vector2(1, 0), Vector2(0, -1)]]
		for corner in corners:
			var origin: Vector2 = corner[0]
			var bent := PackedVector2Array([origin + corner[1] * arm, origin, origin + corner[2] * arm])  # tune-ok
			draw_polyline(bent, _hud.bracket_edge_color, w + _hud.bracket_edge_width * 2.0, true)  # tune-ok
			draw_polyline(bent, color, w, true)
		if selected:
			_draw_reticle(rect, color)

	## The chosen enemy's ring: a few arcs turning slowly on its body.
	func _draw_reticle(rect: Rect2, color: Color) -> void:
		var part := TAU / _hud.bracket_reticle_parts
		for i in _hud.bracket_reticle_parts:
			var from := (turn + float(i) / _hud.bracket_reticle_parts) * TAU
			var to := from + part * _hud.bracket_reticle_drawn
			var radius := size.x * _hud.bracket_reticle_radius
			draw_arc(rect.get_center(), radius, from, to, 24, _hud.bracket_edge_color, _hud.bracket_reticle_width + _hud.bracket_edge_width * 2.0, true)  # tune-ok
			draw_arc(rect.get_center(), radius, from, to, 24, color, _hud.bracket_reticle_width, true)  # tune-ok

	## A round arc on each side (an oval as tall as the rectangle) and a plus above.
	func _draw_ally(rect: Rect2, mark: Vector2, sign_size: float, color: Color, w: float) -> void:
		var half := deg_to_rad(_hud.bracket_arc_degrees)
		var radius := rect.size.y / 2.0 / sin(half)  # tune-ok
		var reach := Vector2(radius - rect.size.x / 2.0, 0)  # tune-ok
		draw_arc(rect.get_center() + reach, radius, PI - half, PI + half, 32, color, w, true)  # tune-ok
		draw_arc(rect.get_center() - reach, radius, -half, half, 32, color, w, true)  # tune-ok
		draw_line(mark - Vector2(sign_size / 2.0, 0), mark + Vector2(sign_size / 2.0, 0), color, w, true)  # tune-ok
		draw_line(mark - Vector2(0, sign_size / 2.0), mark + Vector2(0, sign_size / 2.0), color, w, true)  # tune-ok

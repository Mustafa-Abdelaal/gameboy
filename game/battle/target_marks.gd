class_name TargetMarks
extends Control
## The reticle on the picked target (on each one when a move hits everyone): a ring with two small arrows
## pointing in, red on an enemy and green on an ally, that snaps in. Every other unit that could be picked
## has only its ground ring. The battle gives it a screen point per unit every frame.

var _hud: HudConfig
var _marks: Dictionary = {}  # unit key -> Reticle


func setup(hud: HudConfig) -> void:
	_hud = hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## `points`: unit key -> screen point on its chest; only these units get a reticle.
func update_marks(points: Dictionary) -> void:
	for key: String in _marks.keys():
		if not points.has(key):
			_marks[key].queue_free()
			_marks.erase(key)
	for key: String in points:
		var mark: Reticle = _marks.get(key)
		if mark == null:
			mark = Reticle.new()
			mark.setup(_hud, _hud.reticle_enemy_color if key.begins_with("enemy_") else _hud.reticle_ally_color)
			add_child(mark)
			_marks[key] = mark
		mark.position = points[key]


func clear() -> void:
	for mark: Reticle in _marks.values():
		mark.queue_free()
	_marks.clear()


func mark_count() -> int:
	return _marks.size()


## One ring and its two arrows, drawn around its own position.
class Reticle extends Control:
	var _hud: HudConfig
	var _color := Color.WHITE  # tune-ok
	var snap := 0.0:  # 0 = just picked (large and clear), 1 = settled
		set(v):
			snap = v
			modulate.a = v
			queue_redraw()

	func setup(hud: HudConfig, color: Color) -> void:
		_hud = hud
		_color = color
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		snap = 0.0
		create_tween().tween_property(self, "snap", 1.0, _hud.reticle_snap_time).set_ease(Tween.EASE_OUT)

	func _draw() -> void:
		var radius := _hud.reticle_size / 2.0 * lerpf(_hud.reticle_snap_scale, 1.0, snap)  # tune-ok
		var edge := _hud.reticle_edge_width
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, _hud.reticle_edge_color, _hud.reticle_width + edge * 2.0, true)  # tune-ok
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, _color, _hud.reticle_width, true)  # tune-ok
		var arrow := _hud.reticle_arrow_size
		for side: float in [-1.0, 1.0]:  # tune-ok
			var tip := Vector2(side * (radius - arrow), 0)
			var points := PackedVector2Array([tip, Vector2(side * radius, -arrow / 2.0), Vector2(side * radius, arrow / 2.0)])  # tune-ok
			draw_polyline(points + PackedVector2Array([tip]), _hud.reticle_edge_color, edge * 2.0, true)  # tune-ok
			draw_colored_polygon(points, _color)

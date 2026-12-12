class_name MenuEmblem
extends Control
## A large faint emblem (slowly turning rings and a diamond) for the empty side of the main menu.
## Color, size and spin speed come from UiStyle.

var _angle := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_angle += UiStyle.get_style().emblem_spin * delta
	queue_redraw()


func _draw() -> void:
	var style := UiStyle.get_style()
	var center := Vector2(size.x * style.emblem_x, size.y * 0.5)
	var r := size.y * style.emblem_radius
	var c := style.emblem_color
	draw_arc(center, r, 0.0, TAU, 96, c, 3.0, true)  # tune-ok: look only
	draw_arc(center, r * 0.82, _angle, _angle + TAU * 0.75, 64, c, 2.0, true)  # tune-ok: look only
	draw_arc(center, r * 0.66, -_angle * 1.5, -_angle * 1.5 + TAU * 0.6, 64, c, 2.0, true)  # tune-ok: look only
	var pts := PackedVector2Array()
	for i in 4:
		pts.append(center + Vector2.from_angle(_angle * 0.5 + i * TAU / 4.0 + PI / 4.0) * r * 0.5)  # tune-ok: look only
	pts.append(pts[0])
	draw_polyline(pts, c, 2.0, true)  # tune-ok: look only
	var fill := c
	fill.a *= 0.35  # tune-ok: look only
	draw_circle(center, r * 0.12, fill)  # tune-ok: look only

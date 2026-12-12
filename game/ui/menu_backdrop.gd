class_name MenuBackdrop
extends Control
## The background of every menu screen: a vertical gradient with a few slowly rising light motes.
## Colors, count and speed come from UiStyle.

var _motes: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := UiStyle.get_style()
	for i in style.mote_count:
		_motes.append({"p": Vector2(randf(), randf()), "r": randf_range(1.5, 4.0), "s": randf_range(0.4, 1.0), "ph": randf() * TAU})  # tune-ok: look only
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	var style := UiStyle.get_style()
	var h := maxf(size.y, 1.0)
	for m in _motes:
		var p: Vector2 = m["p"]
		p.y -= style.mote_speed * m["s"] * delta / h
		if p.y < -0.02:  # tune-ok: look only
			p = Vector2(randf(), 1.02)
		m["p"] = p
	queue_redraw()


func _draw() -> void:
	var style := UiStyle.get_style()
	var steps := 24  # tune-ok: look only, gradient bands
	for i in steps:
		var y0 := size.y * i / steps
		draw_rect(Rect2(0, y0, size.x, size.y / steps + 1.0), style.bg_top.lerp(style.bg_bottom, float(i) / (steps - 1)))
	var t := Time.get_ticks_msec() / 1000.0
	for m in _motes:
		var p: Vector2 = m["p"]
		var c := style.mote_color
		c.a *= 0.6 + 0.4 * sin(t * m["s"] + m["ph"])  # tune-ok: look only
		draw_circle(Vector2(p.x * size.x, p.y * size.y), m["r"], c)

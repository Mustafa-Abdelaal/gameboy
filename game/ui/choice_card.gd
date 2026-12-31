class_name ChoiceCard
extends Button
## One big leaning answer of a ChoiceBox: a picture, the name, a line about it and a small note. The chosen
## one gets a gold frame, a brighter picture and grows a little; the others are dark. Sizes: UiStyle.

const FONT := preload("res://content/ui/display_font.tres")

var _picture: Texture2D
var _line: String
var _note: String
var _chosen := 0.0  # 0 = dark, 1 = chosen
var _tween: Tween


func _init(answer := "", card: Dictionary = {}) -> void:
	var style := UiStyle.get_style()
	_picture = card.get("picture")
	_line = card.get("line", "")
	_note = card.get("note", "")
	text = answer
	custom_minimum_size = style.card_size
	set_meta("no_fx", true)  # its own look; the press movement and the pointer are added here
	for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
			"font_hover_pressed_color"]:
		add_theme_color_override(state, Color.TRANSPARENT)  # written by _draw
	UiFx.press_on(self)
	UiFx.focus_on_hover(self)
	focus_entered.connect(_choose.bind(true))
	focus_exited.connect(_choose.bind(false))


func _has_point(point: Vector2) -> bool:
	return Slant.has(Rect2(Vector2.ZERO, size), point)


func _choose(on: bool) -> void:
	if not is_inside_tree():
		return
	var style := UiStyle.get_style()
	pivot_offset = size / 2.0  # tune-ok
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_show_chosen, _chosen, 1.0 if on else 0.0, style.card_grow_time)
	_tween.tween_property(self, "scale", Vector2.ONE * (style.card_grow if on else 1.0), style.card_grow_time)


func _show_chosen(share: float) -> void:
	_chosen = share
	queue_redraw()


func _draw() -> void:
	var style := UiStyle.get_style()
	var rect := Rect2(Vector2.ZERO, size)
	Slant.fill(self, rect, style.dialog_band_color)
	var light := lerpf(1.0 - style.card_dim, style.card_bright, _chosen)
	var top := Rect2(Vector2.ZERO, Vector2(size.x, style.card_picture_height))
	top.position.x += style.slant * (size.y - top.size.y) / 2.0  # tune-ok: follows the card's lean
	if _picture != null:
		Slant.picture(self, top, _picture, Color(light, light, light))
	var shade := lerpf(1.0 - style.card_dim, 1.0, _chosen)
	var y := style.card_picture_height + FONT.get_ascent(style.card_name_size)
	draw_string(FONT, Vector2(0.0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, style.card_name_size,
			Color(style.accent, shade))
	var font := get_theme_font(&"font")
	for line: Array in [[_line, style.text_main], [_note, style.text_dim]]:
		y += font.get_height(style.card_line_size)
		draw_string(font, Vector2(0.0, y), line[0], HORIZONTAL_ALIGNMENT_CENTER, size.x, style.card_line_size,
				Color(line[1] as Color, shade))
	Slant.frame(self, rect, Color(style.accent, _chosen), style.card_frame_width)

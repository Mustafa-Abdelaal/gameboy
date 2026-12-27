class_name GhostWord
extends Control
## A huge faint word behind the hero: the name of what is highlighted. The old word leaves, the new one
## slides in. It starts at the left edge, so the hero never hides a short word. Drawn, not a Label, because it may run off the window. Look and times: UiStyle.

@export var word_font: Font = preload("res://content/ui/display_font.tres")

var word := ""
var _next := ""
var _shown := 0.0  # 0 gone, 1 fully there
var _side := 1.0  # comes from the right when moving down the list, from the left when moving up


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_word(text: String, side := 1.0) -> void:
	_next = text.to_upper()
	_side = side


func _process(delta: float) -> void:
	var style := UiStyle.get_style()
	if word != _next:
		_shown = maxf(_shown - delta / style.ghost_out_time, 0.0)
		if _shown > 0.0 and not word.is_empty():
			queue_redraw()
			return
		word = _next
		_shown = 0.0
	elif _shown >= 1.0:
		return
	_shown = minf(_shown + delta / style.ghost_in_time, 1.0)
	queue_redraw()


func _draw() -> void:
	if word.is_empty() or size.x <= 0.0:
		return
	var style := UiStyle.get_style()
	var wide := word_font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, style.ghost_size).x
	var fit := minf(size.x / maxf(wide, 1.0), 1.0)
	var eased := ease(_shown, 0.4)  # tune-ok: look only
	var slide := (1.0 - eased) * style.ghost_slide * _side
	draw_set_transform(Vector2(slide, size.y / 2.0), -style.ghost_tilt, Vector2.ONE * fit)
	var fill := Color(style.ghost_color, style.ghost_color.a * _shown)
	draw_string(word_font, Vector2.ZERO, word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, style.ghost_size, fill)

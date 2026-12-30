class_name GhostWord
extends Control
## A huge faint word behind the hero: the name of what is highlighted. The old word leaves, the new one
## slides in. It starts at the left edge, so the hero never hides a short word. Drawn, not a Label, because it may run off the window. Look and times: UiStyle.

@export var word_font: Font = preload("res://content/ui/display_font.tres")

var word := ""
## How see-through the word is; below 0 = as UiStyle.ghost_color says.
var alpha := -1.0
## In the menu place the word is written there, behind the hero, and this control draws nothing itself.
var place: MenuPlace
var _next := ""
var _shown := 0.0  # 0 gone, 1 fully there
var _side := 1.0  # comes from the right when moving down the list, from the left when moving up


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_word(text: String, side := 1.0) -> void:
	_next = text.to_upper()
	_side = side


func _process(delta: float) -> void:
	_step(delta)
	if place != null:
		_write_in_place()


func _exit_tree() -> void:
	if place != null and is_instance_valid(place):
		place.erase_word(self)


## The screen's own fade and slide (UiDrift) is followed by hand: the word is not its child there.
func _write_in_place() -> void:
	var screen := get_parent() as Control
	var style := UiStyle.get_style()
	var seen := _shown * (screen.modulate.a if screen != null else 1.0)
	var moved := screen.offset_transform_position if screen != null and screen.offset_transform_enabled else Vector2.ZERO
	var at := global_position + moved + Vector2(_slide(), size.y / 2.0)  # tune-ok
	place.write_word(self, word if is_visible_in_tree() else "", word_font, style.ghost_size, at, _fit(),
			style.ghost_tilt, Color(style.ghost_color, _alpha() * seen))


func _alpha() -> float:
	return alpha if alpha >= 0.0 else UiStyle.get_style().ghost_color.a


func _fit() -> float:
	var style := UiStyle.get_style()
	var wide := word_font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, style.ghost_size).x
	return minf(size.x / maxf(wide, 1.0), 1.0)


func _slide() -> float:
	return (1.0 - ease(_shown, 0.4)) * UiStyle.get_style().ghost_slide * _side  # tune-ok: look only


func _step(delta: float) -> void:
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
	if place != null or word.is_empty() or size.x <= 0.0:
		return
	var style := UiStyle.get_style()
	draw_set_transform(Vector2(_slide(), size.y / 2.0), -style.ghost_tilt, Vector2.ONE * _fit())
	var fill := Color(style.ghost_color, _alpha() * _shown)
	draw_string(word_font, Vector2.ZERO, word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, style.ghost_size, fill)

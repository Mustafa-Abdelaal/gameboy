class_name StampWord
extends Control
## A huge leaning word whose letters land one after another: each comes down from big to its size. It ends at the
## right edge of its own box and may run out of the left one. Whoever owns it sets `time` and calls queue_redraw().
## Size and times: UiStyle, the `stamp_*` values.

@export var word_font: Font = preload("res://content/ui/display_font.tres")

var word := ""
var color := Color.WHITE
var echo := Color.TRANSPARENT  # the second, shifted print behind the letters
var time := INF


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## When the last letter has landed.
func landed_at() -> float:
	var style := UiStyle.get_style()
	return word.length() * style.stamp_letter_step + style.stamp_letter_time


func _draw() -> void:
	var style := UiStyle.get_style()
	var wide := word_font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, style.stamp_size).x
	var foot := size.y / 2.0 + (word_font.get_ascent(style.stamp_size) - word_font.get_descent(style.stamp_size)) / 2.0
	for layer: Color in [echo, color]:
		var shift := style.stamp_echo_offset if layer == echo else Vector2.ZERO
		for i in word.length():
			var landed := clampf((time - i * style.stamp_letter_step) / style.stamp_letter_time, 0.0, 1.0)
			if landed <= 0.0:
				continue
			var left := size.x - wide + word_font.get_string_size(word.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, style.stamp_size).x
			var letter := word_font.get_string_size(word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, style.stamp_size).x
			var middle := Vector2(left + letter / 2.0, size.y / 2.0)
			var grow := lerpf(style.stamp_letter_grow, 1.0, ease(landed, 0.5))  # tune-ok
			draw_set_transform(middle + shift * landed, 0.0, Vector2.ONE * grow)
			draw_string(word_font, Vector2(left, foot) - middle, word[i], HORIZONTAL_ALIGNMENT_LEFT, -1,
					style.stamp_size, Color(layer, layer.a * landed))
	draw_set_transform(Vector2.ZERO)

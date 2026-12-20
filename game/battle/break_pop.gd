class_name BreakPop
extends Control
## The text that slams onto a unit whose toughness breaks, in the breaker's element colour, with a streak
## behind it. Frees itself. Look and timing: ElementFxLook.


## `at` is the unit's chest on screen; the text stands `look.pop_lift` above it, kept inside the screen.
static func spawn(parent: Control, at: Vector2, text: String, color: Color, font_size: int, look: ElementFxLook) -> BreakPop:
	var pop := BreakPop.new()
	pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(pop)
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", look.pop_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color.lerp(Color.WHITE, 0.35))  # tune-ok
	label.add_theme_color_override("font_outline_color", look.pop_outline_color)
	label.add_theme_constant_override("outline_size", look.pop_outline_size)
	var size_of := label.get_combined_minimum_size()
	var bar := TextureRect.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.texture = _streak(color, look)
	bar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bar.size = Vector2(size_of.x * look.pop_bar_width, look.pop_bar_height)
	bar.position = Vector2(-bar.size.x, -bar.size.y) * 0.5 + Vector2(0, size_of.y * 0.3)  # tune-ok
	pop.add_child(bar)
	pop.add_child(label)
	label.position = -size_of * 0.5  # tune-ok
	var half := Vector2(maxf(size_of.x, bar.size.x), size_of.y) * 0.5 + Vector2.ONE * look.pop_edge_margin  # tune-ok
	var view := parent.get_viewport_rect().size
	pop.position = (at - Vector2(0, look.pop_lift)).clamp(half, view - half)
	pop.rotation_degrees = look.pop_tilt_degrees
	pop.scale = Vector2.ONE * look.pop_start_scale
	pop.modulate.a = 0.0
	var tween := pop.create_tween()
	tween.tween_property(pop, "scale", Vector2.ONE, look.pop_in_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(pop, "modulate:a", 1.0, look.pop_in_time * 0.5)  # tune-ok
	tween.tween_interval(look.pop_hold_time)
	tween.tween_property(pop, "modulate:a", 0.0, look.pop_fade_time)
	tween.parallel().tween_property(pop, "position:y", pop.position.y - look.pop_drift, look.pop_fade_time)
	tween.tween_callback(pop.queue_free)
	return pop


## A streak of the colour that fades out at both ends.
static func _streak(color: Color, look: ElementFxLook) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, look.pop_bar_fade, 1.0 - look.pop_bar_fade, 1.0])  # tune-ok
	gradient.colors = PackedColorArray([
			Color(color, 0.0), Color(color, look.pop_bar_alpha), Color(color, look.pop_bar_alpha), Color(color, 0.0)])  # tune-ok
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	return texture

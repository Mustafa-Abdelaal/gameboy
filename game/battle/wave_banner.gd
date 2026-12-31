class_name WaveBanner
extends Control
## The plate that announces a wave ("Wave 1 of 2"): it slides in from the left, drifts while it is read and
## leaves to the right. Also the words themselves, for this banner and the small text in the corner.
## Sizes, colours and times are TransitionsConfig's.

var _look: TransitionsConfig
var _label: Label
var _sub: Label  # the second line: how many enemies, or the boss
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## What the banner says at the start of `run`'s wave. Empty = no banner: a battle on the run map, or a
## fight that has only one wave.
static func title(look: TransitionsConfig, run: EndlessRun) -> String:
	if run == null:
		return ""
	return wave_words(look, run.wave, run.encounter.wave_count() if run.encounter != null else 0)


## `waves` = how many the fight has, 0 = endless.
static func wave_words(look: TransitionsConfig, wave: int, waves: int) -> String:
	if waves == 1:
		return ""
	var text := look.wave_of_text if waves > 1 else look.wave_text
	return text.format({"wave": wave, "waves": waves})


## The text in the corner during the fight: the wave, and how many enemies still wait outside.
static func corner_words(look: TransitionsConfig, run: EndlessRun) -> String:
	var lines := PackedStringArray()
	if title(look, run) != "":
		lines.append(title(look, run))
	if run.enemies_queued() > 0:
		lines.append(look.waiting_text.format({"count": run.enemies_queued()}))
	return "\n".join(lines)


func present(look: TransitionsConfig, text: String, sub := "", boss := false) -> void:
	finish()
	_look = look
	if _label == null:
		_label = HudKit.label(Content.registry.presentation().hud, text, look.banner_font_size, look.banner_text_color)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_theme_constant_override("separation", look.banner_line_gap)
		column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(column)
		column.add_child(_label)
		_sub = HudKit.label(Content.registry.presentation().hud, "", look.banner_sub_font_size, look.banner_text_color)
		_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(_sub)
	_label.text = text
	_sub.text = sub
	_sub.visible = sub != ""
	_sub.add_theme_color_override("font_color", look.banner_accent_color if boss else look.banner_text_color)
	size = look.banner_size
	var area := get_viewport_rect().size
	var home := area.x / 2.0 - size.x / 2.0  # the middle of the screen  # tune-ok
	var beyond := size.x + look.banner_tail
	position = Vector2(-beyond, area.y * look.banner_height_share - size.y / 2.0)  # tune-ok
	visible = true
	queue_redraw()
	if look.banner_sound != &"":
		AudioHub.play(get_tree(), look.banner_sound)
	var drift := look.banner_drift / 2.0  # half before the middle, half after  # tune-ok
	_tween = create_tween()
	_tween.tween_property(self, "position:x", home - drift, look.banner_in_seconds) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position:x", home + drift, look.banner_hold_seconds)
	_tween.tween_property(self, "position:x", area.x + look.banner_tail, look.banner_out_seconds) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_callback(finish)


## Takes the banner away at once.
func finish() -> void:
	if _tween != null:
		_tween.kill()
	visible = false


func _draw() -> void:
	if _look == null:
		return
	var lean := Vector2(_look.banner_slant, 0.0)
	var top_left := lean
	var top_right := Vector2(size.x, 0.0)
	var low_right := size - lean
	var low_left := Vector2(0.0, size.y)
	draw_colored_polygon(PackedVector2Array([top_left, top_right, low_right, low_left]), _look.banner_color)
	var bright := _look.banner_accent_color
	var gone := Color(bright, 0.0)
	var width := _look.banner_line_width
	draw_line(top_left, top_right, bright, width, true)
	draw_line(low_left, low_right, bright, width, true)
	# A line runs off each end and fades out.
	draw_polyline_colors([top_right, top_right + Vector2(_look.banner_tail, 0.0)], [bright, gone], width, true)
	draw_polyline_colors([low_left, low_left - Vector2(_look.banner_tail, 0.0)], [bright, gone], width, true)
	# A solid gold block at each end.
	var block := Vector2(size.y / 6.0, 0.0)  # tune-ok
	draw_colored_polygon(PackedVector2Array([top_left, top_left + block, low_left + block, low_left]), bright)
	draw_colored_polygon(PackedVector2Array([top_right - block, top_right, low_right, low_right - block]), bright)

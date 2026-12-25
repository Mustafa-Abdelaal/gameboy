class_name BossWarning
extends Control
## The card before a boss walks in: the screen darkens and a wide band opens across it, with running
## warning stripes along its top and bottom, the warning word and the boss's name. Sizes, colours, texts
## and times are TransitionsConfig's.

var _look: TransitionsConfig
var _dim: ColorRect
var _band: ColorRect
var _word: Label
var _name_label: Label
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func present(look: TransitionsConfig, boss_name: String) -> void:
	finish()
	_look = look
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for child in get_children():
		child.queue_free()
	_build(boss_name)
	visible = true
	AudioHub.play(get_tree(), look.warning_sound)
	_dim.modulate.a = 0.0
	_band.scale.y = 0.0
	_tween = create_tween()
	_tween.tween_property(_band, "scale:y", 1.0, look.warning_in_seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_dim, "modulate:a", 1.0, look.warning_in_seconds)
	if look.warning_pulses == 0:
		_tween.tween_interval(look.warning_hold_seconds)
	else:
		var half := look.warning_hold_seconds / look.warning_pulses / 2.0  # down, then up again  # tune-ok
		for i in look.warning_pulses:
			_tween.tween_property(_word, "modulate:a", look.warning_pulse_low, half).set_trans(Tween.TRANS_SINE)
			_tween.tween_property(_word, "modulate:a", 1.0, half).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_band, "scale:y", 0.0, look.warning_out_seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(_dim, "modulate:a", 0.0, look.warning_out_seconds)
	_tween.tween_callback(finish)


## Takes the card away at once.
func finish() -> void:
	if _tween != null:
		_tween.kill()
	visible = false


func _build(boss_name: String) -> void:
	var area := get_viewport_rect().size
	_dim = ColorRect.new()
	_dim.color = _look.warning_dim_color
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_band = ColorRect.new()
	_band.color = _look.warning_band_color
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.size = Vector2(area.x, _look.warning_height)
	_band.position = Vector2(0.0, (area.y - _look.warning_height) / 2.0)  # the middle of the screen  # tune-ok
	_band.pivot_offset = _band.size / 2.0  # it opens from its middle line  # tune-ok
	add_child(_band)
	_band.add_child(Stripes.new(_look, area.x, 1.0))
	var low := Stripes.new(_look, area.x, -1.0)
	low.position.y = _look.warning_height - _look.stripe_height
	_band.add_child(low)

	var hud := Content.registry.presentation().hud
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_band.add_child(column)
	_word = HudKit.label(hud, _look.warning_text, _look.warning_font_size, _look.warning_text_color)
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bold := HudKit.theme_for(hud).default_font  # its weight is set on a variation: a variation of that would lose it
	var spaced: FontVariation = bold.duplicate() if bold is FontVariation else FontVariation.new()
	if not bold is FontVariation:
		spaced.base_font = bold
	spaced.spacing_glyph = _look.warning_letter_gap
	_word.add_theme_font_override("font", spaced)
	column.add_child(_word)
	_name_label = HudKit.label(hud, "", _look.warning_name_font_size, _look.warning_name_color)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	HudKit.fit(hud, _name_label, boss_name, _look.warning_name_font_size, area.x)
	column.add_child(_name_label)


## One row of slanted stripes that runs sideways (`way` 1 = right, -1 = left).
class Stripes extends Control:
	var _look: TransitionsConfig
	var _way := 1.0
	var _run := 0.0

	func _init(look: TransitionsConfig, wide: float, way: float) -> void:
		_look = look
		_way = way
		size = Vector2(wide, look.stripe_height)
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_run = fposmod(_run + delta * _look.stripe_speed * _way, _look.stripe_width * 2.0)  # a stripe and its gap  # tune-ok
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), _look.stripe_gap_color)
		var wide := Vector2(_look.stripe_width, 0.0)
		var lean := Vector2(size.y, 0.0)
		var x := _run - _look.stripe_width * 2.0 - size.y  # tune-ok
		while x < size.x:
			var low := Vector2(x, size.y)
			var top := Vector2(x, 0.0) + lean
			draw_colored_polygon(PackedVector2Array([low, top, top + wide, low + wide]), _look.stripe_color)
			x += _look.stripe_width * 2.0  # tune-ok

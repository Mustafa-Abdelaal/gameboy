class_name TargetPlate
extends PanelContainer
## The name plate of the unit you are aiming at (or hovering): name, HP with numbers, the
## white toughness bar. Slides in from the right edge when a target appears and fades when there is none.
## Values come from the sim while the player is choosing (nothing is playing then, so they are current).

var _hud: HudConfig
var _name: Label
var _bar: TrailBar
var _toughness: ToughnessBar
var _extra: Label
var _shown_key := ""
var _tween: Tween
var _base_x := 0.0


func setup(hud: HudConfig, config: BattlePresentationConfig) -> void:
	_hud = hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	offset_left = hud.screen_margin
	offset_right = hud.screen_margin + hud.plate_width
	offset_top = hud.plate_top
	grow_horizontal = Control.GROW_DIRECTION_END
	add_theme_stylebox_override("panel", HudKit.panel_style(hud, hud.panel_color, hud.panel_border_color, 10))  # tune-ok
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)  # tune-ok
	add_child(box)
	_name = HudKit.label(hud, "", hud.plate_name_font_size)
	box.add_child(_name)
	_bar = TrailBar.new()
	_bar.setup(hud, config.enemy_hp_color, config.bar_background_color, hud.card_hp_height, hud.card_hp_font_size)
	box.add_child(_bar)
	# The toughness shares the status line, so the plate does not grow down into the turn order.
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 12)  # tune-ok
	box.add_child(line)
	_toughness = ToughnessBar.new()
	_toughness.setup(hud, hud.toughness_plate_height)
	_toughness.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_toughness.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_toughness)
	_extra = HudKit.label(hud, "", hud.plate_font_size, hud.dim_text_color)
	line.add_child(_extra)
	_base_x = offset_left


func show_unit(unit: Combatant, hp_color: Color) -> void:
	if unit == null:
		hide_plate()
		return
	HudKit.fit(_hud, _name, unit.display_name, _hud.plate_name_font_size, _hud.plate_width - 20.0)  # tune-ok
	_bar.set_value_now(unit.hp, unit.max_hp)
	_bar.set_fill_color(hp_color)
	var lines := PackedStringArray()
	_toughness.visible = unit.layers_max > 0
	_toughness.set_layers(unit.layers, unit.layers_max, unit.is_broken(), false)
	var statuses := unit.status_list()
	lines.append("%d status%s" % [statuses.size(), "" if statuses.size() == 1 else "es"] if not statuses.is_empty() else "no statuses")
	_extra.text = "  |  ".join(lines)
	if _shown_key != unit.key or not visible:
		_shown_key = unit.key
		visible = true
		if _tween != null:
			_tween.kill()
		modulate.a = 0.0
		offset_left = _base_x - _hud.plate_slide
		offset_right = _base_x + _hud.plate_width - _hud.plate_slide
		_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_property(self, "modulate:a", 1.0, _hud.plate_time)
		_tween.tween_property(self, "offset_left", _base_x, _hud.plate_time)
		_tween.tween_property(self, "offset_right", _base_x + _hud.plate_width, _hud.plate_time)


func hide_plate() -> void:
	if not visible:
		return
	_shown_key = ""
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, _hud.plate_time)
	_tween.tween_callback(func() -> void: visible = false)

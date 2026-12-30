class_name TargetPlate
extends PanelContainer
## The name plate of the unit you are aiming at (or hovering), in the top right corner: name, HP with numbers, the
## white toughness bar. Slides in from the right edge when a target appears and fades when there is none.
## Values come from the sim while the player is choosing (nothing is playing then, so they are current).

var _hud: HudConfig
var _title_row: HBoxContainer
var _weak_slot: HBoxContainer
var _name: Label
var _class_slot: HBoxContainer
var _type_slot: HBoxContainer
var _class_arrow: AdvantageArrow
var _type_arrow: AdvantageArrow
var _bar: TrailBar
var _toughness: ToughnessBar
var _statuses: StatusChips
var _shown_key := ""
var _tween: Tween
var _base_x := 0.0


func setup(hud: HudConfig, config: BattlePresentationConfig) -> void:
	_hud = hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -hud.screen_margin - hud.plate_width
	offset_right = -hud.screen_margin
	offset_top = hud.plate_top
	custom_minimum_size.x = hud.plate_width  # keeps its width when the boss leaves the HP bar out
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_theme_stylebox_override("panel", HudKit.panel_style(hud, hud.panel_color, hud.panel_border_color, 10))  # tune-ok
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)  # tune-ok
	add_child(box)
	_name = HudKit.label(hud, "", hud.plate_name_font_size)
	var title := HBoxContainer.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_constant_override("separation", int(hud.advantage_gap))
	box.add_child(title)
	_title_row = title
	_weak_slot = _slot(box)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_child(_name)
	_class_slot = _slot(title)
	_class_arrow = _arrow(title)
	_type_slot = _slot(title)
	_type_arrow = _arrow(title)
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
	_statuses = StatusChips.new()
	_statuses.setup(config, hud.card_status_size, hud.card_status_max)
	line.add_child(_statuses)
	_base_x = offset_left


## `no_hp` is the boss: its name, HP and toughness are on the wide bar, so only weaknesses and statuses show. `matchup` is BattleSim's answer for the
## picked move against this unit, empty when there is none: it gives the two advantage arrows.
func show_unit(unit: Combatant, hp_color: Color, no_hp := false, matchup := {}) -> void:
	if unit == null:
		hide_plate()
		return
	HudKit.fit(_hud, _name, unit.display_name, _hud.plate_name_font_size, _hud.plate_width - _hud.plate_icons_width)
	_set_badge(_class_slot, unit.combat_class)
	_set_badge(_type_slot, unit.combat_type)
	_class_arrow.set_value(matchup.get("class_multiplier", 1.0))
	_type_arrow.set_value(matchup.get("type_multiplier", 1.0))
	_title_row.visible = not no_hp
	_weak_slot.visible = no_hp
	_bar.visible = not no_hp
	_bar.set_value_now(unit.hp, unit.max_hp)
	_bar.set_fill_color(hp_color)
	_toughness.visible = unit.layers_max > 0 and not no_hp
	_toughness.set_layers(unit.layers, unit.layers_max, unit.is_broken(), false)
	_toughness.set_preview(matchup.get("layers", 0))
	var statuses := unit.statuses
	_statuses.show_list(statuses)
	_statuses.visible = not statuses.is_empty()
	var width := 0.0 if no_hp else _hud.plate_width
	if _shown_key != unit.key or not visible:
		for child in _weak_slot.get_children():
			_weak_slot.remove_child(child)
			child.queue_free()
		if no_hp:
			var row := WeaknessRow.new()
			row.setup(_hud, unit.weaknesses)
			_weak_slot.add_child(row)
		custom_minimum_size.x = width
		_base_x = -_hud.screen_margin - width
		offset_right = -_hud.screen_margin
		offset_left = _base_x
		reset_size()
	if _shown_key != unit.key or not visible:
		_shown_key = unit.key
		visible = true
		if _tween != null:
			_tween.kill()
		modulate.a = 0.0
		offset_left = _base_x + _hud.plate_slide
		offset_right = _base_x + width + _hud.plate_slide
		_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_property(self, "modulate:a", 1.0, _hud.plate_time)
		_tween.tween_property(self, "offset_left", _base_x, _hud.plate_time)
		_tween.tween_property(self, "offset_right", _base_x + width, _hud.plate_time)


func _slot(parent: Control) -> HBoxContainer:
	var slot := HBoxContainer.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(slot)
	return slot


func _arrow(parent: Control) -> AdvantageArrow:
	var arrow := AdvantageArrow.new()
	arrow.setup(_hud)
	parent.add_child(arrow)
	return arrow


func _set_badge(slot: HBoxContainer, id: StringName) -> void:
	var old: AttributeBadge = slot.get_child(0) if slot.get_child_count() > 0 else null
	if old != null and old.id == id:
		return
	if old != null:
		slot.remove_child(old)
		old.queue_free()
	slot.visible = not id.is_empty()
	if not id.is_empty():
		slot.add_child(AttributeBadge.make(id, _hud.plate_icon_size))


func hide_plate() -> void:
	if not visible:
		return
	_shown_key = ""
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, _hud.plate_time)
	_tween.tween_callback(func() -> void: visible = false)

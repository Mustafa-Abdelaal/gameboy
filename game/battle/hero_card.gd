class_name HeroCard
extends Button
## One front-row hero in the bottom-left: name, HP bar, energy bar. When the
## energy is full it turns the ready color and shows "ULT"; clicking it asks
## the battle to fire the ultimate (the battle checks with the sim).

var unit: Combatant
var ult_ready := false
var _shown_hp := 0
var _shown_energy := 0
var _config: BattlePresentationConfig
var _hp: ProgressBar
var _energy: ProgressBar
var _name: Label
var _ult: Label
var _compact := false
var chips: StatusChips


func setup(combatant: Combatant, presentation: BattlePresentationConfig) -> void:
	unit = combatant
	_config = presentation
	custom_minimum_size = Vector2(170, 110)  # tune-ok
	focus_mode = Control.FOCUS_NONE
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	_name = Label.new()
	_name.text = unit.display_name
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_name)
	_hp = _bar(box, presentation.party_hp_color)
	_energy = _bar(box, presentation.energy_color)
	_ult = Label.new()
	_ult.text = ""
	_ult.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_ult)
	chips = StatusChips.new()
	box.add_child(chips)
	chips.setup(presentation)
	set_hp(unit.hp, unit.max_hp)
	set_energy(unit.energy, unit.max_energy)


## Back-row look: a smaller card (size and font from the presentation config)
## with the ULT tag on the name line.
func set_compact(on: bool) -> void:
	_compact = on
	custom_minimum_size = _config.back_card_size if on else Vector2(170, 110)  # tune-ok
	var bar_height := _config.back_card_bar_height if on else 14.0  # tune-ok
	_hp.custom_minimum_size.y = bar_height
	_energy.custom_minimum_size.y = bar_height
	if on:
		_name.add_theme_font_size_override("font_size", _config.back_card_font_size)
	else:
		_name.remove_theme_font_size_override("font_size")
	_ult.visible = not on
	chips.setup(_config, on)
	_refresh()


func _bar(parent: Control, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)  # tune-ok
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	return bar


func set_hp(value: int, max_value: int) -> void:
	_shown_hp = value
	_hp.max_value = max_value
	_hp.value = value
	_refresh()


func set_energy(value: int, max_value: int) -> void:
	_shown_energy = value
	_energy.max_value = max_value
	_energy.value = value
	_refresh()


func _refresh() -> void:
	var ult := unit.move_of_kind(MoveData.Kind.ULTIMATE)
	ult_ready = _shown_hp > 0 and ult != null and _shown_energy >= ult.energy_cost
	_ult.text = "ULT" if ult_ready else ""
	_name.text = unit.display_name + ("  ULT" if _compact and ult_ready else "")
	modulate = _config.ult_ready_color if ult_ready else (Color.WHITE if _shown_hp > 0 else Color(1, 1, 1, 0.4))  # tune-ok

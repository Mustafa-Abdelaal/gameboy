class_name SupportCard
extends PanelContainer
## One supporter in the support row above the action bar: name, short skill label, and
## either a charge bar (charging skill) or a "permanent buff" tag. The bar only changes
## from played-back events (the sim runs ahead of the screen), and flashes when it fires.

var unit: Combatant
var _config: BattlePresentationConfig
var _bar: ProgressBar
var _line: Label
var _short := ""
var _inner_width := 0.0
var _shown_charge := 0


func setup(combatant: Combatant, presentation: BattlePresentationConfig) -> void:
	unit = combatant
	_config = presentation
	custom_minimum_size = presentation.support_card_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", HudKit.panel_style(presentation.hud, presentation.hud.panel_color, presentation.hud.panel_border_color, 8))  # tune-ok
	var hud := presentation.hud
	var inner := custom_minimum_size.x - 16.0  # tune-ok
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)  # tune-ok
	add_child(box)
	var title := HudKit.label(hud, "", presentation.support_card_font_size)
	HudKit.fit(hud, title, unit.display_name, presentation.support_card_font_size, inner)
	box.add_child(title)
	var skill := unit.support_skill
	_line = HudKit.label(hud, "", presentation.support_card_font_size - 4, hud.dim_text_color)  # tune-ok
	_short = SupportText.short_label(skill) if skill != null else ""
	_inner_width = inner
	box.add_child(_line)
	if skill != null and skill.is_charging_support():
		_bar = ProgressBar.new()
		_bar.show_percentage = false
		_bar.custom_minimum_size = Vector2(0, presentation.back_card_bar_height - 2)  # tune-ok
		_bar.max_value = skill.charge_needed
		var fill := StyleBoxFlat.new()
		fill.bg_color = presentation.support_charge_color
		_bar.add_theme_stylebox_override("fill", fill)
		var track := StyleBoxFlat.new()
		track.bg_color = presentation.bar_background_color
		_bar.add_theme_stylebox_override("background", track)
		box.add_child(_bar)
		set_charge(unit.charge)
	else:
		_line.text = _short + "  (permanent)"
		_fit_line()


func set_charge(value: int) -> void:
	_shown_charge = value
	if _bar != null:
		_bar.value = value
		_line.text = "%s  %d/%d" % [_short, value, unit.support_skill.charge_needed]
		_fit_line()


func _fit_line() -> void:
	HudKit.fit(_config.hud, _line, _line.text, _config.support_card_font_size - 4, _inner_width)  # tune-ok


## The played-back SUPPORT_FIRED: a short flash and the bar drops to what is left.
func flash(charge_after: int) -> Tween:
	set_charge(charge_after)
	modulate = Color(2.2, 2.2, 1.2)  # tune-ok
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, _config.support_flash_time)  # tune-ok
	return tween

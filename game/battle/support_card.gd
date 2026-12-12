class_name SupportCard
extends PanelContainer
## One supporter in the support column at the right edge: name, short skill label, and
## either a charge bar (charging skill) or a "permanent buff" tag. The bar only changes
## from played-back events (the sim runs ahead of the screen), and flashes when it fires.

var unit: Combatant
var _config: BattlePresentationConfig
var _bar: ProgressBar
var _count: Label
var _shown_charge := 0


func setup(combatant: Combatant, presentation: BattlePresentationConfig) -> void:
	unit = combatant
	_config = presentation
	custom_minimum_size = presentation.support_card_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = presentation.support_charge_color.darkened(0.8)  # tune-ok
	back.border_color = presentation.support_charge_color
	back.set_border_width_all(2)  # tune-ok
	back.set_content_margin_all(8)  # tune-ok
	add_theme_stylebox_override("panel", back)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var title := Label.new()
	title.text = unit.display_name
	title.add_theme_font_size_override("font_size", presentation.support_card_font_size)
	box.add_child(title)
	var skill := unit.support_skill
	var label := Label.new()
	label.text = SupportText.short_label(skill) if skill != null else ""
	label.add_theme_font_size_override("font_size", presentation.support_card_font_size - 4)  # tune-ok
	label.modulate = Color(1, 1, 1, 0.8)  # tune-ok
	box.add_child(label)
	if skill != null and skill.is_charging_support():
		_bar = ProgressBar.new()
		_bar.show_percentage = false
		_bar.custom_minimum_size = Vector2(0, presentation.back_card_bar_height + 4)  # tune-ok
		_bar.max_value = skill.charge_needed
		var fill := StyleBoxFlat.new()
		fill.bg_color = presentation.support_charge_color
		_bar.add_theme_stylebox_override("fill", fill)
		box.add_child(_bar)
		_count = Label.new()
		_count.add_theme_font_size_override("font_size", presentation.support_card_font_size - 4)  # tune-ok
		box.add_child(_count)
		set_charge(unit.charge)
	else:
		var tag := Label.new()
		tag.text = "permanent buff"
		tag.add_theme_font_size_override("font_size", presentation.support_card_font_size - 4)  # tune-ok
		tag.add_theme_color_override("font_color", presentation.support_charge_color)
		box.add_child(tag)


func set_charge(value: int) -> void:
	_shown_charge = value
	if _bar != null:
		_bar.value = value
		_count.text = "charge %d / %d" % [value, unit.support_skill.charge_needed]


## The played-back SUPPORT_FIRED: a short flash and the bar drops to what is left.
func flash(charge_after: int) -> Tween:
	set_charge(charge_after)
	modulate = Color(2.2, 2.2, 1.2)  # tune-ok
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, _config.support_flash_time)  # tune-ok
	return tween

class_name SellModal
extends Control
## "Sell Kiana?" on top of the hub: who goes, for how much gold, and what happens to their weapon.
## The highlight starts on Keep, so pressing the same button twice never sells anyone.
## It decides nothing: the hub sells when `confirmed` comes, and closes the window on `closed`.

signal confirmed
signal closed

var _sheet: PopSheet


func setup(run: RunState, config: HubPresentationConfig, hero: OwnedHero) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var block := Control.new()  # takes the clicks meant for the screen behind
	block.set_anchors_preset(Control.PRESET_FULL_RECT)
	block.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(block)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)  # tune-ok: look only
	center.add_child(body)
	_sheet = PopSheet.make(body)
	add_child(_sheet)
	move_child(_sheet, 0)
	var face := CharacterIcon.make(hero.data, config.icon_size * 2.0)  # tune-ok: look only
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(face)
	body.add_child(RarityCard.line("Sell %s  %s  for %d gold?" % [hero.data.display_name,
			HubCard.pips(hero.rank, run.config.max_rank), run.sell_value(hero)], config.title_font_size, config.gold_color))
	var after := "This character leaves your run."
	if hero.weapon != null:
		after += " The weapon %s goes back to your bag." % hero.weapon.data.display_name
	body.add_child(RarityCard.line(after, config.hint_font_size))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)  # tune-ok: look only
	body.add_child(buttons)
	buttons.add_child(_button("Close", "Keep", config, closed))
	buttons.add_child(_button("ConfirmSell", "Sell", config, confirmed))


func _button(node_name: String, text: String, config: HubPresentationConfig, pressed: Signal) -> Button:
	var b := Button.new()
	b.name = node_name
	b.theme_type_variation = &"SlantButtonRun"
	b.text = text
	b.add_theme_font_size_override("font_size", config.body_font_size)
	b.custom_minimum_size = Vector2(260, 60)  # tune-ok: look only
	b.focus_mode = Control.FOCUS_ALL
	UiFx.focus_on_hover(b)
	b.pressed.connect(func() -> void: pressed.emit())
	return b


## The sheet shuts over `screen` after the window is gone.
func leave(screen: Node) -> void:
	_sheet.leave(screen)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()

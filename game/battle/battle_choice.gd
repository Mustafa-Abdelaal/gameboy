class_name BattleChoice
extends Control
## A question in the middle of a battle: a dark band with a heading and one card for each answer ("who steps in",
## the reward for a cleared wave). The cards come in one after another; the chosen one has a gold frame, is brighter
## and a little bigger, the others are dim. Mouse, keys and gamepad move the same one mark. battle.gd says what the
## cards are and what picking one does. Sizes and times: UiStyle `choice_*`.

var cards := HBoxContainer.new()
var _sheet: PopSheet


func _init(heading: String) -> void:
	var style := UiStyle.get_style()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content := MarginContainer.new()
	for side: String in ["margin_top", "margin_bottom"]:
		content.add_theme_constant_override(side, style.choice_padding * 2)  # tune-ok
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", style.choice_gap)
	var title := _label(heading, style.choice_heading_size, style.text_main)
	box.add_child(title)
	cards.add_theme_constant_override("separation", style.choice_gap)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(cards)
	content.add_child(box)
	center.add_child(content)
	_sheet = PopSheet.make(content)
	add_child(_sheet)
	add_child(center)
	UiTheme.apply(self, false)


## A back-row hero: picture, name and an HP bar.
func add_hero(hud: HudConfig, unit: Combatant, picked: Callable) -> Button:
	var style := UiStyle.get_style()
	var share := clampf(float(unit.hp) / maxf(unit.max_hp, 1.0), 0.0, 1.0)
	var bar := Control.new()
	bar.custom_minimum_size = style.choice_hp_size
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.draw.connect(func() -> void:
		Slant.fill(bar, Rect2(Vector2.ZERO, bar.size), Color(style.text_dim, 0.3))  # tune-ok
		Slant.fill(bar, Rect2(Vector2.ZERO, Vector2(bar.size.x * share, bar.size.y)), style.choice_hp_color))
	return _add_card([HeroTile.make(hud, unit, style.choice_picture_size, style.choice_title_size),
			_label(unit.display_name, style.choice_title_size, style.text_main), bar,
			_label("HP %d / %d" % [unit.hp, unit.max_hp], style.choice_text_size, style.text_dim)], picked)


## A reward: the icon of what it changes (a revive shows the hero), its name and what it does.
func add_reward(hud: HudConfig, card: RewardCard, picked: Callable) -> Button:
	var style := UiStyle.get_style()
	var picture: Control
	if card.kind == RewardCard.Kind.REVIVE:
		picture = HeroTile.make(hud, card.hero, style.choice_picture_size, style.choice_title_size)
	else:
		var icon := TextureRect.new()
		icon.texture = style.choice_reward_icons.get(_changes(card))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2.ONE * style.choice_picture_size
		icon.modulate = style.accent
		picture = icon
	var what := _label(card.description, style.choice_text_size, style.text_dim)
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	what.custom_minimum_size.x = style.choice_card_size.x - style.choice_padding * 2  # tune-ok
	return _add_card([picture, _label(card.title, style.choice_title_size, style.text_main), what], picked)


## Call once the question is on screen: the cards rise in and the first takes the mark.
func start() -> void:
	var style := UiStyle.get_style()
	var buttons := cards.get_children()
	UiNav.keep_focus_row(buttons)
	for i in buttons.size():
		var button: Button = buttons[i]
		button.modulate = _shade(style.choice_dim)
		button.modulate.a = 0.0
		button.offset_transform_position.y = style.choice_rise
		var rise := button.create_tween().set_parallel()
		rise.tween_property(button, "offset_transform_position:y", 0.0, style.choice_in_time) \
				.set_delay(i * style.choice_in_step).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		rise.tween_property(button, "modulate:a", 1.0, style.choice_in_time).set_delay(i * style.choice_in_step)
	(buttons[0] as Button).grab_focus()


## Takes the question away; the band snaps shut where it was.
func close() -> void:
	if is_inside_tree():
		_sheet.leave(get_parent(), get_index())
	queue_free()


func _add_card(pieces: Array, picked: Callable) -> Button:
	var style := UiStyle.get_style()
	var button := Button.new()
	button.custom_minimum_size = style.choice_card_size
	button.offset_transform_enabled = true
	button.offset_transform_visual_only = true
	var plate := StyleBoxFlat.new()
	plate.bg_color = style.choice_card_color
	for state: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, plate)
	var frame := StyleBoxFlat.new()
	frame.draw_center = false
	frame.border_color = style.accent
	frame.set_border_width_all(style.choice_frame_width)
	button.add_theme_stylebox_override("focus", frame)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, style.choice_padding)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for piece: Control in pieces:
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if piece.custom_minimum_size.x == piece.custom_minimum_size.y and piece.custom_minimum_size.x > 0.0:
			piece.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(piece)
	button.add_child(column)
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(_mark.bind(button, true))
	button.focus_exited.connect(_mark.bind(button, false))
	button.pressed.connect(picked)
	cards.add_child(button)
	return button


func _mark(button: Button, on: bool) -> void:
	var style := UiStyle.get_style()
	var shade := _shade(style.choice_bright if on else style.choice_dim)
	var tween := button.create_tween().set_parallel()
	tween.tween_property(button, "offset_transform_scale",
			Vector2.ONE * (style.choice_grow if on else 1.0), style.choice_grow_time)
	for channel: String in ["r", "g", "b"]:  # not the alpha: the card may still be coming in
		tween.tween_property(button, "modulate:" + channel, shade.r, style.choice_grow_time)


static func _shade(level: float) -> Color:
	return Color(level, level, level)


static func _changes(card: RewardCard) -> String:
	if card.kind != RewardCard.Kind.UPGRADE:
		return "hp"
	match card.upgrade.stat:
		SquadUpgradeData.Stat.ATTACK:
			return "attack"
		SquadUpgradeData.Stat.DEFENSE:
			return "defense"
		SquadUpgradeData.Stat.SPEED:
			return "speed"
	return "hp"


func _label(text: String, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	return label

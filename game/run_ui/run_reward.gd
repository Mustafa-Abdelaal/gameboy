class_name RunRewardScreen
extends RunScreen
## A reward node: no fight. Opening it pays the extra gold; when the node holds the special item shop a
## "Visit item shop" button opens its own screen and has the highlight first. Continue leaves the node (the
## shop is gone then), so it asks first while the shop was never opened.


func _build() -> void:
	var cfg := Content.registry.hub_presentation()
	var gained := state.open_reward()  # 0 when it was already opened (the save then shows the map next)
	RunSession.save()
	_root.add_child(_top_bar())
	_root.add_child(_label("Reward", 56, HORIZONTAL_ALIGNMENT_CENTER))  # tune-ok
	if gained > 0:
		_root.add_child(_gold_row(cfg, gained))
		AudioHub.play(get_tree(), cfg.reward_sound)
	if state.rarity_boost > 0.0:
		var badge := _strip(_label("Rarer heroes now show up more often in the shop", cfg.hint_font_size))
		badge.name = "RareBadge"
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_root.add_child(badge)
	var visit: Button
	if state.item_shop_here():
		visit = _shop_choice(cfg)
		_root.add_child(visit)
	var next := _button("Continue", 32, Vector2(300, 72))  # tune-ok
	next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next.name = "Continue"
	next.pressed.connect(_on_continue)
	_root.add_child(next)
	_root.add_child(KeyHints.centred("Space  choose      Esc  continue", "A  choose      B  continue"))
	(visit if visit != null else next).grab_focus()
	UiFx.stagger(_root)


func _leave() -> void:
	state.leave_item_shop()
	RunSession.save()
	_go(RunSession.MAP_SCENE)


func _on_continue() -> void:
	if state.item_shop_here() and RunSession.shop_seen_node != state.current_node:
		_ask_leave()
	else:
		_leave()


## Back is Continue, but asks first whenever an item shop would be lost with it.
func _on_back() -> void:
	if state.item_shop_here():
		_ask_leave()
	else:
		_leave()


func _ask_leave() -> void:
	var box := ChoiceBox.ask(self, "Leave the item shop behind?", ["Stay", "Leave"])
	box.answered.connect(func(index: int) -> void:
		if index == 1:
			_leave())


## A coin and the gold this node paid, counting up.
func _gold_row(cfg: HubPresentationConfig, gained: int) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", cfg.section_gap * 2)
	row.add_child(_picture("coin", cfg.reward_coin_size, cfg.gold_color))
	var amount := _label("", cfg.reward_gold_font_size)
	amount.name = "GoldWon"
	amount.add_theme_color_override("font_color", cfg.gold_color)
	row.add_child(amount)
	_count_up(amount, "+%d gold", gained)
	return row


## The item shop as one large choice: a picture, what is on offer, and that it does not wait.
func _shop_choice(cfg: HubPresentationConfig) -> Button:
	var visit := _button("", cfg.body_font_size, cfg.shop_choice_size)
	visit.name = "VisitItemShop"
	visit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	visit.pressed.connect(func() -> void:
		RunSession.shop_seen_node = state.current_node
		_go(RunSession.ITEM_SHOP_SCENE))
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", cfg.section_gap * 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visit.add_child(row)
	var sword := _picture("sword", cfg.shop_icon_size, cfg.gold_color)
	row.add_child(sword)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	text.add_child(_label("Visit item shop", cfg.message_font_size))
	var items := GridContainer.new()
	items.columns = 2
	items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	items.add_theme_constant_override("h_separation", cfg.section_gap * 3)
	text.add_child(items)
	for weapon in state.weapon_offers():
		if weapon != null:
			items.add_child(_label("%s  %s" % [WeaponText.short_name(weapon, 40), WeaponText.stars(weapon)], cfg.hint_font_size))  # tune-ok: letters
	text.add_child(_label("Gone when you leave", cfg.hint_font_size))
	# A button does not grow with what is inside it, so the card is sized to its words.
	var fit := func() -> void:
		visit.custom_minimum_size = cfg.shop_choice_size.max(row.get_combined_minimum_size() + Vector2.ONE * cfg.section_gap * 4)
	row.minimum_size_changed.connect(fit)
	visit.ready.connect(fit)
	# The words stay readable on the button's light fill while it is marked.
	var tint := func(color: Color) -> void:
		for label: Label in text.find_children("*", "Label", true, false):
			label.add_theme_color_override("font_color", color)
		sword.modulate = color if color == UiStyle.get_style().highlight_text else cfg.gold_color
	visit.focus_entered.connect(tint.bind(UiStyle.get_style().highlight_text))
	visit.focus_exited.connect(tint.bind(UiStyle.get_style().text_main))
	visit.mouse_entered.connect(visit.grab_focus)
	return visit


func _auto_step() -> void:
	state.leave_item_shop()
	_go(RunSession.MAP_SCENE)

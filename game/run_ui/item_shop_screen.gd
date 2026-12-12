class_name ItemShopScreen
extends RunScreen
## The special item shop of a reward node, on its own screen: weapon offers as cards (click to buy),
## a paid Refresh, your gold and a Leave button. It exists only while RunState.item_shop_here().
## It only calls RunState methods (buy_weapon_offer, refresh_weapon_shop); Leave goes back to the reward screen.

var _cfg: HubPresentationConfig
var _body: VBoxContainer
var _message := ""


func _build() -> void:
	_cfg = Content.registry.hub_presentation()
	if not state.item_shop_here():  # no shop here (an old link or a resumed save): back to the hub
		_go(RunSession.MAP_SCENE)
		return
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 20)  # tune-ok: look only
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(_body)
	_rebuild()


func _rebuild() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 24)  # tune-ok: look only
	_body.add_child(header)
	header.add_child(_label("Item shop", _cfg.title_font_size))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var gold := _label("Gold: %d" % state.gold, _cfg.title_font_size)
	gold.name = "Gold"
	gold.add_theme_color_override("font_color", _cfg.gold_color)
	header.add_child(gold)
	var row := HBoxContainer.new()
	row.name = "WeaponOffers"
	row.add_theme_constant_override("separation", 14)  # tune-ok: look only
	_body.add_child(row)
	var offers := state.weapon_offers()
	for slot in offers.size():
		var card := _offer_card(slot, offers[slot])
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # the cards share the full width
		row.add_child(card)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 20)  # tune-ok: look only
	_body.add_child(footer)
	var refresh := _button("Refresh (%d gold)" % state.config.item_shop_refresh_cost, _cfg.body_font_size, Vector2(300, 56))  # tune-ok: look only
	refresh.name = "RefreshWeapons"
	refresh.disabled = not state.can_refresh_weapon_shop()
	refresh.pressed.connect(_on_refresh)
	footer.add_child(refresh)
	var bag_text := "Weapon bag: %d / %d" % [state.weapon_bag().size(), state.config.weapon_bag_size]
	footer.add_child(_label(bag_text, _cfg.body_font_size))
	var msg := _label(_message, _cfg.hint_font_size)
	msg.add_theme_color_override("font_color", Color(1, 0.6, 0.5))  # tune-ok: look only
	footer.add_child(msg)
	var hint := _label("This shop is only here at this reward node. When you leave, it is gone.", _cfg.hint_font_size)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))  # tune-ok: look only
	_body.add_child(hint)
	var leave := _button("Leave", _cfg.body_font_size, Vector2(300, 64))  # tune-ok: look only
	leave.name = "Leave"
	leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	leave.pressed.connect(_on_leave)
	_body.add_child(leave)


## One offer: the weapon card (text at the top, compact) with a Buy button under it.
func _offer_card(slot: int, offer: WeaponData) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)  # tune-ok: look only
	column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var card_size := Vector2(_cfg.shop_card_size.x, 270)  # tune-ok: look only, compact card
	if offer == null:
		var empty := HubCard.make_text(_cfg, card_size, "Sold", [], Color.WHITE, true)
		empty.disabled = true
		column.add_child(empty)
		return column
	var extra: Array = [["Price: %d gold" % state.weapon_offer_price(slot), _cfg.gold_color]]
	var reason := ""
	if not state.can_buy_weapon_offer(slot):
		reason = "Not enough gold" if not state.can_afford(state.weapon_offer_price(slot)) else "Bag full"
		extra.append([reason, Color(1, 0.6, 0.5)])  # tune-ok: look only
	var card := WeaponModal.weapon_card(state, _cfg, OwnedWeapon.make(offer), card_size, extra, true)
	card.name = "WeaponOffer_%d" % slot
	card.disabled = not reason.is_empty()
	card.pressed.connect(_on_buy.bind(slot))
	column.add_child(card)
	var buy := _button("Buy (%d gold)" % state.weapon_offer_price(slot), _cfg.body_font_size, Vector2(0, 56))  # tune-ok: look only
	if not reason.is_empty():
		buy.text = reason
	buy.name = "BuyOffer_%d" % slot
	buy.disabled = not reason.is_empty()
	buy.pressed.connect(_on_buy.bind(slot))
	column.add_child(buy)
	return column


func _on_buy(slot: int) -> void:
	_message = ""
	if state.buy_weapon_offer(slot):
		AudioHub.play(get_tree(), &"shop_buy")
		RunSession.save()
	_rebuild()


func _on_refresh() -> void:
	_message = ""
	if state.refresh_weapon_shop():
		RunSession.save()
	else:
		_message = "Refresh needs %d gold" % state.config.item_shop_refresh_cost
	_rebuild()


func _on_leave() -> void:
	_go(RunSession.REWARD_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_leave()
		get_viewport().set_input_as_handled()

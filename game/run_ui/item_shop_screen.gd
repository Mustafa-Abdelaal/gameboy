class_name ItemShopScreen
extends RunScreen
## The special item shop of a reward node, on its own screen: weapon offers as cards with their price
## (click to buy), one detail panel, a paid Refresh, an extra team slot, your gold and a Leave button. It exists only while RunState.item_shop_here().
## It only calls RunState methods (buy_weapon_offer, refresh_weapon_shop, buy_bonus_slot); Leave goes back to the reward screen.

var _cfg: HubPresentationConfig
var _body: VBoxContainer
var _message := ""
var _detail: VBoxContainer


func _build() -> void:
	_cfg = Content.registry.hub_presentation()
	if not state.item_shop_here():  # no shop here (an old link or a resumed save): back to the hub
		_go(RunSession.MAP_SCENE)
		return
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 20)  # tune-ok: look only
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(_body)
	_rebuild()
	_focus.call_deferred("")


## Puts the highlight on `wanted`, else the first weapon you can buy, else Refresh, else Leave.
func _focus(wanted: String) -> void:
	var names: Array = [wanted]
	for slot in state.weapon_offers().size():
		names.append("WeaponOffer_%d" % slot)
	names.append_array(["RefreshWeapons", "Leave"])
	RarityCard.focus_first(self, names)


func _rebuild() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 24)  # tune-ok: look only
	_body.add_child(header)
	header.add_child(_title("Item shop"))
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
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_detail = VBoxContainer.new()
	_detail.name = "Detail"
	_detail.custom_minimum_size = Vector2(0, _cfg.weapon_detail_height)
	var offers := state.weapon_offers()
	if state.weapon_shop.all_taken():  # no free set left: one line stands where the cards were
		var sold_out := _label("Sold out. Refresh for %d gold." % state.config.item_shop_refresh_cost, _cfg.body_font_size,
				HORIZONTAL_ALIGNMENT_CENTER)
		sold_out.name = "SoldOut"
		sold_out.custom_minimum_size = Vector2(_cfg.item_card_size.x * offers.size(), _cfg.item_card_size.y)
		sold_out.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(sold_out)
	else:
		for slot in offers.size():
			row.add_child(_offer_card(slot, offers[slot]))
	_body.add_child(_detail)
	for slot in offers.size():
		if offers[slot] != null:
			_show_detail(offers[slot])
			break
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 20)  # tune-ok: look only
	_body.add_child(footer)
	var refresh := _button("Refresh (%d gold)" % state.config.item_shop_refresh_cost, _cfg.body_font_size, Vector2(300, 56))  # tune-ok: look only
	refresh.name = "RefreshWeapons"
	_feel(refresh)
	refresh.disabled = not state.can_refresh_weapon_shop()
	refresh.pressed.connect(_on_refresh)
	footer.add_child(refresh)
	if refresh.disabled:
		_add_why(footer, "RefreshWhy", "Not enough gold")
	var slots := [state.bonus_team_slots, state.config.bonus_team_slots_max]
	var bonus := _button("Extra team slot (%d gold)   %d / %d" % ([state.config.bonus_team_slot_price] + slots) if slots[0] < slots[1]
			else "Extra team slots   %d / %d" % slots, _cfg.body_font_size, Vector2(480, 56))  # tune-ok: look only
	bonus.name = "BonusSlot"
	_feel(bonus)
	bonus.disabled = not state.can_buy_bonus_slot()
	bonus.pressed.connect(_on_bonus_slot)
	footer.add_child(bonus)
	if bonus.disabled:
		_add_why(footer, "BonusWhy", "Not enough gold" if slots[0] < slots[1] else "All bought")
	var team := _label("Team %d/%d" % [state.team.board.heroes().size(), state.team_limit()], _cfg.body_font_size)
	team.name = "TeamSize"
	footer.add_child(team)
	var bag_text := "Weapon bag: %d / %d" % [state.weapon_bag().size(), state.config.weapon_bag_size]
	footer.add_child(_label(bag_text, _cfg.body_font_size))
	var msg := _label(_message, _cfg.hint_font_size)
	msg.add_theme_color_override("font_color", Color(1, 0.6, 0.5))  # tune-ok: look only
	footer.add_child(msg)
	var hint := _label("This shop is only here at this stop. When you leave, it is gone.", _cfg.hint_font_size,
			HORIZONTAL_ALIGNMENT_CENTER)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))  # tune-ok: look only
	_body.add_child(hint)
	var leave := _button("Leave", _cfg.body_font_size, Vector2(300, 64))  # tune-ok: look only
	leave.name = "Leave"
	_feel(leave)
	leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	leave.pressed.connect(_on_leave)
	_body.add_child(leave)
	_body.add_child(KeyHints.centred("Space  choose      Esc  leave shop", "A  choose      B  leave shop"))


## The reason a button is switched off, beside it.
func _add_why(footer: HBoxContainer, node_name: String, reason: String) -> void:
	var why := _label(reason, _cfg.hint_font_size)
	why.name = node_name
	why.add_theme_color_override("font_color", Color(1, 0.6, 0.5))  # tune-ok: look only
	footer.add_child(why)


func _offer_card(slot: int, offer: WeaponData) -> Control:
	if offer == null:
		var empty := RarityCard.make_frame(_cfg, _cfg.item_card_size, 0)
		empty.name = "WeaponOffer_%d" % slot
		empty.disabled = true
		var sold := RarityCard.column(empty)
		sold.alignment = BoxContainer.ALIGNMENT_CENTER
		sold.add_child(RarityCard.line("Sold", _cfg.title_font_size, Color(1, 1, 1, 0.45)))  # tune-ok: look only
		return empty
	var reason := ""
	if not state.can_buy_weapon_offer(slot):
		reason = "Not enough gold" if not state.can_afford(state.weapon_offer_price(slot)) else "Bag full"
	var card := WeaponCard.make(state, _cfg, OwnedWeapon.make(offer), _cfg.item_card_size, state.weapon_offer_price(slot), reason)
	card.name = "WeaponOffer_%d" % slot
	card.focus_entered.connect(_show_detail.bind(offer))
	card.mouse_entered.connect(_show_detail.bind(offer))
	card.pressed.connect(_on_buy.bind(slot))
	return card


func _show_detail(offer: WeaponData) -> void:
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	_detail.add_child(WeaponCard.detail(state, _cfg, OwnedWeapon.make(offer)))


func _feel(button: Button) -> void:
	button.focus_mode = Control.FOCUS_ALL
	UiFx.focus_on_hover(button)


func _on_buy(slot: int) -> void:
	_message = ""
	if state.buy_weapon_offer(slot):
		AudioHub.play(get_tree(), &"shop_buy")
		RunSession.save()
	_rebuild()
	_focus("WeaponOffer_%d" % slot)


func _on_refresh() -> void:
	_message = ""
	if state.refresh_weapon_shop():
		RunSession.save()
	else:
		_message = "Refresh needs %d gold" % state.config.item_shop_refresh_cost
	_rebuild()
	_focus("RefreshWeapons")


func _on_bonus_slot() -> void:
	_message = ""
	if state.buy_bonus_slot():
		AudioHub.play(get_tree(), &"shop_buy")
		RunSession.save()
	_rebuild()
	_focus("BonusSlot")


func _on_leave() -> void:
	_go(RunSession.REWARD_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_leave()
		get_viewport().set_input_as_handled()

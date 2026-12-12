class_name ShopModal
extends Control
## The shop window on top of the hub: the character offers as cards (icon, name, rarity stars,
## price, your own copies), a Refresh button, and an "Item shop" tab once a reward node opened it.
## It only calls RunState methods (buy_offer, refresh_shop); the hub reacts to `changed`.

signal changed
signal closed

var _state: RunState
var _cfg: HubPresentationConfig
var _body: VBoxContainer
var _gold: Label
var _message: Label
var _refresh: Button
var _tab_items := false
var _tab_buttons: Array[Button] = []


func setup(run: RunState, config: HubPresentationConfig, items_tab := false) -> void:
	_state = run
	_cfg = config
	_tab_items = items_tab and run.item_shop_open
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = _cfg.modal_dim_color
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = _cfg.modal_panel_color
	sb.set_corner_radius_all(_cfg.card_corner_radius * 2)  # tune-ok: look only
	sb.set_content_margin_all(24)  # tune-ok: look only
	sb.set_border_width_all(2)  # tune-ok: look only
	sb.border_color = Color(1, 1, 1, 0.25)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 16)  # tune-ok: look only
	panel.add_child(_body)
	_build()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()


func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(text: String, size: int, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = min_size
	return b


func _build() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_tab_buttons.clear()
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)  # tune-ok: look only
	_body.add_child(header)
	header.add_child(_label("Shop", _cfg.title_font_size))
	var button_size := Vector2(0, 52)  # tune-ok: look only
	var chars := _button("Characters", _cfg.body_font_size, button_size)
	chars.name = "TabCharacters"
	chars.toggle_mode = true
	chars.button_pressed = not _tab_items
	chars.pressed.connect(func() -> void:
		_tab_items = false
		_build())
	header.add_child(chars)
	if _state.item_shop_open:
		var items := _button("Item shop", _cfg.body_font_size, button_size)
		items.name = "TabItems"
		items.toggle_mode = true
		items.button_pressed = _tab_items
		items.pressed.connect(func() -> void:
			_tab_items = true
			_build())
		header.add_child(items)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_gold = _label("Gold: %d" % _state.gold, _cfg.title_font_size, _cfg.gold_color)
	_gold.name = "Gold"
	header.add_child(_gold)
	var close := _button("Close", _cfg.body_font_size, Vector2(140, 52))  # tune-ok: look only
	close.name = "Close"
	close.pressed.connect(func() -> void: closed.emit())
	header.add_child(close)
	if _tab_items:
		_build_items()
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)  # tune-ok: look only
	_body.add_child(row)
	var offers := _state.shop_offers()
	for slot in offers.size():
		row.add_child(_offer_card(slot, offers[slot]))
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 20)  # tune-ok: look only
	_body.add_child(footer)
	_refresh = _button(_refresh_text(), _cfg.body_font_size, Vector2(300, 56))  # tune-ok: look only
	_refresh.name = "Refresh"
	_refresh.disabled = not _state.can_refresh()
	_refresh.pressed.connect(_on_refresh)
	footer.add_child(_refresh)
	var bench_used := _state.team.bench.heroes().size()
	var bench_text := "Bench: %d / %d" % [bench_used, _state.team.bench.slots.size()]
	footer.add_child(_label(bench_text, _cfg.body_font_size, Color(1, 1, 1, 0.8)))  # tune-ok: look only
	_message = _label("", _cfg.hint_font_size, Color(1, 0.6, 0.5))  # tune-ok: look only
	footer.add_child(_message)
	if not _state.can_refresh():
		_message.text = "Refresh needs %d gold" % _state.config.refresh_cost


## The item shop tab: the weapon offers as cards, and a refresh button.
func _build_items() -> void:
	var row := HBoxContainer.new()
	row.name = "WeaponOffers"
	row.add_theme_constant_override("separation", 14)  # tune-ok: look only
	_body.add_child(row)
	var offers := _state.weapon_offers()
	for slot in offers.size():
		row.add_child(_weapon_offer_card(slot, offers[slot]))
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 20)  # tune-ok: look only
	_body.add_child(footer)
	_refresh = _button("Refresh (%d gold)" % _state.config.item_shop_refresh_cost, _cfg.body_font_size, Vector2(300, 56))  # tune-ok: look only
	_refresh.name = "RefreshWeapons"
	_refresh.disabled = not _state.can_refresh_weapon_shop()
	_refresh.pressed.connect(_on_refresh_weapons)
	footer.add_child(_refresh)
	var bag_text := "Weapon bag: %d / %d" % [_state.weapon_bag().size(), _state.config.weapon_bag_size]
	footer.add_child(_label(bag_text, _cfg.body_font_size, Color(1, 1, 1, 0.8)))  # tune-ok: look only
	_message = _label("", _cfg.hint_font_size, Color(1, 0.6, 0.5))  # tune-ok: look only
	footer.add_child(_message)
	if not _state.can_refresh_weapon_shop():
		_message.text = "Refresh needs %d gold" % _state.config.item_shop_refresh_cost


func _weapon_offer_card(slot: int, offer: WeaponData) -> Control:
	if offer == null:
		var empty := HubCard.make_text(_cfg, _cfg.shop_card_size, "Sold", [])
		empty.disabled = true
		return empty
	var extra: Array = [["Price: %d gold" % _state.weapon_offer_price(slot), _cfg.gold_color]]
	var reason := ""
	if not _state.can_buy_weapon_offer(slot):
		reason = "Not enough gold" if not _state.can_afford(_state.weapon_offer_price(slot)) else "Bag full"
		extra.append([reason, Color(1, 0.6, 0.5)])  # tune-ok: look only
	var card := WeaponModal.weapon_card(_state, _cfg, OwnedWeapon.make(offer), _cfg.shop_card_size, extra)
	card.name = "WeaponOffer_%d" % slot
	card.disabled = not reason.is_empty()
	card.pressed.connect(_on_buy_weapon.bind(slot))
	return card


func _on_buy_weapon(slot: int) -> void:
	if _state.buy_weapon_offer(slot):
		changed.emit()
		_build()


func _on_refresh_weapons() -> void:
	if _state.refresh_weapon_shop():
		changed.emit()
		_build()


func _refresh_text() -> String:
	return "Refresh (%d gold)" % _state.config.refresh_cost


func _offer_card(slot: int, offer: CharacterData) -> Control:
	if offer == null:
		var empty := HubCard.make(_cfg, _cfg.shop_card_size, null, 0, ["Sold"])
		empty.disabled = true
		return empty
	var row := _state.config.row_for(offer.id)
	var owned := 0
	var best := 0
	for h in _state.all_heroes():
		if h.data.id == offer.id:
			owned += 1
			best = maxi(best, h.rank)
	var lines: Array[String] = ["Rarity " + "★".repeat(row.rarity)]  # the star glyph is the rarity; rank uses dots
	lines.append("Price: %d gold" % _state.offer_price(slot))
	if owned > 0:
		lines.append("You own: %d" % owned)
	var reason := _buy_block(slot)
	if not reason.is_empty():
		lines.append(reason)
	var card := HubCard.make(_cfg, _cfg.shop_card_size, offer, best, lines, _state.config.max_rank if best > 0 else 0)
	card.name = "Offer_%d" % slot
	card.disabled = not reason.is_empty()
	card.pressed.connect(_on_buy.bind(slot))
	return card


## Why an offer cannot be bought right now, or "" when it can.
func _buy_block(slot: int) -> String:
	if _state.can_buy_offer(slot):
		return ""
	if not _state.can_afford(_state.offer_price(slot)):
		return "Not enough gold"
	if _state.team.bench.is_full():
		return "Bench full"
	return "Sold out in the pool"


func _on_buy(slot: int) -> void:
	if _state.buy_offer(slot):
		changed.emit()
		_build()


func _on_refresh() -> void:
	if _state.refresh_shop():
		changed.emit()
		_build()

class_name ShopModal
extends Control
## The shop window on top of the hub: the character offers as cards (icon, name, rarity stars,
## price, your own copies) and a Refresh button. (The item shop is a separate screen, ItemShopScreen.)
## It only calls RunState methods (buy_offer, refresh_shop); the hub reacts to `changed`.

signal changed
signal closed

var _state: RunState
var _cfg: HubPresentationConfig
var _body: VBoxContainer
var _sheet: PopSheet
var _gold: Label
var _message: Label
var _refresh: Button


func setup(run: RunState, config: HubPresentationConfig) -> void:
	_state = run
	_cfg = config
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var block := Control.new()  # takes the clicks meant for the screen behind
	block.set_anchors_preset(Control.PRESET_FULL_RECT)
	block.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(block)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())  # the sheet is its background
	center.add_child(panel)
	_sheet = PopSheet.make(panel)
	add_child(_sheet)
	move_child(_sheet, 0)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 16)  # tune-ok: look only
	panel.add_child(_body)
	_build()


## The sheet shuts over `screen` after the window is gone.
func leave(screen: Node) -> void:
	_sheet.leave(screen)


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
	b.theme_type_variation = &"SlantButtonRun"
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = min_size
	return b


func _build() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)  # tune-ok: look only
	_body.add_child(header)
	var title := _label("Shop", _cfg.title_font_size)
	title.theme_type_variation = &"TitleLabel"
	title.remove_theme_font_size_override("font_size")
	title.uppercase = true
	header.add_child(title)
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
		AudioHub.play(get_tree(), &"shop_buy")
		changed.emit()
		_build()


func _on_refresh() -> void:
	if _state.refresh_shop():
		changed.emit()
		_build()

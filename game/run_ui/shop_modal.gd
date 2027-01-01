class_name ShopModal
extends Control
## The shop window on top of the hub: the character offers as big cards (ShopCard), one detail panel
## for the highlighted hero, a Refresh button and Buy XP for the player level. (The item shop is a separate screen, ItemShopScreen.)
## It only calls RunState methods (buy_offer, refresh_shop, buy_xp); the hub reacts to `changed`.

signal changed
signal closed

var _state: RunState
var _cfg: HubPresentationConfig
var _body: VBoxContainer
var _sheet: PopSheet
var _gold: Label
var _message: Label
var _refresh: Button
var _detail: VBoxContainer
var _bench_label: Label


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


func _ready() -> void:
	_focus.call_deferred([])


## Puts the highlight on `wanted`, else the first hero you can buy, else Refresh, else Close.
func _focus(wanted: Array) -> void:
	var names := wanted.duplicate()
	for slot in _state.shop_offers().size():
		names.append("Offer_%d" % slot)
	names.append_array(["Refresh", "Close"])
	RarityCard.focus_first(self, names)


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
	b.focus_mode = Control.FOCUS_ALL
	UiFx.focus_on_hover(b)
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
	header.add_child(LevelBar.make(_state, _cfg))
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
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_detail = VBoxContainer.new()
	_detail.name = "Detail"
	_detail.custom_minimum_size = Vector2(0, _cfg.shop_detail_height)
	var offers := _state.shop_offers()
	if _state.shop.all_taken():  # no free set left: one line stands where the cards were
		var sold_out := _label("Sold out. Refresh for %d gold, or come back after the next fight." % _state.config.refresh_cost,
				_cfg.body_font_size)
		sold_out.name = "SoldOut"
		sold_out.custom_minimum_size = Vector2(_cfg.shop_card_size.x * offers.size(), _cfg.shop_card_size.y)
		sold_out.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	footer.add_theme_constant_override("separation", 20)  # tune-ok: look only
	_body.add_child(footer)
	_refresh = _button(_refresh_text(), _cfg.body_font_size, Vector2(300, 56))  # tune-ok: look only
	_refresh.name = "Refresh"
	_refresh.disabled = not _state.can_refresh()
	_refresh.pressed.connect(_on_refresh)
	footer.add_child(_refresh)
	var xp := _button(_buy_xp_text(), _cfg.body_font_size, Vector2(300, 56))  # tune-ok: look only
	xp.name = "BuyXP"
	xp.disabled = not _state.can_buy_xp()
	xp.pressed.connect(_on_buy_xp)
	footer.add_child(xp)
	if xp.disabled and _state.level < _state.max_level():  # at the highest level the button says so itself
		var why := _label("Not enough gold", _cfg.hint_font_size, Color(1, 0.6, 0.5))  # tune-ok: look only
		why.name = "BuyXPWhy"
		footer.add_child(why)
	var bench_used := _state.team.bench.heroes().size()
	var bench_text := "Bench: %d / %d" % [bench_used, _state.team.bench.slots.size()]
	_bench_label = _label(bench_text, _cfg.body_font_size, Color(1, 1, 1, 0.8))  # tune-ok: look only
	footer.add_child(_bench_label)
	_message = _label("", _cfg.hint_font_size, Color(1, 0.6, 0.5))  # tune-ok: look only
	footer.add_child(_message)
	if not _state.can_refresh():
		_message.text = "Refresh needs %d gold" % _state.config.refresh_cost
	_body.add_child(KeyHints.centred("Space  choose      Esc  close", "A  choose      B  close"))


func _refresh_text() -> String:
	return "Refresh (%d gold)" % _state.config.refresh_cost


func _offer_card(slot: int, offer: CharacterData) -> Control:
	if offer == null:
		var empty := RarityCard.make_frame(_cfg, _cfg.shop_card_size, 0)
		empty.name = "Offer_%d" % slot
		empty.disabled = true
		var sold := RarityCard.column(empty)
		sold.alignment = BoxContainer.ALIGNMENT_CENTER
		sold.add_child(RarityCard.line("Sold", _cfg.title_font_size, Color(1, 1, 1, 0.45)))  # tune-ok: look only
		return empty
	var row := _state.config.row_for(offer.id)
	var best := 0
	for h in _state.all_heroes():
		if h.data.id == offer.id:
			best = maxi(best, h.rank)
	var card := ShopCard.make(_cfg, offer, row.rarity, _state.offer_price(slot), _state.team.count_of(offer.id, 1),
			_state.config.merge_copies, best, _state.config.max_rank, _buy_block(slot),
			_state.team.merges_at_once(offer.id))
	card.name = "Offer_%d" % slot
	card.focus_entered.connect(_show_detail.bind(offer))
	card.mouse_entered.connect(_show_detail.bind(offer))
	card.pressed.connect(_on_buy.bind(slot))
	return card


## The highlighted hero in words: stars, role, run stats and the four moves.
func _show_detail(hero: CharacterData) -> void:
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	var row := _state.config.row_for(hero.id)
	_detail.add_child(RarityCard.line("%s  %s   %s" % [hero.display_name, "★".repeat(row.rarity), ShopCard.role_of(hero)],
			_cfg.body_font_size, RarityCard.colour_of(_cfg, row.rarity).lightened(0.45)))  # tune-ok: look only
	_detail.add_child(RarityCard.line("HP %d   Attack %d   Defense %d   Speed %d" % [row.max_hp, row.attack, row.defense, row.speed],
			_cfg.card_font_size, Color(0.8, 0.95, 1.0)))  # tune-ok: look only
	var moves := PackedStringArray()
	for pair: Array in [["Basic", hero.basic], ["Light", hero.light], ["Heavy", hero.heavy], ["Ultimate", hero.ultimate]]:
		var move := pair[1] as MoveData
		if move != null:
			moves.append("%s: %s" % [pair[0], move.display_name.replace(" (placeholder)", "")])
	_detail.add_child(RarityCard.line("    ".join(moves), _cfg.card_small_font_size, Color(1, 1, 1, 0.85)))  # tune-ok: look only


## Why an offer cannot be bought right now, or "" when it can.
func _buy_block(slot: int) -> String:
	if _state.can_buy_offer(slot):
		return ""
	if not _state.can_afford(_state.offer_price(slot)):
		return "Not enough gold"
	if _state.team.bench.is_full():
		return "Bench full"
	return "Sold out"


func _on_buy(slot: int) -> void:
	var hero := _state.shop_offers()[slot]
	var card := find_child("Offer_%d" % slot, true, false) as ShopCard
	var from := card.art.get_global_rect() if card != null else Rect2()
	var gold_before := _state.gold
	if not _state.buy_offer(slot):
		AudioHub.play(get_tree(), &"ui_denied")
		return
	AudioHub.play(get_tree(), &"shop_buy")
	changed.emit()
	_build()
	_focus(["Offer_%d" % slot])
	_count_gold(gold_before)
	_fly_to_bench(hero, from)
	if not _state.shop_offers().has(null):  # the last one was bought: a new set came
		_turn_over()


func _on_refresh() -> void:
	var gold_before := _state.gold
	if _state.refresh_shop():
		AudioHub.play(get_tree(), &"ui_open")
		changed.emit()
		_build()
		_focus(["Refresh"])
		_count_gold(gold_before)
		_turn_over()


func _buy_xp_text() -> String:
	if _state.level >= _state.max_level():
		return "Highest level"
	return "Buy %d XP (%d gold)" % [_state.config.xp_buy_amount, _state.config.xp_buy_cost]


func _on_buy_xp() -> void:
	var gold_before := _state.gold
	if not _state.buy_xp():
		AudioHub.play(get_tree(), &"ui_denied")
		return
	AudioHub.play(get_tree(), &"shop_buy")  # a level gained has its own sound (LevelBar)
	changed.emit()
	_build()
	_focus(["BuyXP"])
	_count_gold(gold_before)


func _turn_over() -> void:
	var slot := 0
	for card in find_children("Offer_*", "Button", true, false):
		if card is ShopCard:
			(card as ShopCard).turn_over(slot * _cfg.flip_stagger)
		slot += 1


## The gold number runs down from what it was.
func _count_gold(before: int) -> void:
	var label := _gold
	label.text = "Gold: %d" % before
	label.create_tween().tween_method(func(v: float) -> void: label.text = "Gold: %d" % roundi(v),
			float(before), float(_state.gold), _cfg.count_time)


## The bought hero's face flies from the card to the bench count.
func _fly_to_bench(hero: CharacterData, from: Rect2) -> void:
	if not from.has_area():
		return
	var face := CharacterIcon.make(hero, _cfg.icon_size)
	face.name = "FlyingFace"
	add_child(face)
	face.size = Vector2.ONE * _cfg.icon_size
	face.global_position = from.get_center() - face.size / 2.0  # tune-ok: its middle
	var t := face.create_tween()
	t.tween_property(face, "global_position", _bench_label.global_position, _cfg.fly_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(face, "modulate:a", 0.3, _cfg.fly_time)  # tune-ok: fades as it lands
	t.tween_callback(face.queue_free)

class_name WeaponModal
extends Control
## The equip window on top of the hub (spec 05): the weapon bag on the left, your heroes (board and
## bench) on the right. Click a weapon, then a hero, to equip it. Unequip takes the selected hero's
## weapon back to the bag; Sell weapon sells the selected bag weapon. Every hero shows what the
## selected weapon would give them. All rules are RunState methods (equip_weapon, unequip_weapon,
## sell_weapon); the hub reacts to `changed`.

signal changed
signal closed

var _state: RunState
var _cfg: HubPresentationConfig
var _body: VBoxContainer
var _sheet: PopSheet
var _sel_weapon := -1  # index in the bag, -1 = none
var _sel_hero: OwnedHero  # the hero picked for Unequip
var _message := ""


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
	_body.add_theme_constant_override("separation", 14)  # tune-ok: look only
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


## Heroes of the board then the bench, each with where it stands.
func _hero_slots() -> Array:
	var out: Array = []
	var board := _state.team.board
	for i in board.slots.size():
		if board.slots[i] != null:
			out.append({"hero": board.slots[i], "place": RunTeam.Place.BOARD, "index": i, "where": _board_zone(i)})
	var bench := _state.team.bench
	for i in bench.slots.size():
		if bench.slots[i] != null:
			out.append({"hero": bench.slots[i], "place": RunTeam.Place.BENCH, "index": i, "where": "Bench %d" % (i + 1)})
	return out


func _board_zone(slot: int) -> String:
	var zone := _state.team.board.zone_of(slot)
	match zone:
		Board.Zone.FRONT:
			return "Front"
		Board.Zone.BACK:
			return "Back"
	return "Support"


func _build() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var bag := _state.weapon_bag()
	if _sel_weapon >= bag.size():
		_sel_weapon = -1
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)  # tune-ok: look only
	_body.add_child(header)
	var title := _label("Weapons", _cfg.title_font_size)
	title.theme_type_variation = &"TitleLabel"
	title.remove_theme_font_size_override("font_size")
	title.uppercase = true
	header.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var gold := _label("Gold: %d" % _state.gold, _cfg.title_font_size, _cfg.gold_color)
	gold.name = "Gold"
	header.add_child(gold)
	var close := _button("Close", _cfg.body_font_size, Vector2(140, 52))  # tune-ok: look only
	close.name = "Close"
	close.pressed.connect(func() -> void: closed.emit())
	header.add_child(close)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)  # tune-ok: look only
	_body.add_child(columns)
	columns.add_child(_bag_column(bag))
	columns.add_child(_hero_column())

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 20)  # tune-ok: look only
	_body.add_child(footer)
	var sell := _button("Sell weapon", _cfg.body_font_size, Vector2(320, 56))  # tune-ok: look only
	sell.name = "SellWeapon"
	sell.disabled = _sel_weapon < 0
	if _sel_weapon >= 0:
		sell.text = "Sell weapon for %d gold" % _state.weapon_sell_value(bag[_sel_weapon])
	sell.pressed.connect(_on_sell)
	footer.add_child(sell)
	var unequip := _button("Unequip", _cfg.body_font_size, Vector2(280, 56))  # tune-ok: look only
	unequip.name = "Unequip"
	unequip.disabled = _sel_hero == null or _sel_hero.weapon == null or _state.weapon_bag().size() >= _state.config.weapon_bag_size
	if _sel_hero != null:
		unequip.text = "Unequip %s" % _sel_hero.data.display_name
	unequip.pressed.connect(_on_unequip)
	footer.add_child(unequip)
	var hint := _label(_hint_text(), _cfg.hint_font_size, Color(1, 0.85, 0.5))  # tune-ok: look only
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_child(hint)


func _hint_text() -> String:
	if not _message.is_empty():
		return _message
	if _sel_weapon >= 0:
		return "Now click a hero to give them this weapon."
	return "Click a weapon in the bag, then a hero. Click a hero first to unequip."


func _bag_column(bag: Array[OwnedWeapon]) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)  # tune-ok: look only
	col.add_child(_label("Bag: %d / %d" % [bag.size(), _state.config.weapon_bag_size], _cfg.body_font_size))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var cols := 2  # tune-ok: look only
	scroll.custom_minimum_size = Vector2((_cfg.weapon_card_size.x + 10) * cols + 16, _cfg.weapon_list_height)  # tune-ok: look only
	col.add_child(scroll)
	var grid := GridContainer.new()
	grid.name = "BagGrid"
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 10)  # tune-ok: look only
	grid.add_theme_constant_override("v_separation", 10)  # tune-ok: look only
	scroll.add_child(grid)
	if bag.is_empty():
		grid.add_child(_label("The bag is empty. Won fights drop weapons.", _cfg.body_font_size, Color(1, 1, 1, 0.6)))  # tune-ok: look only
	for i in bag.size():
		var card := weapon_card(_state, _cfg, bag[i], Vector2(_cfg.weapon_card_size.x, UiTheme.THEME.get_constant("bag_card_height", &"RunStrip")))
		card.name = "Weapon_%d" % i
		card.set_selected(i == _sel_weapon)
		card.pressed.connect(_on_pick_weapon.bind(i))
		grid.add_child(card)
	return col


func _hero_column() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)  # tune-ok: look only
	col.add_child(_label("Your heroes", _cfg.body_font_size))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var cols := 2  # tune-ok: look only
	scroll.custom_minimum_size = Vector2((_cfg.hero_row_size.x + 10) * cols + 16, _cfg.weapon_list_height)  # tune-ok: look only
	col.add_child(scroll)
	var grid := GridContainer.new()
	grid.name = "HeroGrid"
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 10)  # tune-ok: look only
	grid.add_theme_constant_override("v_separation", 10)  # tune-ok: look only
	scroll.add_child(grid)
	var bag := _state.weapon_bag()
	var picked: OwnedWeapon = bag[_sel_weapon] if _sel_weapon >= 0 and _sel_weapon < bag.size() else null
	var n := 0
	for entry in _hero_slots():
		var hero: OwnedHero = entry["hero"]
		var lines: Array = []
		var hold_text := "No weapon"
		if hero.weapon != null:
			hold_text = "%s %s" % [hero.weapon.data.display_name, HubCard.pips(hero.weapon.rank, _state.config.weapon_max_rank)]
		lines.append(["%s  |  %s" % [entry["where"], hold_text], Color(1, 1, 1, 0.8)])  # tune-ok: look only
		if picked != null:
			lines.append(WeaponText.for_hero(picked.data, hero.data))
		else:
			lines.append(["Class: %s" % WeaponText.class_label(hero.data.weapon_class), Color(1, 1, 1, 0.55)])  # tune-ok: look only
		var title := "%s %s" % [hero.data.display_name, HubCard.pips(hero.rank, _state.config.max_rank)]
		var card := HubCard.make_text(_cfg, _cfg.hero_row_size, title, lines)
		card.name = "Hero_%d" % n
		card.set_selected(hero == _sel_hero)
		card.pressed.connect(_on_pick_hero.bind(entry))
		grid.add_child(card)
		n += 1
	return col


## One bag weapon as a card: name and stars, class and rank pips, stats, normal effect, signature.
static func weapon_card(run: RunState, config: HubPresentationConfig, weapon: OwnedWeapon, size: Vector2, extra: Array = [], top_align := false) -> HubCard:
	var data := weapon.data
	var lines: Array = []
	lines.append("%s  %s" % [WeaponText.class_label(data.weapon_class), HubCard.pips(weapon.rank, run.config.weapon_max_rank)])
	lines.append([WeaponText.stats(data, weapon.rank, run), Color(0.8, 0.95, 1.0)])  # tune-ok: look only
	lines.append("Effect (same class): %s" % WeaponText.effects(data))
	var sig := WeaponText.signature(data)
	if not sig.is_empty():
		lines.append([sig, Color(1, 0.84, 0.3)])  # tune-ok: look only
	lines.append_array(extra)
	return HubCard.make_text(config, size, "%s %s" % [data.display_name, WeaponText.stars(data)], lines, Color.WHITE, top_align)


func _on_pick_weapon(index: int) -> void:
	_message = ""
	_sel_hero = null
	_sel_weapon = -1 if index == _sel_weapon else index
	_build()


func _on_pick_hero(entry: Dictionary) -> void:
	var hero: OwnedHero = entry["hero"]
	_message = ""
	if _sel_weapon >= 0:
		var name := _state.weapon_bag()[_sel_weapon].data.display_name
		if _state.equip_weapon(_sel_weapon, entry["place"], entry["index"]):
			_message = "%s now holds %s" % [hero.data.display_name, name]
			_sel_weapon = -1
			_sel_hero = null
			changed.emit()
		else:
			_message = "Cannot equip that"
	else:
		_sel_hero = null if hero == _sel_hero else hero
	_build()


func _on_unequip() -> void:
	if _sel_hero == null:
		return
	for entry in _hero_slots():
		if entry["hero"] == _sel_hero:
			if _state.unequip_weapon(entry["place"], entry["index"]):
				_message = "%s put the weapon back in the bag" % _sel_hero.data.display_name
				_sel_hero = null
				changed.emit()
			else:
				_message = "The bag is full"
			break
	_build()


func _on_sell() -> void:
	if _sel_weapon < 0:
		return
	var value := _state.weapon_sell_value(_state.weapon_bag()[_sel_weapon])
	if _state.sell_weapon(_sel_weapon):
		_message = "Sold for %d gold" % value
		_sel_weapon = -1
		changed.emit()
	_build()

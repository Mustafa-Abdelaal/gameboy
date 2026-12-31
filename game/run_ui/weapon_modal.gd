class_name WeaponModal
extends Control
## The equip window on top of the hub (spec 05): the weapon bag on the left, your heroes (board and
## bench) as faces on the right, the words of the highlighted weapon below. Click a weapon then a
## hero, or drag it onto one, to equip it. Unequip takes the selected hero's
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
var _detail: VBoxContainer
var _heroes: GridContainer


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


func _ready() -> void:
	_focus.call_deferred("")


## Puts the highlight on `wanted`, else the first weapon, hero or Close.
func _focus(wanted: String) -> void:
	RarityCard.focus_first(self, [wanted, "Weapon_0", "Hero_0", "Close"])


## Builds again and keeps the highlight where it was.
func _rebuild() -> void:
	var owner := get_viewport().gui_get_focus_owner()
	var was := str(owner.name) if owner != null and is_ancestor_of(owner) else ""
	_build()
	if was.begins_with("Weapon_") and find_child(was, true, false) == null:
		was = "Weapon_%d" % (_state.weapon_bag().size() - 1)
	_focus(was)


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
	_detail = VBoxContainer.new()
	_detail.name = "Detail"
	_detail.custom_minimum_size = Vector2(0, _cfg.weapon_detail_height)
	_body.add_child(_detail)
	_show_detail(_sel_weapon if _sel_weapon >= 0 else 0)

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
	var block := _unequip_block()
	unequip.disabled = not block.is_empty()
	if _sel_hero != null:
		unequip.text = "Unequip %s" % _sel_hero.data.display_name
	unequip.pressed.connect(_on_unequip)
	footer.add_child(unequip)
	if unequip.disabled:
		var why := _label(block, _cfg.hint_font_size, Color(1, 0.6, 0.5))  # tune-ok: look only
		why.name = "UnequipWhy"
		footer.add_child(why)
	var hint := _label(_hint_text(), _cfg.hint_font_size, Color(1, 0.85, 0.5))  # tune-ok: look only
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_child(hint)
	_body.add_child(KeyHints.centred("Space  choose      Esc  close", "A  choose      B  close"))


## Why Unequip is switched off, or "" when it can be pressed.
func _unequip_block() -> String:
	if _sel_hero == null:
		return "Pick a hero first"
	if _sel_hero.weapon == null:
		return "Holds no weapon"
	if _state.weapon_bag().size() >= _state.config.weapon_bag_size:
		return "Bag full"
	return ""


func _hint_text() -> String:
	if not _message.is_empty():
		return _message
	if _sel_weapon >= 0:
		return "Pick a hero to give them this weapon."
	return "Pick a weapon, then a hero, or drag it onto one. Pick a hero first to unequip."


## A scroll area that shows whole rows of `cell`-sized tiles, and follows the highlight.
func _list(cell: Vector2, columns: int, rows: int, grid: GridContainer) -> ScrollContainer:
	var gap := _cfg.tile_spacing
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.custom_minimum_size = Vector2((cell.x + gap) * columns + gap * 2, (cell.y + gap) * rows)  # tune-ok: room for the bar and the highlight
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, gap / 2)  # tune-ok: the highlight stands outside its tile
	scroll.add_child(margin)
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", gap)
	grid.add_theme_constant_override("v_separation", gap)
	margin.add_child(grid)
	return scroll


func _bag_column(bag: Array[OwnedWeapon]) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)  # tune-ok: look only
	col.add_child(_label("Bag: %d / %d" % [bag.size(), _state.config.weapon_bag_size], _cfg.body_font_size))
	var grid := GridContainer.new()
	grid.name = "BagGrid"
	col.add_child(_list(_cfg.weapon_card_size, _cfg.bag_columns, _cfg.weapon_rows_shown, grid))
	if bag.is_empty():
		col.add_child(_label("The bag is empty. Won fights drop weapons.", _cfg.hint_font_size, Color(1, 1, 1, 0.6)))  # tune-ok: look only
	for i in bag.size():
		var card := WeaponCard.make(_state, _cfg, bag[i], _cfg.weapon_card_size)
		card.name = "Weapon_%d" % i
		card.set_chosen(i == _sel_weapon)
		card.pressed.connect(_on_pick_weapon.bind(i))
		card.focus_entered.connect(_show_detail.bind(i))
		card.mouse_entered.connect(_show_detail.bind(i))
		card.set_drag_forwarding(_start_drag.bind(i), Callable(), Callable())
		grid.add_child(card)
	return col


func _show_detail(index: int) -> void:
	if _detail == null:
		return
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	var bag := _state.weapon_bag()
	var weapon: OwnedWeapon = bag[index] if index >= 0 and index < bag.size() else null
	_detail.add_child(WeaponCard.detail(_state, _cfg, weapon, "No weapon to show."))


## Picks a weapon up: the heroes show their marks. Only they are rebuilt, the dragged card stays.
func _start_drag(_at: Vector2, index: int) -> Variant:
	var weapon := _state.weapon_bag()[index]
	_sel_weapon = index
	_sel_hero = null
	_message = ""
	_fill_heroes()
	set_drag_preview(WeaponGlyph.make(weapon.data.picture_id(), _cfg.icon_size,
			RarityCard.colour_of(_cfg, weapon.data.rarity)))
	return {"weapon": index}


func _hero_column() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)  # tune-ok: look only
	col.add_child(_label("Your heroes", _cfg.body_font_size))
	_heroes = GridContainer.new()
	_heroes.name = "HeroGrid"
	col.add_child(_list(_cfg.hero_tile_size, _cfg.hero_columns, _cfg.hero_rows_shown, _heroes))
	_fill_heroes()
	return col


func _fill_heroes() -> void:
	for c in _heroes.get_children():
		_heroes.remove_child(c)
		c.queue_free()
	var bag := _state.weapon_bag()
	var picked: OwnedWeapon = bag[_sel_weapon] if _sel_weapon >= 0 and _sel_weapon < bag.size() else null
	var n := 0
	for entry in _hero_slots():
		var tile := _hero_tile(entry, picked)
		tile.name = "Hero_%d" % n
		tile.set_chosen(entry["hero"] == _sel_hero)
		tile.pressed.connect(_on_pick_hero.bind(entry))
		tile.set_drag_forwarding(Callable(),
				func(_at: Vector2, data: Variant) -> bool: return data is Dictionary and data.has("weapon"),
				func(_at: Vector2, data: Variant) -> void:
					_sel_weapon = data["weapon"]
					_on_pick_hero.call_deferred(entry))
		_heroes.add_child(tile)
		n += 1


## One hero: face, name, what they hold; with a weapon picked, one mark and the stat change.
func _hero_tile(entry: Dictionary, picked: OwnedWeapon) -> RarityCard:
	var hero: OwnedHero = entry["hero"]
	var tile := RarityCard.make_frame(_cfg, _cfg.hero_tile_size, 0)
	var box := RarityCard.column(tile)
	var face := CharacterIcon.make(hero.data, _cfg.icon_size)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(face)
	box.add_child(RarityCard.line(hero.data.display_name, _cfg.card_small_font_size, Color.WHITE, false))
	box.add_child(RarityCard.line(HubCard.pips(hero.rank, _state.config.max_rank), _cfg.card_small_font_size, _cfg.gold_color))
	if hero.weapon != null:  # what they hold, in the corner
		var held := WeaponGlyph.make(hero.weapon.data.picture_id(), _cfg.owner_face_size,
				RarityCard.colour_of(_cfg, hero.weapon.data.rarity).lightened(0.45))  # tune-ok: look only
		held.position = Vector2(_cfg.hero_tile_size.x - _cfg.owner_face_size - 6, 6)  # tune-ok: top right corner
		held.size = Vector2.ONE * _cfg.owner_face_size
		tile.add_child(held)
	if picked == null:
		box.add_child(RarityCard.line(WeaponText.hero_kind(hero.data), _cfg.card_small_font_size,
				Color(1, 1, 1, 0.6), false))  # tune-ok: look only
		box.add_child(RarityCard.line(entry["where"], _cfg.card_small_font_size, Color(1, 1, 1, 0.45), false))  # tune-ok
		return tile
	var mark: Array = WeaponText.for_hero(picked.data, hero.data)
	box.add_child(RarityCard.line(mark[0], _cfg.card_small_font_size, mark[1], false))
	var now := WeaponText.values(hero.weapon.data if hero.weapon != null else null,
			hero.weapon.rank if hero.weapon != null else 1, _state)
	var then := WeaponText.values(picked.data, picked.rank, _state)
	var changes := GridContainer.new()
	changes.columns = 2  # tune-ok: two by two
	changes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for stat: String in then:
		var diff: int = then[stat] - now[stat]
		var color := Color(1, 1, 1, 0.4)  # tune-ok: no change
		if diff != 0:
			color = Color(0.5, 0.95, 0.55) if diff > 0 else Color(1, 0.55, 0.5)  # tune-ok: better, worse
		var cell := RarityCard.line("%s %+d" % [stat, diff], _cfg.stat_change_font_size, color, false)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		changes.add_child(cell)
	box.add_child(changes)
	return tile


func _on_pick_weapon(index: int) -> void:
	_message = ""
	_sel_hero = null
	_sel_weapon = -1 if index == _sel_weapon else index
	_rebuild()


func _on_pick_hero(entry: Dictionary) -> void:
	var hero: OwnedHero = entry["hero"]
	_message = ""
	if _sel_weapon >= 0:
		var name := _state.weapon_bag()[_sel_weapon].data.display_name
		if _state.equip_weapon(_sel_weapon, entry["place"], entry["index"]):
			_message = "%s now holds %s" % [hero.data.display_name, name]
			_sel_weapon = -1
			_sel_hero = null
			AudioHub.play(get_tree(), &"swap")
			changed.emit()
		else:
			_message = "Cannot equip that"
			AudioHub.play(get_tree(), &"ui_denied")
	else:
		_sel_hero = null if hero == _sel_hero else hero
	_rebuild()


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
	_rebuild()


## Asks first: the highlight starts on Keep, so one press (or the same button twice) never sells.
func _on_sell() -> void:
	if _sel_weapon < 0:
		return
	var weapon := _state.weapon_bag()[_sel_weapon]
	var box := ChoiceBox.ask(self, "Sell %s for %d gold?" % [weapon.data.display_name,
			_state.weapon_sell_value(weapon)], ["Keep", "Sell"])
	box.answered.connect(func(index: int) -> void:
		if index == 1:
			_sell_picked())


func _sell_picked() -> void:
	var value := _state.weapon_sell_value(_state.weapon_bag()[_sel_weapon])
	if _state.sell_weapon(_sel_weapon):
		_message = "Sold for %d gold" % value
		_sel_weapon = -1
		AudioHub.play(get_tree(), &"shop_buy")
		changed.emit()
	_rebuild()

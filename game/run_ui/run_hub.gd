class_name RunHubScreen
extends RunScreen
## The hub (collection): spend Shards between runs. Tabs: Characters, Team slots, Buffs, Gear (not designed yet).
## All rules are in MetaProfile; the numbers are in content/meta/meta.tres. Opens from the main menu.

var _meta: MetaConfig
var _profile: MetaProfile
var _tabs: TabContainer
var _bar: HBoxContainer
var _tab_index := 0


func _needs_run() -> bool:
	return false


func _build() -> void:
	_meta = Content.registry.meta()
	_profile = RunSession.get_profile()
	for arg in OS.get_cmdline_user_args():  # screenshots: --hubtab=<index>
		if arg.begins_with("--hubtab="):
			_tab_index = int(arg.trim_prefix("--hubtab="))
	_bar = HBoxContainer.new()
	_root.add_child(_bar)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_font_size_override("font_size", 28)  # tune-ok
	_root.add_child(_tabs)
	_refresh()


func _refresh() -> void:
	for c in _bar.get_children():
		c.queue_free()
	var title := _label("Collection", 48)  # tune-ok
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.add_child(title)
	var money := _label("%s: %d" % [_meta.currency_name, _profile.shards], 40)  # tune-ok
	money.add_theme_color_override("font_color", Color(0.55, 0.8, 1.0))
	money.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.add_child(money)
	var back := _button("Back", 28, Vector2(200, 64))  # tune-ok
	back.name = "Back"
	back.pressed.connect(func() -> void: _go(RunSession.MENU_SCENE))
	_bar.add_child(back)
	if _tabs.get_tab_count() > 0:
		_tab_index = _tabs.current_tab
	for c in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	_tabs.add_child(_characters_tab())
	_tabs.add_child(_slots_tab())
	_tabs.add_child(_buffs_tab())
	var gear := _label("Gear and weapons are not designed yet. Coming soon.", 32, HORIZONTAL_ALIGNMENT_CENTER)  # tune-ok
	gear.name = "Gear (coming soon)"
	gear.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tabs.add_child(gear)
	_tabs.set_tab_disabled(3, true)  # tune-ok: tab index
	_tabs.current_tab = clampi(_tab_index, 0, 2)  # tune-ok: tab index
	back.grab_focus()


func _spend(done: bool) -> void:
	if done:
		RunSession.save_profile()
		_refresh()


func _page(page_name: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = page_name
	page.add_theme_constant_override("separation", 16)  # tune-ok
	return page


# --- Characters --------------------------------------------------------------------------

func _characters_tab() -> Control:
	var page := _page("Characters")
	page.add_child(_label("For sale (the stock changes after every run)", 28))  # tune-ok
	var stock := HBoxContainer.new()
	stock.add_theme_constant_override("separation", 16)  # tune-ok
	page.add_child(stock)
	for character in _profile.stock(_meta, Content.registry.run_config().roster):
		stock.add_child(_stock_card(character))
	page.add_child(_label("Your collection (sell for %d%% of what it cost)" % roundi(_meta.sell_refund_share * 100.0), 28))  # tune-ok
	var mine := HFlowContainer.new()
	mine.add_theme_constant_override("h_separation", 16)  # tune-ok
	mine.add_theme_constant_override("v_separation", 12)  # tune-ok
	page.add_child(mine)
	for id in _profile.owned:
		var character := Content.registry.character(StringName(id))
		if character != null:
			mine.add_child(_owned_card(character))
	return page


func _stock_card(character: CharacterData) -> Control:
	var have := _profile.star_of(character)
	var text := character.display_name + "\n"
	if have == 0:
		text += "New character"
	elif have >= _meta.max_perm_star:
		text += "Owned %s (max)" % "★".repeat(have)
	else:
		text += "Owned %s\nBuy: %s" % ["★".repeat(have), "★".repeat(have + 1)]
	text += "\n%d %s" % [_profile.price_of(_meta, character), _meta.currency_name]
	var b := _button(text, 24, Vector2(290, 150))  # tune-ok
	b.name = "Buy_" + str(character.id)
	b.disabled = not _profile.can_buy_character(_meta, character)
	b.pressed.connect(func() -> void: _spend(_profile.buy_character(_meta, character)))
	return b


func _owned_card(character: CharacterData) -> Control:
	var can_sell := _profile.can_sell(_meta, character)
	var text := "%s %s\n" % [character.display_name, "★".repeat(_profile.star_of(character))]
	text += "Sell for %d" % _profile.sell_value(_meta, character) if can_sell else "Keep at least %d" % _meta.min_owned
	var b := _button(text, 22, Vector2(230, 96))  # tune-ok
	b.name = "Sell_" + str(character.id)
	b.disabled = not can_sell
	b.pressed.connect(func() -> void: _spend(_profile.sell_character(_meta, character)))
	return b


# --- Team slots --------------------------------------------------------------------------

func _slots_tab() -> Control:
	var page := _page("Team slots")
	var config := Content.registry.run_config()
	page.add_child(_slot_row("Starting squad: %d heroes" % (config.starting_squad_size + _profile.squad_slots),
			_profile.squad_slot_price(_meta), func() -> void: _spend(_profile.buy_squad_slot(_meta)), "Squad"))
	page.add_child(_slot_row("Back row: %d heroes" % (config.back_size + _profile.back_slots),
			_profile.back_slot_price(_meta), func() -> void: _spend(_profile.buy_back_slot(_meta)), "Back"))
	return page


func _slot_row(text: String, price: int, action: Callable, row_name: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)  # tune-ok
	var l := _label(text, 32)  # tune-ok
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var b := _button("Maxed" if price < 0 else "+1 for %d %s" % [price, _meta.currency_name], 28, Vector2(360, 72))  # tune-ok
	b.name = "Slot_" + row_name
	b.disabled = price < 0 or _profile.shards < price
	b.pressed.connect(action)
	row.add_child(b)
	return row


# --- Buffs -------------------------------------------------------------------------------

func _buffs_tab() -> Control:
	var page := _page("Buffs")
	for buff in _meta.buffs:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 24)  # tune-ok
		var l := _label("%s  %d / %d\n%s" % [buff.display_name, _profile.buff_level(buff), buff.cap, buff.description], 26)  # tune-ok
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var maxed := _profile.buff_level(buff) >= buff.cap
		var b := _button("Maxed" if maxed else "Buy for %d %s" % [buff.price, _meta.currency_name], 28, Vector2(360, 72))  # tune-ok
		b.name = "Buff_" + str(buff.id)
		b.disabled = maxed or _profile.shards < buff.price
		b.pressed.connect(func() -> void: _spend(_profile.buy_buff(buff)))
		row.add_child(b)
		page.add_child(row)
	return page

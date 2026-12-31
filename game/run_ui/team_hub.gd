class_name RunTeamHub
extends RunScreen
## The hub: where you stand between nodes of a run (TFT / Currency Wars style team builder).
## Top: the node map strip (pick the next node). Middle: your board seen from a high camera.
## Bottom: the bench. A Shop button opens the shop window. Click a hero, then a slot, to move or
## swap it, or drag it there; keys and gamepad move to a hero or tile and confirm, back drops the pick.
## Sell sells the selected hero. All rules are RunState methods (move_hero, sell_hero,
## buy_offer, ...); this screen only shows them and saves the run after every action.
## Spec: docs/specs/04-hub-and-shops.md. Numbers: content/presentation/hub_presentation.tres.

const CANNOT_GO := "Cannot go there: the back row needs an assist move, the support slot a support skill"

var _cfg: HubPresentationConfig
var _gold: Label
var _cleared: Label
var _board: HubBoardView
var _bench_row: HBoxContainer
var _bench_cards: Array[HubCard] = []
var _sell: Button
var _selection_text: Label
var _message: Label
var _message_tween: Tween
var _modal: ShopModal
var _shop_button: Button
var _weapon_modal: WeaponModal
var _sel_place := -1  # RunTeam.Place of the selected hero, -1 = nothing selected
var _sel_index := -1
var _dragging := false
var _ranks: Dictionary = {}  # character id -> best rank owned, to notice merges


func _build() -> void:
	if state.is_finished():
		SaveStore.delete_run()
		_go(RunSession.OVER_SCENE)
		return
	_cfg = Content.registry.hub_presentation()
	RunSession.save()
	_root.add_theme_constant_override("separation", _cfg.section_gap)
	_root.add_child(_top_bar_row())
	var map := RunMapView.new()
	map.custom_minimum_size = Vector2(0, _cfg.map_strip_height)
	_root.add_child(map)
	map.setup(state, _cfg)
	map.node_chosen.connect(_on_node_chosen)
	var stage := Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(0, 200)  # tune-ok: layout floor
	_root.add_child(stage)
	_board = HubBoardView.new()
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.add_child(_board)
	_board.setup(state, _cfg, Content.registry.presentation())
	_board.slot_clicked.connect(func(i: int) -> void: _on_slot(RunTeam.Place.BOARD, i))
	_board.drag_from = func(i: int) -> Variant: return _start_drag(RunTeam.Place.BOARD, i)
	_board.dropped.connect(func(data: Variant, i: int) -> void: _drop_on(data, RunTeam.Place.BOARD, i))
	_message = _label("", _cfg.message_font_size, HORIZONTAL_ALIGNMENT_CENTER)
	_message.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.add_theme_color_override("font_color", _cfg.gold_color)
	_message.add_theme_color_override("font_outline_color", Color.BLACK)
	_message.add_theme_constant_override("outline_size", 10)  # tune-ok: look only
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.modulate.a = 0.0
	stage.add_child(_message)
	if OS.get_cmdline_user_args().has("--hubreport"):  # screenshots: the hub as after a won fight that dropped a weapon
		state.call("_drop_weapons")
		state.last_fight_gold = state.gold
	if state.last_fight_gold > 0:
		stage.add_child(_fight_report())
	_root.add_child(_action_row())
	_bench_row = HBoxContainer.new()
	_bench_row.add_theme_constant_override("separation", 8)  # tune-ok: look only
	_root.add_child(_bench_row)
	_ranks = _best_ranks()
	_refresh()
	for arg in OS.get_cmdline_user_args():  # screenshots: --hubselect=bench:2 / board:1 (one click each), --hubbuy=<offer>, --hubshop[=items]
		if arg.begins_with("--hubselect="):
			var parts := arg.trim_prefix("--hubselect=").split(":")
			if parts.size() == 2:
				_on_slot(RunTeam.Place.BENCH if parts[0] == "bench" else RunTeam.Place.BOARD, int(parts[1]))
		elif arg.begins_with("--hubbuy="):
			if state.buy_offer(int(arg.trim_prefix("--hubbuy="))):
				_after_change()
		elif arg.begins_with("--hubshop"):
			if arg == "--hubshop=items":
				_go(RunSession.ITEM_SHOP_SCENE)
			else:
				_open_shop()
		elif arg.begins_with("--hubweaponmodal"):  # --hubweaponmodal[=<bag index to select>]
			_open_weapons()
			if "=" in arg:
				_weapon_modal._on_pick_weapon(int(arg.trim_prefix("--hubweaponmodal=")))


func _top_bar_row() -> Control:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 36)  # tune-ok: look only
	_gold = _label("", _cfg.title_font_size)
	_gold.name = "Gold"
	_gold.add_theme_color_override("font_color", _cfg.gold_color)
	bar.add_child(_gold)
	_cleared = _label("", _cfg.body_font_size)
	bar.add_child(_cleared)
	bar.add_child(_label("Difficulty: %s" % state.difficulty.display_name, _cfg.body_font_size))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	_shop_button = _button("Shop", _cfg.body_font_size, Vector2(200, 56))  # tune-ok: look only
	_shop_button.name = "ShopButton"
	_shop_button.pressed.connect(_open_shop)
	bar.add_child(_shop_button)
	var weapons := _button("Weapons", _cfg.body_font_size, Vector2(220, 56))  # tune-ok: look only
	weapons.name = "WeaponsButton"
	weapons.pressed.connect(_open_weapons)
	bar.add_child(weapons)
	var menu := _button("Save and quit", _cfg.body_font_size, Vector2(240, 56))  # tune-ok: look only
	menu.name = "Quit"
	menu.pressed.connect(func() -> void:
		RunSession.save()
		RunSession.clear()
		_go(RunSession.MENU_SCENE))
	bar.add_child(menu)
	return _strip(bar)


func _action_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)  # tune-ok: look only
	var hint := _label("Merging: %d copies of the same character at the same rank (bench or board) make one copy of the next rank." % state.config.merge_copies, _cfg.hint_font_size)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))  # tune-ok: look only
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(hint)
	_selection_text = _label("", _cfg.hint_font_size)
	row.add_child(_selection_text)
	_sell = _button("Sell", _cfg.body_font_size, Vector2(300, 52))  # tune-ok: look only
	_sell.name = "Sell"
	_sell.pressed.connect(_on_sell)
	row.add_child(_sell)
	return row


## What the fight just won gave: the gold, the weapon that dropped, and a drop lost to a full bag.
func _fight_report() -> Control:
	var lines := PackedStringArray(["Fight won: +%d gold" % state.last_fight_gold])
	for w in state.last_weapon_drops:
		lines.append("Weapon dropped: %s %s (%s)" % [w.data.display_name, WeaponText.stars(w.data), WeaponText.class_label(w.data.weapon_class)])
	for w in state.last_lost_drops:
		lines.append("Weapon bag full: %s %s was lost" % [w.data.display_name, WeaponText.stars(w.data)])
	var report := _strip(_label("\n".join(lines), _cfg.hint_font_size))
	report.name = "FightReport"
	report.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return report


# --- showing the run ---------------------------------------------------------------------------

func _refresh() -> void:
	_gold.text = "Gold: %d" % state.gold
	_cleared.text = "Nodes cleared: %d / %d" % [state.nodes_cleared, state.map.nodes.size()]
	_rebuild_bench()
	_board.refresh()
	_show_selection()


## Marks the picked hero, the tiles it may go to and the Sell button. Rebuilds nothing, so it is safe
## while a drag starts from one of the cards.
func _show_selection() -> void:
	for i in _bench_cards.size():
		_bench_cards[i].set_selected(_sel_place == RunTeam.Place.BENCH and _sel_index == i)
	var selected := _selected_hero()
	var valid: Array[int] = []
	if selected != null:
		var board := state.team.board
		for i in board.slots.size():
			if _sel_place == RunTeam.Place.BOARD and i == _sel_index:
				continue
			var other := board.slots[i]
			var swap_back_ok := other == null or _sel_place != RunTeam.Place.BOARD or board.can_place(other.data, _sel_index)
			if board.can_place(selected.data, i) and swap_back_ok:
				valid.append(i)
	_board.set_highlight(_sel_index if _sel_place == RunTeam.Place.BOARD else -1, valid)
	if selected == null:
		_selection_text.text = "Drag a character, or pick it and then a slot, to move it"
		_sell.text = "Sell"
		_sell.disabled = true
	else:
		_selection_text.text = "%s selected" % RunSession.hero_text(selected)
		_sell.text = "Sell for %d gold" % state.sell_value(selected)
		_sell.disabled = state.all_heroes().size() <= 1
		if _sell.disabled:
			_selection_text.text += " (your last character cannot be sold)"


func _rebuild_bench() -> void:
	var focused := _bench_cards.find(get_viewport().gui_get_focus_owner() as HubCard)
	for c in _bench_row.get_children():
		_bench_row.remove_child(c)
		c.queue_free()
	_bench_cards.clear()
	var bench := state.team.bench
	for i in bench.slots.size():
		var hero := bench.slots[i]
		var card := HubCard.make(_cfg, _cfg.bench_card_size, hero.data if hero != null else null, hero.rank if hero != null else 0, _bench_lines(hero), state.config.max_rank)
		card.name = "Bench_%d" % i
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.focus_mode = Control.FOCUS_ALL
		card.set_drag_forwarding(func(_at: Vector2) -> Variant: return _start_drag(RunTeam.Place.BENCH, i),
				func(_at: Vector2, data: Variant) -> bool: return data is Dictionary and data.has("hub_hero"),
				func(_at: Vector2, data: Variant) -> void: _drop_on(data, RunTeam.Place.BENCH, i))
		card.pressed.connect(_on_slot.bind(RunTeam.Place.BENCH, i))
		_bench_row.add_child(card)
		_bench_cards.append(card)
	if focused >= 0:
		_bench_cards[focused].grab_focus()


func _bench_lines(hero: OwnedHero) -> Array:
	if hero == null:
		return ["Empty"]
	if hero.weapon != null:
		return ["%s %s" % [hero.weapon.data.display_name, HubCard.pips(hero.weapon.rank, state.config.weapon_max_rank)]]
	return []


func _selected_hero() -> OwnedHero:
	return state.team.hero_at(_sel_place, _sel_index) if _sel_place >= 0 else null


func _select(place: int, index: int) -> void:
	_sel_place = place
	_sel_index = index


func _best_ranks() -> Dictionary:
	var result := {}
	for h in state.all_heroes():
		result[h.data.id] = maxi(result.get(h.data.id, 0), h.rank)
	return result


## Called after every change: saves the run, shows a "merged!" message when a rank went up, redraws.
func _after_change() -> void:
	var now := _best_ranks()
	for id in now:
		if now[id] > 1 and now[id] > _ranks.get(id, 0):
			var character := Content.registry.character(id)
			_flash("Merged! %s is now %s" % [character.display_name if character != null else str(id), HubCard.pips(now[id], state.config.max_rank)])
	_ranks = now
	if _selected_hero() == null:
		_select(-1, -1)
	RunSession.save()
	_refresh()


func _flash(text: String) -> void:
	_message.text = text
	if _message_tween != null:
		_message_tween.kill()
	_message.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_interval(_cfg.message_seconds)
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.5)  # tune-ok: fade time, look only


# --- actions -----------------------------------------------------------------------------------

func _on_slot(place: int, index: int) -> void:
	var hero := state.team.hero_at(place, index)
	if _sel_place < 0:
		if hero != null:
			_select(place, index)
			_refresh()
		return
	if place == _sel_place and index == _sel_index:
		_select(-1, -1)
		_refresh()
		return
	if state.move_hero(_sel_place, _sel_index, place, index):
		_select(-1, -1)
		_after_change()
		return
	_flash(CANNOT_GO)
	if hero != null:
		_select(place, index)
	_refresh()


## Picks up the hero in a slot for a drag; null when the slot is empty.
func _start_drag(place: int, index: int) -> Variant:
	var hero := state.team.hero_at(place, index)
	if hero == null:
		return null
	_dragging = true
	_select(place, index)
	_show_selection()
	set_drag_preview(CharacterIcon.make(hero.data, _cfg.icon_size))
	return {"hub_hero": [place, index]}


## A dragged hero let go on a slot: the same move or swap as two clicks, or the reason why not.
func _drop_on(data: Variant, place: int, index: int) -> void:
	var from: Array = data["hub_hero"]
	_select(-1, -1)
	if from[0] == place and from[1] == index:
		_show_selection()
	elif state.move_hero(from[0], from[1], place, index):
		_after_change()
	else:
		_flash(CANNOT_GO)
		_show_selection()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and _dragging:
		_dragging = false
		if not get_viewport().gui_is_drag_successful():  # let go on nothing
			_select(-1, -1)
			_show_selection()


## Back first drops the picked hero.
func _unhandled_input(event: InputEvent) -> void:
	if _sel_place >= 0 and _modal == null and _weapon_modal == null and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_select(-1, -1)
		_show_selection()
		return
	super(event)


func _on_sell() -> void:
	if _sel_place < 0:
		return
	var value := state.sell_value(_selected_hero())
	if state.sell_hero(_sel_place, _sel_index):
		_select(-1, -1)
		_after_change()
		_flash("Sold for %d gold" % value)


func _open_shop() -> void:
	if _modal != null or _weapon_modal != null:
		return
	_modal = ShopModal.new()
	_modal.setup(state, _cfg)
	_modal.changed.connect(_after_change)
	_modal.closed.connect(_close_shop)
	add_child(_modal)
	_keep_focus_in(_modal)


## While a window is open the keys stay inside it: nothing behind it takes the highlight, and the
## highlight goes to its Close button (again after the window rebuilt itself).
func _keep_focus_in(window: Control) -> void:
	_root.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	var to_close := func() -> void:
		var owner := get_viewport().gui_get_focus_owner()
		var close := window.find_child("Close", true, false) as Button
		if close != null and (owner == null or not window.is_ancestor_of(owner)):
			close.grab_focus()
	window.connect("changed", func() -> void: to_close.call_deferred())
	to_close.call_deferred()


## The window is gone: the screen takes the highlight again, on the button that opened it.
func _give_focus_back(button_name: String) -> void:
	_root.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	(_root.find_child(button_name, true, false) as Button).grab_focus()


func _open_weapons() -> void:
	if _modal != null or _weapon_modal != null:
		return
	_weapon_modal = WeaponModal.new()
	_weapon_modal.setup(state, _cfg)
	_weapon_modal.changed.connect(_after_change)
	_weapon_modal.closed.connect(_close_weapons)
	add_child(_weapon_modal)
	_keep_focus_in(_weapon_modal)


func _close_weapons() -> void:
	if _weapon_modal != null:
		_weapon_modal.leave(self)
		_weapon_modal.queue_free()
		_weapon_modal = null
		_after_change()
		_give_focus_back("WeaponsButton")


func _close_shop() -> void:
	if _modal != null:
		_modal.leave(self)
		_modal.queue_free()
		_modal = null
		_after_change()
		_give_focus_back("ShopButton")


func _on_node_chosen(id: int) -> void:
	if not state.choose_node(id):
		return
	AudioHub.play(get_tree(), &"node_select")
	match state.current().kind:
		RunNode.Kind.REWARD:
			_go(RunSession.REWARD_SCENE)
		_:
			UiNav.cut.call_deferred(get_tree(), RunSession.BATTLE_SCENE)


## Smoke test: buy what it can pay, put the bench on the board, then take the first node.
func _auto_step() -> void:
	for slot in state.shop_offers().size():
		state.buy_offer(slot)
	state.team.auto_arrange()
	var nodes := state.available_nodes()
	if not nodes.is_empty():
		_on_node_chosen(nodes[0].id)

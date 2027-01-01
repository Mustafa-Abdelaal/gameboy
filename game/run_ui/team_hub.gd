class_name RunTeamHub
extends RunScreen
## The hub: where you stand between nodes of a run (TFT / Currency Wars style team builder).
## Top: the node map strip (pick the next node). Middle: your board seen from a high camera.
## Bottom: the bench. A Shop button opens the shop window. Click a hero, then a slot, to move or
## swap it, or drag it there; keys and gamepad move to a hero or tile and confirm, back drops the pick.
## To sell a hero: drop them on the Shop (or Sell) button, press the sell key on them, or pick them and press
## Sell. A window asks first (SellModal). All rules are RunState methods (move_hero, sell_hero,
## buy_offer, ...); this screen only shows them and saves the run after every action.
## Spec: docs/specs/04-hub-and-shops.md. Numbers: content/presentation/hub_presentation.tres.

const QUIT_QUESTION := "Save and quit?"
const LAST_HERO := "Your last character cannot be sold"
const CANNOT_GO := "Cannot go there: the support slot needs a support skill"
const TEAM_FULL := "Team full: %d of %d heroes. Swap with one on the board"
const FULL_BUY_XP := ", or buy XP in the shop to level up"
const FULL_BUY_SLOT := ", or buy an extra team slot in an item shop"
const NO_FRONT := "Put at least one hero in the front row before a fight"
const OPTIONS_SCENE := preload("res://game/main/options.tscn")

var _cfg: HubPresentationConfig
var _gold: Label
var _cleared: Label
var _level: LevelBar
var _board: HubBoardView
var _bench_row: HBoxContainer
var _bench_cards: Array[HubCard] = []
var _sell: Button
var _selection_text: Label
var _message: Label
var _words: Control  # the hints under the board; a message stands in their place, so it covers no name tag
var _message_tween: Tween
var _modal: ShopModal
var _shop_button: Button
var _weapon_modal: WeaponModal
var _sell_modal: SellModal
var _options: Control
var _quit_box: ChoiceBox
var _sel_place := -1  # RunTeam.Place of the selected hero, -1 = nothing selected
var _sel_index := -1
var _dragging := false
var _ranks: Dictionary = {}  # character id -> best rank owned, to notice merges
var _panel: HubHeroPanel
var _looked: OwnedHero  # the hero under the mouse or the keyboard highlight
var _gold_tween: Tween


func _build() -> void:
	if state.is_finished():
		if not RunSession.is_demo():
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
	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", _cfg.section_gap)
	_root.add_child(middle)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", _cfg.section_gap)
	middle.add_child(left)
	_panel = HubHeroPanel.new()
	middle.add_child(_panel)
	_panel.setup(state, _cfg)
	var stage := Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(0, 200)  # tune-ok: layout floor
	left.add_child(stage)
	_board = HubBoardView.new()
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.add_child(_board)
	_board.setup(state, _cfg, Content.registry.presentation())
	_board.slot_clicked.connect(func(i: int) -> void: _on_slot(RunTeam.Place.BOARD, i))
	_board.drag_from = func(i: int) -> Variant: return _start_drag(RunTeam.Place.BOARD, i)
	_board.dropped.connect(func(data: Variant, i: int) -> void: _drop_on(data, RunTeam.Place.BOARD, i))
	_board.looked_at.connect(func(i: int) -> void: _look(RunTeam.Place.BOARD, i))
	_message = _label("", _cfg.message_font_size, HORIZONTAL_ALIGNMENT_CENTER)
	_message.add_theme_color_override("font_color", _cfg.gold_color)
	_message.add_theme_color_override("font_outline_color", Color.BLACK)
	_message.add_theme_constant_override("outline_size", 10)  # tune-ok: look only
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.modulate.a = 0.0
	_message.z_index = 100  # tune-ok: drawn in front of the shop windows
	stage.add_child(_message)
	if OS.get_cmdline_user_args().has("--hubreport"):  # screenshots: the hub as after a won fight that dropped a weapon
		state.call("_drop_weapons")
		state.last_fight_gold = state.gold
	left.add_child(_action_row())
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
	bar.add_theme_constant_override("separation", 14)  # tune-ok: look only, four buttons share the row
	_gold = _label("", _cfg.title_font_size)
	_gold.name = "Gold"
	_gold.add_theme_color_override("font_color", _cfg.gold_color)
	bar.add_child(_gold)
	_cleared = _label("", _cfg.body_font_size)
	bar.add_child(_cleared)
	bar.add_child(_label("Difficulty: %s" % state.difficulty.display_name, _cfg.body_font_size))
	_level = LevelBar.make(state, _cfg)
	bar.add_child(_level)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	_shop_button = _button("Shop", _cfg.body_font_size, Vector2(170, 56))  # tune-ok: look only
	_shop_button.name = "ShopButton"
	_shop_button.pressed.connect(_open_shop)
	_sells_on_drop(_shop_button)
	bar.add_child(_shop_button)
	var weapons := _button("Weapons", _cfg.body_font_size, Vector2(180, 56))  # tune-ok: look only
	weapons.name = "WeaponsButton"
	weapons.pressed.connect(_open_weapons)
	bar.add_child(weapons)
	var options := _button("Options", _cfg.body_font_size, Vector2(160, 56))  # tune-ok: look only
	options.name = "OptionsButton"
	options.pressed.connect(_open_options)
	bar.add_child(options)
	var menu := _button("Save and quit", _cfg.body_font_size, Vector2(230, 56))  # tune-ok: look only
	menu.name = "Quit"
	menu.pressed.connect(_save_and_quit)
	bar.add_child(menu)
	return _strip(bar)


func _save_and_quit() -> void:
	RunSession.save()
	RunSession.clear()
	_go(RunSession.MENU_SCENE)


## Back (Escape, gamepad B) asks before it leaves, with "No" highlighted. The top bar button leaves at once.
func _on_back() -> void:
	if _window_open():
		return
	_quit_box = ChoiceBox.ask(self, QUIT_QUESTION, ["No", "Yes"])
	_quit_box.answered.connect(func(index: int) -> void:
		_quit_box = null
		if index == 1:
			_save_and_quit())


func _action_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)  # tune-ok: look only
	_words = HBoxContainer.new()
	_words.add_theme_constant_override("separation", 20)  # tune-ok: look only
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_words)
	var hint: Control
	if not state.load_notes.is_empty():  # what left the game since the save, said once
		var gone := _label("\n".join(state.load_notes), _cfg.hint_font_size)
		gone.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint = _strip(gone)
		hint.name = "LoadNotes"
		state.load_notes.clear()
		RunSession.save()  # shown: the save forgets it
	elif state.last_fight_gold > 0:
		hint = _fight_report()
	else:
		var merging := _label("Merging: %d copies of the same character at the same rank (bench or board) make one copy of the next rank." % state.config.merge_copies, _cfg.hint_font_size)
		merging.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))  # tune-ok: look only
		merging.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint = merging
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_words.add_child(hint)
	_selection_text = _label("", _cfg.hint_font_size)
	_words.add_child(_selection_text)
	var keys := KeyHints.new()
	keys.keyboard_text = "Backspace  sell"
	keys.gamepad_text = "X  sell"
	_words.add_child(keys)
	_sell = _button("Sell", _cfg.body_font_size, Vector2(300, 52))  # tune-ok: look only
	_sell.name = "Sell"
	_sell.pressed.connect(func() -> void: _ask_sell(_sel_place, _sel_index))
	_sells_on_drop(_sell)
	row.add_child(_sell)
	return row


## What the fight just won gave: the gold, the weapon that dropped, and a drop lost to a full bag.
func _fight_report() -> Control:
	var lines := PackedStringArray(["Fight won: +%d gold" % state.last_fight_gold])
	lines.append_array(_drop_lines())
	var report := _strip(_label("\n".join(lines), _cfg.hint_font_size))
	report.name = "FightReport"
	report.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return report


# --- showing the run ---------------------------------------------------------------------------

func _refresh() -> void:
	if _gold_tween != null:
		_gold_tween.kill()
	_gold.text = "Gold: %d" % state.gold
	_cleared.text = _stops_text()
	_level.refresh()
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
			if board.can_place(selected.data, i) and swap_back_ok and not state.team.one_too_many(_sel_place, RunTeam.Place.BOARD, i):
				valid.append(i)
	_board.set_highlight(_sel_index if _sel_place == RunTeam.Place.BOARD else -1, valid, selected != null)
	_show_panel()
	_shop_button.text = "Sell: %d gold" % state.sell_value(selected) if _dragging and selected != null else "Shop"
	if selected == null:
		_selection_text.text = "Drag, or pick and place"
		_sell.text = "Sell"
		_sell.disabled = true
	else:
		_selection_text.text = "%s picked up" % selected.data.display_name
		_sell.text = "Sell for %d gold" % state.sell_value(selected)
		_sell.disabled = state.all_heroes().size() <= 1
		if _sell.disabled:
			_selection_text.text += " (your last character cannot be sold)"


func _rebuild_bench() -> void:
	var owner := get_viewport().gui_get_focus_owner()
	var focused := _bench_cards.find(owner) if owner is HubCard else -1
	for c in _bench_row.get_children():
		_bench_row.remove_child(c)
		c.queue_free()
	_bench_cards.clear()
	var bench := state.team.bench
	for i in bench.slots.size():
		var hero := bench.slots[i]
		var card := HubCard.make(_cfg, _cfg.bench_card_size, hero.data if hero != null else null, hero.rank if hero != null else 0, [] if hero != null else ["Empty"], state.config.max_rank)
		if hero != null:
			_mark_card(card, hero)
		card.focus_entered.connect(_look.bind(RunTeam.Place.BENCH, i))
		card.mouse_entered.connect(_look.bind(RunTeam.Place.BENCH, i))
		card.focus_exited.connect(_look.bind(RunTeam.Place.BENCH, -1))
		card.mouse_exited.connect(_look.bind(RunTeam.Place.BENCH, -1))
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


## The small pictures in a bench card's corners: its weapon, and a mark when one more copy would merge.
func _mark_card(card: HubCard, hero: OwnedHero) -> void:
	var marks: Array = []
	if hero.weapon != null:
		marks.append([WeaponGlyph.make(hero.weapon.data.picture_id(), _cfg.tag_icon_size), Control.PRESET_TOP_RIGHT])
	if HubBoardView.can_merge(state, hero):
		marks.append([HubBoardView.picture("merge", _cfg.tag_icon_size, _cfg.tile_valid_color), Control.PRESET_TOP_LEFT])
	for mark: Array in marks:
		var picture: Control = mark[0]
		card.add_child(picture)
		var inset := 26 if mark[1] == Control.PRESET_TOP_LEFT else -26  # tune-ok: inside the leaning edge
		picture.set_anchors_and_offsets_preset(mark[1], Control.PRESET_MODE_MINSIZE)
		picture.position += Vector2(inset, 8)  # tune-ok: look only


func _look(place: int, index: int) -> void:
	var hero := state.team.hero_at(place, index) if index >= 0 else null
	if hero == null:
		hero = _selected_hero()  # nothing under the pointer: back to the picked one
	if hero != null:
		_looked = hero
		_show_panel()


## The panel is about the hero last pointed at, else the picked one, else the first one owned.
func _show_panel() -> void:
	var all := state.all_heroes()
	if _looked == null or not all.has(_looked):
		_looked = _selected_hero()
	if _looked == null and not all.is_empty():
		_looked = all[0]
	_panel.show_hero(_looked, _selected_hero())


func _selected_hero() -> OwnedHero:
	return state.team.hero_at(_sel_place, _sel_index) if _sel_place >= 0 else null


func _select(place: int, index: int) -> void:
	_sel_place = place
	_sel_index = index
	if place >= 0:
		_looked = state.team.hero_at(place, index)


func _best_ranks() -> Dictionary:
	var result := {}
	for h in state.all_heroes():
		result[h.data.id] = maxi(result.get(h.data.id, 0), h.rank)
	return result


## Called after every change: saves the run, redraws, and shows a merge when a rank went up.
func _after_change() -> void:
	var now := _best_ranks()
	var merged: Array[StringName] = []
	for id: StringName in now:
		if now[id] > 1 and now[id] > _ranks.get(id, 0):
			merged.append(id)
	_ranks = now
	if _selected_hero() == null:
		_select(-1, -1)
	RunSession.save()
	_refresh()
	for id in merged:
		_show_merge(id, now[id])


func _show_merge(id: StringName, rank: int) -> void:
	var character := Content.registry.character(id)
	_flash("Merged! %s is now %s" % [character.display_name if character != null else str(id), HubCard.pips(rank, state.config.max_rank)])
	AudioHub.play(get_tree(), _cfg.merge_sound)
	for i in state.team.board.slots.size():
		var hero := state.team.board.slots[i]
		if hero != null and hero.data.id == id and hero.rank == rank:
			_board.flash(i)
			return
	for i in state.team.bench.slots.size():
		var hero := state.team.bench.slots[i]
		if hero != null and hero.data.id == id and hero.rank == rank:
			var card := _bench_cards[i]
			card.modulate = _cfg.flash_color
			card.create_tween().tween_property(card, "modulate", Color.WHITE, _cfg.flash_seconds)
			return


## The big line under the board, in the place of the hints; with a `slot` it is a smaller one right above that tile.
## While a window is open it stands at the top of the screen, in front, clear of the window's cards.
func _flash(text: String, slot := -1) -> void:
	var area := _message.get_parent() as Control
	_message.text = text
	_message.custom_minimum_size.x = 0.0
	_message.autowrap_mode = TextServer.AUTOWRAP_OFF
	_message.add_theme_font_size_override("font_size", _cfg.message_font_size if slot < 0 else _cfg.body_font_size)
	if slot >= 0 or _message.get_minimum_size().x > _words.size.x:  # too long for one big line
		_message.add_theme_font_size_override("font_size", _cfg.body_font_size)
		_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_message.custom_minimum_size.x = _cfg.panel_width if slot >= 0 else _words.size.x
	_message.size = Vector2.ZERO
	_message.reset_size()
	if slot >= 0:
		var tile := _board.tile_rect(slot)
		var at := Vector2(tile.get_center().x - _message.size.x / 2.0, tile.position.y - _message.size.y)
		_message.position = at.clamp(Vector2.ZERO, (area.size - _message.size).max(Vector2.ZERO))
	elif _window_open():
		_message.global_position = Vector2((size.x - _message.size.x) / 2.0, 40)  # tune-ok: above the window
	else:
		_message.global_position = _words.global_position + (_words.size - _message.size) / 2.0
	if _message_tween != null:
		_message_tween.kill()
	_message.modulate.a = 1.0
	_words.modulate.a = 1.0 if slot >= 0 else 0.0
	_message_tween = create_tween()
	_message_tween.tween_interval(_cfg.message_seconds)
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.5)  # tune-ok: fade time, look only
	_message_tween.tween_property(_words, "modulate:a", 1.0, 0.2)  # tune-ok: fade time, look only


## A hero was put on `index`: the sound, and on the board a small hop.
func _landed(place: int, index: int) -> void:
	AudioHub.play(get_tree(), _cfg.drop_sound)
	if place == RunTeam.Place.BOARD:
		_board.bounce(index)


func _refused(from_place: int, place: int, index: int) -> void:
	AudioHub.play(get_tree(), _cfg.denied_sound)
	var full := state.team.one_too_many(from_place, place, index)
	_flash(_team_full_text() if full else CANNOT_GO, index if place == RunTeam.Place.BOARD else -1)


# --- actions -----------------------------------------------------------------------------------

func _on_slot(place: int, index: int) -> void:
	var hero := state.team.hero_at(place, index)
	if _sel_place < 0:
		if hero != null:
			AudioHub.play(get_tree(), _cfg.pick_sound)
			_select(place, index)
			_refresh()
		return
	if place == _sel_place and index == _sel_index:
		_select(-1, -1)
		_refresh()
		return
	if state.move_hero(_sel_place, _sel_index, place, index):
		_select(-1, -1)
		_looked = state.team.hero_at(place, index)
		_after_change()
		_landed(place, index)
		return
	_refused(_sel_place, place, index)
	if hero != null:
		_select(place, index)
	_refresh()


## Picks up the hero in a slot for a drag; null when the slot is empty.
func _start_drag(place: int, index: int) -> Variant:
	var hero := state.team.hero_at(place, index)
	if hero == null:
		return null
	_dragging = true
	AudioHub.play(get_tree(), _cfg.pick_sound)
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
		_landed(place, index)
	else:
		_refused(from[0], place, index)
		_show_selection()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and _dragging:
		_dragging = false
		_shop_button.text = "Shop"
		if not get_viewport().gui_is_drag_successful():  # let go on nothing
			_select(-1, -1)
			_show_selection()


## The sell key asks to sell the picked hero, else the highlighted one. Back first drops the picked hero.
func _unhandled_input(event: InputEvent) -> void:
	if not _window_open() and not _dragging and _is_sell_key(event):
		get_viewport().set_input_as_handled()
		var spot := [_sel_place, _sel_index] if _sel_place >= 0 else _highlighted_slot()
		if not spot.is_empty():
			_ask_sell(spot[0], spot[1])
		return
	if _sel_place >= 0 and not _window_open() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_select(-1, -1)
		_show_selection()
		return
	super(event)


## Backspace or the gamepad's X, the same keys that take a hero out of the squad before a run.
static func _is_sell_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	return (key != null and key.pressed and not key.echo and KEY_BACKSPACE in [key.keycode, key.physical_keycode]) \
			or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_X)


## [place, index] of the bench card or tile the keyboard or gamepad stands on; empty when it is elsewhere.
func _highlighted_slot() -> Array:
	var owner := get_viewport().gui_get_focus_owner()
	var at := str(owner.name) if owner != null else ""
	if at.begins_with("Bench_"):
		return [RunTeam.Place.BENCH, int(at.trim_prefix("Bench_"))]
	return [RunTeam.Place.BOARD, int(at.trim_prefix("Tile_"))] if at.begins_with("Tile_") else []


## A hero dropped on `button` is offered for sale.
func _sells_on_drop(button: Button) -> void:
	button.set_drag_forwarding(Callable(),
			func(_at: Vector2, data: Variant) -> bool: return data is Dictionary and data.has("hub_hero"),
			func(_at: Vector2, data: Variant) -> void: _ask_sell.call_deferred(data["hub_hero"][0], data["hub_hero"][1]))


## Asks before anything is sold; the hero stays marked while the window is open.
func _ask_sell(place: int, index: int) -> void:
	var hero := state.team.hero_at(place, index) if place >= 0 else null
	if hero == null or _window_open():
		return
	if state.all_heroes().size() <= 1:
		_select(-1, -1)
		_show_selection()
		AudioHub.play(get_tree(), _cfg.denied_sound)
		_flash(LAST_HERO)
		return
	_select(place, index)
	_show_selection()
	_sell_modal = SellModal.new()
	_sell_modal.setup(state, _cfg, hero)
	_sell_modal.confirmed.connect(_close_sell.bind(true))
	_sell_modal.closed.connect(_close_sell.bind(false))
	add_child(_sell_modal)
	_keep_focus_in(_sell_modal)


func _close_sell(sold: bool) -> void:
	if _sell_modal == null:
		return
	_sell_modal.leave(self)
	_sell_modal.queue_free()
	_sell_modal = null
	var slot := ("Bench_%d" if _sel_place == RunTeam.Place.BENCH else "Tile_%d") % _sel_index
	if sold:
		_on_sell()
	_select(-1, -1)
	_show_selection()
	_give_focus_back(slot)


func _window_open() -> bool:
	return _modal != null or _weapon_modal != null or _sell_modal != null or _options != null or _quit_box != null


func _on_sell() -> void:
	if _sel_place < 0 or _selected_hero() == null:
		return
	var value := state.sell_value(_selected_hero())
	var before := state.gold
	if state.sell_hero(_sel_place, _sel_index):
		_select(-1, -1)
		_after_change()
		_flash("Sold for %d gold" % value)
		AudioHub.play(get_tree(), _cfg.sell_sound)
		_count_gold(before)


## The gold in the top bar climbs from `from` to what the run has now.
func _count_gold(from: int) -> void:
	if _gold_tween != null:
		_gold_tween.kill()
	_gold.text = "Gold: %d" % from
	_gold_tween = create_tween()
	_gold_tween.tween_method(func(value: float) -> void: _gold.text = "Gold: %d" % roundi(value), float(from), float(state.gold), _cfg.count_up_seconds)


func _open_shop() -> void:
	if _window_open():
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
	if window.has_signal("changed"):
		window.connect("changed", func() -> void: to_close.call_deferred())
	to_close.call_deferred()


## The window is gone: the screen takes the highlight again, on the button that opened it.
func _give_focus_back(button_name: String) -> void:
	_root.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	(_root.find_child(button_name, true, false) as Control).grab_focus()


## The main menu's Options window, over the hub.
func _open_options() -> void:
	if _window_open():
		return
	_options = OPTIONS_SCENE.instantiate()
	_options.closed.connect(func() -> void:
		_options = null
		_give_focus_back("OptionsButton"))
	add_child(_options)
	_keep_focus_in(_options)


func _open_weapons() -> void:
	if _window_open():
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
		if not state.can_fight():
			AudioHub.play(get_tree(), _cfg.denied_sound)
			_flash(NO_FRONT)
		return
	AudioHub.play(get_tree(), &"node_select")
	AudioHub.play(get_tree(), _cfg.arrive_sound)
	match state.current().kind:
		RunNode.Kind.REWARD:
			_go(RunSession.REWARD_SCENE)
		_:
			UiNav.cut.call_deferred(get_tree(), RunSession.BATTLE_SCENE)


## Says only the ways to get one more slot that are still open.
func _team_full_text() -> String:
	var text := TEAM_FULL % [state.team.board.heroes().size(), state.team_limit()]
	if state.level < state.max_level():
		return text + FULL_BUY_XP
	if state.bonus_team_slots < state.config.bonus_team_slots_max:
		return text + FULL_BUY_SLOT
	return text


## Smoke test: buy what it can pay (XP too once it owns more heroes than the team may hold), put the bench on the
## board, then take the first node.
func _auto_step() -> void:
	for slot in state.shop_offers().size():
		if state.all_heroes().size() >= state.team_limit():
			state.buy_xp()
		state.buy_offer(slot)
	state.team.auto_arrange()
	var nodes := state.available_nodes()
	if not nodes.is_empty():
		_on_node_chosen(nodes[0].id)

class_name RunOverScreen
extends RunScreen
## The run is finished: victory (boss beaten) or defeat. Shows how far the run got, the squad as faces
## (board first, then the bench smaller), the gold and weapons, and after a win what the last boss gave.
## The run's save is gone and a win is recorded already (RunSession, when the run ended).

var _cfg: HubPresentationConfig


func _build() -> void:
	if not RunSession.is_demo():
		SaveStore.delete_run()
	_cfg = Content.registry.hub_presentation()
	var color := UiStyle.get_style().success if state.won else UiStyle.get_style().danger
	_wash(color)
	AudioHub.play(get_tree(), _cfg.over_won_sound if state.won else _cfg.over_lost_sound)
	# The buttons sit outside the part that can grow, so they are always on the screen.
	var body := ScrollContainer.new()
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root.add_child(body)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", _cfg.section_gap)
	body.add_child(box)
	var title := _label("Run complete" if state.won else "Run over", _cfg.over_title_font_size, HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "Title"
	title.add_theme_color_override("font_color", color)
	box.add_child(title)
	box.add_child(_label("The boss is beaten." if state.won else "Your squad fell.", _cfg.body_font_size, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_progress(color))
	box.add_child(_faces("Board", state.team.board.heroes(), _cfg.over_face_size))
	if not state.team.bench.heroes().is_empty():
		box.add_child(_faces("Bench", state.team.bench.heroes(), _cfg.over_bench_face_size))
	box.add_child(_spoils())
	_root.add_child(_buttons())
	_root.add_child(KeyHints.centred("Space  choose      Esc  main menu", "A  choose      B  main menu"))
	UiFx.stagger(box)


## A soft wash of the outcome colour over the backdrop, so won and lost look different at a glance.
func _wash(color: Color) -> void:
	var wash := ColorRect.new()
	wash.color = Color(color, _cfg.over_wash_alpha)
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)
	move_child(wash, 1)  # above the backdrop, under everything written


## The run's road as one bar: a piece per stop, the boss wider. Cleared stops are gold, the one the squad
## fell at is red.
func _progress(color: Color) -> Control:
	var stops := state.map.layers.size()
	var cleared := mini(state.nodes_cleared, stops)
	var box := VBoxContainer.new()
	var bar := HBoxContainer.new()
	bar.name = "Progress"
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in stops:
		var piece := ColorRect.new()
		piece.custom_minimum_size = _cfg.over_stop_size
		if i == stops - 1:
			piece.custom_minimum_size.x *= _cfg.over_boss_widen
		piece.color = _cfg.gold_color if i < cleared else (color if i == cleared and not state.won else _cfg.over_stop_color)
		bar.add_child(piece)
	box.add_child(bar)
	var text := _label("Stops cleared: %d of %d (the last one is the boss)" % [cleared, stops], _cfg.hint_font_size, HORIZONTAL_ALIGNMENT_CENTER)
	text.name = "Stops"
	box.add_child(text)
	return box


func _faces(caption: String, heroes: Array[OwnedHero], side: float) -> Control:
	var box := VBoxContainer.new()
	box.name = caption
	box.add_child(_label(caption, _cfg.hint_font_size, HORIZONTAL_ALIGNMENT_CENTER))
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", _cfg.section_gap)
	# A big team gets narrower names, so it stays on one line. 64 is the screen's own margin, left and right,
	# and 16 is kept free for a scroll bar (without it a full row wraps once the bar appears).
	var room := floorf((get_viewport_rect().size.x - 64.0 - 16.0) / maxi(heroes.size(), 1) - _cfg.section_gap)  # tune-ok: look only
	var width := clampf(room, side, _cfg.over_name_width)
	for hero in heroes:
		var face := _face(hero, side, width)
		_fit_name(face.get_child(1) as Label, width)
		row.add_child(face)
	box.add_child(row)
	return box


## A name wider than its column gets smaller letters, so that it is never cut off.
func _fit_name(who: Label, width: float) -> void:
	var font := get_theme_font("font", "Label")
	var font_size := _cfg.card_small_font_size
	while font_size > 1 and font.get_string_size(who.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	who.add_theme_font_size_override("font_size", font_size)


## Gold, the weapons the run ends with, and the last boss's reward and drop (the hub never gets to say it).
func _spoils() -> Control:
	var box := VBoxContainer.new()
	var gold := _label("Gold: %d" % state.gold, _cfg.title_font_size, HORIZONTAL_ALIGNMENT_CENTER)
	gold.name = "Gold"
	gold.add_theme_color_override("font_color", _cfg.gold_color)
	box.add_child(gold)
	if state.won and state.last_fight_gold > 0:
		var lines := PackedStringArray(["Boss reward: +%d gold" % state.last_fight_gold])
		lines.append_array(_drop_lines())
		# Side by side, wrapping only when the screen is too narrow: one under another is too tall for a full run.
		var boss := _label("      ".join(lines), _cfg.body_font_size, HORIZONTAL_ALIGNMENT_CENTER)
		boss.name = "BossDrop"
		boss.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(boss)
	var held: Array[OwnedWeapon] = state.weapon_bag()
	for hero in state.owned:
		if hero.weapon != null:
			held.append(hero.weapon)
	var list := HFlowContainer.new()  # wraps between weapons, never inside a name
	list.name = "Weapons"
	list.alignment = FlowContainer.ALIGNMENT_CENTER
	list.add_theme_constant_override("h_separation", _cfg.section_gap * 3)
	list.add_child(_label("Weapons: %d" % held.size(), _cfg.hint_font_size))
	var counts := {}  # "name stars" -> how many of it are held
	for weapon in held:
		var entry := "%s %s" % [WeaponText.short_name(weapon.data, 40), WeaponText.stars(weapon.data)]  # tune-ok: letters
		counts[entry] = int(counts.get(entry, 0)) + 1
	var left := held.size()
	for entry: String in counts.keys().slice(0, _cfg.over_weapons_shown):
		var count := int(counts[entry])
		left -= count
		list.add_child(_label(entry if count == 1 else "%s x%d" % [entry, count], _cfg.hint_font_size))
	if left > 0:
		list.add_child(_label("+%d more" % left, _cfg.hint_font_size))
	box.add_child(list)
	return _strip(box)


func _buttons() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _cfg.section_gap * 3)
	var again := _button("New run", _cfg.title_font_size, _cfg.over_button_size)
	again.name = "NewRun"
	again.pressed.connect(_leave.bind(RunSession.DIFFICULTY_SCENE))
	var menu := _button("Main menu", _cfg.title_font_size, _cfg.over_button_size)
	menu.name = "MainMenu"
	menu.pressed.connect(_leave.bind(RunSession.MENU_SCENE))
	for button: Button in [again, menu]:
		button.mouse_entered.connect(button.grab_focus)
		row.add_child(button)
	row.ready.connect(func() -> void:
		UiNav.keep_focus_row([again, menu])
		again.grab_focus())
	return row


## Back is the main menu button.
func _on_back() -> void:
	_leave(RunSession.MENU_SCENE)


func _leave(path: String) -> void:
	RunSession.clear()
	_go(path)


func _auto_step() -> void:
	if not RunSession.is_demo():
		SaveStore.delete_run()
	print("RUNPLAY: reached run-over (won=%s, stops cleared %d/%d, gold %d)" % [state.won, state.nodes_cleared, state.map.layers.size(), state.gold])
	RunSession.clear()
	get_tree().quit(0)

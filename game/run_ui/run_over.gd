class_name RunOverScreen
extends RunScreen
## The run is finished: victory (boss beaten) or defeat, with nodes cleared and gold.


func _build() -> void:
	SaveStore.delete_run()
	if state.won:  # a win unlocks the next difficulty;
		RunSession.get_profile().record_win(state.difficulty.id)
		RunSession.save_profile()
	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 24)  # tune-ok
	_root.add_child(box)
	var title := _label("Run complete" if state.won else "Run over", 72, HORIZONTAL_ALIGNMENT_CENTER)  # tune-ok
	title.add_theme_color_override("font_color", UiStyle.get_style().success if state.won else UiStyle.get_style().danger)
	box.add_child(title)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"RunStrip"
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.custom_minimum_size = Vector2(700, 0)  # tune-ok: look only
	var summary := _label("Nodes cleared: %d / %d\nGold: %d\nSquad: %s" % [state.nodes_cleared, state.map.nodes.size(), state.gold, ",  ".join(state.owned.map(RunSession.hero_text))], 30, HORIZONTAL_ALIGNMENT_CENTER)  # tune-ok
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(summary)
	box.add_child(panel)
	var b := _button("Main menu", 32, Vector2(360, 72))  # tune-ok
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_menu)
	box.add_child(b)
	b.grab_focus()
	UiFx.stagger(box)


func _on_back() -> void:
	_menu()


func _menu() -> void:
	SaveStore.delete_run()
	RunSession.clear()
	_go(RunSession.MENU_SCENE)


func _auto_step() -> void:
	SaveStore.delete_run()
	print("RUNPLAY: reached run-over (won=%s, nodes cleared %d/%d, gold %d)" % [state.won, state.nodes_cleared, state.map.nodes.size(), state.gold])
	RunSession.clear()
	get_tree().quit(0)

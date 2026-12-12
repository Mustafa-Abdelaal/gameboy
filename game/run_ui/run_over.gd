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
	title.add_theme_color_override("font_color", Color(0.4, 0.9, 0.5) if state.won else Color(0.9, 0.35, 0.3))
	box.add_child(title)
	box.add_child(_label("Nodes cleared: %d / %d\nGold: %d\nSquad: %s" % [state.nodes_cleared, state.map.nodes.size(), state.gold, ",  ".join(state.owned.map(RunSession.hero_text))], 32, HORIZONTAL_ALIGNMENT_CENTER))  # tune-ok
	var b := _button("Main menu", 32, Vector2(360, 72))  # tune-ok
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_menu)
	box.add_child(b)
	b.grab_focus()


func _menu() -> void:
	SaveStore.delete_run()
	RunSession.clear()
	_go(RunSession.MENU_SCENE)


func _auto_step() -> void:
	SaveStore.delete_run()
	print("RUNPLAY: reached run-over (won=%s, nodes cleared %d/%d, gold %d)" % [state.won, state.nodes_cleared, state.map.nodes.size(), state.gold])
	RunSession.clear()
	get_tree().quit(0)

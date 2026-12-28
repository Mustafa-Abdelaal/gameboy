class_name RunDifficultyScreen
extends RunScreen
## Pick Short / Normal / Long (labels and node counts from content/run/run.tres), then the map.


func _needs_run() -> bool:
	return false


func _back_scene() -> String:
	return RunSession.MENU_SCENE


func _build() -> void:
	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 24)  # tune-ok
	var column := MarginContainer.new()  # down the left, as on the main menu
	column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("margin_left", 96)  # tune-ok: layout
	_root.add_child(column)
	var highlight := UiHighlight.new()  # the one gold bar, behind the list
	column.add_child(highlight)
	column.add_child(box)
	var entries: Array[Button] = []
	box.add_child(_label("Choose the run length", 56))  # tune-ok
	var hint := _label("A longer run has more nodes and a bigger boss.", 20)  # tune-ok
	hint.theme_type_variation = &"CaptionLabel"
	box.add_child(hint)
	var first: Button
	var config := Content.registry.run_config()
	var profile := RunSession.get_profile()
	for d in config.difficulties:
		var open := profile.difficulty_unlocked(d)
		var text := "%s  (%d nodes)" % [d.display_name, d.node_count]
		if not open:
			text += "\nLocked: win %s first" % config.difficulty(d.unlock_requires).display_name
		var b := _button(text, 32 if open else 26, Vector2(480, 72 if open else 96))  # tune-ok
		_as_entry(b, entries)
		if open:
			b.remove_theme_font_size_override("font_size")  # the list's own size
		b.disabled = not open
		b.name = "Pick_" + str(d.id)
		b.pressed.connect(_pick.bind(d.id))
		box.add_child(b)
		if first == null:
			first = b
	var back := _button("Back", 28, Vector2(480, 64))  # tune-ok
	_as_entry(back, entries)
	back.remove_theme_font_size_override("font_size")
	back.pressed.connect(func() -> void: _go(RunSession.MENU_SCENE))
	box.add_child(back)
	highlight.track(entries)
	first.grab_focus()
	UiFx.stagger(box)


func _as_entry(b: Button, entries: Array[Button]) -> void:
	b.theme_type_variation = &"MenuEntry"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	entries.append(b)


func _pick(id: StringName) -> void:
	if RunSession.auto:  # smoke test: no squad pick, random heroes
		RunSession.start(id)
		_go(RunSession.MAP_SCENE)
		return
	RunSession.pending_difficulty = id
	_go(RunSession.SQUAD_SCENE)


func _auto_step() -> void:
	_pick(&"short")

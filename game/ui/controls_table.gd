class_name ControlsTable
extends VBoxContainer
## Every key and gamepad button of the menus and the battle, read from the input map: the project's
## menu actions and the battle's own (battle.gd _register_inputs, keys from battle_hud.tres). Building
## tools (F9 reload) are not listed. open_panel() shows it as an overlay.

const BATTLE_SCRIPT := "res://game/battle/battle.gd"
const PAD_NAMES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
		JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu", JOY_BUTTON_LEFT_SHOULDER: "LB",
		JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_DPAD_UP: "D-pad", JOY_BUTTON_DPAD_DOWN: "D-pad",
		JOY_BUTTON_DPAD_LEFT: "D-pad", JOY_BUTTON_DPAD_RIGHT: "D-pad"}
const TRIGGER_NAMES := {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT"}
const ARROWS: PackedStringArray = ["Up", "Down", "Left", "Right"]
const MOVE_NAMES: PackedStringArray = ["Basic attack", "Light attack", "Heavy attack", "Signature move"]
const DIRECTIONS: PackedStringArray = ["ui_up", "ui_down", "ui_left", "ui_right"]


func _ready() -> void:
	var style := UiStyle.get_style()
	add_theme_constant_override("separation", style.table_gap.y)
	for section: Array in sections():
		_add_heading(section[0], style)
		var grid := GridContainer.new()
		grid.columns = 3  # what, keyboard, gamepad  # tune-ok
		grid.add_theme_constant_override("h_separation", style.table_gap.x)
		grid.add_theme_constant_override("v_separation", style.table_gap.y)
		add_child(grid)
		for heading: String in ["", "Keyboard and mouse", "Gamepad"]:
			_add_cell(grid, heading, style.table_head_size, style.text_dim)
		for row: Array in section[1]:
			for cell: String in row:
				_add_cell(grid, cell, style.row_text_size, style.text_main)


## [[section name, [[what, keyboard and mouse, gamepad], ...]], ...]
static func sections() -> Array:
	(load(BATTLE_SCRIPT) as GDScript).call("_register_inputs")
	var hud := Content.registry.presentation().hud
	var menus := [
		_row("Move the highlight", DIRECTIONS),
		_row("Confirm", ["ui_accept"], "Click"),
		_row("Back", ["ui_cancel"]),
	]
	var battle := []
	for i in hud.action_hotkeys.size():
		battle.append(_row(MOVE_NAMES[i] if i < MOVE_NAMES.size() else "Move %d" % (i + 1),
				["battle_action_%d" % i]))
	var ultimates: Array = []
	for i in hud.ult_hotkeys.size():
		ultimates.append("battle_ult_%d" % i)
	var ultimate := _row("Ultimate of hero 1 to %d" % ultimates.size(), ultimates, "Click a hero card")
	var face := PackedStringArray()
	for button in hud.ult_pad_buttons:
		face.append(PAD_NAMES.get(button, "Button %d" % button))
	ultimate[2] = "Hold %s, then %s" % [TRIGGER_NAMES.get(hud.ult_pad_axis, "trigger"), ", ".join(face)]
	battle.append(ultimate)
	battle.append(_row("Swap with the back row", ["battle_swap"]))
	battle.append(_row("Change target", ["battle_target_prev", "battle_target_next"] + Array(DIRECTIONS)))
	battle.append(_row("Use the chosen move", ["ui_accept"], "Click"))
	battle.append(_row("Take back, or pause", ["ui_cancel"], "Right click"))
	battle.append(_row("Pause", ["ui_pause"], "Esc"))
	return [["Menus", menus], ["Battle", battle]]


static func _row(what: String, actions: Array, mouse := "") -> Array:
	var keys := PackedStringArray()
	var pad := PackedStringArray()
	for action: String in actions:
		for event: InputEvent in InputMap.action_get_events(action):
			var key := event as InputEventKey
			var button := event as InputEventJoypadButton
			if key != null:
				var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
				var key_name := OS.get_keycode_string(code).replace("Escape", "Esc")
				if not key_name.begins_with("Kp ") and not keys.has(key_name):
					keys.append(key_name)
			elif button != null:
				_add_new(pad, PAD_NAMES.get(button.button_index, "Button %d" % button.button_index))
			elif event is InputEventJoypadMotion:
				_add_new(pad, "stick")
	if Array(ARROWS).all(func(arrow: String) -> bool: return keys.has(arrow)):
		for arrow in ARROWS:
			keys.remove_at(keys.find(arrow))
		keys.append("Arrows")
	if not mouse.is_empty():
		keys.append(mouse)
	return [what, ", ".join(keys) if not keys.is_empty() else "-", ", ".join(pad) if not pad.is_empty() else "-"]


static func _add_new(list: PackedStringArray, item: String) -> void:
	if not list.has(item):
		list.append(item)


func _add_heading(text: String, style: UiStyle) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"HeadingLabel"
	label.add_theme_font_size_override("font_size", style.section_heading_size)
	add_child(label)


func _add_cell(grid: GridContainer, text: String, font_size: int, color: Color) -> void:
	var style := UiStyle.get_style()
	var label := Label.new()
	label.text = text
	var widths := [style.table_what_width, style.table_keys_width, style.table_pad_width]
	label.custom_minimum_size.x = widths[grid.get_child_count() % widths.size()]
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	grid.add_child(label)


## The table over the screen with one Close button; `back_to` gets the focus again afterwards.
static func open_panel(parent: Node, back_to: Control) -> ChoiceBox:
	var box := ChoiceBox.ask(parent, "Controls", ["Close"])
	var table := ControlsTable.new()
	var close := box.buttons[0]
	close.add_sibling(table)
	close.get_parent().move_child(close, -1)
	box.answered.connect(func(_index: int) -> void: back_to.grab_focus())
	return box

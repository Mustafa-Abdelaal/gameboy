extends Control
## Options overlay (main menu and pause menu): display, sound, comfort, and the list of controls.
## Changes apply at once. Closing frees it.
## Settings are written to the save file (SaveStore) when it closes.
## It opens on the same leaning band as a question (PopSheet), and one gold bar travels over its rows.

signal closed

@onready var _fullscreen: CheckBox = %FullscreenCheck
@onready var _flashes: CheckBox = %FlashesCheck
@onready var _sharp: CheckBox = %SharpCheck
@onready var _sizes: OptionButton = %SizeOption
@onready var _close: Button = %CloseButton
@onready var _reset: Button = %ResetButton
var _hub: AudioHub
var _subtitles: CheckBox
## Master, music, effects.
var _sliders: Array[HSlider] = []
var _sheet: PopSheet
var _highlight := UiHighlight.new()
var _quiet := false  # a reset moves the sliders without a tick for each


func _ready() -> void:
	var style := UiStyle.get_style()
	for plain: Control in [_fullscreen, _sharp, _flashes]:
		plain.set_meta("no_fx", true)  # the travelling bar marks it: no growing as well
	UiTheme.apply(self, false)  # no fade: the band opens instead
	var vbox: Control = $Center/VBox
	var panel := MarginContainer.new()
	panel.name = "Panel"
	for side: String in ["left", "right", "top", "bottom"]:
		panel.add_theme_constant_override("margin_" + side, int(style.dialog_padding))
	$Center.add_child(panel)
	_sheet = PopSheet.make(panel)
	add_child(_sheet)
	move_child(_sheet, 0)
	_highlight.overhang = style.highlight_shift
	_highlight.reach = style.highlight_shift
	panel.add_child(_highlight)
	var columns := HBoxContainer.new()
	columns.name = "Columns"
	columns.add_theme_constant_override("separation", style.options_column_gap)
	panel.add_child(columns)
	vbox.reparent(columns, false)
	var table := ControlsTable.new()
	table.name = "Controls"
	columns.add_child(table)
	for heading: String in ["DisplayHeading", "SoundHeading", "ComfortHeading"]:
		(vbox.get_node(heading) as Label).add_theme_font_size_override("font_size", style.section_heading_size)
	(vbox.get_node("Title") as Label).add_theme_font_size_override("font_size", style.options_title_size)
	var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_fullscreen.set_pressed_no_signal(is_full)
	var current := DisplayServer.window_get_size()
	var options := Content.registry.options()
	if options != null:
		for size in options.window_sizes:
			_sizes.add_item("%d x %d" % [size.x, size.y])
			_sizes.set_item_metadata(_sizes.item_count - 1, size)
			if size == current:
				_sizes.select(_sizes.item_count - 1)
		if _sizes.item_count > 0 and not current in options.window_sizes:
			_sizes.add_item("%d x %d" % [current.x, current.y])  # the list must show the size in use
			_sizes.set_item_metadata(_sizes.item_count - 1, current)
			_sizes.select(_sizes.item_count - 1)
	_sizes.disabled = is_full or _sizes.item_count == 0
	_hub = AudioHub.get_hub(get_tree())
	_hub.play_music(&"menu_loop")  # same key again does nothing
	_hub.play_sfx(&"ui_open")
	_add_slider("Master volume", _hub.master_volume, func(v: float) -> void: _hub.master_volume = v)
	_add_slider("Music", _hub.music_volume, func(v: float) -> void: _hub.music_volume = v)
	_add_slider("Effects", _hub.sfx_volume, func(v: float) -> void: _hub.sfx_volume = v)
	_flashes.set_pressed_no_signal(SaveStore.flashes_on())
	_flashes.toggled.connect(SaveStore.save_flashes)
	_sharp.set_pressed_no_signal(SaveStore.sharp_picture_on())
	_sharp.toggled.connect(_on_sharp_toggled)
	_add_subtitle_check()
	_fullscreen.toggled.connect(_on_fullscreen_toggled)
	_sizes.item_selected.connect(_on_size_selected)
	_close.pressed.connect(close)
	_reset.pressed.connect(reset_to_defaults)
	_sizes.gui_input.connect(_on_size_keys)
	var order: Array = [_fullscreen, _sizes, _sharp]
	order.append_array(_sliders)
	order.append_array([_subtitles, _flashes, _reset, _close])
	UiNav.keep_focus(order)
	var size_row: Control = _sizes.get_parent()
	_highlight.add_row(_sizes, size_row, [size_row.get_node("SizeLabel"), _sizes])
	for box: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		_sizes.add_theme_stylebox_override(box, StyleBoxEmpty.new())
	_sizes.add_theme_constant_override("modulate_arrow", 1)
	for button: Button in [_fullscreen, _sharp, _subtitles, _flashes, _reset, _close]:
		for box: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			button.add_theme_stylebox_override(box, StyleBoxEmpty.new())  # no margin: in line with the other rows
		_highlight.add_row(button, button, [button])
	for control: Control in order:
		UiFx.focus_on_hover(control)  # one mark for mouse and keys
		var row: Control = size_row if control == _sizes else control
		if control is Button:
			(control as Button).add_theme_font_size_override("font_size", style.row_text_size)
			row.custom_minimum_size.y = style.options_row_height
	(size_row.get_node("SizeLabel") as Label).add_theme_font_size_override("font_size", style.row_text_size)
	_close.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_hub.play_sfx(&"ui_back")  # the Close button makes this sound by itself
		close()


## A volume row: name, slider, number. The row goes above the subtitles switch.
func _add_slider(title: String, value: float, setter: Callable) -> void:
	var style := UiStyle.get_style()
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = style.options_row_height
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", style.row_text_size)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = style.slider_step
	slider.value = value
	slider.custom_minimum_size.x = style.slider_width
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var number := Label.new()
	number.text = percent(value)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.custom_minimum_size.x = style.slider_value_width
	number.add_theme_font_size_override("font_size", style.row_text_size)
	slider.value_changed.connect(func(v: float) -> void:
		number.text = percent(v)
		setter.call(v)
		_hub.apply_volumes()
		if not _quiet:
			_hub.play_sfx(&"ui_tick"))
	slider.focus_entered.connect(_darken_slider.bind(slider, true))  # gold on the gold bar can't be seen
	slider.focus_exited.connect(_darken_slider.bind(slider, false))
	_highlight.add_row(slider, row, [label, number])
	row.add_child(label)
	row.add_child(slider)
	row.add_child(number)
	_sliders.append(slider)
	var box := _close.get_parent()
	box.add_child(row)
	box.move_child(row, box.get_node("ComfortHeading").get_index())


func _darken_slider(slider: HSlider, on: bool) -> void:
	for part: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		slider.remove_theme_stylebox_override(part)
		if on:
			var dark := slider.get_theme_stylebox(part).duplicate() as StyleBoxFlat
			dark.bg_color = Color(UiStyle.get_style().highlight_text, UiStyle.get_style().highlight_rest if part == "slider" else 1.0)
			slider.add_theme_stylebox_override(part, dark)


static func percent(value: float) -> String:
	return "%d %%" % roundi(value * 100.0)  # tune-ok


func _add_subtitle_check() -> void:
	_subtitles = CheckBox.new()
	_subtitles.name = "SubtitlesCheck"
	_subtitles.set_meta("no_fx", true)
	_subtitles.text = "Subtitles"
	_subtitles.set_pressed_no_signal(SaveStore.subtitles_on())
	_subtitles.toggled.connect(SaveStore.save_subtitles)
	var box := _flashes.get_parent()
	box.add_child(_subtitles)
	box.move_child(_subtitles, box.get_node("ComfortHeading").get_index())


## Back to how a fresh game starts: windowed at the biggest size that fits, the volumes of
## content/options/options.tres, sharper picture, subtitles and flashes on.
func reset_to_defaults() -> void:
	_fullscreen.button_pressed = false
	WindowFit.set_custom(false)
	WindowFit.apply(WindowFit.FILL_REQUEST)
	var options := Content.registry.options()
	if options != null:
		var volumes: Array[float] = [options.default_master_volume, options.default_music_volume, options.default_sfx_volume]
		_quiet = true
		for i in _sliders.size():
			_sliders[i].value = volumes[i]
		_quiet = false
	_sharp.button_pressed = true
	_subtitles.button_pressed = true
	_flashes.button_pressed = true


func _on_size_keys(event: InputEvent) -> void:
	var step := int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
	if step == 0 or _sizes.disabled:
		return
	_sizes.accept_event()
	var index := posmod(_sizes.selected + step, _sizes.item_count)
	_sizes.select(index)
	_on_size_selected(index)


func close() -> void:
	SaveStore.save_audio(_hub.master_volume, _hub.music_volume, _hub.sfx_volume)
	if not Engine.is_embedded_in_editor():  # there the editor sets the size: not the owner's choice
		var w := WindowFit.current_fitted_width()
		SaveStore.save_settings(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN, Vector2i(w, int(round(w * 9.0 / 16.0))))
	_sheet.leave(get_parent())
	closed.emit()
	queue_free()


func _on_fullscreen_toggled(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	_sizes.disabled = on or _sizes.item_count == 0


func _on_sharp_toggled(on: bool) -> void:
	SaveStore.save_sharp_picture(on)
	WindowFit.apply_sharp(get_tree().root)


func _on_size_selected(index: int) -> void:
	var size: Vector2i = _sizes.get_item_metadata(index)
	WindowFit.apply(size.x)
	if not Engine.is_embedded_in_editor():
		WindowFit.set_custom(true)

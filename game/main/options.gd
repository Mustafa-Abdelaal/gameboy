extends Control
## Options overlay (main menu and pause menu): fullscreen, window size, controls.
## Changes apply at once. Closing frees it.
## Settings are written to the save file (SaveStore) when it closes.

signal closed

@onready var _fullscreen: CheckBox = %FullscreenCheck
@onready var _flashes: CheckBox = %FlashesCheck
@onready var _sizes: OptionButton = %SizeOption
@onready var _close: Button = %CloseButton
var _hub: AudioHub


func _ready() -> void:
	UiTheme.apply(self)
	var vbox: Control = $Center/VBox
	var panel := PanelContainer.new()  # the options sit on a dark bordered panel
	panel.name = "Panel"
	$Center.add_child(panel)
	vbox.reparent(panel, false)
	$Center/Panel/VBox/Title.theme_type_variation = &"TitleLabel"
	UiFx.pop_in(panel)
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
	_sizes.disabled = is_full or _sizes.item_count == 0
	_hub = AudioHub.get_hub(get_tree())
	_hub.play_music(&"menu_loop")  # same key again does nothing
	_add_slider("Master volume", _hub.master_volume, func(v: float) -> void: _hub.master_volume = v)
	_add_slider("Music", _hub.music_volume, func(v: float) -> void: _hub.music_volume = v)
	_add_slider("Effects", _hub.sfx_volume, func(v: float) -> void: _hub.sfx_volume = v)
	_flashes.set_pressed_no_signal(SaveStore.flashes_on())
	_flashes.toggled.connect(SaveStore.save_flashes)
	_add_subtitle_check()
	_fullscreen.toggled.connect(_on_fullscreen_toggled)
	_sizes.item_selected.connect(_on_size_selected)
	_close.pressed.connect(close)
	_close.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _add_slider(title: String, value: float, setter: Callable) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 26)  # tune-ok
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05  # tune-ok
	slider.value = value
	slider.custom_minimum_size = Vector2(300, 0)  # tune-ok
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(v: float) -> void:
		setter.call(v)
		_hub.apply_volumes())
	row.add_child(label)
	row.add_child(slider)
	var box := _close.get_parent()
	box.add_child(row)
	box.move_child(row, _close.get_index())


func _add_subtitle_check() -> void:
	var check := CheckBox.new()
	check.name = "SubtitlesCheck"
	check.text = "Subtitles"
	check.add_theme_font_size_override("font_size", 26)  # tune-ok
	check.set_pressed_no_signal(SaveStore.subtitles_on())
	check.toggled.connect(SaveStore.save_subtitles)
	_flashes.add_sibling(check)


func close() -> void:
	SaveStore.save_audio(_hub.master_volume, _hub.music_volume, _hub.sfx_volume)
	var w := WindowFit.current_fitted_width()
	SaveStore.save_settings(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN, Vector2i(w, int(round(w * 9.0 / 16.0))))
	closed.emit()
	queue_free()


func _on_fullscreen_toggled(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	_sizes.disabled = on or _sizes.item_count == 0


func _on_size_selected(index: int) -> void:
	var size: Vector2i = _sizes.get_item_metadata(index)
	WindowFit.apply(size.x)
	WindowFit.set_custom(true)

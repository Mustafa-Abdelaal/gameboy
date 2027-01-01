extends Control
## Options overlay (main menu and pause menu): display, sound, comfort, and the list of controls.
## Changes apply at once. Closing frees it.
## Settings are written to the save file (SaveStore) when it closes.
## It opens on the same leaning band as a question (PopSheet), and one gold bar travels over its rows.
## One subject at a time, in tabs (Q and E, LB and RB, or a click). It opens on the tab used last, with its
## first setting chosen. Sizes, times and words: content/options/options.tres.

signal closed

@onready var _fullscreen: CheckBox = %FullscreenCheck
@onready var _flashes: CheckBox = %FlashesCheck
@onready var _sharp: CheckBox = %SharpCheck
@onready var _sizes: OptionButton = %SizeOption
@onready var _close: Button = %CloseButton
@onready var _reset: Button = %ResetButton
@onready var _tabs: HBoxContainer = %Tabs
@onready var _pages: Control = %Pages
@onready var _explain: Label = %Explain

const TAB_GLYPHS: PackedStringArray = ["picture", "sound", "comfort", "pad"]
const ARROW := '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" fill="none" stroke="#fff" stroke-width="3"><path d="M2 8 L12 18 L22 8"/></svg>'
const ARROW_BOX := 24.0  # the arrow's own size
const FULL_SCREEN_SUFFIX := "FullScreen"  # added to a setting's name: its explaining line while full screen is on

## The tab the screen was left on, for as long as the game runs.
static var last_tab := 0

var _hub: AudioHub
var _subtitles: CheckBox
## Master, music, effects.
var _sliders: Array[HSlider] = []
var _sheet: PopSheet
var _highlight := UiHighlight.new()
var _quiet := false  # a reset moves the sliders without a tick for each
var _config: OptionsConfig
var _tab := 0
var _tab_buttons: Array[Button] = []
var _settings: Array[Array] = [[], [], [], []]  # per tab: what takes the focus, top to bottom
var _line := ColorRect.new()
var _line_from := Rect2()
var _line_travel := 1.0
var _change: Tween


func _ready() -> void:
	var style := UiStyle.get_style()
	_config = Content.registry.options()
	# The switches carry "no_fx" in the scene file: the pause menu dresses new buttons before this runs.
	UiTheme.apply(self, false)  # no fade: the band opens instead
	var panel: MarginContainer = $Center/Panel
	for side: String in ["left", "right", "top", "bottom"]:
		panel.add_theme_constant_override("margin_" + side, int(style.dialog_padding))
	_sheet = PopSheet.make(panel)
	add_child(_sheet)
	move_child(_sheet, 0)
	_highlight.overhang = 0.0  # the bar is exactly the row, and the words stay on their line
	_highlight.shift = 0.0
	panel.add_child(_highlight)
	panel.move_child(_highlight, 0)
	panel.get_node("VBox").add_theme_constant_override("separation", _config.block_gap)
	(panel.get_node("VBox/Title") as Label).add_theme_font_size_override("font_size", _config.title_size)
	var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_fullscreen.set_pressed_no_signal(is_full)
	var current := DisplayServer.window_get_size()
	for size in _config.window_sizes:
		_add_size(size)
		if size == current:
			_sizes.select(_sizes.item_count - 1)
	if _sizes.item_count > 0 and not current in _config.window_sizes:
		_add_size(current)  # the list must show the size in use
		_sizes.select(_sizes.item_count - 1)
	_sizes.disabled = is_full or _sizes.item_count == 0
	_hub = AudioHub.get_hub(get_tree())
	_hub.play_music(&"menu_loop")  # same key again does nothing
	_hub.play_sfx(&"ui_open")
	_add_slider("MasterSlider", "Master volume", _hub.master_volume, func(v: float) -> void: _hub.master_volume = v)
	_add_slider("MusicSlider", "Music", _hub.music_volume, func(v: float) -> void: _hub.music_volume = v)
	_add_slider("EffectsSlider", "Effects", _hub.sfx_volume, func(v: float) -> void: _hub.sfx_volume = v)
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
	_settings[0] = [_fullscreen, _sizes, _sharp]
	_settings[1] = Array(_sliders)
	_settings[2] = [_subtitles, _flashes]
	_build_rows()
	_build_controls()
	_build_tabs()
	_explain.add_theme_font_size_override("font_size", _config.explain_size)
	_explain.custom_minimum_size.y = style.options_row_height
	var hints := KeyHints.new()
	hints.keyboard_text = "Q  E  tabs      Space  choose      Esc  close"
	hints.gamepad_text = "LB  RB  tabs      A  choose      B  close"
	hints.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.get_node("VBox").add_child(hints)
	var room := Vector2(_config.row_width, 0.0)
	for page: Control in _pages.get_children():
		room = room.max(page.get_combined_minimum_size())
	_pages.custom_minimum_size = room
	_tab = clampi(last_tab, 0, _settings.size() - 1)
	for i in _pages.get_child_count():
		(_pages.get_child(i) as Control).visible = i == _tab
	_mark_tab()
	_wire_focus()
	_first().grab_focus()


func _add_size(size: Vector2i) -> void:
	_sizes.add_item("%d x %d" % [size.x, size.y])
	_sizes.set_item_metadata(_sizes.item_count - 1, size)


## Every row the same: its width and height, its name's size and place, where its value ends, a thin line
## under it, the gold bar on the chosen one.
func _build_rows() -> void:
	for i in _settings.size():
		if _settings[i].is_empty():
			continue
		var page: VBoxContainer = _pages.get_child(i)
		page.add_theme_constant_override("separation", _config.row_gap)
		page.set_anchors_preset(Control.PRESET_CENTER_TOP)
		page.offset_left = -_config.row_width / 2.0  # tune-ok
		page.offset_right = _config.row_width / 2.0  # tune-ok
	var size_row: Control = _sizes.get_parent()
	var size_name: Label = size_row.get_node("SizeLabel")
	_dress_words(size_name, _config.row_inset, 0.0)
	_set_boxes(_sizes, 0.0, _config.row_inset)
	var arrow := Image.new()
	arrow.load_svg_from_string(ARROW, _config.arrow_size / ARROW_BOX)
	_sizes.add_theme_icon_override("arrow", ImageTexture.create_from_image(arrow))
	_sizes.add_theme_constant_override("arrow_margin", int(_config.row_inset))
	_sizes.add_theme_constant_override("h_separation", _config.value_gap)
	_sizes.add_theme_constant_override("modulate_arrow", 1)
	_sizes.add_theme_font_size_override("font_size", _config.name_size)
	_highlight.add_row(_sizes, size_row, [size_name, _sizes])
	size_row.custom_minimum_size.y = _config.row_height
	MenuGlyph.line_under(size_row)
	var none := PlaceholderTexture2D.new()  # the switch at the row's right end stands for the box
	none.size = Vector2.ZERO
	for button: CheckBox in [_fullscreen, _sharp, _subtitles, _flashes]:
		_set_boxes(button, _config.row_inset, _config.row_inset)
		for icon: String in ["checked", "unchecked", "checked_disabled", "unchecked_disabled"]:
			button.add_theme_icon_override(icon, none)
			button.add_theme_icon_override("radio_" + icon, none)  # never shown, but room is kept for them too
		button.add_theme_constant_override("h_separation", 0)  # no room kept for the box that isn't there
		button.add_theme_font_size_override("font_size", _config.name_size)
		button.custom_minimum_size.y = _config.row_height
		button.add_child(Switch.new(button, _config))
		_highlight.add_row(button, button, [button])
		MenuGlyph.line_under(button)
	for entry: Array in [[_reset, "again"], [_close, "close"]]:
		var button: Button = entry[0]
		_set_boxes(button, 0.0, 0.0)
		button.add_theme_font_size_override("font_size", _config.button_text_size)
		MenuGlyph.dress(button, entry[1], _config.icon_size)
		# The same room left and right of picture and word together, so they stay side by side in the middle.
		var side := maxf(_config.answer_width - button.get_combined_minimum_size().x, 0.0) / 2.0  # tune-ok
		_set_boxes(button, side, side)
		button.custom_minimum_size = Vector2(_config.answer_width, _config.button_height)
		_highlight.add_row(button, button, [button])
	(_reset.get_parent() as HBoxContainer).add_theme_constant_override("separation", _config.answer_gap)
	var all: Array = [_reset, _close]
	for list in _settings:
		all.append_array(list)
	for control: Control in all:
		UiFx.focus_on_hover(control)  # one mark for mouse and keys
		control.focus_entered.connect(_show_explain.bind(control))
	_sizes.mouse_entered.connect(func() -> void:  # a greyed row takes no highlight from the mouse
		if _sizes.disabled:
			_show_explain(_sizes))


## The line about `control`. The size picker in full screen says why it is greyed out.
func _show_explain(control: Control) -> void:
	var key := String(control.name)
	if control == _sizes and _fullscreen.button_pressed:
		key += FULL_SCREEN_SUFFIX
	_explain.text = _config.explain.get(key, "")


## No frame in any state, only this much room beside the words.
func _set_boxes(button: Button, left: float, right: float) -> void:
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = left
	empty.content_margin_right = right
	for box: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(box, empty)


## A row's name or number. In battle a label would get the battle display's black outline, which smears
## the dark words on the gold bar.
func _dress_words(label: Label, left: float, right: float) -> void:
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = left
	empty.content_margin_right = right
	label.add_theme_stylebox_override("normal", empty)
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_font_size_override("font_size", _config.name_size)


## Menus and Battle side by side, each column as wide as its longest words, so no line breaks in two.
func _build_controls() -> void:
	var table := ControlsTable.new()
	table.name = "Table"
	table.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pages.get_node("Controls").add_child(table)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", _config.controls_half_gap)
	var half: VBoxContainer
	for part in table.get_children():
		if part is Label:  # a heading starts the next half
			half = VBoxContainer.new()
			halves.add_child(half)
		part.reparent(half, false)
		if part is GridContainer:
			part.add_theme_constant_override("h_separation", _config.controls_column_gap)
			part.add_theme_constant_override("v_separation", _config.controls_row_gap)
			for cell: Label in part.get_children():
				cell.autowrap_mode = TextServer.AUTOWRAP_OFF
				cell.custom_minimum_size.x = 0.0
				cell.add_theme_font_size_override("font_size", _config.controls_text_size)
	table.add_child(halves)


func _build_tabs() -> void:
	_tabs.add_theme_constant_override("separation", _config.tab_gap)
	for i in _config.tab_names.size():
		var tab := Button.new()
		tab.name = "Tab%d" % i
		tab.text = _config.tab_names[i]
		tab.focus_mode = Control.FOCUS_NONE  # Q and E, LB and RB, or a click
		tab.set_meta("no_fx", true)
		for box: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			tab.add_theme_stylebox_override(box, StyleBoxEmpty.new())
		tab.add_theme_font_size_override("font_size", _config.tab_size)
		tab.icon = MenuGlyph.texture(TAB_GLYPHS[i], _config.icon_size)
		tab.add_theme_constant_override("h_separation", _config.icon_size / 2)  # tune-ok
		tab.custom_minimum_size.y = _config.button_height
		tab.pressed.connect(func() -> void: show_tab(i, signi(i - _tab)))
		_tabs.add_child(tab)
		_tab_buttons.append(tab)
	_line.color = UiStyle.get_style().accent
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.top_level = true
	add_child(_line)


## Gold for the chosen tab; the line under it sets off from where it is.
func _mark_tab() -> void:
	var style := UiStyle.get_style()
	for i in _tab_buttons.size():
		var color := style.accent if i == _tab else style.text_dim
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color",
				"icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color"]:
			_tab_buttons[i].add_theme_color_override(state, color)
	_line_from = Rect2(_line.position, _line.size)
	_line_travel = 0.0 if _line.size.x > 0.0 else 1.0


func _process(delta: float) -> void:
	if _tab_buttons.is_empty():
		return
	var tab := _tab_buttons[_tab].get_global_rect()
	var target := Rect2(tab.position.x, tab.end.y - _config.tab_line_height, tab.size.x, _config.tab_line_height)
	_line_travel = minf(_line_travel + delta / _config.tab_line_time, 1.0)
	_line.position = _line_from.position.lerp(target.position, _line_travel)
	_line.size = _line_from.size.lerp(target.size, _line_travel)
	_line.modulate.a = ($Center/Panel as Control).modulate.a


## Another tab, `direction` -1 or 1: the old rows go out, the new ones slide in that way.
func show_tab(index: int, direction: int) -> void:
	if index == _tab:
		return
	var old: Control = _pages.get_child(_tab)
	_tab = index
	last_tab = index
	var new: Control = _pages.get_child(_tab)
	if _change != null:
		_change.kill()
	for page: Control in _pages.get_children():
		page.visible = page == old or page == new
		page.modulate.a = 1.0 if page == old else 0.0
		page.offset_transform_enabled = true
		page.offset_transform_visual_only = true
		page.offset_transform_position = Vector2.ZERO
	new.offset_transform_position.x = _config.tab_slide * direction
	_change = create_tween()
	_change.tween_property(old, "modulate:a", 0.0, _config.tab_out_time)
	_change.tween_callback(old.hide)
	_change.tween_property(new, "modulate:a", 1.0, _config.tab_in_time)
	_change.parallel().tween_property(new, "offset_transform_position:x", 0.0, _config.tab_in_time) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_mark_tab()
	_wire_focus()
	_first().grab_focus()


## The tab's first setting; on the list of controls, which has none, Close.
func _first() -> Control:
	return _settings[_tab][0] if not _settings[_tab].is_empty() else _close


## Up and down go round the tab's settings and the two buttons below them, which are side by side.
func _wire_focus() -> void:
	var list: Array = _settings[_tab]
	var order: Array = list + [_reset, _close]
	UiNav.keep_focus(order)
	_reset.focus_neighbor_left = _reset.get_path_to(_close)
	_reset.focus_neighbor_right = _reset.get_path_to(_close)
	_close.focus_neighbor_left = _close.get_path_to(_reset)
	_close.focus_neighbor_right = _close.get_path_to(_reset)
	if not list.is_empty():
		_reset.focus_neighbor_bottom = _reset.get_path_to(list[0])
		_close.focus_neighbor_top = _close.get_path_to(list.back())


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	var step := 0
	if key != null and key.pressed and not key.echo:
		step = int(key.keycode == KEY_E) - int(key.keycode == KEY_Q)
	elif pad != null and pad.pressed:
		step = int(pad.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(pad.button_index == JOY_BUTTON_LEFT_SHOULDER)
	if step != 0:
		get_viewport().set_input_as_handled()
		_hub.play_sfx(&"ui_tick")
		show_tab(posmod(_tab + step, _settings.size()), step)
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_pause"):
		get_viewport().set_input_as_handled()
		_hub.play_sfx(&"ui_back")  # the Close button makes this sound by itself
		close()


## A volume row: name, slider, number.
func _add_slider(id: String, title: String, value: float, setter: Callable) -> void:
	var style := UiStyle.get_style()
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = _config.row_height
	row.add_theme_constant_override("separation", _config.value_gap)
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dress_words(label, _config.row_inset, 0.0)
	var slider := HSlider.new()
	slider.name = id
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = style.slider_step
	slider.value = value
	slider.custom_minimum_size.x = _config.slider_width
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var number := Label.new()
	number.text = percent(value)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dress_words(number, 0.0, _config.row_inset)
	number.custom_minimum_size.x = _config.number_width + _config.row_inset
	slider.value_changed.connect(func(v: float) -> void:
		number.text = percent(v)
		setter.call(v)
		_hub.apply_volumes()
		_save_volumes()
		if not _quiet:
			_hub.play_sfx(&"ui_tick"))
	slider.focus_entered.connect(_darken_slider.bind(slider, true))  # gold on the gold bar can't be seen
	slider.focus_exited.connect(_darken_slider.bind(slider, false))
	_highlight.add_row(slider, row, [label, number])
	row.add_child(label)
	row.add_child(slider)
	row.add_child(number)
	_sliders.append(slider)
	MenuGlyph.line_under(row)
	_pages.get_node("Sound").add_child(row)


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
	box.move_child(_subtitles, 0)


## Back to how a fresh game starts: windowed at the biggest size that fits, the volumes of
## content/options/options.tres, sharper picture, subtitles and flashes on.
func reset_to_defaults() -> void:
	_fullscreen.button_pressed = false
	WindowFit.set_custom(false)
	WindowFit.apply(WindowFit.FILL_REQUEST)
	_save_window(false, WindowFit.current_fitted_width())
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


## Each change is written as it is made, so closing the game's window loses nothing.
func _save_volumes() -> void:
	SaveStore.save_audio(_hub.master_volume, _hub.music_volume, _hub.sfx_volume)


func _save_window(fullscreen: bool, width: int) -> void:
	if not Engine.is_embedded_in_editor():  # there the editor sets the size: not the owner's choice
		SaveStore.save_settings(fullscreen, Vector2i(width, int(round(width * 9.0 / 16.0))))


func close() -> void:
	_save_volumes()
	_save_window(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN, WindowFit.current_fitted_width())
	_sheet.leave(get_parent())
	closed.emit()
	queue_free()


func _on_fullscreen_toggled(on: bool) -> void:
	var saved: int = SaveStore.load_settings()["window_width"]
	# Going full screen keeps the window's width of before; coming back keeps the one saved then.
	_save_window(on, saved if not on and saved > 0 else WindowFit.current_fitted_width())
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
	_save_window(false, size.x)


## The switch at the right end of an on/off row; its knob slides over when the row is pressed.
class Switch extends Control:
	var _box: CheckBox
	var _config: OptionsConfig
	var _at := 0.0  # 0 = off, 1 = on

	func _init(box: CheckBox, config: OptionsConfig) -> void:
		_box = box
		_config = config
		_at = 1.0 if box.button_pressed else 0.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		offset_right = -config.row_inset
		offset_left = offset_right - config.switch_size.x
		offset_top = -config.switch_size.y / 2.0  # tune-ok
		offset_bottom = config.switch_size.y / 2.0  # tune-ok

	func _process(delta: float) -> void:
		_at = move_toward(_at, 1.0 if _box.button_pressed else 0.0, delta / _config.switch_time)
		queue_redraw()

	func _draw() -> void:
		var style := UiStyle.get_style()
		var chosen := _box.has_focus()  # on the gold bar it is drawn dark
		var on := style.highlight_text if chosen else style.accent
		var off := Color(style.highlight_text if chosen else style.text_dim, 0.4)  # tune-ok
		var track := StyleBoxFlat.new()
		track.bg_color = off.lerp(on, _at)
		track.set_corner_radius_all(int(size.y / 2.0))  # tune-ok
		draw_style_box(track, Rect2(Vector2.ZERO, size))
		var radius := size.y / 2.0 - _config.switch_inset  # tune-ok
		var from := size.y / 2.0  # tune-ok
		draw_circle(Vector2(lerpf(from, size.x - from, _at), from), radius,
				style.accent if chosen else style.text_main, true, -1.0, true)

class_name LookPicker
extends Control
## The looks panel (docs/plans/ui-menus.md): the hero's looks as a list beside a large live model that
## changes as the highlight moves. Space, A or a click wears a look and saves it (HeroLooks); Escape or
## B closes and leaves the old one on. On team select it takes the info panel's place and uses the
## screen's model; elsewhere it brings its own.

signal closed

var hero: CharacterData

var _config := TeamSelectConfig.get_config()
var _view: HeroView
var _own_view := false
var _over: Control  # the panel it stands in for
var _dim: Array[Control] = []
var _hide: Array[Control] = []
var _was_dim := {}  # control -> its modulate
var _was_shown := {}  # control -> visible
var _panel := PanelContainer.new()
var _rows: Array[Row] = []
var _current := 0
var _came_from: Control
var _hub: AudioHub
var _quiet := true


## Adds a picker for `who` on top of `screen` and returns it. `view` is the screen's model and `over`
## the panel the list covers; `dim` is greyed and `hide` hidden while it is open.
static func open(screen: Control, who: CharacterData, view: HeroView = null, over: Control = null,
		dim: Array[Control] = [], hide: Array[Control] = []) -> LookPicker:
	var picker := LookPicker.new()
	picker.hero = who
	picker._view = view
	picker._over = over
	picker._dim = dim
	picker._hide = hide
	screen.add_child(picker)
	return picker


## A screen's line of key hints for `hero`: the looks key is left out when there is nothing to choose.
static func hints_for(hero: CharacterData, text: String) -> String:
	if HeroLooks.has_choice(hero):
		return text
	return text.replace("F  looks      ", "").replace("Y  looks      ", "")


## A look's name without the hero's: "Mash (Gauntlets)" is "Gauntlets".
static func look_title(who: CharacterData, skin: SkinData) -> String:
	var prefix := "%s (" % who.display_name
	if skin.display_name.begins_with(prefix) and skin.display_name.ends_with(")"):
		return skin.display_name.trim_prefix(prefix).trim_suffix(")")
	return "Default" if skin.display_name == who.display_name else skin.display_name


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.THEME.duplicate()
	theme.default_font = _config.font
	_hub = AudioHub.get_hub(get_tree())
	_came_from = get_viewport().gui_get_focus_owner()
	if _view == null:
		_build_own_view()
	for control in _dim:
		_was_dim[control] = control.modulate
		control.modulate = control.modulate.darkened(_config.look_dim)
	for control: Control in _hide + ([_over] if _over != null else []):
		_was_shown[control] = control.visible
		control.visible = false
	_build_panel()
	var worn := HeroLooks.chosen(hero)
	_current = maxi(hero.skins.find(worn), 0)
	_rows[_current].grab_focus()
	_preview(_current)
	UiFx.enter([_panel], Vector2(UiStyle.get_style().enter_slide, 0.0))
	_sfx(&"ui_open")
	_quiet = false


## The look being tried on.
func current_look() -> SkinData:
	return hero.skins[_current]


func rows() -> Array[Row]:
	return _rows


func view() -> HeroView:
	return _view


## Puts on the highlighted look, saves it and closes.
func wear() -> void:
	HeroLooks.choose(hero, current_look())
	_sfx(&"ui_click")
	_finish()


## Closes; the look worn before stays.
func cancel() -> void:
	_sfx(&"ui_back")
	_finish()


func close() -> void:
	_finish()


func _finish() -> void:
	if is_queued_for_deletion():
		return
	for control: Control in _was_dim:
		control.modulate = _was_dim[control]
	for control: Control in _was_shown:
		control.visible = _was_shown[control]
	_view.show_hero(hero)  # back to the worn look
	if is_instance_valid(_came_from) and _came_from.is_inside_tree():
		_came_from.grab_focus()
	queue_free()
	closed.emit()


## No screen lent its model: a solid backdrop with one of our own left of the list.
func _build_own_view() -> void:
	var back := ColorRect.new()
	back.color = UiStyle.get_style().bg_top
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	_view = HeroView.new()
	_own_view = true
	add_child(_view)
	_view.anchor_left = 0.5  # tune-ok
	_view.anchor_right = 0.5  # tune-ok
	_view.anchor_bottom = 1.0
	_view.offset_left = -_config.view_size.x
	_view.offset_right = 0.0
	_view.offset_top = _config.look_margin
	_view.offset_bottom = -_config.look_margin


func _build_panel() -> void:
	add_child(_panel)
	if _over != null:
		for side: String in ["anchor_left", "anchor_top", "anchor_right", "anchor_bottom",
				"offset_left", "offset_top", "offset_right", "offset_bottom"]:
			_panel.set(side, _over.get(side))
	else:
		_panel.anchor_left = 0.5  # tune-ok
		_panel.anchor_right = 0.5  # tune-ok
		_panel.anchor_bottom = 1.0
		_panel.offset_left = _config.padding
		_panel.offset_right = _config.padding + _config.info_width
		_panel.offset_top = _config.look_margin
		_panel.offset_bottom = -_config.look_margin
	var look := _config.panel_box(UiStyle.get_style().accent, 0)
	look.border_width_left = _config.info_edge_width
	_panel.add_theme_stylebox_override("panel", look)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", _config.padding)
	_panel.add_child(box)
	_label(box, "LOOKS  %s" % hero.display_name, _config.heading_font_size).theme_type_variation = &"TitleLabel"
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	var room := MarginContainer.new()  # the leaning corners of the gold bar must not be cut off
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		room.add_theme_constant_override(side, _config.padding)
	scroll.add_child(room)
	var highlight := UiHighlight.new()
	highlight.overhang = 0.0
	highlight.shift = 0.0
	highlight.tail = false
	room.add_child(highlight)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", _config.row_gap)
	room.add_child(list)
	var worn := HeroLooks.chosen(hero)
	for i in hero.skins.size():
		var row := Row.new(hero, hero.skins[i], hero.skins[i] == worn)
		list.add_child(row)
		_rows.append(row)
		highlight.add_row(row, row, row.words)
		row.focus_entered.connect(_preview.bind(i))
		row.pressed.connect(func() -> void:
			_preview(i)
			wear())
	_label(box, "Same moves and numbers.", _config.caption_font_size).add_theme_color_override(
			"font_color", UiStyle.get_style().text_dim)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", _config.row_gap)
	box.add_child(buttons)
	_button(buttons, "Wear", wear)
	_button(buttons, "Cancel", cancel)
	var hints := KeyHints.new()
	hints.keyboard_text = "Space  wear      Esc  cancel"
	hints.gamepad_text = "A  wear      B  cancel"
	hints.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hints.add_theme_font_size_override("font_size", _config.caption_font_size)
	hints.add_theme_color_override("font_color", UiStyle.get_style().text_dim)
	box.add_child(hints)


func _label(box: Control, text: String, size_px: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size_px)
	box.add_child(label)
	return label


func _button(box: Control, text: String, what: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"SlantButton"
	button.focus_mode = Control.FOCUS_NONE  # keys and gamepad wear or cancel directly
	button.custom_minimum_size.y = _config.button_height
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", _config.body_font_size)
	button.pressed.connect(what)
	box.add_child(button)


func _preview(at: int) -> void:
	if at != _current and not _quiet:
		_sfx(&"ui_hover")
	_current = at
	_view.show_hero(hero, hero.skins[at])


func _step(by: int) -> void:
	_rows[posmod(_current + by, _rows.size())].grab_focus()


func _sfx(key: StringName) -> void:
	_hub.play_sfx(key)


## A drag anywhere turns the model: the picker lies over it.
func _gui_input(event: InputEvent) -> void:
	var drag := event as InputEventMouseMotion
	if drag != null and drag.button_mask & MOUSE_BUTTON_MASK_LEFT and _view.stage() != null:
		_view.stage().turn_by(drag.relative.x * _config.drag_degrees_per_pixel)
		accept_event()


## Before the screen behind sees anything.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var code := KEY_NONE
	if key != null and key.pressed:
		code = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"ui_left") or code == KEY_W or code == KEY_A:
		_step(-1)
	elif event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"ui_right") or code == KEY_S or code == KEY_D:
		_step(1)
	elif event.is_action_pressed(&"ui_accept"):
		wear()
	elif event.is_action_pressed(&"ui_cancel"):
		cancel()
	elif not (event.is_action(&"ui_focus_next") or event.is_action(&"ui_focus_prev") or event.is_action(&"ui_accept")):
		return
	get_viewport().set_input_as_handled()


## One look in the list: its portrait, its name, and "wearing" on the one that is on.
class Row extends Button:
	var skin: SkinData
	var title: String
	var worn := false
	var words: Array[Control] = []  # dark while the gold bar is on the row

	func _init(who: CharacterData, look: SkinData, is_worn: bool) -> void:
		var config := TeamSelectConfig.get_config()
		skin = look
		title = LookPicker.look_title(who, look)
		worn = is_worn
		custom_minimum_size.y = config.look_portrait + config.row_gap * 2
		for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			var box := config.slant_box(config.panel_border, config.panel_border_width)
			box.draw_center = false  # the gold bar travels behind the rows
			add_theme_stylebox_override(state, StyleBoxEmpty.new() if state == "focus" else box)
		set_meta("no_fx", true)
		var line := HBoxContainer.new()
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, config.row_gap)
		line.offset_left = config.padding  # clear of the leaning corner
		line.offset_right = -config.padding
		line.add_theme_constant_override("separation", config.padding)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)
		var picture: Texture2D = look.worn().portrait if look != who.default_skin else who.icon
		if picture == null:
			picture = look.worn().portrait
		var portrait := TextureRect.new()
		portrait.texture = picture
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size = Vector2.ONE * config.look_portrait
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(portrait)
		var named := Label.new()
		named.text = title
		named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		named.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		named.add_theme_font_size_override("font_size", config.body_font_size)
		line.add_child(named)
		var mark := Label.new()
		mark.text = "wearing" if is_worn else ""
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.add_theme_font_size_override("font_size", config.caption_font_size)
		mark.add_theme_color_override("font_color", UiStyle.get_style().accent)
		line.add_child(mark)
		words = [named, mark]
		UiFx.focus_on_hover(self)

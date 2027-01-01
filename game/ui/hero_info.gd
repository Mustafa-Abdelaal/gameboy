class_name HeroInfo
extends PanelContainer
## The short panel about the highlighted hero: name, four stat boxes, one line per move with what
## it costs in words, and a Details panel with the full CharacterPanel text.

signal details_opened
signal details_closed

const CHARACTER_PANEL := preload("res://game/ui/character_panel.tscn")
const STATS: Array = [["HP", &"max_hp"], ["Attack", &"attack"], ["Defense", &"defense"], ["Speed", &"speed"]]
## Slot name, field, and whether an empty slot is shown as locked (the others are simply left out).
const SLOTS: Array = [["Basic", &"basic", true], ["Light", &"light", true], ["Heavy", &"heavy", true],
		["Ultimate", &"ultimate", true], ["Support", &"support_skill", false]]

## The back row, where the computer plays the hero. Short: a second line makes the tallest panels too high.
const BACK_ROW_TEXT := "Played by the computer"
## The same for the Details panel, which scrolls.
const BACK_ROW_DETAILS := "The computer plays it: light and heavy in turn, ultimate by itself"

## Where the Details panel opens (the model view). Empty = over this panel.
var details_host: Control

var _config := TeamSelectConfig.get_config()
var _hero: CharacterData
var _rows: Array[PackedStringArray] = []
var _details: Details
var _name := Label.new()
var _class := HFlowContainer.new()
var _class_line := ""
var _tags := HFlowContainer.new()
var _stat_values: Array[Label] = []
var _moves := VBoxContainer.new()
var _details_button := Button.new()


func _init() -> void:
	custom_minimum_size.x = _config.info_width
	theme = Theme.new()
	theme.default_font = _config.font
	add_theme_stylebox_override("panel", _panel_look(UiStyle.get_style().text_dim))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", _config.padding)
	add_child(box)
	_name.add_theme_font_size_override("font_size", _config.heading_font_size)
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(_name)
	_class.add_theme_constant_override("h_separation", _config.padding)
	box.add_child(_class)
	box.add_child(_tags)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", _config.row_gap)
	box.add_child(stats)
	for stat: Array in STATS:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _config.slant_box(_config.panel_border, _config.panel_border_width))
		card.custom_minimum_size.y = _config.stat_box_height
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var inside := VBoxContainer.new()
		inside.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(inside)
		var caption := Label.new()
		caption.text = stat[0]
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_caption(caption)
		inside.add_child(caption)
		var value := Label.new()
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value.add_theme_font_size_override("font_size", _config.body_font_size)
		inside.add_child(value)
		_stat_values.append(value)
		stats.add_child(card)
	_moves.add_theme_constant_override("separation", _config.row_gap)
	_moves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_moves)
	_tags.add_theme_constant_override("h_separation", _config.padding)
	_details_button.theme_type_variation = &"SlantButton"
	_details_button.text = "Details"
	_details_button.custom_minimum_size.y = _config.button_height
	_details_button.add_theme_font_size_override("font_size", _config.body_font_size)
	_details_button.pressed.connect(open_details)
	box.add_child(_details_button)
	show_hero(null)


## What a move costs or gives, short enough to leave the move's name its line: "-1 point". Support moves have no skill point cost.
static func cost_text(move: MoveData) -> String:
	if move.energy_cost > 0:
		return "%d energy" % move.energy_cost
	var points := absi(move.skill_point_change)
	if points != 0:
		return "%+d point%s" % [move.skill_point_change, "" if points == 1 else "s"]
	if move.kind == MoveData.Kind.SUPPORT:
		return ""
	return "no cost"


static func locked_text(who: CharacterData) -> String:
	return "Locked until %s" % who.heavy.display_name if who.heavy != null else "Locked"


func hero() -> CharacterData:
	return _hero


## The move lines shown, each as [slot, move name or "Locked until ...", cost].
func rows() -> Array[PackedStringArray]:
	return _rows


func details_button() -> Button:
	return _details_button


func details() -> Details:
	return _details


func show_hero(who: CharacterData) -> void:
	_hero = who
	_rows.clear()
	for child in _moves.get_children():
		_moves.remove_child(child)
		child.queue_free()
	_name.text = who.display_name if who != null else ""
	for i in STATS.size():
		_stat_values[i].text = str(who.get(STATS[i][1])) if who != null else ""
	_details_button.disabled = who == null
	if _details != null:
		_details.show_hero(who)
	_show_attributes(who)
	if who == null:
		return
	for slot: Array in SLOTS:
		var move := who.get(slot[1]) as MoveData
		if move != null:
			_add_row(slot[0], move.display_name, cost_text(move))
		elif slot[2]:  # tune-ok
			_add_row(slot[0], locked_text(who), "")
	_add_row("Back row", BACK_ROW_TEXT, "")


## Opens the full text. It keeps the focus until Escape or Tab, then gives it back.
func open_details() -> void:
	if _details != null or _hero == null:
		return
	_details = Details.new()
	(details_host if details_host != null else self as Control).add_child(_details)
	_details.show_hero(_hero)
	_details.closed.connect(func() -> void:
		_details = null
		details_closed.emit())
	details_opened.emit()


## Class and combat type on one line, the tags as small pills. Empty ones take no space.
func _show_attributes(who: CharacterData) -> void:
	for row: Control in [_class, _tags]:
		for child in row.get_children():
			row.remove_child(child)
			child.queue_free()
	var icons := AttributeIcons.get_icons()
	if who != null and not who.elements.is_empty():
		add_theme_stylebox_override("panel", _panel_look(icons.colour_of(who.elements[0])))
	var names := PackedStringArray()
	var ids: Array[StringName] = []
	if who != null:
		ids.assign([who.combat_class, who.combat_type].filter(func(id: StringName) -> bool: return id != &""))
	for id in ids:
		var pair := HBoxContainer.new()  # so a badge never stays behind when its word moves to the next line
		pair.add_theme_constant_override("separation", _config.row_gap)
		pair.add_child(AttributeBadge.make(id, _config.element_side))
		var text := Label.new()
		text.text = icons.name_of(id)
		_style_caption(text)
		pair.add_child(text)
		_class.add_child(pair)
		names.append(text.text)
	_class_line = " · ".join(names)
	_class.visible = not ids.is_empty()
	var tags: Array[StringName] = []
	if who != null:
		tags = who.tags
	var tag_names: Dictionary = Content.registry.balance().tags
	for tag in tags:
		var pill := PanelContainer.new()
		var box := _config.slant_box(_config.panel_border, _config.panel_border_width)
		box.content_margin_top = 0
		box.content_margin_bottom = 0
		pill.add_theme_stylebox_override("panel", box)
		var text := Label.new()
		text.text = tag_names.get(tag, String(tag).capitalize())
		_style_caption(text)
		pill.add_child(text)
		_tags.add_child(pill)
	_tags.visible = not tags.is_empty()


## The panel with a line in the hero's element colour down its left side.
func _panel_look(edge: Color) -> StyleBoxFlat:
	var box := _config.panel_box(edge, 0)
	box.border_width_left = _config.info_edge_width
	return box


## The class and combat type as written ("Shielder · Physical").
func class_line() -> String:
	return _class_line


func _add_row(slot: String, move_name: String, cost: String) -> void:
	_rows.append(PackedStringArray([slot, move_name, cost]))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", _config.row_gap)
	var kind := Label.new()
	kind.text = slot
	kind.custom_minimum_size.x = _config.kind_width
	_style_caption(kind)
	row.add_child(kind)
	var title := Label.new()
	title.text = move_name
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", _config.caption_font_size)
	row.add_child(title)
	var price := Label.new()
	price.text = cost
	_style_caption(price)
	row.add_child(price)
	_moves.add_child(row)


func _style_caption(label: Label) -> void:
	label.add_theme_font_size_override("font_size", _config.caption_font_size)
	label.add_theme_color_override("font_color", UiStyle.get_style().text_dim)


## The full CharacterPanel over its host. Up and down scroll it; Escape or Tab closes it.
class Details extends Control:
	signal closed

	var _config := TeamSelectConfig.get_config()
	var _panel: CharacterPanel = HeroInfo.CHARACTER_PANEL.instantiate()
	var _came_from: Control
	var _hero: CharacterData

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var box := _config.panel_box(UiStyle.get_style().accent, _config.panel_border_width)
		box.bg_color.a = 1.0  # nothing shows through the text
		_panel.add_theme_stylebox_override("panel", box)
		add_child(_panel)
		var back := Button.new()
		back.name = "Back"
		back.text = "< Back"
		back.theme_type_variation = &"SlantButton"
		back.focus_mode = Control.FOCUS_NONE  # keys and gamepad have Escape and B
		back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, _config.padding)
		back.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		back.pressed.connect(close)
		add_child(back)

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_came_from = get_viewport().gui_get_focus_owner()
		grab_focus()
		_panel.show_hero(_hero)

	func show_hero(who: CharacterData) -> void:
		_hero = who
		if is_node_ready():
			_panel.show_hero(who)

	func scroll() -> ScrollContainer:
		return _panel.get_node("Margin/Scroll")

	func scroll_by(steps: int) -> void:
		scroll().scroll_vertical += steps * _config.details_scroll_step

	func close() -> void:
		get_parent().remove_child(self)
		if is_instance_valid(_came_from) and _came_from.is_inside_tree():
			_came_from.grab_focus()
		closed.emit()
		queue_free()

	func _input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_up", true):
			scroll_by(-1)
		elif event.is_action_pressed(&"ui_down", true):
			scroll_by(1)
		elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"ui_focus_next") \
				or event.is_action_pressed(&"ui_focus_prev"):
			get_viewport().set_input_as_handled()
			close()
			return
		elif not (event.is_action(&"ui_left") or event.is_action(&"ui_right") or event.is_action(&"ui_accept")):
			return
		get_viewport().set_input_as_handled()

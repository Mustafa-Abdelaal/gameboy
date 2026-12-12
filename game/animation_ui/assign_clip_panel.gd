class_name AssignClipPanel
extends VBoxContainer
## Right column of the assign screen: the clip browser (search, category/gender/weapon
## filters, the list) and the "Assign to rule" button. It shows AssignModel's clip entries.
##
## Hook for the "needs review" warnings (spec 06 step 6): `_tags_for(entry)` builds the small
## tags text of one list row; the review warning goes there (entry["review"] is already set).

signal clip_clicked(entry: Dictionary)
signal assign_pressed(clip_name: String)

const ALL := "All"

var _entries: Array[Dictionary] = []
var _search := LineEdit.new()
var _category := OptionButton.new()
var _gender := OptionButton.new()
var _weapon := OptionButton.new()
var _list := ItemList.new()
var _assign := Button.new()
var _selected: Dictionary = {}
var _shown: Array[Dictionary] = []
var _has_rule := false


func _init() -> void:
	_search.placeholder_text = "Search clips"
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_t: String) -> void: _refresh())
	add_child(_search)
	var row := HBoxContainer.new()
	for dropdown in [_category, _gender, _weapon]:
		dropdown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dropdown.item_selected.connect(func(_i: int) -> void: _refresh())
		row.add_child(dropdown)
	add_child(row)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(_on_item_selected)
	add_child(_list)
	_assign.text = "Assign to rule"
	_assign.disabled = true
	_assign.pressed.connect(func() -> void: assign_pressed.emit(String(_selected.get("name", ""))))
	add_child(_assign)


func set_entries(entries: Array[Dictionary]) -> void:
	_entries = entries
	_fill(_category, "category")
	_fill(_gender, "gender")
	_fill(_weapon, "weapon")
	_selected = {}
	_refresh()


## Enables the Assign button only when a rule is selected and the clip list has a pick.
func set_rule_selected(has_rule: bool) -> void:
	_assign.disabled = not has_rule or _selected.is_empty()
	_has_rule = has_rule



func _fill(dropdown: OptionButton, field: String) -> void:
	dropdown.clear()
	dropdown.add_item("%s %s" % [ALL, field])
	for value in AssignModel.distinct(_entries, field):
		dropdown.add_item(value)


func _value(dropdown: OptionButton) -> String:
	return "" if dropdown.selected <= 0 else dropdown.get_item_text(dropdown.selected)


func _refresh() -> void:
	_shown = AssignModel.filter_clips(_entries, _search.text, _value(_category), _value(_gender), _value(_weapon))
	_list.clear()
	for entry in _shown:
		_list.add_item("%s%s" % [entry["name"], _tags_for(entry)])
		if not entry["available"]:
			_list.set_item_custom_fg_color(_list.item_count - 1, Color(0.6, 0.6, 0.6))  # tune-ok
			_list.set_item_tooltip(_list.item_count - 1, "not imported yet")


## The small tags after a clip's name, e.g. "  [missing]".
func _tags_for(entry: Dictionary) -> String:
	var tags := "" if entry["available"] else "  [missing]"
	return tags + ("  ⚠ review" if entry.get("review", false) else "")


func _on_item_selected(index: int) -> void:
	_selected = _shown[index]
	_assign.disabled = not _has_rule or not _selected["available"]
	clip_clicked.emit(_selected)

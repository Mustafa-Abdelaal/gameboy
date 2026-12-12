class_name AssignConditionPopup
extends ConfirmationDialog
## The small window for editing one rule's conditions: drop-downs for delivery, hit tier range
## and attacker size, and a move id field. "Any" / empty = no condition of that kind.

signal applied(rule: AnimationRule, conditions: Array[AnimationCondition])

var _rule: AnimationRule
var _delivery := OptionButton.new()
var _tier_min := OptionButton.new()
var _tier_max := OptionButton.new()
var _size := OptionButton.new()
var _move := LineEdit.new()
var _weapon_class := OptionButton.new()
var _weapon_id := LineEdit.new()


func _init() -> void:
	UiTheme.apply(self)
	title = "Conditions"
	ok_button_text = "Apply"
	var grid := GridContainer.new()
	grid.columns = 2
	_add_row(grid, "Delivery", _delivery)
	_add_row(grid, "Hit tier from", _tier_min)
	_add_row(grid, "Hit tier up to", _tier_max)
	_add_row(grid, "Attacker size", _size)
	_move.placeholder_text = "move id (empty = any)"
	_move.custom_minimum_size = Vector2(240, 0)  # tune-ok
	_add_row(grid, "Move id", _move)
	_add_row(grid, "Weapon class", _weapon_class)
	_weapon_id.placeholder_text = "weapon id (empty = any)"
	_weapon_id.custom_minimum_size = Vector2(240, 0)  # tune-ok
	_add_row(grid, "Weapon id", _weapon_id)
	add_child(grid)
	confirmed.connect(_on_confirmed)


func _add_row(grid: GridContainer, text: String, control: Control) -> void:
	var label := Label.new()
	label.text = text
	grid.add_child(label)
	grid.add_child(control)


func open_for(rule: AnimationRule, tier_names: Array[StringName]) -> void:
	_rule = rule
	_fill(_delivery, MoveData.DELIVERY_NAMES)
	_fill(_size, EnemyData.SIZE_CLASSES)
	_fill(_weapon_class, WeaponData.CLASSES)
	_fill(_tier_min, tier_names)
	_fill(_tier_max, tier_names)
	var d := AssignModel.find_condition(rule, AnimationCondition.KIND_DELIVERY)
	_select(_delivery, d.value if d != null else "")
	var s := AssignModel.find_condition(rule, AnimationCondition.KIND_ATTACKER_SIZE)
	_select(_size, s.value if s != null else "")
	var t := AssignModel.find_condition(rule, AnimationCondition.KIND_HIT_TIER)
	_tier_min.selected = (t.min_tier + 1) if t != null else 0
	_tier_max.selected = (t.max_tier + 1) if t != null else 0
	var m := AssignModel.find_condition(rule, AnimationCondition.KIND_MOVE)
	_move.text = m.value if m != null else ""
	var wc := AssignModel.find_condition(rule, AnimationCondition.KIND_WEAPON_CLASS)
	_select(_weapon_class, wc.value if wc != null else "")
	var wi := AssignModel.find_condition(rule, AnimationCondition.KIND_WEAPON)
	_weapon_id.text = wi.value if wi != null else ""
	popup_centered()


func _fill(dropdown: OptionButton, values: Array) -> void:
	dropdown.clear()
	dropdown.add_item("Any")
	for v in values:
		dropdown.add_item(String(v))


func _select(dropdown: OptionButton, value: String) -> void:
	dropdown.selected = 0
	for i in dropdown.item_count:
		if dropdown.get_item_text(i) == value:
			dropdown.selected = i


func _text(dropdown: OptionButton) -> String:
	return "" if dropdown.selected <= 0 else dropdown.get_item_text(dropdown.selected)


func _on_confirmed() -> void:
	applied.emit(_rule, AssignModel.build_conditions(_text(_delivery), _tier_min.selected - 1, _tier_max.selected - 1, _text(_size), _move.text, _text(_weapon_class), _weapon_id.text))

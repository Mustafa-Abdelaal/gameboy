class_name AssignRulesPanel
extends VBoxContainer
## Middle column of the assign screen: the slot list, the rules of the selected slot (clip,
## condition tags, Up / Down / Conditions / Delete) and "Add rule". Edits go through
## AssignModel; this panel only draws and forwards clicks.

signal rule_selected(rule: AnimationRule)
signal changed(message: String)

var model: AssignModel
var tier_names: Array[StringName] = []
var selected_rule: AnimationRule
var _slot: StringName = &"idle"
var _slot_list := ItemList.new()
var _rule_box := VBoxContainer.new()
var _add := Button.new()
var _popup: AssignConditionPopup


func _init() -> void:
	var caption := Label.new()
	caption.text = "Slots"
	add_child(caption)
	_slot_list.custom_minimum_size = Vector2(0, 360)  # tune-ok: look only
	_slot_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slot_list.size_flags_stretch_ratio = 1.5  # tune-ok: look only
	for slot in AnimationRule.SLOTS:
		_slot_list.add_item(String(slot))
		_slot_list.set_item_tooltip(_slot_list.item_count - 1, AnimationRule.SLOTS[slot])
	_slot_list.item_selected.connect(func(i: int) -> void:
		_slot = StringName(_slot_list.get_item_text(i))
		selected_rule = null
		rule_selected.emit(null)
		refresh())
	add_child(_slot_list)
	var rules_caption := Label.new()
	rules_caption.text = "Rules (the first one whose conditions hold wins)"
	add_child(rules_caption)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 160)  # tune-ok: look only
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rule_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rule_box)
	add_child(scroll)
	_add.text = "Add rule"
	_add.pressed.connect(func() -> void:
		selected_rule = model.add_rule(_slot)
		rule_selected.emit(selected_rule)
		changed.emit("Added a rule to %s." % _slot)
		refresh())
	add_child(_add)
	_slot_list.select(0)


func setup(new_model: AssignModel, bands: HitTierBands) -> void:
	model = new_model
	tier_names = bands.tier_names if bands != null else []
	selected_rule = null
	refresh()


func refresh() -> void:
	for child in _rule_box.get_children():
		child.queue_free()
	if model == null:
		return
	var rules := model.rules_in(_slot)
	if rules.is_empty():
		var none := Label.new()
		none.text = "No rules: the character's default clip plays."
		_rule_box.add_child(none)
	for rule in rules:
		_rule_box.add_child(_make_row(rule))


func _make_row(rule: AnimationRule) -> Control:
	var panel := PanelContainer.new()
	var box := VBoxContainer.new()
	panel.add_child(box)
	var pick := Button.new()
	pick.toggle_mode = true
	pick.button_pressed = rule == selected_rule
	pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
	pick.text = String(rule.clip) if rule.clip != &"" else "(no clip chosen)"
	pick.pressed.connect(func() -> void:
		selected_rule = rule
		rule_selected.emit(rule)
		refresh())
	box.add_child(pick)
	var tags := Label.new()
	tags.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if rule.conditions.is_empty():
		tags.text = "[always]"
	else:
		var parts := PackedStringArray()
		for c in rule.conditions:
			parts.append("[%s]" % AssignModel.describe_condition(c, tier_names))
		tags.text = " ".join(parts)
	box.add_child(tags)
	var buttons := HBoxContainer.new()
	buttons.add_child(_button("Up", func() -> void: _move(rule, -1)))
	buttons.add_child(_button("Down", func() -> void: _move(rule, 1)))
	buttons.add_child(_button("Conditions", func() -> void: _edit_conditions(rule)))
	buttons.add_child(_button("Delete", func() -> void: _delete(rule)))
	box.add_child(buttons)
	return panel


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	return b


func _move(rule: AnimationRule, direction: int) -> void:
	if model.move_rule(rule, direction):
		changed.emit("Moved a rule in %s." % _slot)
		refresh()


func _delete(rule: AnimationRule) -> void:
	model.delete_rule(rule)
	if selected_rule == rule:
		selected_rule = null
		rule_selected.emit(null)
	changed.emit("Deleted a rule from %s." % _slot)
	refresh()


func _edit_conditions(rule: AnimationRule) -> void:
	if _popup == null:
		_popup = AssignConditionPopup.new()
		add_child(_popup)
		_popup.applied.connect(func(target: AnimationRule, conds: Array[AnimationCondition]) -> void:
			model.set_conditions(target, conds)
			changed.emit("Changed the conditions of a %s rule." % _slot)
			refresh())
	_popup.open_for(rule, tier_names)

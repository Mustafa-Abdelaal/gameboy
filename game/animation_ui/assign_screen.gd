class_name AssignScreen
extends Control
## The animation assign screen (spec 06 part B) for one character: the 3D preview on the
## left, slots and rules in the middle, the clip browser on the right. This script only wires
## the three panels to AssignModel (the logic) and AnimationMapStore (saving).
##
## Hooks for the next step (Test button, "needs review" warnings): `extension_bar` is an empty
## HBoxContainer under the three columns for the Test button and its drop-downs; the review
## tags go into AssignClipPanel._tags_for().

const SCENE := "res://game/animation_ui/assign_screen.tscn"
const GRID_SCENE := "res://game/animation_ui/animation_grid.tscn"

## Set by the characters grid before it opens this scene.
static var pending_character: StringName = &""

## How Back leaves (tests replace it).
var _fade_to: Callable = func(path: String) -> void: UiNav.go(get_tree(), path)
var model := AssignModel.new()
var extension_bar := HFlowContainer.new()
var _hero: CharacterData
var _preview := AssignPreviewPanel.new()
var _rules := AssignRulesPanel.new()
var _clips := AssignClipPanel.new()
var _title := Label.new()
var _status := Label.new()
var _bands: HitTierBands
var _t_slot := OptionButton.new()
var _t_delivery := OptionButton.new()
var _t_tier := OptionButton.new()
var _t_size := OptionButton.new()
var _t_move := LineEdit.new()
var _t_weapon := OptionButton.new()
var _clip_info: Array[Dictionary] = []
var _save := Button.new()
var _revert := Button.new()


func _ready() -> void:
	UiTheme.apply(self)
	for arg in OS.get_cmdline_user_args():  # screenshots: --assign=<character id> when the scene is opened directly
		if arg.begins_with("--assign="):
			pending_character = StringName(arg.trim_prefix("--assign="))
	_hero = Content.registry.find(&"CharacterData", pending_character) as CharacterData
	_build()
	if _hero == null:
		_status.text = "Unknown character '%s'." % pending_character
		return
	_title.text = "Animations: %s" % _hero.display_name
	_preview.show_skin(_hero.default_skin)
	_clip_info = AssignModel.build_clip_list(_preview.clip_names(), AssignModel.load_catalog())
	_clips.set_entries(_clip_info)
	_bands = load(BattleSim.HIT_BANDS_PATH) as HitTierBands
	_rules.setup(model, _bands)
	_build_test_panel()
	_rules.rule_selected.connect(_on_rule_for_test)
	_load_map("Loaded %s." % _where_loaded())
	_rules.changed.connect(_on_changed)
	_rules.rule_selected.connect(func(rule: AnimationRule) -> void: _clips.set_rule_selected(rule != null))
	_clips.clip_clicked.connect(_on_clip_clicked)
	_clips.assign_pressed.connect(_on_assign)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_fade_to.call(GRID_SCENE)


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.09, 0.13)  # tune-ok
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)  # tune-ok
	add_child(margin)
	var root := VBoxContainer.new()
	margin.add_child(root)
	var top := HBoxContainer.new()
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(func() -> void: _fade_to.call(GRID_SCENE))
	back.grab_focus.call_deferred()
	top.add_child(back)
	_title.add_theme_font_size_override("font_size", 32)  # tune-ok
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	_revert.text = "Revert"
	_revert.pressed.connect(func() -> void: _load_map("Reverted to %s." % _where_loaded()))
	top.add_child(_revert)
	_save.text = "Save"
	_save.pressed.connect(_on_save)
	top.add_child(_save)
	root.add_child(top)
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for panel in [_preview, _rules, _clips]:
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.size_flags_stretch_ratio = 1.0
		columns.add_child(panel)
	root.add_child(columns)
	root.add_child(extension_bar)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_status)


func _build_test_panel() -> void:
	var label := Label.new()
	label.text = "Test:"
	extension_bar.add_child(label)
	for slot in AnimationRule.SLOTS.keys():
		_t_slot.add_item(String(slot))
	_t_delivery.add_item("any delivery")
	for d in ["melee", "projectile", "area", "magic"]:
		_t_delivery.add_item(d)
	if _bands != null:
		for t in _bands.tier_names:
			_t_tier.add_item(String(t))
	_t_size.add_item("normal")
	_t_size.add_item("huge")
	_t_weapon.add_item("any/none weapon")
	for wc in WeaponData.CLASSES:
		_t_weapon.add_item(String(wc))
	_t_move.custom_minimum_size = Vector2(180, 0)  # tune-ok: look only
	_t_move.placeholder_text = "move id (optional)"
	for c in [_t_slot, _t_delivery, _t_tier, _t_size, _t_weapon, _t_move]:
		extension_bar.add_child(c)
	var button := Button.new()
	button.text = "Test"
	button.pressed.connect(_on_test)
	extension_bar.add_child(button)


func _on_rule_for_test(rule: AnimationRule) -> void:
	if rule == null:
		return
	var at := AnimationRule.SLOTS.keys().find(rule.slot)
	if at >= 0:
		_t_slot.select(at)


func _on_test() -> void:
	var slot := StringName(_t_slot.get_item_text(_t_slot.selected))
	var delivery := "" if _t_delivery.selected <= 0 else _t_delivery.get_item_text(_t_delivery.selected)
	var ctx := AssignModel.test_context(delivery, maxi(_t_tier.selected, 0), _t_size.get_item_text(_t_size.selected), _t_move.text, "" if _t_weapon.selected <= 0 else _t_weapon.get_item_text(_t_weapon.selected))
	var result := model.test_situation(slot, ctx)
	var clip := String(result["clip"])
	var available := false
	for entry in _clip_info:
		if entry["name"] == clip:
			available = entry["available"]
	var text := AssignModel.test_result_text(result, available)
	if available and not _preview.play(clip):
		text += " (the preview could not play it)"
	_set_status(text)


func _where_loaded() -> String:
	var overlay := AnimationMapStore.overlay_path(_hero.id)
	if ResourceLoader.exists(overlay):
		return "the player save (%s)" % overlay
	var shipped := AnimationMapStore.shipped_path(_hero.id)
	return "the project file (%s)" % shipped if ResourceLoader.exists(shipped) else "a new empty map"


func _load_map(message: String) -> void:
	model.load_from(_hero.id, AnimationMapStore.load_map(_hero.id))
	_rules.selected_rule = null
	_clips.set_rule_selected(false)
	_rules.refresh()
	_set_status(message)


func _on_changed(message: String) -> void:
	_set_status(message)


func _set_status(message: String) -> void:
	_status.text = message + ("  (unsaved changes)" if model.is_dirty() else "")


func _on_clip_clicked(entry: Dictionary) -> void:
	if not entry["available"]:
		_set_status("%s: not imported yet for this character, so it cannot be previewed." % entry["name"])
	elif _preview.play(entry["name"]):
		_set_status("Previewing %s." % entry["name"])


func _on_assign(clip_name: String) -> void:
	var rule := _rules.selected_rule
	if rule == null or clip_name.is_empty():
		return
	model.set_clip(rule, StringName(clip_name))
	_rules.refresh()
	var warn := ""
	for entry in _clip_info:
		if entry["name"] == clip_name and entry.get("review", false):
			warn = "  ⚠ The owner has not reviewed this clip yet."
	_set_status("Set the clip of a %s rule to %s.%s" % [rule.slot, clip_name, warn])


func _on_save() -> void:
	var dev := AnimationMapStore.developer_mode()
	var path := AnimationMapStore.save_map(model.to_map(), dev)
	if path.is_empty():
		_status.text = "Saving failed."
		return
	model.mark_saved()
	_status.text = "Saved to the %s: %s" % ["project file" if dev else "player save", path]

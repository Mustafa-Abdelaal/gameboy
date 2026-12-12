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

var model := AssignModel.new()
var extension_bar := HBoxContainer.new()
var _hero: CharacterData
var _preview := AssignPreviewPanel.new()
var _rules := AssignRulesPanel.new()
var _clips := AssignClipPanel.new()
var _title := Label.new()
var _status := Label.new()
var _save := Button.new()
var _revert := Button.new()


func _ready() -> void:
	_hero = Content.registry.find(&"CharacterData", pending_character) as CharacterData
	_build()
	if _hero == null:
		_status.text = "Unknown character '%s'." % pending_character
		return
	_title.text = "Animations: %s" % _hero.display_name
	_preview.show_skin(_hero.default_skin)
	_clips.set_entries(AssignModel.build_clip_list(_preview.clip_names(), AssignModel.load_catalog()))
	_rules.setup(model, load(BattleSim.HIT_BANDS_PATH) as HitTierBands)
	_load_map("Loaded %s." % _where_loaded())
	_rules.changed.connect(_on_changed)
	_rules.rule_selected.connect(func(rule: AnimationRule) -> void: _clips.set_rule_selected(rule != null))
	_clips.clip_clicked.connect(_on_clip_clicked)
	_clips.assign_pressed.connect(_on_assign)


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
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(GRID_SCENE))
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
	_set_status("Set the clip of a %s rule to %s." % [rule.slot, clip_name])


func _on_save() -> void:
	var dev := AnimationMapStore.developer_mode()
	var path := AnimationMapStore.save_map(model.to_map(), dev)
	if path.is_empty():
		_status.text = "Saving failed."
		return
	model.mark_saved()
	_status.text = "Saved to the %s: %s" % ["project file" if dev else "player save", path]

class_name TuningPanel
extends PanelContainer
## Rehearsal mode, developer mode only (spec 07 job 5): sliders for the numbers being tuned right
## now. Sections are built from the live resources the battle uses, so an edit changes those same
## objects and shows on the next replay (R). Save writes the edited files back to content/
## (TuningFields.save_all); Reset reloads them from disk in place. F9 reloads everything and drops
## unsaved edits, so the battle calls `refresh(true)` after it.
##
## Shown: the timeline of the move last played (its cues, beats, contact frame), the camera shots
## that timeline names, the camera rig's own numbers and the hit-stop / shake numbers
## (FeedbackLibrary). Which resource is being edited is the section; the file is the resource's own.

const LABEL_WIDTH := 150.0  # tune-ok
const BOX_WIDTH := 84.0  # tune-ok
const FONT_SIZE := 13  # tune-ok
const WARN := Color(1.0, 0.45, 0.35)  # tune-ok
const GOOD := Color(0.55, 0.9, 0.55)  # tune-ok
const TIERS: Array[String] = ["", "light", "heavy", "crit", "kill", "ultimate"]  # tune-ok

var _battle  # the battle (Node3D): config and its CuePlayer
var _cues: CuePlayer
var _ranges: TuningRanges
var _timeline: MoveTimeline  # the move last played
var _dirty := {}  # root resource -> true: edited since the last save, reset or reload

@onready var _sections: VBoxContainer = %Sections
@onready var _marker: Label = %Marker
@onready var _status: Label = %Status
@onready var _save: Button = %Save
@onready var _reset: Button = %Reset


func setup(battle, cues: CuePlayer) -> void:
	_battle = battle
	_cues = cues


func _ready() -> void:
	UiTheme.apply(self, false)
	_save.pressed.connect(save)
	_reset.pressed.connect(reset)
	_marker.add_theme_color_override("font_color", WARN)
	for label in [%Marker, %Status, $Margin/Column/Note, $Margin/Column/Header/Title]:
		label.add_theme_font_size_override("font_size", FONT_SIZE)
	_update_marker()


func _process(_delta: float) -> void:
	if visible and _cues != null and _cues.active != null and _cues.active != _timeline:
		_timeline = _cues.active
		refresh()


func toggle() -> void:
	visible = not visible
	if visible:
		refresh()


func has_unsaved() -> bool:
	return not _dirty.is_empty()


## Rebuilds the sections. `dropped_edits` = the resources were reloaded from disk (F9), so the
## old objects and their unsaved marks are gone.
func refresh(dropped_edits := false) -> void:
	if dropped_edits:
		_dirty.clear()
		_timeline = null
		_status.text = "Reloaded from disk, edits dropped."
		_status.remove_theme_color_override("font_color")
	_update_marker()
	if _battle == null or _battle.config == null:
		return
	_ranges = Content.registry.find(&"TuningRanges", &"tuning_ranges") as TuningRanges
	for child in _sections.get_children():
		_sections.remove_child(child)
		child.queue_free()
	_build_timeline()
	_build_shots()
	var cfg: BattlePresentationConfig = _battle.config
	if cfg.feedback != null:
		_add_group("Hit-stop and shake (feedback.tres)", cfg.feedback, cfg.feedback, false)
	if cfg.camera_rig != null:
		_add_group("Camera rig (camera_rig.tres)", cfg.camera_rig, cfg.camera_rig, true)


# --- Sections -------------------------------------------------------------------

func _build_timeline() -> void:
	var tl := _timeline
	if tl == null:
		_add_note("Play a move (1 to 4) to tune its timeline here.")
		return
	_add_group("Timeline %s" % tl.id, tl, tl, false)
	var beats := _add_fold("Beats", true)
	for beat in tl.beats:
		if beat == null:
			continue
		_add_label(beats, String(beat.name))
		_add_fields(beats, tl, beat)
	for i in tl.cues.size():
		var cue := tl.cues[i]
		if cue == null:
			continue
		var fold := _add_fold("%d  %s %s  (frame %d)" % [i, cue.kind, cue.name, cue.frame], true)
		_add_fields(fold, tl, cue)
		_add_tier(fold, tl, cue)


func _build_shots() -> void:
	if _timeline == null or _battle.config.camera_rig == null:
		return
	var rig: CameraRig = _battle.config.camera_rig
	var seen := {}
	for cue in _timeline.cues:
		if cue == null or (cue.kind != &"camera_shot" and cue.kind != &"camera_move") or seen.has(cue.name):
			continue
		seen[cue.name] = true
		if cue.kind == &"camera_move":
			_build_move(rig.move(cue.name), cue.name)
			continue
		var shot: CameraShot = rig.shot(cue.name)
		if shot != null:
			_add_group("Camera shot %s" % cue.name, shot, shot, true)


## One folded group per camera move, with each key's numbers (the move file is the one saved).
func _build_move(move: CameraMove, move_name: StringName) -> void:
	if move == null:
		return
	var fold := _add_fold("Camera move %s" % move_name, true)
	for i in move.keys.size():
		if move.keys[i] != null:
			_add_label(fold, "key %d" % i)
			_add_fields(fold, move, move.keys[i])


func _add_group(title: String, root: Resource, res: Resource, folded: bool) -> void:
	var fold := _add_fold(title, folded)
	_add_fields(fold, root, res)


func _add_fold(title: String, folded: bool) -> VBoxContainer:
	var fold := FoldableContainer.new()
	fold.title = title
	fold.folded = folded
	fold.add_theme_font_size_override("font_size", FONT_SIZE)
	var box := VBoxContainer.new()
	fold.add_child(box)
	_sections.add_child(fold)
	return box


func _add_note(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	_sections.add_child(label)


func _add_label(parent: Control, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	parent.add_child(label)


## One labelled slider with a number box for every numeric field of `res`. `root` is the file
## the edit belongs to (the resource that gets saved).
func _add_fields(parent: Control, root: Resource, res: Resource) -> void:
	for f in TuningFields.numeric_fields(res, _ranges):
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = String(f["name"])
		label.custom_minimum_size.x = LABEL_WIDTH
		label.clip_text = true
		label.add_theme_font_size_override("font_size", FONT_SIZE)
		var slider := HSlider.new()
		var box := SpinBox.new()
		for range_control in [slider, box]:
			range_control.min_value = f["min"]
			range_control.max_value = f["max"]
			range_control.step = f["step"]
			range_control.value = float(res.get(f["name"]))
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.custom_minimum_size.x = BOX_WIDTH
		box.allow_greater = true
		box.allow_lesser = true
		box.get_line_edit().add_theme_font_size_override("font_size", FONT_SIZE)
		slider.value_changed.connect(func(v: float) -> void:
			box.set_value_no_signal(v)
			edit(root, res, f["name"], v))
		box.value_changed.connect(func(v: float) -> void:
			slider.set_value_no_signal(v)
			edit(root, res, f["name"], v))
		row.add_child(label)
		row.add_child(slider)
		row.add_child(box)
		parent.add_child(row)


## The tier of a cue as a dropdown: empty means the hit's own tier.
func _add_tier(parent: Control, root: Resource, cue: TimelineCue) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = "tier"
	label.custom_minimum_size.x = LABEL_WIDTH
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	var drop := OptionButton.new()
	for t in TIERS:
		drop.add_item(t if not t.is_empty() else "(the hit's own)")
	drop.select(maxi(TIERS.find(String(cue.tier)), 0))
	drop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drop.add_theme_font_size_override("font_size", FONT_SIZE)
	drop.item_selected.connect(func(index: int) -> void:
		edit(root, cue, "tier", StringName(TIERS[index])))
	row.add_child(label)
	row.add_child(drop)
	parent.add_child(row)


# --- Edit, save, reset -------------------------------------------------------------

## Sets one field on the live resource and marks its file as edited. Numbers keep the field's type.
func edit(root: Resource, res: Resource, field: String, value: Variant) -> void:
	if res.get(field) is int and value is float:
		value = int(round(value))
	res.set(field, value)
	_dirty[root] = true
	_update_marker()


## Writes every edited file back to content/ (developer mode only), then checks them with the validator.
func save() -> void:
	if _dirty.is_empty():
		_say("Nothing to save.", false)
		return
	var written := PackedStringArray()
	var errors := TuningFields.save_all(_dirty.keys(), AnimationMapStore.developer_mode(), written)
	if errors.is_empty():
		_dirty.clear()
		_update_marker()
		_say("Saved %d file(s): %s" % [written.size(), ", ".join(written)], false)
	else:
		_say("Save problem: %s" % "; ".join(errors), true)


## Loads the edited files from disk again into the same objects (the battle keeps using them).
func reset() -> void:
	for root in _dirty.keys():
		TuningFields.reload_into(root)
	_dirty.clear()
	_say("Reset from disk.", false)
	refresh()


func _say(text: String, is_error: bool) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", WARN if is_error else GOOD)


func _update_marker() -> void:
	if _marker != null:
		_marker.visible = not _dirty.is_empty()

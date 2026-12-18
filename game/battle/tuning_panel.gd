class_name TuningPanel
extends PanelContainer
## Rehearsal mode, developer mode only (spec 07 job 5): sliders for the numbers being tuned right
## now. Sections are built from the live resources the battle uses, so an edit changes those same
## objects and shows on the next replay (R). Save writes the edited files back to content/
## (TuningFields.save_all); Reset reloads them from disk in place. F9 reloads everything and drops
## unsaved edits, so the battle calls `refresh(true)` after it.
## An edit replays the last move by itself once the slider is let go; Loop replays it again after it
## ends; Undo takes back one edit (a whole drag) at a time. The waits are in tuning_ranges.tres.
##
## Shown: the timeline of the move last played (its cues, beats, contact frame), the camera shots
## that timeline names, the effects of that move (every layer of its SceneFx look, the palette the
## layers pick colours from, the attacker's weapon trail look), the camera rig's own numbers and the
## hit-stop / shake numbers (FeedbackLibrary). An effect edit drops the shared material and mesh the
## look cached (they are never saved), so the next replay builds them again from the new numbers. Which resource is being edited is the section; the file is the resource's own.

const LABEL_WIDTH := 150.0  # tune-ok
const BOX_WIDTH := 84.0  # tune-ok
const FONT_SIZE := 13  # tune-ok
const WARN := Color(1.0, 0.45, 0.35)  # tune-ok
const GOOD := Color(0.55, 0.9, 0.55)  # tune-ok
const SWATCH_RADIUS := 3  # tune-ok
const TIERS: Array[String] = ["", "light", "heavy", "crit", "kill", "ultimate"]  # tune-ok

var _battle  # the battle (Node3D): config and its CuePlayer
var _cues: CuePlayer
var _ranges: TuningRanges
var _timeline: MoveTimeline  # the move last played
var _history := TuningFields.History.new()  # edits since the last reset or reload
var _dirty: Dictionary:  # root resource -> true: differs from what is on disk
	get:
		return _history.dirty_roots()
var _replay_in := -1.0  # seconds until an edit replays the move; below 0 = nothing waiting
var _dragging := false  # a slider is held
var _since_replay := 0.0  # game seconds since the battle last started over (for the loop)
var _seen_generation := -1
var _folds := {}  # section title -> folded, kept over a rebuild
var _effect_roots: Array[Resource] = []  # the effect looks and palettes shown now: their caches drop on an edit

@onready var _sections: VBoxContainer = %Sections
@onready var _marker: Label = %Marker
@onready var _status: Label = %Status
@onready var _save: Button = %Save
@onready var _reset: Button = %Reset
@onready var _loop: CheckButton = %Loop
@onready var _undo: Button = %Undo


func setup(battle, cues: CuePlayer) -> void:
	_battle = battle
	_cues = cues


func _ready() -> void:
	UiTheme.apply(self, false)
	_save.pressed.connect(save)
	_reset.pressed.connect(reset)
	_undo.pressed.connect(undo)
	var key := InputEventKey.new()
	key.keycode = KEY_Z
	key.ctrl_pressed = true
	var shortcut := Shortcut.new()
	shortcut.events = [key]
	_undo.shortcut = shortcut
	for button: Button in [_loop, _undo]:
		button.add_theme_font_size_override("font_size", FONT_SIZE)
	_marker.add_theme_color_override("font_color", WARN)
	for label in [%Marker, %Status, $Margin/Column/Note, $Margin/Column/Header/Title]:
		label.add_theme_font_size_override("font_size", FONT_SIZE)
	_update_marker()


func _process(delta: float) -> void:
	if visible and _cues != null and _cues.active != null and _cues.active != _timeline:
		_timeline = _cues.active
		refresh()
	_run_replay(delta)


## Replays after an edit (once nothing is held), or again in the loop after the move has ended.
func _run_replay(delta: float) -> void:
	_since_replay += delta
	if _battle != null and _battle._generation != _seen_generation:  # any restart, keys 1-4 and R too
		_seen_generation = _battle._generation
		_since_replay = 0.0
	if _dragging or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	if _replay_in >= 0.0:  # the wait is in real seconds, also in slow motion
		_replay_in -= delta / maxf(Engine.time_scale, 0.001)  # tune-ok
		if _replay_in <= 0.0:
			_replay_in = -1.0
			_history.end_step()
			_replay()
	elif visible and _loop.button_pressed and _battle != null and _battle._pending_hits == 0:
		var ranges := _timing()
		if ranges == null:
			return
		var length := ranges.loop_fallback_length
		if _timeline != null:
			length = CuePlayer.seconds(_timeline.total_frames(), _timeline.fps)
		if _since_replay >= length + ranges.loop_gap:
			_replay()


func _replay() -> void:
	if not visible or _battle == null or _battle._rehearse_last.is_empty() or _battle._pause_menu.visible:
		return
	_since_replay = 0.0
	_battle._rehearsal_run(_battle._rehearse_last)


func _timing() -> TuningRanges:
	if _ranges == null and Content.registry != null:
		_ranges = Content.registry.find(&"TuningRanges", &"tuning_ranges") as TuningRanges
	return _ranges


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
		_history.clear()
		_replay_in = -1.0
		_timeline = null
		_status.text = "Reloaded from disk, edits dropped."
		_status.remove_theme_color_override("font_color")
	_update_marker()
	if _battle == null or _battle.config == null:
		return
	_ranges = Content.registry.find(&"TuningRanges", &"tuning_ranges") as TuningRanges
	_dragging = false  # a held slider is about to be freed
	for child in _sections.get_children():
		if child is FoldableContainer:
			_folds[child.title] = child.folded
		_sections.remove_child(child)
		child.queue_free()
	_build_timeline()
	_build_shots()
	var effects_start := _sections.get_child_count()
	_build_effects()
	var effects_end := _sections.get_child_count()
	if "--tuning-effects" in OS.get_cmdline_user_args():  # captures only
		_show_effects_for_capture(effects_start, effects_end)
	var cfg: BattlePresentationConfig = _battle.config
	if cfg.feedback != null:
		_add_group("Hit-stop and shake (feedback.tres)", cfg.feedback, cfg.feedback, false)
	if cfg.camera_rig != null:
		_add_group("Camera rig (camera_rig.tres)", cfg.camera_rig, cfg.camera_rig, true)
	var light: LightingPreset = _battle.lighting.base()
	if light != null:  # the stage's own look; colours stay in the file (numbers only here)
		_add_group("Lighting (%s)" % light.resource_path.get_file(), light, light, true)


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


## The effects of the move last played: every layer of each scene effect it plays, the palette those
## layers take colours from, and the attacker's weapon trail. Edits go to the look's own file.
func _build_effects() -> void:
	_effect_roots.clear()
	var ev: BattleEvent = _cues.action() if _cues != null else null
	if _timeline == null or ev == null or ev.source == null:
		return
	var skin: SkinData = ev.source.skin
	for look in EffectsTuning.looks_of(_battle._style_for(ev.source, ev.move)):
		_build_look(look)
	if skin != null and skin.weapon_trail != null and _timeline_has_cue(&"trail_on"):
		var trail := skin.weapon_trail
		_effect_roots.append(trail)
		var fold := _add_fold("Weapon trail %s" % trail.id, true)
		_add_fields(fold, trail, trail, EffectsTuning.TRAIL_NUMBERS)
		for color_field in EffectsTuning.TRAIL_COLORS:
			_add_color(fold, trail, trail, color_field, "")
	if _effect_roots.is_empty():
		_add_note("This move plays no scene effect layers or weapon trail.")


## Capture only: unfold the effect folds (children `from` to `to` of the sections) and scroll them into view.
func _show_effects_for_capture(from: int, to: int) -> void:
	for i in range(from, to):
		var node := _sections.get_child(i)
		if node is FoldableContainer:
			node.folded = false
	if from < to:
		await get_tree().process_frame
		await get_tree().process_frame
		$Margin/Column/Scroll.scroll_vertical = int(_sections.get_child(from).position.y)


func _timeline_has_cue(kind: StringName) -> bool:
	for cue in _timeline.cues:
		if cue != null and cue.kind == kind:
			return true
	return false


func _build_look(look: SceneFxLook) -> void:
	_effect_roots.append(look)
	var fold := _add_fold("Effect %s: %d layers" % [look.id, look.layers.size()], true)
	_add_fields(fold, look, look, ["scale"])
	for layer in look.layers:
		if layer == null:
			continue
		_add_label(fold, "layer %s (%s)" % [layer.name, SceneFxLayer.Shape.keys()[layer.shape].to_lower()])
		_add_fields(fold, look, layer, EffectsTuning.number_fields(layer))
		for pair in EffectsTuning.color_fields(layer):
			_add_color(fold, look, layer, pair[0], pair[1], look.palette)
	if look.palette != null:
		_effect_roots.append(look.palette)
		var pal := _add_fold("Palette %s (%s)" % [look.palette.id, look.palette.resource_path.get_file()], true)
		var names := EffectsTuning.palette_names(look.palette)
		for color_name in names:
			_add_palette_entry(pal, look.palette, color_name)


## A colour picker for field `color_field` of `res`, plus a dropdown of palette names (`palette_field`) when the
## layer's look has a palette: a chosen name replaces the picker's colour, "(own colour)" uses the picker.
func _add_color(parent: Control, root: Resource, res: Resource, color_field: String, palette_field: String, palette: SceneFxPalette = null) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = color_field
	label.custom_minimum_size.x = LABEL_WIDTH
	label.clip_text = true
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	var picker := ColorPickerButton.new()
	picker.color = res.get(color_field)
	picker.edit_alpha = true
	picker.custom_minimum_size.x = BOX_WIDTH
	_paint_swatch(picker)
	picker.color_changed.connect(func(c: Color) -> void:
		_paint_swatch(picker)
		edit(root, res, color_field, c))
	row.add_child(label)
	row.add_child(picker)
	if not palette_field.is_empty() and palette != null:
		var names := EffectsTuning.palette_names(palette)
		var drop := OptionButton.new()
		drop.add_item("(own colour)")
		for n in names:
			drop.add_item(n)
		var current := String(res.get(palette_field))
		drop.select(names.find(current) + 1 if names.has(current) else 0)
		drop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		drop.add_theme_font_size_override("font_size", FONT_SIZE)
		drop.item_selected.connect(func(index: int) -> void:
			edit(root, res, palette_field, StringName(names[index - 1]) if index > 0 else &""))
		row.add_child(drop)
	parent.add_child(row)


## Fills the picker button with its colour: the game's button theme hides the built-in swatch.
func _paint_swatch(picker: ColorPickerButton) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(picker.color, 1.0)
	box.set_corner_radius_all(SWATCH_RADIUS)
	for state in ["normal", "hover", "pressed", "focus"]:
		picker.add_theme_stylebox_override(state, box)


## One named palette colour as a picker; the palette file is the one saved.
func _add_palette_entry(parent: Control, palette: SceneFxPalette, color_name: String) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = color_name
	label.custom_minimum_size.x = LABEL_WIDTH
	label.clip_text = true
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	var picker := ColorPickerButton.new()
	picker.color = palette.pick(StringName(color_name), Color.WHITE)  # tune-ok
	picker.custom_minimum_size.x = BOX_WIDTH
	_paint_swatch(picker)
	picker.color_changed.connect(func(c: Color) -> void:
		_paint_swatch(picker)
		edit_palette(palette, StringName(color_name), c))
	row.add_child(label)
	row.add_child(picker)
	parent.add_child(row)


## Changes one named colour of a palette in place (the layers that use the name pick it up on the next replay).
func edit_palette(palette: SceneFxPalette, color_name: StringName, value: Color) -> void:
	edit(palette, palette, TuningFields.PALETTE_PREFIX + color_name, value)


func _add_group(title: String, root: Resource, res: Resource, folded: bool) -> void:
	var fold := _add_fold(title, folded)
	_add_fields(fold, root, res)


func _add_fold(title: String, folded: bool) -> VBoxContainer:
	var fold := FoldableContainer.new()
	fold.title = title
	fold.folded = _folds.get(title, folded)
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
## `only` (field names) limits the rows to those fields, in that order; empty = every numeric field.
func _add_fields(parent: Control, root: Resource, res: Resource, only: Array[String] = []) -> void:
	var fields: Array = TuningFields.numeric_fields(res, _ranges)
	if not only.is_empty():
		var by_name := {}
		for f in fields:
			by_name[f["name"]] = f
		fields = []
		for field_name in only:
			if by_name.has(field_name):
				fields.append(by_name[field_name])
	for f in fields:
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
		slider.drag_started.connect(func() -> void:
			_dragging = true
			_history.end_step())
		slider.drag_ended.connect(func(changed: bool) -> void:
			_dragging = false
			_history.end_step()
			if changed:
				_replay_in = 0.0)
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

## Sets one field on the live resource, remembers it for undo and asks for a replay. Numbers keep the
## field's type.
func edit(root: Resource, res: Resource, field: String, value: Variant) -> void:
	var old: Variant = TuningFields.read(res, field)
	if old is int and value is float:
		value = int(round(value))
	TuningFields.write(res, field, value)
	_history.record(root, res, field, old, value)
	_applied(root, res)


## Takes back the newest edit (a whole drag is one) and replays.
func undo() -> void:
	var step := _history.undo()
	if step.is_empty():
		return
	_applied(step["root"], step["res"])
	_say("Undid %s." % String(step["field"]).trim_prefix(TuningFields.PALETTE_PREFIX), false)
	refresh()


func _applied(root: Resource, res: Resource) -> void:
	EffectsTuning.drop_caches(_effect_roots)  # a no-op unless an effect look is on show
	EffectsTuning.drop_caches([root])  # an undone look may not be the one on show
	if res is LightingPreset:
		_battle.lighting.refresh()  # show the edit on the battle at once
	var ranges := _timing()
	_replay_in = ranges.replay_delay if ranges != null else 0.0
	_update_marker()


## Writes every edited file back to content/ (developer mode only), then checks them with the validator.
func save() -> void:
	var dirty := _history.dirty_roots()
	if dirty.is_empty():
		_say("Nothing to save.", false)
		return
	var written := PackedStringArray()
	var errors := TuningFields.save_all(dirty.keys(), AnimationMapStore.developer_mode(), written)
	if errors.is_empty():
		_history.mark_saved()
		_update_marker()
		_say("Saved %d file(s): %s" % [written.size(), ", ".join(written)], false)
	else:
		_say("Save problem: %s" % "; ".join(errors), true)


## Loads the edited files from disk again into the same objects (the battle keeps using them).
## The undo history goes with them.
func reset() -> void:
	for root: Resource in _history.dirty_roots():
		TuningFields.reload_into(root)
	_history.clear()
	_say("Reset from disk.", false)
	refresh()
	_update_marker()


func _say(text: String, is_error: bool) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", WARN if is_error else GOOD)


func _update_marker() -> void:
	if _marker != null:
		_marker.visible = has_unsaved()
		_undo.disabled = not _history.can_undo()

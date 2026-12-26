extends Control
## The workshop: every character and enemy on the left with how many battle moments are filled, the
## moments in fight order on the right with their mark, the model in the middle. Click a moment and it
## plays on the model the way the battle plays it: from the idle into the clip and back (CombatantView
## .play_callback, the same clip switch and blends as in a fight). Read only for now: it reads
## pipeline/board.json and the skins, and changes nothing.
##
## Open it with tools/workshop.sh. Look, order, colours and sizes are data: content/presentation/workshop_look.tres.
## For captures: `--select=<skin id>:<moment id>` (e.g. welt_default:heavy_hit) picks a character and plays a moment;
## `--speed=<factor>` sets the speed. See docs/pipeline/viewer.md.
## It also changes things: the clip list under the moments swaps a moment's clip and saves it into the skin
## (content/skins/<id>.tres, one line, see workshop_swap.gd); Good and Something's wrong write notes to
## pipeline/<character>/review.json (workshop_review.gd). Capture-only options that press those buttons:
## `--swap=<clip>` (needs --select with a moment), `--note=<text>` (types it), `--wrong=1`, `--good=1`. They write to a
## scratch copy under the look's scratch_dir unless `--write` is given.

const Board := preload("res://tools/viewer/workshop_board.gd")
const Swap := preload("res://tools/viewer/workshop_swap.gd")
const Review := preload("res://tools/viewer/workshop_review.gd")
const Shared := preload("res://tools/viewer/workshop_shared.gd")
const LOOK_PATH := "res://content/presentation/workshop_look.tres"
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")

var _look: WorkshopLook
var _args := {}
var _skins: Array = []  # board records, characters first then enemies
var _skin_items := {}  # skin id -> TreeItem of the left list
var _skin_rows := {}  # skin id -> its moment rows
var _current: Dictionary = {}  # the selected board record
var _rows: Array[Dictionary] = []  # moment rows of the selected skin
var _row_items: Array[TreeItem] = []
var _selected_moment: StringName = &""
var _scratch := false  # true = every write goes to a scratch copy (capture options without --write)
var _scratch_clean := false  # the scratch folder was emptied once in this run
var _reviews: Array = []  # entries of the selected character's review.json
var _choices: Array[Dictionary] = []  # the clip list of the selected moment
var _picked: Dictionary = {}  # the clip choice picked in the clip list
var _others: Dictionary = {}  # character id -> clip names of the other characters with the same body type
var _pending_clip := ""  # a swap waiting for the "change it anyway?" answer
var _tick: ImageTexture
var _last_clip := ""  # what the repeat timer replays
var _last_label := ""
var _last_loop := false

var _left_tree: Tree
var _right_tree: Tree
var _clip_tree: Tree
var _clips_heading: Label
var _use_button: Button
var _shared: Shared  # the shared move library panel (filter, catalog list, apply a set)
var _note_edit: TextEdit
var _result: Label
var _confirm: ConfirmationDialog
var _board_note: Label
var _name_label: Label
var _status: Label
var _speed_slider: HSlider
var _speed_value: Label
var _repeat_check: CheckBox
var _vp: SubViewport
var _camera: Camera3D
var _view: CombatantView
var _config: BattlePresentationConfig
var _yaw := 0.0
var _pitch := 0.0
var _dist := 1.0
var _fit_dist := 1.0
var _target := Vector3.ZERO

var _clip_clock := 0.0  # real seconds since the clip started
var _clip_length := 0.0  # seconds of the playing clip, 0 = nothing playing


func _ready() -> void:
	_look = load(LOOK_PATH) as WorkshopLook
	_config = load(CONFIG_PATH) as BattlePresentationConfig
	_args = _parse_args()
	_scratch = not _args.has("write") and (_args.has("swap") or _args.has("wrong") or _args.has("good"))
	if _args.has("scratch"):
		_scratch = true
	_yaw = deg_to_rad(_look.camera_yaw_degrees)
	_pitch = deg_to_rad(_look.camera_pitch_degrees)
	_dist = _look.camera_distance
	get_window().title = _look.title
	theme = _make_theme()
	_tick = _make_tick()
	_build_ui()
	_build_world()
	_load_board()
	if _args.has("speed"):
		_speed_slider.value = float(_args["speed"])
	if _args.has("select"):
		var parts := String(_args["select"]).split(":", true, 1)
		var rec := Board.find_skin(_skins, parts[0])
		if not rec.is_empty():
			if parts.size() > 1:
				_selected_moment = StringName(parts[1])  # played as soon as the model is up
			await _select_skin(String(rec["id"]))
			_capture_actions()
			return
	if not _skins.is_empty():
		_select_skin(String(_skins[0]["id"]))


func _parse_args() -> Dictionary:
	var r := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			r[p[0]] = p[1]
	return r


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = _look.font_size
	t.set_color("font_color", "Label", _look.text_color)
	for kind in ["Tree"]:
		t.set_color("font_color", kind, _look.text_color)
		t.set_color("font_selected_color", kind, _look.text_color)
		t.set_color("guide_color", kind, Color.TRANSPARENT)
		t.set_constant("v_separation", kind, _look.row_gap)
		t.set_stylebox("panel", kind, _flat(_look.panel_color))
		t.set_stylebox("focus", kind, StyleBoxEmpty.new())
	var sel := _flat(_look.heading_color)
	sel.bg_color.a = _look.button_hover_alpha
	for kind in ["Button", "CheckBox"]:
		t.set_color("font_color", kind, _look.text_color)
		t.set_color("font_hover_color", kind, _look.text_color)
		t.set_color("font_pressed_color", kind, _look.text_color)
		t.set_color("font_disabled_color", kind, _look.muted_color)
	var hover := _flat(_look.heading_color)
	hover.bg_color.a = _look.button_hover_alpha
	t.set_stylebox("normal", "Button", _flat(_look.panel_color))
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", hover)
	t.set_stylebox("disabled", "Button", _flat(_look.panel_color))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("selected", "Tree", sel)
	t.set_stylebox("selected_focus", "Tree", sel)
	return t


func _flat(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_content_margin_all(_look.row_gap)
	return s


## A small tick (two strokes in tick_color), the mark of a moment the owner called good.
func _make_tick() -> ImageTexture:
	var side := _look.font_size
	var img := Image.create(side, side, false, Image.FORMAT_RGBA8)
	var a := Vector2(side * 0.1, side * 0.55)
	var b := Vector2(side * 0.38, side * 0.85)
	var c := Vector2(side * 0.92, side * 0.18)
	var half := _look.tick_thickness / 2
	for seg: Array in [[a, b], [b, c]]:
		for k in side * 2 + 1:
			var at: Vector2 = (seg[0] as Vector2).lerp(seg[1], float(k) / float(side * 2))
			for dx in range(-half, half + 1):
				for dy in range(-half, half + 1):
					var x := clampi(int(at.x) + dx, 0, side - 1)
					var y := clampi(int(at.y) + dy, 0, side - 1)
					img.set_pixel(x, y, _look.tick_color)
	return ImageTexture.create_from_image(img)


## A small square of one colour, used as the mark next to a name.
func _swatch(color: Color) -> ImageTexture:
	var side := _look.font_size
	var img := Image.create(side, side, false, Image.FORMAT_RGBA8)
	img.fill(color)
	return ImageTexture.create_from_image(img)


# =====================================================================
# UI
# =====================================================================
func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = _look.background_color
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, _look.row_gap)
	add_child(margin)
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", _look.row_gap)
	margin.add_child(root)

	# --- left: the characters and enemies
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(_look.left_width, 0)
	root.add_child(left)
	left.add_child(_heading(_look.title))
	_left_tree = _make_tree(2, _look.left_column_ratios)
	_left_tree.set_column_expand(1, false)  # the count keeps its own width, so a long name never pushes it out
	_left_tree.set_column_custom_minimum_width(1, _look.left_count_width)
	_left_tree.item_selected.connect(_on_skin_picked)
	left.add_child(_left_tree)
	var refresh := Button.new()
	refresh.text = _look.refresh_button
	refresh.focus_mode = Control.FOCUS_NONE
	refresh.pressed.connect(_on_refresh)
	left.add_child(refresh)
	_board_note = _muted_label()
	left.add_child(_board_note)

	# --- middle: the model
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(middle)
	_name_label = _heading("")
	middle.add_child(_name_label)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.gui_input.connect(_on_view_input)
	middle.add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.handle_input_locally = false
	svc.add_child(_vp)
	_status = _muted_label()
	_status.text = ""
	middle.add_child(_status)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", _look.row_gap)
	middle.add_child(controls)
	var replay := Button.new()
	replay.text = _look.replay_button
	replay.focus_mode = Control.FOCUS_NONE
	replay.pressed.connect(_play_selected)
	controls.add_child(replay)
	_repeat_check = CheckBox.new()
	_repeat_check.text = _look.repeat_text
	_repeat_check.button_pressed = _look.repeat_start
	_repeat_check.focus_mode = Control.FOCUS_NONE
	controls.add_child(_repeat_check)
	var speed_label := Label.new()
	speed_label.text = _look.speed_text
	controls.add_child(speed_label)
	_speed_slider = HSlider.new()
	_speed_slider.min_value = _look.speed_min
	_speed_slider.max_value = _look.speed_max
	_speed_slider.step = _look.speed_min
	_speed_slider.value = _look.speed_start
	_speed_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speed_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_speed_slider.focus_mode = Control.FOCUS_NONE
	_speed_slider.value_changed.connect(_on_speed)
	controls.add_child(_speed_slider)
	_speed_value = Label.new()
	controls.add_child(_speed_value)
	_on_speed(_speed_slider.value)
	_build_review_box(middle)

	# --- right: the moments, then what the marks mean
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(_look.right_width, 0)
	root.add_child(right)
	right.add_child(_heading(_look.moments_heading))
	_right_tree = _make_tree(3, _look.right_column_ratios)
	_right_tree.item_selected.connect(_on_moment_picked)
	_right_tree.gui_input.connect(_on_moment_tree_input)
	_right_tree.size_flags_stretch_ratio = _look.moments_share
	right.add_child(_right_tree)
	_clips_heading = _heading(_look.clips_empty_text)
	_clips_heading.add_theme_font_size_override("font_size", _look.font_size)
	right.add_child(_clips_heading)
	_clip_tree = _make_tree(2, _look.clip_column_ratios)
	_clip_tree.size_flags_stretch_ratio = _look.clips_share
	_clip_tree.item_selected.connect(_on_clip_picked)
	right.add_child(_clip_tree)
	_use_button = Button.new()
	_use_button.text = _look.use_button
	_use_button.focus_mode = Control.FOCUS_NONE
	_use_button.disabled = true
	_use_button.pressed.connect(_on_use_pressed)
	right.add_child(_use_button)
	_shared = Shared.new()
	_shared.build(right, _look, self, _heading(""), func(text: String) -> void: _result.text = text)
	var legend := HFlowContainer.new()
	legend.add_theme_constant_override("h_separation", _look.row_gap * 2)
	right.add_child(legend)
	for status in WorkshopLook.STATUSES:
		var item := HBoxContainer.new()
		item.tooltip_text = _look.mark_hint(status)
		var swatch := TextureRect.new()
		swatch.texture = _swatch(_look.mark_color(status))
		swatch.stretch_mode = TextureRect.STRETCH_KEEP
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		item.add_child(swatch)
		var text := Label.new()
		text.text = _look.mark_label(status)
		text.add_theme_color_override("font_color", _look.muted_color)
		item.add_child(text)
		legend.add_child(item)


## Good / Something's wrong with a note box, under the model.
func _build_review_box(parent: Control) -> void:
	_result = _muted_label()
	parent.add_child(_result)
	_note_edit = TextEdit.new()
	_note_edit.placeholder_text = _look.note_hint
	_note_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_note_edit.custom_minimum_size = Vector2(0, _look.note_height)
	_note_edit.add_theme_color_override("font_color", _look.text_color)
	_note_edit.add_theme_color_override("font_placeholder_color", _look.muted_color)
	_note_edit.add_theme_stylebox_override("normal", _flat(_look.panel_color))
	_note_edit.add_theme_stylebox_override("focus", _flat(_look.panel_color))
	parent.add_child(_note_edit)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", _look.row_gap)
	parent.add_child(buttons)
	var good := Button.new()
	good.text = _look.good_button
	good.focus_mode = Control.FOCUS_NONE
	good.pressed.connect(_on_good_pressed)
	buttons.add_child(good)
	var wrong := Button.new()
	wrong.text = _look.wrong_button
	wrong.focus_mode = Control.FOCUS_NONE
	wrong.pressed.connect(_on_wrong_pressed)
	buttons.add_child(wrong)
	_confirm = ConfirmationDialog.new()
	_confirm.title = _look.confirm_title
	_confirm.ok_button_text = _look.confirm_ok
	_confirm.confirmed.connect(_on_confirmed)
	_confirm.canceled.connect(func() -> void: _pending_clip = "")
	add_child(_confirm)


func _heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", _look.heading_font_size)
	l.add_theme_color_override("font_color", _look.heading_color)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


func _muted_label() -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", _look.muted_color)
	return l


func _make_tree(columns: int, ratios: PackedInt32Array) -> Tree:
	var t := Tree.new()
	t.columns = columns
	t.hide_root = true
	t.hide_folding = true
	t.select_mode = Tree.SELECT_ROW
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.focus_mode = Control.FOCUS_ALL
	for c in columns:
		t.set_column_expand(c, true)
		t.set_column_expand_ratio(c, ratios[c] if c < ratios.size() else 1)
		t.set_column_clip_content(c, true)
	return t


# =====================================================================
# 3D view
# =====================================================================
func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _look.view_background_color
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = _look.ambient_color
	env.ambient_light_energy = _look.ambient_energy
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(_look.light_pitch_degrees, _look.light_yaw_degrees, 0.0)
	sun.light_energy = _look.light_energy
	sun.shadow_enabled = true
	_vp.add_child(sun)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2.ONE * _look.floor_radius * 2.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _look.floor_color
	mat.roughness = 1.0
	floor_mesh.material = mat
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	_vp.add_child(floor_node)
	_camera = Camera3D.new()
	_camera.fov = _look.camera_fov
	_vp.add_child(_camera)
	_update_camera()


func _update_camera() -> void:
	var dir := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	_camera.position = _target + dir * _dist
	_camera.look_at(_target, Vector3.UP)


func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		var limit := deg_to_rad(_look.camera_pitch_limit_degrees)
		_yaw -= event.relative.x * _look.orbit_speed
		_pitch = clampf(_pitch + event.relative.y * _look.orbit_speed, -limit, limit)
		_update_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(1.0 / _look.zoom_step)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(_look.zoom_step)


func _zoom(factor: float) -> void:
	_dist = clampf(_dist * factor, _fit_dist * _look.zoom_min_share, _fit_dist * _look.zoom_max_share)
	_update_camera()


## Frames the whole model: the camera looks at its middle from a distance that fits its height.
func _fit_camera() -> void:
	var box := AABB()
	var first := true
	if _view != null:
		for m in _view.body_meshes():
			var b := m.global_transform * m.get_aabb()
			box = b if first else box.merge(b)
			first = false
	if first or box.size.y <= 0.0:
		_fit_dist = _look.camera_distance
		_target = Vector3.ZERO
	else:
		_target = box.get_center()
		var half_fov := deg_to_rad(_look.camera_fov) * 0.5
		_fit_dist = maxf(box.size.y, box.size.x) * _look.camera_fit_margin * 0.5 / tan(half_fov)
	_dist = _fit_dist
	_update_camera()


func _show_skin(rec: Dictionary) -> void:
	if _view != null:
		_view.queue_free()
		_view = null
	var skin: SkinData = _skin_of(rec)
	var unit := Combatant.new()
	unit.key = "workshop_" + String(rec["id"])
	unit.display_name = String(rec["id"])
	unit.skin = skin
	var holder := StringName(rec.get("character", ""))
	unit.data = Content.registry.character(holder)
	if unit.data == null:
		unit.data = Content.registry.enemy(holder)
	_view = VIEW_SCENE.instantiate()
	_vp.add_child(_view)
	_view.setup(unit, _config)
	_view.place(Vector3.ZERO, Vector3(0.0, 0.0, 1.0))
	_view.set_time_factor(_speed_slider.value)
	_clip_length = 0.0
	await get_tree().process_frame
	if is_instance_valid(_view):
		_fit_camera()


## The skin joined with its base, to show and to read clips from. Changes go into _skin_of(): the skin's own file.
func _worn_skin_of(rec: Dictionary) -> SkinData:
	var skin := _skin_of(rec)
	return skin.worn() if skin != null else null


func _skin_of(rec: Dictionary) -> SkinData:
	var skin := Content.registry.skin(StringName(rec["id"]))
	if skin == null:
		skin = load("res://content/skins/%s.tres" % rec["id"]) as SkinData if ResourceLoader.exists("res://content/skins/%s.tres" % rec["id"]) else null
	return skin


# =====================================================================
# The lists
# =====================================================================
func _load_board() -> void:
	var loaded := Board.load_board(_look.board_path)
	_board_note.text = loaded["error"]
	var all: Array = loaded["skins"]
	var heroes: Array = []
	var enemies: Array = []
	for rec in all:
		if Content.registry.enemy(StringName(rec.get("character", ""))) != null:
			enemies.append(rec)
		else:
			heroes.append(rec)
	var by_id := func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) < String(b["id"])
	heroes.sort_custom(by_id)
	enemies.sort_custom(by_id)
	_skins = heroes + enemies
	_left_tree.clear()
	_skin_items.clear()
	_skin_rows.clear()
	var root := _left_tree.create_item()
	for group in [[_look.characters_heading, heroes], [_look.enemies_heading, enemies]]:
		var head := _left_tree.create_item(root)
		head.set_text(0, group[0])
		head.set_custom_color(0, _look.heading_color)
		head.set_selectable(0, false)
		head.set_selectable(1, false)
		for rec in group[1]:
			var rows := Board.rows_for(rec, _look, _worn_skin_of(rec))
			var sum := Board.summarize(rows)
			var color: Color = _look.summary_color(sum["summary"])
			var item := _left_tree.create_item(head)
			item.set_icon(0, _swatch(color))
			item.set_text(0, String(rec["id"]))
			item.set_text(1, _look.count_format % [sum["filled"], sum["total"]])
			item.set_custom_color(1, color)
			item.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)
			item.set_metadata(0, String(rec["id"]))
			_skin_items[String(rec["id"])] = item
			_skin_rows[String(rec["id"])] = rows


func _on_skin_picked() -> void:
	var item := _left_tree.get_selected()
	if item != null and item.get_metadata(0) != null:
		_select_skin(String(item.get_metadata(0)), false)


func _select_skin(id: String, move_list := true) -> void:
	var rec := Board.find_skin(_skins, id)
	if rec.is_empty():
		return
	_current = rec
	var item: TreeItem = _skin_items.get(String(rec["id"]))
	if item != null and move_list and _left_tree.get_selected() != item:
		item.select(0)
		_left_tree.scroll_to_item(item)
	_rows.assign(_skin_rows.get(String(rec["id"]), []))
	_reviews = Review.load_entries(_real_review_path())
	_others = _same_body_clips(String(rec.get("character", rec["id"])))
	_note_edit.text = ""
	_result.text = _scratch_text("")
	_fill_rows()
	_clip_tree.clear()
	_clips_heading.text = _look.clips_empty_text
	_use_button.disabled = true
	_shared.set_context(_character_of_current(), &"", _body_type_of(_character_of_current()))
	var sum := Board.summarize(_rows)
	_name_label.text = "%s  (%s)" % [rec["id"], _look.count_format % [sum["filled"], sum["total"]]]
	_status.text = "" if _worn_skin_of(rec) != null and _worn_skin_of(rec).model_scene != null else _look.no_model_text
	await _show_skin(rec)
	if _selected_moment != &"":
		_select_moment(_selected_moment)


func _fill_rows() -> void:
	_right_tree.clear()
	_row_items.clear()
	var root := _right_tree.create_item()
	for i in _rows.size():
		var row: Dictionary = _rows[i]
		var status: StringName = row["status"]
		var color: Color = _look.mark_color(status)
		var item := _right_tree.create_item(root)
		item.set_icon(0, _swatch(color))
		item.set_text(0, String(row["label"]))
		var mark: String = _look.mark_label(status)
		if status == &"same" and String(row["same_as"]) != "":
			mark = "%s: %s" % [mark, row["same_as"]]
		elif status == &"borrowed" and String(row["from"]) != "":
			mark = "%s: %s" % [mark, row["from"]]
		item.set_text(1, mark)
		item.set_custom_color(1, color)
		item.set_text(2, String(row["clip"]) if String(row["clip"]) != "" else "-")
		item.set_custom_color(2, _look.muted_color)
		var tip: String = _look.mark_hint(status)
		if String(row["note"]) != "":
			tip += "\n" + String(row["note"])
		if String(row["via"]) != "":
			tip += "\n" + String(row["via"])
		for c in 3:
			item.set_tooltip_text(c, tip)
		item.set_metadata(0, i)
		_row_items.append(item)
	_apply_ticks()


func _on_moment_picked() -> void:
	var item := _right_tree.get_selected()
	if item != null and item.get_metadata(0) != null:
		_selected_moment = _rows[int(item.get_metadata(0))]["id"]
		_fill_clips()
		_play_selected()


## A click on the row that is already selected plays it again (the list does not report that itself).
func _on_moment_tree_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var item := _right_tree.get_item_at_position(event.position)
		if item != null and item == _right_tree.get_selected():
			_play_selected()


func _select_moment(id: StringName) -> void:
	for i in _rows.size():
		if _rows[i]["id"] == id:
			_selected_moment = id
			_row_items[i].select(0)
			_right_tree.scroll_to_item(_row_items[i])
			_fill_clips()
			_shared.set_context(_character_of_current(), id, _body_type_of(_character_of_current()))
			_play_selected()
			return


# =====================================================================
# Playing
# =====================================================================
func _play_selected() -> void:
	var row := _selected_row()
	if row.is_empty():
		_clip_length = 0.0
		return
	_play_clip(String(row["clip"]), String(row["label"]), _look.looping_ids.has(row["id"]))


## Plays `clip` on the model the way the battle does (idle, the clip, back to idle). A looping clip (a stagger loop)
## goes round and round until something else is played.
func _play_clip(clip: String, label: String, looping: bool) -> void:
	_clip_length = 0.0
	if clip == "":
		_status.text = _look.no_clip_text
		return
	if _view == null:
		return
	var length := _view.clip_length(StringName(clip))
	if length <= 0.0:
		_status.text = _look.model_lacks_clip_text % clip
		return
	_view.set_time_factor(_speed_slider.value)
	_view.play_callback(StringName(clip))
	_last_clip = clip
	_last_label = label
	_last_loop = looping
	if looping:
		var player := _animation_player()
		if player != null and player.has_animation(clip):
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	else:
		_clip_clock = 0.0
		_clip_length = length
	_status.text = _look.playing_format % [label, clip, length]


func _animation_player() -> AnimationPlayer:
	return _view.find_child("AnimationPlayer", true, false) as AnimationPlayer if _view != null else null


func _selected_row() -> Dictionary:
	for r in _rows:
		if r["id"] == _selected_moment:
			return r
	return {}


func _process(delta: float) -> void:
	if _clip_length <= 0.0 or not _repeat_check.button_pressed:
		return
	_clip_clock += delta
	var speed := maxf(_speed_slider.value, _look.speed_min)
	if _clip_clock >= (_clip_length + _look.repeat_gap_seconds) / speed:
		_play_clip(_last_clip, _last_label, _last_loop)


func _on_speed(value: float) -> void:
	_speed_value.text = "%.1fx" % value
	if _view != null:
		_view.set_time_factor(value)


# =====================================================================
# Refresh
# =====================================================================
## Runs `tools/pipeline.sh board` (the board writer) and reloads the file. From the Windows Godot it goes through wsl.exe.
func _on_refresh() -> void:
	var root := ProjectSettings.globalize_path("res://").rstrip("/")
	var command := "cd '%s' && python3 %s %s" % [root, _look.refresh_script, " ".join(_look.refresh_arguments)]
	var output := []
	var code := -1
	if OS.get_name() == "Windows":
		var wsl_root := "/mnt/%s%s" % [root.substr(0, 1).to_lower(), root.substr(2)]
		command = "cd '%s' && python3 %s %s" % [wsl_root, _look.refresh_script, " ".join(_look.refresh_arguments)]
		code = OS.execute("wsl.exe", ["sh", "-c", command], output, true)
	else:
		code = OS.execute("sh", ["-c", command], output, true)
	var keep: String = String(_current.get("id", ""))
	_load_board()
	if keep != "":
		_select_skin(String(keep))
	_board_note.text = _look.refresh_done_text if code == 0 else _look.refresh_failed_text


# =====================================================================
# The clip list and swapping a clip
# =====================================================================
## Fills the clip list for the selected moment: this character's clips, the stock library, then other characters' clips
## (same body type) that are not on this model yet.
func _fill_clips() -> void:
	_clip_tree.clear()
	_picked = {}
	_use_button.disabled = true
	var row := _selected_row()
	if row.is_empty():
		_clips_heading.text = _look.clips_empty_text
		return
	_clips_heading.text = _look.clips_heading_format % row["label"]
	var player := _animation_player()
	var names: Array = Array(player.get_animation_list()) if player != null else []
	_choices = Swap.clip_choices(names, _others)
	var root := _clip_tree.create_item()
	var headings := {"own": _look.group_own, "stock": _look.group_stock, "other": _look.group_others}
	var group := ""
	var head: TreeItem = null
	var current_item: TreeItem = null
	for i in _choices.size():
		var ch: Dictionary = _choices[i]
		if String(ch["group"]) != group:
			group = String(ch["group"])
			head = _clip_tree.create_item(root)
			head.set_text(0, String(headings[group]))
			head.set_custom_color(0, _look.heading_color)
			head.set_selectable(0, false)
			head.set_selectable(1, false)
		var item := _clip_tree.create_item(head)
		item.set_text(0, String(ch["clip"]))
		var where := _look.origin_own
		if group == "stock":
			where = _look.origin_stock
		elif group == "other":
			where = _look.origin_other_format % ch["owner"]
		var color := _look.text_color if bool(ch["available"]) else _look.unavailable_color
		if String(ch["clip"]) == String(row["clip"]):
			where = _look.playing_now_text
			color = _look.heading_color
			current_item = item
		item.set_text(1, where)
		item.set_custom_color(0, color)
		item.set_custom_color(1, color if where == _look.playing_now_text else _look.muted_color)
		item.set_metadata(0, i)
	if current_item != null:
		_clip_tree.scroll_to_item(current_item)


func _on_clip_picked() -> void:
	var item := _clip_tree.get_selected()
	if item == null or item.get_metadata(0) == null:
		return
	_picked = _choices[int(item.get_metadata(0))]
	var row := _selected_row()
	var clip := String(_picked["clip"])
	_use_button.disabled = not bool(_picked["available"]) or clip == String(row.get("clip", ""))
	if not bool(_picked["available"]):
		_result.text = _look.not_on_model_format % [clip, _picked["owner"]]
		return
	_result.text = ""
	_play_clip(clip, String(row.get("label", "")), _look.looping_ids.has(row.get("id", &"")))


func _on_use_pressed() -> void:
	if _picked.is_empty():
		_result.text = _look.pick_clip_text
		return
	_request_swap(String(_picked["clip"]))


## Swaps the selected moment's clip for `clip` and saves it into the skin; asks first when the owner marked the
## clip it plays now as good.
func _request_swap(clip: String) -> void:
	var row := _selected_row()
	if row.is_empty() or clip == "":
		return
	if Review.is_good(_reviews, row["id"], String(row["clip"])) and clip != String(row["clip"]):
		_pending_clip = clip
		_confirm.dialog_text = _look.confirm_format % [row["label"], row["clip"]]
		_confirm.popup_centered()
		return
	_do_swap(clip)


func _on_confirmed() -> void:
	var clip := _pending_clip
	_pending_clip = ""
	if clip != "":
		_do_swap(clip)


func _own_moves() -> Dictionary:
	var out := {}
	var data := Content.registry.character(StringName(_current.get("character", "")))
	if data != null:
		for pair in [["basic", data.basic], ["light", data.light], ["heavy", data.heavy], ["ultimate", data.ultimate]]:
			if pair[1] != null:
				out[pair[0]] = String((pair[1] as MoveData).id)
	return out


func _do_swap(clip: String) -> void:
	var row := _selected_row()
	var target := Swap.target_for(_look, row["id"], _current, _own_moves())
	if target.has("error"):
		_result.text = _look.cannot_swap_format % target["error"]
		return
	var path := _skin_write_path()
	var patched := Swap.patch_text(FileAccess.get_file_as_string(path), target, clip)
	if bool(patched["changed"]):
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			_result.text = "Could not write %s (error %d)." % [path, FileAccess.get_open_error()]
			return
		f.store_string(String(patched["text"]))
		f.close()
		print("workshop: wrote ", ProjectSettings.globalize_path(path))
		if not _scratch:
			_remember_in_memory(target, clip)
	# the row now shows (and plays) the new clip
	row["clip"] = clip
	row["status"] = &"borrowed" if clip.begins_with("stock/") else &"own"
	row["from"] = "stock library" if clip.begins_with("stock/") else ""
	row["same_as"] = ""
	row["via"] = "changed in the workshop"
	row["note"] = ""
	var sum := Board.summarize(_rows)
	var color: Color = _look.summary_color(sum["summary"])
	var left_item: TreeItem = _skin_items.get(String(_current["id"]))
	if left_item != null:
		left_item.set_icon(0, _swatch(color))
		left_item.set_text(1, _look.count_format % [sum["filled"], sum["total"]])
		left_item.set_custom_color(1, color)
	_name_label.text = "%s  (%s)" % [_current["id"], _look.count_format % [sum["filled"], sum["total"]]]
	_fill_rows()
	_select_moment(row["id"])
	_result.text = _look.swap_saved_format % [row["label"], clip] + _scratch_text(" ")


## The shared skin in memory follows the file, so a refresh of the lists does not show the old clip again.
func _remember_in_memory(target: Dictionary, clip: String) -> void:
	var skin := _skin_of(_current)
	if skin == null:
		return
	match String(target["kind"]):
		"field":
			skin.set(String(target["key"]), StringName(clip))
		"moments":
			skin.moments[StringName(target["key"])] = StringName(clip)
		"move":
			var list: Array = skin.move_anims.get(StringName(target["key"]), [])
			if list.is_empty():
				list.append(StringName(clip))
			else:
				list[0] = StringName(clip)
			skin.move_anims[StringName(target["key"])] = list


## Where the swap is written: the real skin file, or in scratch mode a copy of it (made once per run).
func _skin_write_path() -> String:
	var real := "%s/%s.tres" % [_look.skins_dir, _current["id"]]
	if not _scratch:
		return real
	var copy := "%s/skins/%s.tres" % [_look.scratch_dir, _current["id"]]
	if not FileAccess.file_exists(copy) or not _scratch_clean:
		DirAccess.make_dir_recursive_absolute(copy.get_base_dir())
		var f := FileAccess.open(copy, FileAccess.WRITE)
		f.store_string(FileAccess.get_file_as_string(real))
		f.close()
		_scratch_clean = true
	return copy


## Other characters with the same body type (content/body_profiles) and the clips each of them has.
func _same_body_clips(character: String) -> Dictionary:
	var out := {}
	var mine := _body_type_of(character)
	if mine == &"":
		return out
	for file in DirAccess.get_files_at(_look.profiles_dir):
		if not file.ends_with(".tres") or file == "body_types.tres":
			continue
		var who := file.get_basename()
		if who == character or _body_type_of(who) != mine:
			continue
		var json = JSON.parse_string(FileAccess.get_file_as_string("%s/%s/clips.json" % [_look.pipeline_dir, who]))
		var names := Swap.clip_names_from_json(json) if json is Dictionary else []
		if not names.is_empty():
			out[who] = names
	return out


func _body_type_of(character: String) -> StringName:
	var path := "%s/%s.tres" % [_look.profiles_dir, character]
	if not ResourceLoader.exists(path):
		return &""
	var profile := load(path) as BodyProfile
	return profile.body_type if profile != null else &""


# =====================================================================
# Good / Something's wrong
# =====================================================================
func _scratch_text(prefix: String) -> String:
	return prefix + _look.scratch_note.strip_edges() if _scratch else ""


func _character_of_current() -> String:
	return String(_current.get("character", _current.get("id", "")))


func _real_review_path() -> String:
	return _look.review_path_format % _character_of_current()


## Where notes are written: pipeline/<character>/review.json, or in scratch mode a file under the scratch folder.
func _review_write_path() -> String:
	if not _scratch:
		return _real_review_path()
	return "%s/review_%s.json" % [_look.scratch_dir, _character_of_current()]


func _on_good_pressed() -> void:
	var row := _selected_row()
	if row.is_empty() or String(row["clip"]) == "":
		_result.text = _look.no_clip_text
		return
	_reviews = Review.with_good(_reviews, row["id"], String(row["clip"]), String(_current["id"]), Review.now_text())
	_save_reviews()
	_apply_ticks()
	_result.text = _look.good_saved_format % [row["label"], row["clip"]] + _scratch_text(" ")


func _on_wrong_pressed() -> void:
	var row := _selected_row()
	if row.is_empty() or String(row["clip"]) == "":
		_result.text = _look.no_clip_text
		return
	var note := _note_edit.text.strip_edges()
	if note == "":
		_result.text = _look.wrong_needs_note_text
		return
	_reviews = Review.with_wrong(_reviews, row["id"], String(row["clip"]), note, String(_current["id"]), Review.now_text())
	_save_reviews()
	_apply_ticks()
	_note_edit.text = ""
	_result.text = _look.wrong_saved_format % row["label"] + _scratch_text(" ")


func _save_reviews() -> void:
	var path := _review_write_path()
	var err := Review.save_entries(path, _reviews)
	if err != OK:
		_result.text = "Could not write %s (error %d)." % [path, err]
		return
	print("workshop: wrote ", ProjectSettings.globalize_path(path))


## The tick next to every moment the owner marked good for the clip it plays now.
func _apply_ticks() -> void:
	for i in _row_items.size():
		var row: Dictionary = _rows[i]
		var good := Review.is_good(_reviews, row["id"], String(row["clip"]))
		_row_items[i].set_icon(1, _tick if good else null)
		if good:
			_row_items[i].set_tooltip_text(1, _look.tick_hint)


# =====================================================================
# Capture-only options
# =====================================================================
## `--good=1`, `--swap=<clip>`, `--note=<text>`, `--wrong=1`, in that order, after `--select` has picked a moment.
func _capture_actions() -> void:
	if _args.has("shared-set"):  # capture only: pick that set and press "Apply whole set" (dry run, the popup opens)
		_shared.apply_set_named(String(_args["shared-set"]))
	if _args.has("good"):
		_on_good_pressed()
	if _args.has("swap"):
		for item in _all_clip_items():
			if _choices[int(item.get_metadata(0))]["clip"] == _args["swap"]:
				_picked = _choices[int(item.get_metadata(0))]
				item.select(0)  # shows it picked and previews it
				break
		_on_use_pressed()
	if _args.has("note"):
		_note_edit.text = String(_args["note"])
	if _args.has("wrong"):
		_on_wrong_pressed()


func _all_clip_items() -> Array[TreeItem]:
	var out: Array[TreeItem] = []
	var root := _clip_tree.get_root()
	if root == null:
		return out
	for head in root.get_children():
		for item in head.get_children():
			out.append(item)
	return out

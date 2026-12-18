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

const Board := preload("res://tools/viewer/workshop_board.gd")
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

var _left_tree: Tree
var _right_tree: Tree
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
	_yaw = deg_to_rad(_look.camera_yaw_degrees)
	_pitch = deg_to_rad(_look.camera_pitch_degrees)
	_dist = _look.camera_distance
	get_window().title = _look.title
	theme = _make_theme()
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
			_select_skin(String(rec["id"]))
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
	sel.bg_color.a = 0.28
	t.set_stylebox("selected", "Tree", sel)
	t.set_stylebox("selected_focus", "Tree", sel)
	return t


func _flat(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_content_margin_all(_look.row_gap)
	return s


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

	# --- right: the moments, then what the marks mean
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(_look.right_width, 0)
	root.add_child(right)
	right.add_child(_heading(_look.moments_heading))
	_right_tree = _make_tree(3, _look.right_column_ratios)
	_right_tree.item_selected.connect(_on_moment_picked)
	_right_tree.gui_input.connect(_on_moment_tree_input)
	right.add_child(_right_tree)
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
			var rows := Board.rows_for(rec, _look, _skin_of(rec))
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
	_fill_rows()
	var sum := Board.summarize(_rows)
	_name_label.text = "%s  (%s)" % [rec["id"], _look.count_format % [sum["filled"], sum["total"]]]
	_status.text = "" if _skin_of(rec) != null and _skin_of(rec).model_scene != null else _look.no_model_text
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


func _on_moment_picked() -> void:
	var item := _right_tree.get_selected()
	if item != null and item.get_metadata(0) != null:
		_selected_moment = _rows[int(item.get_metadata(0))]["id"]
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
			_play_selected()
			return


# =====================================================================
# Playing
# =====================================================================
func _play_selected() -> void:
	_clip_length = 0.0
	var row := _selected_row()
	if row.is_empty():
		return
	var clip := String(row["clip"])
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
	_clip_clock = 0.0
	_clip_length = length
	_status.text = _look.playing_format % [row["label"], clip, length]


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
		_play_selected()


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

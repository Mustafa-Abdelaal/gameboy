extends Control
## Character viewer: a window to inspect a 3D model and its animations.
## Launch with tools/viewer.sh (see docs/pipeline/viewer.md). Not part of the game.
##
## Options after "--":  --model=<character id | file path>   --shot=<out.png>  (test mode)
##   --skin=<look name>  --tab=model|animations  --sub=pieces|skeleton|pipeline  --clip=<name>  --time=<seconds>
##   --skeleton=1  --select=<piece name>  --bone=<bone name>  --turn=1  --wire=1  --flat=1

const H := preload("res://tools/viewer/viewer_helpers.gd")

# ---- look and feel (tool constants, not gameplay) ----
const WINDOW_SIZE := Vector2i(1500, 900)
const LEFT_PANEL_WIDTH := 450
const TREE_HEIGHT := 140
const BG_COLOR := Color(0.30, 0.32, 0.35)
const GRID_HALF_SIZE := 5.0
const GRID_STEP := 0.5
const GRID_COLOR := Color(0.45, 0.47, 0.5)
const GRID_MAJOR_COLOR := Color(0.62, 0.64, 0.68)
const RULER_HEIGHT := 1.8
const RULER_TICK := 0.1
const RULER_GAP := 0.35
const RULER_COLOR := Color(1.0, 0.85, 0.3)
const HIGHLIGHT_COLOR := Color(1.0, 0.0, 0.8)
const BONE_COLOR := Color(0.3, 1.0, 0.5)
const JOINT_COLOR := Color(1.0, 1.0, 1.0)
const JOINT_SIZE := 0.012
const SELECTED_JOINT_SIZE := 0.04
const FLAT_COLOR := Color(0.72, 0.72, 0.72)
const CAMERA_FOV := 35.0
const ORBIT_SPEED := 0.006
const PAN_SPEED := 0.0016
const ZOOM_STEP := 1.12
const MIN_PITCH := -1.45
const MAX_PITCH := 1.45
const THREE_QUARTER_YAW := 0.65
const THREE_QUARTER_PITCH := 0.2
const DEFAULT_PITCH := 0.12
const FIT_MARGIN := 1.15
const SPEED_MIN := 0.1
const SPEED_MAX := 2.0
const SETTLE_FRAMES := 12
const WARN_FEET_OFFSET := 0.02
const CHECK_SIZE := 16
const FOUND_COLOR := Color(0.55, 0.9, 0.55)
const WARN_COLOR := Color(1.0, 0.8, 0.4)
const BAD_COLOR := Color(1.0, 0.5, 0.5)
const MUTED_COLOR := Color(0.65, 0.65, 0.65)

enum PlayState { STOPPED, PLAYING, PAUSED }

var _args := {}

# 3D
var _vp: SubViewport
var _cam: Camera3D
var _world: Node3D
var _pivot: Node3D
var _grid_root: Node3D
var _ruler_root: Node3D
var _skel_overlay: MeshInstance3D
var _bone_label: Label3D
var _yaw := 0.0
var _pitch := DEFAULT_PITCH
var _dist := 3.0
var _target := Vector3(0, 0.9, 0)
var _drag_mode := 0

# model state
var _model: Node3D
var _model_label := ""
var _pipeline_id := ""
var _meshes: Array[MeshInstance3D] = []
var _skeletons: Array[Skeleton3D] = []
var _tri_cache := {}
var _turned := false
var _bone_to_humanoid := {}  # custom bone name -> humanoid name, from bonemap.json
var _selected_mesh: MeshInstance3D
var _selected_bone := -1
var _highlight_mat: StandardMaterial3D
var _flat_mat: StandardMaterial3D
var _bounds := AABB()

# animation state
var _clips: Array = []  # of {player, key, label, length, loops}
var _clip_index := -1
var _state := PlayState.STOPPED
var _play_all := false
var _speed := 1.0
var _time := 0.0

# ui
var _picker: OptionButton
var _picker_paths: Array[String] = []
var _picker_building := false
# skins (looks) of the open character
var _skin_row: HBoxContainer
var _skin_picker: OptionButton
var _skin_entries: Array = []  # of {name, scene}
var _skin_ref_bones := PackedStringArray()
var _skin_switching := false
var _tabs: TabContainer
var _sub_tabs: TabContainer
var _facts: Label
var _msg: Label
var _piece_tree: Tree
var _piece_info: Label
var _bone_tree: Tree
var _bone_info: Label
var _bone_items := {}
var _pipe_box: VBoxContainer
var _clip_tree: Tree
var _transport: PanelContainer
var _scrub: HSlider
var _time_label: Label
var _play_btn: Button
var _loop_check: CheckBox
var _speed_label: Label
var _numbers: Label
var _chk_skeleton: CheckBox
var _chk_textures: CheckBox
var _chk_wire: CheckBox
var _file_dialog: FileDialog
var _updating_ui := false


func _init() -> void:
	# Must be set before any viewport exists, or wireframe view shows nothing.
	RenderingServer.set_debug_generate_wireframes(true)


func _ready() -> void:
	_args = _parse_args()
	var win := get_window()
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	win.size = WINDOW_SIZE
	win.title = "Character viewer"
	win.move_to_center()
	win.files_dropped.connect(func(files: PackedStringArray) -> void:
		if not files.is_empty():
			open_model(files[0]))
	_highlight_mat = StandardMaterial3D.new()
	_highlight_mat.albedo_color = Color(HIGHLIGHT_COLOR, 0.85)
	_highlight_mat.emission_enabled = true
	_highlight_mat.emission = HIGHLIGHT_COLOR
	_highlight_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_highlight_mat.no_depth_test = true
	_flat_mat = StandardMaterial3D.new()
	_flat_mat.albedo_color = FLAT_COLOR
	_flat_mat.roughness = 1.0
	theme = _make_theme()
	_build_ui()
	_build_world()
	_fill_picker()
	if _args.has("model"):
		open_model(String(_args["model"]))
	else:
		_say("Pick a character in the list, or press 'Open file...' to look at any .glb or .gltf model.")
	if _args.has("shot"):
		_run_screenshot.call_deferred()


## The default unchecked box is almost invisible on a dark panel; give it a light outline.
func _make_theme() -> Theme:
	var img := Image.create(CHECK_SIZE, CHECK_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.2, 0.2, 0.22))
	for i in CHECK_SIZE:
		for w in 2:
			for xy in [Vector2i(i, w), Vector2i(i, CHECK_SIZE - 1 - w), Vector2i(w, i), Vector2i(CHECK_SIZE - 1 - w, i)]:
				img.set_pixelv(xy, MUTED_COLOR)
	var tex := ImageTexture.create_from_image(img)
	var t := Theme.new()
	t.set_icon("unchecked", "CheckBox", tex)
	t.set_icon("unchecked", "Tree", tex)
	return t


func _parse_args() -> Dictionary:
	var r := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			r[p[0]] = p[1]
	return r


# =====================================================================
# UI
# =====================================================================
func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.17, 0.19)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	# --- left panel
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(LEFT_PANEL_WIDTH, 0)
	root.add_child(left)
	var pick_row := HBoxContainer.new()
	left.add_child(pick_row)
	_picker = OptionButton.new()
	_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_picker.item_selected.connect(_on_picker_selected)
	pick_row.add_child(_picker)
	pick_row.add_child(_button("Open file...", _on_open_file))
	_skin_row = HBoxContainer.new()
	_skin_row.visible = false
	left.add_child(_skin_row)
	var skin_label := Label.new()
	skin_label.text = "Look (skin):"
	_skin_row.add_child(skin_label)
	_skin_picker = OptionButton.new()
	_skin_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skin_picker.item_selected.connect(_on_skin_selected)
	_skin_row.add_child(_skin_picker)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tab_changed.connect(_on_tab_changed)
	left.add_child(_tabs)
	_build_model_tab()
	_build_anim_tab()

	# --- right: toolbar, 3D view, transport
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(right)
	var bar := HBoxContainer.new()
	right.add_child(bar)
	bar.add_child(_button("Front", func() -> void: _set_view(0.0, DEFAULT_PITCH)))
	bar.add_child(_button("Side", func() -> void: _set_view(PI * 0.5, DEFAULT_PITCH)))
	bar.add_child(_button("Back", func() -> void: _set_view(PI, DEFAULT_PITCH)))
	bar.add_child(_button("3/4", func() -> void: _set_view(THREE_QUARTER_YAW, THREE_QUARTER_PITCH)))
	bar.add_child(_button("Reset view", func() -> void: _set_view(0.0, DEFAULT_PITCH)))
	var turn := _button("Turn 180°", _on_turn)
	turn.tooltip_text = "Spins the model around in this window only. Nothing is saved."
	bar.add_child(turn)
	_msg = Label.new()
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_msg)

	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.gui_input.connect(_on_view_input)
	right.add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.handle_input_locally = false
	svc.add_child(_vp)

	_transport = PanelContainer.new()
	right.add_child(_transport)
	var tv := VBoxContainer.new()
	_transport.add_child(tv)
	_scrub = HSlider.new()
	_scrub.min_value = 0.0
	_scrub.max_value = 1.0
	_scrub.step = 1.0 / H.FPS
	_scrub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scrub.focus_mode = Control.FOCUS_NONE
	_scrub.value_changed.connect(_on_scrub)
	tv.add_child(_scrub)
	var row := HBoxContainer.new()
	tv.add_child(row)
	_play_btn = _button("Play", _on_play_pause)
	row.add_child(_play_btn)
	row.add_child(_button("Stop", _on_stop))
	row.add_child(_button("< Frame", func() -> void: _step_frames(-1)))
	row.add_child(_button("Frame >", func() -> void: _step_frames(1)))
	_loop_check = CheckBox.new()
	_loop_check.text = "Loop"
	_loop_check.focus_mode = Control.FOCUS_NONE
	_loop_check.toggled.connect(_on_loop_toggled)
	row.add_child(_loop_check)
	row.add_child(_button("Play all in a row", _on_play_all))
	var sp := Label.new()
	sp.text = "  Speed"
	row.add_child(sp)
	var speed := HSlider.new()
	speed.min_value = SPEED_MIN
	speed.max_value = SPEED_MAX
	speed.step = 0.05
	speed.value = 1.0
	speed.custom_minimum_size = Vector2(110, 0)
	speed.focus_mode = Control.FOCUS_NONE
	speed.value_changed.connect(_on_speed)
	row.add_child(speed)
	_speed_label = Label.new()
	_speed_label.text = "1.0x"
	row.add_child(_speed_label)
	_time_label = Label.new()
	_time_label.text = "No animation"
	tv.add_child(_time_label)
	_numbers = Label.new()
	_numbers.add_theme_color_override("font_color", MUTED_COLOR)
	tv.add_child(_numbers)
	_transport.visible = false

	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.use_native_dialog = true
	_file_dialog.title = "Open a 3D model"
	_file_dialog.filters = PackedStringArray(["*.glb, *.gltf ; 3D models (glb, gltf)"])
	_file_dialog.file_selected.connect(func(p: String) -> void: open_model(p))
	_file_dialog.size = Vector2i(900, 600)
	add_child(_file_dialog)


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _check(text: String, cb: Callable, on: bool = false) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = on
	c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(cb)
	return c


func _build_model_tab() -> void:
	var page := VBoxContainer.new()
	page.name = "Model"
	_tabs.add_child(page)
	_facts = Label.new()
	_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_facts.text = "No model loaded."
	page.add_child(_facts)
	page.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 2
	page.add_child(grid)
	_chk_textures = _check("Show textures", _on_textures_toggled, true)
	_chk_textures.tooltip_text = "Off = plain grey, so you can judge the shape without paint."
	grid.add_child(_chk_textures)
	_chk_wire = _check("Wireframe", _on_wire_toggled)
	_chk_wire.tooltip_text = "Shows the triangles the model is made of."
	grid.add_child(_chk_wire)
	_chk_skeleton = _check("Show skeleton", func(_on: bool) -> void: pass)
	_chk_skeleton.tooltip_text = "Draws the bones (green lines) and joints (white dots) over the model."
	grid.add_child(_chk_skeleton)
	grid.add_child(_button("Rest pose", _on_rest_pose))

	_sub_tabs = TabContainer.new()
	_sub_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_sub_tabs)

	var pieces := VBoxContainer.new()
	pieces.name = "Pieces"
	_sub_tabs.add_child(pieces)
	var hint := Label.new()
	hint.text = "Tick = shown. Click a piece to light it up in pink."
	hint.add_theme_color_override("font_color", MUTED_COLOR)
	pieces.add_child(hint)
	_piece_tree = Tree.new()
	_piece_tree.columns = 2
	_piece_tree.hide_root = true
	_piece_tree.column_titles_visible = true
	_piece_tree.set_column_title(0, "Piece")
	_piece_tree.set_column_title(1, "Triangles")
	_piece_tree.set_column_expand(1, false)
	_piece_tree.set_column_custom_minimum_width(1, 90)
	_piece_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_piece_tree.custom_minimum_size = Vector2(0, TREE_HEIGHT)
	_piece_tree.item_selected.connect(_on_piece_selected)
	_piece_tree.nothing_selected.connect(_on_piece_deselected)
	_piece_tree.item_edited.connect(_on_piece_edited)
	pieces.add_child(_piece_tree)
	_piece_info = Label.new()
	_piece_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_piece_info.text = "No piece selected."
	pieces.add_child(_piece_info)
	var prow := HBoxContainer.new()
	pieces.add_child(prow)
	prow.add_child(_button("Copy name", _on_copy_piece))
	prow.add_child(_button("Hide all but selected", _on_hide_others))
	prow.add_child(_button("Show all", _on_show_all))

	var bones := VBoxContainer.new()
	bones.name = "Skeleton"
	_sub_tabs.add_child(bones)
	var bhint := Label.new()
	bhint.text = "Click a bone to mark it in the 3D view."
	bhint.add_theme_color_override("font_color", MUTED_COLOR)
	bones.add_child(bhint)
	_bone_tree = Tree.new()
	_bone_tree.hide_root = true
	_bone_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bone_tree.custom_minimum_size = Vector2(0, TREE_HEIGHT)
	_bone_tree.item_selected.connect(_on_bone_selected)
	bones.add_child(_bone_tree)
	_bone_info = Label.new()
	_bone_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bone_info.text = "No bone selected."
	bones.add_child(_bone_info)

	var pipe_scroll := ScrollContainer.new()
	pipe_scroll.name = "Pipeline"
	_sub_tabs.add_child(pipe_scroll)
	_pipe_box = VBoxContainer.new()
	_pipe_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pipe_scroll.add_child(_pipe_box)


func _build_anim_tab() -> void:
	var page := VBoxContainer.new()
	page.name = "Animations"
	_tabs.add_child(page)
	var hint := Label.new()
	hint.text = "Click an animation to play it.\nSpace = play/pause, Left/Right = one frame, Up/Down = previous/next animation."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", MUTED_COLOR)
	page.add_child(hint)
	_clip_tree = Tree.new()
	_clip_tree.columns = 3
	_clip_tree.hide_root = true
	_clip_tree.column_titles_visible = true
	_clip_tree.set_column_title(0, "Animation")
	_clip_tree.set_column_title(1, "Length")
	_clip_tree.set_column_title(2, "Loops")
	_clip_tree.set_column_expand(1, false)
	_clip_tree.set_column_expand(2, false)
	_clip_tree.set_column_custom_minimum_width(1, 80)
	_clip_tree.set_column_custom_minimum_width(2, 60)
	_clip_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_clip_tree.item_selected.connect(_on_clip_selected)
	page.add_child(_clip_tree)


# =====================================================================
# 3D world
# =====================================================================
func _build_world() -> void:
	_world = Node3D.new()
	_vp.add_child(_world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.87, 0.9)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, 30, 0)
	key.light_energy = 1.0
	_world.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, 210, 0)
	fill.light_energy = 0.5
	_world.add_child(fill)
	_pivot = Node3D.new()
	_world.add_child(_pivot)
	_cam = Camera3D.new()
	_cam.fov = CAMERA_FOV
	_world.add_child(_cam)
	_cam.current = true

	_grid_root = Node3D.new()
	_world.add_child(_grid_root)
	var grid := ImmediateMesh.new()
	grid.surface_begin(Mesh.PRIMITIVE_LINES, _line_material())
	var steps := int(GRID_HALF_SIZE / GRID_STEP)
	for i in range(-steps, steps + 1):
		var c := GRID_MAJOR_COLOR if i % int(1.0 / GRID_STEP) == 0 else GRID_COLOR
		var p := i * GRID_STEP
		_line(grid, Vector3(p, 0, -GRID_HALF_SIZE), Vector3(p, 0, GRID_HALF_SIZE), c)
		_line(grid, Vector3(-GRID_HALF_SIZE, 0, p), Vector3(GRID_HALF_SIZE, 0, p), c)
	grid.surface_end()
	var gm := MeshInstance3D.new()
	gm.mesh = grid
	gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grid_root.add_child(gm)

	_ruler_root = Node3D.new()
	_world.add_child(_ruler_root)

	_skel_overlay = MeshInstance3D.new()
	_skel_overlay.mesh = ImmediateMesh.new()
	_skel_overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(_skel_overlay)
	_bone_label = Label3D.new()
	_bone_label.fixed_size = true
	_bone_label.pixel_size = 0.0007
	_bone_label.no_depth_test = true
	_bone_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bone_label.modulate = HIGHLIGHT_COLOR.lightened(0.5)
	_bone_label.outline_size = 8
	_bone_label.visible = false
	_world.add_child(_bone_label)
	_update_camera()


func _line_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	return m


func _line(mesh: ImmediateMesh, a: Vector3, b: Vector3, c: Color) -> void:
	mesh.surface_set_color(c)
	mesh.surface_add_vertex(a)
	mesh.surface_set_color(c)
	mesh.surface_add_vertex(b)


func _build_ruler() -> void:
	for c in _ruler_root.get_children():
		c.free()
	var x := _bounds.position.x - RULER_GAP
	var z := _bounds.get_center().z
	var mat := _line_material()
	mat.no_depth_test = true
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	_line(im, Vector3(x, 0, z), Vector3(x, RULER_HEIGHT, z), RULER_COLOR)
	var ticks := int(round(RULER_HEIGHT / RULER_TICK))
	for i in range(0, ticks + 1):
		var y := i * RULER_TICK
		var length := RULER_TICK if i % 5 == 0 else RULER_TICK * 0.5
		_line(im, Vector3(x, y, z), Vector3(x + length, y, z), RULER_COLOR)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	_ruler_root.add_child(mi)
	for entry in [[0.0, "0"], [0.5, "0.5 m"], [1.0, "1.0 m"], [1.5, "1.5 m"], [RULER_HEIGHT, "1.8 m"]]:
		var l := Label3D.new()
		l.text = entry[1]
		l.fixed_size = true
		l.pixel_size = 0.0006
		l.no_depth_test = true
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.modulate = RULER_COLOR
		l.outline_size = 6
		l.position = Vector3(x - 0.05, entry[0], z)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_ruler_root.add_child(l)


# ---- camera ----
func _update_camera() -> void:
	var dir := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	_cam.position = _target + dir * _dist
	_cam.look_at(_target, Vector3.UP)


func _set_view(yaw: float, pitch: float) -> void:
	_yaw = yaw
	_pitch = pitch
	_fit()


func _fit() -> void:
	var size := _bounds.size
	var radius := maxf(size.length() * 0.5, 0.2)
	_target = _bounds.get_center() if _model != null else Vector3(0, 0.9, 0)
	_dist = radius / sin(deg_to_rad(CAMERA_FOV) * 0.5) * FIT_MARGIN * 0.8
	_cam.near = maxf(_dist * 0.01, 0.005)
	_cam.far = maxf(_dist * 30.0, 100.0)
	_update_camera()


func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_dist = maxf(_dist / ZOOM_STEP, 0.05)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_dist *= ZOOM_STEP
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.double_click:
			_set_view(_yaw, _pitch)
		elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE \
				or mb.button_index == MOUSE_BUTTON_RIGHT:
			_drag_mode = mb.button_index if mb.pressed else 0
		_update_camera()
	elif event is InputEventMouseMotion and _drag_mode != 0:
		var mm := event as InputEventMouseMotion
		if _drag_mode == MOUSE_BUTTON_LEFT:
			_yaw -= mm.relative.x * ORBIT_SPEED
			_pitch = clampf(_pitch + mm.relative.y * ORBIT_SPEED, MIN_PITCH, MAX_PITCH)
		else:
			var b := _cam.global_transform.basis
			_target += (-b.x * mm.relative.x + b.y * mm.relative.y) * _dist * PAN_SPEED
		_update_camera()


# =====================================================================
# Picking and loading models
# =====================================================================
func _fill_picker() -> void:
	_picker_building = true
	_picker.clear()
	_picker_paths.clear()
	_picker.add_item("(choose a character)")
	_picker_paths.append("")
	var seen := {}
	# characters that finished the pipeline
	var pdirs := DirAccess.get_directories_at("res://pipeline")
	pdirs.sort()
	for id in pdirs:
		var scene := "res://assets/characters/%s/%s_model.tscn" % [id, id]
		var st := _read_json("res://pipeline/%s/status.json" % id)
		var steps: Dictionary = st.get("steps", {})
		if steps.has("model") and ResourceLoader.exists(scene):
			_picker.add_item("%s  (pipeline)" % id)
			_picker_paths.append(scene)
			seen[scene] = true
	# any other finished model scene in assets/characters
	var found: Array[String] = []
	_collect_model_scenes("res://assets/characters", found, 2)
	found.sort()
	for p in found:
		if not seen.has(p):
			_picker.add_item("%s  (existing files)" % p.get_file().replace("_model.tscn", ""))
			_picker_paths.append(p)
	_picker_building = false


func _collect_model_scenes(dir: String, out: Array[String], depth: int) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with("_model.tscn"):
			out.append(dir.path_join(f))
	if depth > 0:
		for d in DirAccess.get_directories_at(dir):
			_collect_model_scenes(dir.path_join(d), out, depth - 1)


func _on_picker_selected(i: int) -> void:
	if _picker_building or i <= 0:
		return
	open_model(_picker_paths[i])


func _on_open_file() -> void:
	_file_dialog.popup_centered()


## Opens a character id, a res:// scene, or a file path (.glb/.gltf at minimum).
func open_model(what: String) -> void:
	var path := what.strip_edges()
	# a character id?
	var idx := -1
	for i in range(1, _picker_paths.size()):
		var p := _picker_paths[i]
		if p == path or p.get_file().replace("_model.tscn", "") == path:
			idx = i
	if idx > 0:
		_load_scene(_picker_paths[idx], path)
		return
	var ext := path.get_extension().to_lower()
	if ext == "tscn" or ext == "scn":
		_load_scene(path, path)
	elif ext == "glb" or ext == "gltf":
		_load_gltf(path)
	elif ext == "fbx" or ext == "obj" or ext == "blend" or ext == "dae":
		_fail("Cannot open ." + ext + " files here. In Blender use File > Export > glTF 2.0 (.glb) and open that file.")
	else:
		_fail("Don't know '%s'. Give a character name from the list, or a .glb / .gltf file." % path)


func _load_scene(path: String, label: String) -> void:
	var ps := load(path) as PackedScene
	if ps == null:
		_fail("Could not load %s." % path)
		return
	var node := ps.instantiate() as Node3D
	if node == null:
		_fail("%s is not a 3D scene." % path)
		return
	_set_model(node, path.get_file().get_basename().replace("_model", ""), path)


func _load_gltf(path: String) -> void:
	var abs_path := ProjectSettings.globalize_path(path) if path.begins_with("res://") else path
	if not FileAccess.file_exists(abs_path):
		# a path relative to the repo folder
		var rel := ProjectSettings.globalize_path("res://").path_join(path)
		if FileAccess.file_exists(rel):
			abs_path = rel
		else:
			_fail("File not found: %s" % path)
			return
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(abs_path, state, 0, abs_path.get_base_dir())
	if err != OK:
		_fail("Godot could not read this file (error %d). It may be damaged, or use a feature Godot does not support." % err)
		return
	var node := doc.generate_scene(state) as Node3D
	if node == null:
		_fail("The file was read, but it holds no 3D model.")
		return
	_set_model(node, abs_path.get_file().get_basename(), abs_path)


func _fail(text: String) -> void:
	_say(text, BAD_COLOR)
	push_warning("viewer: " + text)


func _say(text: String, color: Color = Color.WHITE) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", color)


func _set_model(node: Node3D, label: String, source: String) -> void:
	if _model != null:
		_pivot.remove_child(_model)
		_model.free()
	_model = node
	_model_label = label
	_turned = false
	_pivot.rotation = Vector3.ZERO
	_pivot.add_child(_model)
	_tri_cache.clear()
	_selected_mesh = null
	_selected_bone = -1
	_clip_index = -1
	_state = PlayState.STOPPED
	_play_all = false
	_bone_label.visible = false
	_meshes.clear()
	_skeletons.clear()
	for m in _model.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(m as MeshInstance3D)
	for s in _model.find_children("*", "Skeleton3D", true, false):
		_skeletons.append(s as Skeleton3D)
	# which pipeline folder does this belong to?
	_pipeline_id = ""
	var rx := RegEx.create_from_string("assets/characters/([^/]+)/")
	var mt := rx.search(source.replace("\\", "/"))
	if mt != null and DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://pipeline/" + mt.get_string(1))):
		_pipeline_id = mt.get_string(1)
	elif DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://pipeline/" + label.replace("_model", ""))) \
			and not source.begins_with("/") and ":" not in source:
		_pipeline_id = label
	_load_bonemap()
	_apply_display_toggles()
	_refresh_bounds()
	_build_ruler()
	_fill_pieces()
	_fill_bones()
	_fill_pipeline()
	_fill_clips()
	_refresh_facts()
	_fit()
	_say("Loaded %s." % label, FOUND_COLOR)
	if not _skin_switching:
		_fill_skins(source)
	get_window().title = "Character viewer - " + label
	_update_transport_visibility()


## Looks the open character has: every content/skins/*.tres whose model scene sits in assets/characters/<id>/.
## One look = no dropdown. `--skin=<name>` starts on one of them.
func _fill_skins(source: String) -> void:
	_skin_entries.clear()
	_skin_picker.clear()
	_skin_row.visible = false
	var rx := RegEx.create_from_string("^res://assets/characters/([^/]+)/")
	var mt := rx.search(source)
	if mt == null:
		return
	var cid := mt.get_string(1)
	var files := DirAccess.get_files_at("res://content/skins")
	files.sort()
	for f in files:
		if not f.ends_with(".tres"):
			continue
		var sd := load("res://content/skins/" + f) as SkinData
		if sd == null or sd.model_scene == null or not H.skin_belongs(cid, sd.model_scene.resource_path):
			continue
		_skin_entries.append({"name": H.skin_short_name(cid, String(sd.id)),
				"scene": sd.model_scene.resource_path, "text": sd.display_name})
	if _skin_entries.size() < 2:
		_skin_entries.clear()
		return
	_skin_ref_bones = _bone_names()
	var cur := 0
	for i in _skin_entries.size():
		_skin_picker.add_item(String(_skin_entries[i]["text"]))
		if String(_skin_entries[i]["scene"]) == source:
			cur = i
	_skin_picker.select(cur)
	_skin_row.visible = true
	if _args.has("skin"):
		var want_name := String(_args["skin"])
		var want := H.find_skin_index(_skin_entries, want_name)
		_args.erase("skin")
		if want >= 0 and want != cur:
			_skin_picker.select(want)
			_on_skin_selected(want)
		elif want < 0:
			_fail("This character has no look called '%s'." % want_name)


## Swaps the shown model for another look and plays the same clip again.
func _on_skin_selected(i: int) -> void:
	if i < 0 or i >= _skin_entries.size():
		return
	var clip_label := ""
	if _clip_index >= 0 and _clip_index < _clips.size():
		clip_label = String(_clips[_clip_index]["label"])
	var was_playing := _state == PlayState.PLAYING
	var entries := _skin_entries.duplicate()
	var ref := _skin_ref_bones
	var scene := String(entries[i]["scene"])
	_skin_switching = true
	_load_scene(scene, scene)
	_skin_switching = false
	_skin_entries = entries
	_skin_ref_bones = ref
	if _model == null:
		return
	var missing := H.missing_bones(ref, _bone_names())
	if not missing.is_empty():
		_halt_players()
		_state = PlayState.STOPPED
		_say("This look's skeleton does not match the base one (%d bones missing, e.g. %s). It needs its own animation build, so nothing is played." % [missing.size(), missing[0]], WARN_COLOR)
		return
	if clip_label == "":
		return
	for k in _clips.size():
		if String(_clips[k]["label"]) == clip_label:
			_start_clip(k, was_playing)
			return
	_say("This look has no animation '%s'." % clip_label, WARN_COLOR)


func _load_bonemap() -> void:
	_bone_to_humanoid.clear()
	if _pipeline_id == "":
		return
	var bm := _read_json("res://pipeline/%s/bonemap.json" % _pipeline_id)
	var map: Dictionary = bm.get("map", {})
	for k in map:
		_bone_to_humanoid[String(map[k])] = String(k)


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


# =====================================================================
# Facts, pieces, bones, pipeline
# =====================================================================
func _refresh_bounds() -> void:
	var first := true
	var box := AABB()
	for m in _meshes:
		if m.mesh == null or not m.visible:
			continue
		var b := m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		box = AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 1.8, 1))
	_bounds = box


func _tris(m: MeshInstance3D) -> int:
	if m.mesh == null:
		return 0
	if _tri_cache.has(m.mesh):
		return _tri_cache[m.mesh]
	var total := 0
	for s in m.mesh.get_surface_count():
		var arrays := m.mesh.surface_get_arrays(s)
		var idx: Variant = arrays[Mesh.ARRAY_INDEX]
		if idx is PackedInt32Array and not (idx as PackedInt32Array).is_empty():
			total += (idx as PackedInt32Array).size() / 3
		elif arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			total += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	_tri_cache[m.mesh] = total
	return total


func _bone_names() -> PackedStringArray:
	var names := PackedStringArray()
	if not _skeletons.is_empty():
		var s := _skeletons[0]
		for i in s.get_bone_count():
			names.append(s.get_bone_name(i))
	return names


func _refresh_facts() -> void:
	if _model == null:
		_facts.text = "No model loaded."
		return
	_refresh_bounds()
	var tris := 0
	for m in _meshes:
		tris += _tris(m)
	var bones := _bone_names()
	var lines := PackedStringArray()
	lines.append("Model: %s" % _model_label)
	lines.append("Height: %.2f m    Width: %.2f m    Depth: %.2f m" % [_bounds.size.y, _bounds.size.x, _bounds.size.z])
	lines.append("Pieces: %d    Triangles: %d" % [_meshes.size(), tris])
	if _skeletons.is_empty():
		lines.append("Skeleton: none (this model cannot be animated yet)")
	else:
		lines.append("Skeleton: yes, %d bones" % bones.size())
		lines.append("Bone names look like: %s" % _style_text(H.guess_bone_style(bones)))
	lines.append("Faces: %s" % _facing_text())
	var feet := _bounds.position.y
	if absf(feet) > WARN_FEET_OFFSET:
		lines.append("Feet are %.2f m %s the floor (the pipeline expects 0)." % [absf(feet), "above" if feet > 0 else "below"])
	_facts.text = "\n".join(lines)


func _style_text(style: String) -> String:
	match style:
		"mixamo": return "Mixamo (mixamorig...)"
		"godot-humanoid": return "Godot humanoid (Hips, Spine, Head...)"
		"none": return "-"
	return "custom names (needs a bone map, see the pipeline notes)"


## Looks at the toe bones: the way the foot points is the way the model faces.
func _facing_text() -> String:
	if _skeletons.is_empty():
		return "unknown (no skeleton)"
	var s := _skeletons[0]
	var sum := Vector3.ZERO
	for i in s.get_bone_count():
		var n := s.get_bone_name(i).to_lower()
		var p := s.get_bone_parent(i)
		if p < 0 or not ("toe" in n or "foot" in n):
			continue
		# only the last bone of a foot chain, so the vector points along the foot
		var has_child := false
		for c in s.get_bone_children(i):
			if "toe" in s.get_bone_name(c).to_lower():
				has_child = true
		if has_child:
			continue
		var d := (s.global_transform * s.get_bone_global_rest(i)).origin \
				- (s.global_transform * s.get_bone_global_rest(p)).origin
		d = _pivot.global_transform.basis * (_pivot.global_transform.basis.inverse() * d)
		sum += Vector3(d.x, 0, d.z)
	if sum.length() < 0.005:
		return "cannot tell. Use the Front view and 'Turn 180°' if it looks backwards."
	if sum.z > 0:
		return "the camera in Front view (good)"
	return "away from the camera in Front view. Press 'Turn 180°' to check."


func _fill_pieces() -> void:
	_piece_tree.clear()
	var root := _piece_tree.create_item()
	for m in _meshes:
		var it := _piece_tree.create_item(root)
		it.set_cell_mode(0, TreeItem.CELL_MODE_CHECK)
		it.set_text(0, m.name)
		it.set_checked(0, m.visible)
		it.set_editable(0, true)
		it.set_text(1, str(_tris(m)))
		it.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)
		it.set_metadata(0, m)
	_piece_info.text = "No piece selected."


func _on_piece_selected() -> void:
	var it := _piece_tree.get_selected()
	if it == null:
		return
	_selected_mesh = it.get_metadata(0) as MeshInstance3D
	_apply_highlight()
	var m := _selected_mesh
	_piece_info.text = "Selected: %s\n%d triangles. For the pipeline manifest: \"drop_nodes\": [\"%s\"]" % [m.name, _tris(m), m.name]


func _on_piece_deselected(_pos: Vector2, _btn: int) -> void:
	_piece_tree.deselect_all()
	_selected_mesh = null
	_apply_highlight()
	_piece_info.text = "No piece selected."


func _on_piece_edited() -> void:
	var it := _piece_tree.get_edited()
	if it == null:
		return
	var m := it.get_metadata(0) as MeshInstance3D
	m.visible = it.is_checked(0)
	_refresh_facts()


func _apply_highlight() -> void:
	for m in _meshes:
		m.material_overlay = _highlight_mat if m == _selected_mesh else null


func _on_copy_piece() -> void:
	if _selected_mesh == null:
		_say("Click a piece in the list first.", WARN_COLOR)
		return
	DisplayServer.clipboard_set(String(_selected_mesh.name))
	_say("Copied '%s'." % _selected_mesh.name, FOUND_COLOR)


func _on_hide_others() -> void:
	if _selected_mesh == null:
		_say("Click a piece in the list first.", WARN_COLOR)
		return
	_set_all_pieces(false)
	_selected_mesh.visible = true
	_sync_piece_checks()


func _on_show_all() -> void:
	_set_all_pieces(true)
	_sync_piece_checks()


func _set_all_pieces(on: bool) -> void:
	for m in _meshes:
		m.visible = on


func _sync_piece_checks() -> void:
	var root := _piece_tree.get_root()
	if root == null:
		return
	for it in root.get_children():
		it.set_checked(0, (it.get_metadata(0) as MeshInstance3D).visible)
	_refresh_facts()


func _fill_bones() -> void:
	_bone_tree.clear()
	_bone_items.clear()
	_bone_info.text = "No bone selected."
	if _skeletons.is_empty():
		var r := _bone_tree.create_item()
		var it := _bone_tree.create_item(r)
		it.set_text(0, "This model has no skeleton.")
		return
	var s := _skeletons[0]
	var root := _bone_tree.create_item()
	for i in s.get_bone_count():
		if s.get_bone_parent(i) == -1:
			_add_bone_item(s, i, root)


func _add_bone_item(s: Skeleton3D, i: int, parent_item: TreeItem) -> void:
	var it := _bone_tree.create_item(parent_item)
	var humanoid := _humanoid_name_of(s.get_bone_name(i))
	it.set_text(0, s.get_bone_name(i) + ("" if humanoid != "" else "  (extra)"))
	if humanoid == "":
		it.set_custom_color(0, MUTED_COLOR)
	it.set_metadata(0, i)
	_bone_items[i] = it
	for c in s.get_bone_children(i):
		_add_bone_item(s, c, it)


## Which humanoid slot a bone fills ("" = an extra bone the humanoid map does not use).
func _humanoid_name_of(bone: String) -> String:
	if _bone_to_humanoid.has(bone):
		return _bone_to_humanoid[bone]
	var style := H.guess_bone_style(_bone_names())
	if style == "mixamo":
		var stripped := H.strip_mixamo_prefix(bone)
		return stripped if H.GODOT_HUMANOID_NAMES.has(stripped) or _is_finger_or_toe(stripped) else ""
	if style == "godot-humanoid":
		return bone
	return ""


func _is_finger_or_toe(n: String) -> bool:
	return "Thumb" in n or "Index" in n or "Middle" in n or "Ring" in n or "Little" in n or "Toe" in n


func _on_bone_selected() -> void:
	var it := _bone_tree.get_selected()
	if it == null or it.get_metadata(0) == null:
		return
	_select_bone(int(it.get_metadata(0)))


func _select_bone(i: int) -> void:
	_selected_bone = i
	var s := _skeletons[0]
	var parent := s.get_bone_parent(i)
	var hn := _humanoid_name_of(s.get_bone_name(i))
	_bone_info.text = "Bone: %s\nParent: %s\nHumanoid slot: %s" % [
		s.get_bone_name(i),
		s.get_bone_name(parent) if parent >= 0 else "(none, this is a root)",
		hn if hn != "" else "none (extra bone, left out of the humanoid map)"]
	_bone_label.text = s.get_bone_name(i)
	_bone_label.visible = true
	if _bone_items.has(i):
		(_bone_items[i] as TreeItem).select(0)


func _fill_pipeline() -> void:
	for c in _pipe_box.get_children():
		c.free()
	if _pipeline_id == "":
		_pipe_box.add_child(_wrapped("This model did not come from the pipeline (no folder under pipeline/ for it), so there is no progress to show."))
		return
	var base := "res://pipeline/%s" % _pipeline_id
	var st := _read_json(base + "/status.json")
	var steps: Dictionary = st.get("steps", {})
	var insp := _read_json(base + "/work/inspect.json")
	var rigged: bool = insp.get("verdict", {}).get("status", "") == "already_rigged"
	var src := FileAccess.get_file_as_string("res://tools/pipeline/pipeline.py")
	var skip_rigged := _py_tuple(src, "SKIP_IF_RIGGED")
	var skip_not := _py_tuple(src, "SKIP_IF_NOT_RIGGED")
	_pipe_box.add_child(_wrapped("Pipeline steps for '%s' (read only):" % _pipeline_id))
	var rx := RegEx.create_from_string("\\(\"(\\w+)\", \"(\\w+)\", \"([^\"]*)\"\\)")
	var any := false
	for mt in rx.search_all(src):
		var name := mt.get_string(1)
		var mark := "todo"
		var color := MUTED_COLOR
		if steps.has(name):
			mark = "done"
			color = FOUND_COLOR
		elif (rigged and skip_rigged.has(name)) or (not rigged and skip_not.has(name)):
			mark = "skip"
		var l := _wrapped("[%s]  %s: %s" % [mark, name, mt.get_string(3)])
		l.add_theme_color_override("font_color", color)
		_pipe_box.add_child(l)
		any = true
	if not any:
		for name in steps:
			_pipe_box.add_child(_wrapped("[done]  " + name))
	_pipe_box.add_child(HSeparator.new())
	var qa := base + "/work/logs/qa.log"
	if FileAccess.file_exists(qa):
		_pipe_box.add_child(_wrapped("Animation checks (qa.log):"))
		for line in FileAccess.get_file_as_string(qa).split("\n"):
			if line.begins_with("WARN") or line.begins_with("FAIL") or line.begins_with("SUMMARY"):
				var l := _wrapped(line)
				l.add_theme_color_override("font_color", BAD_COLOR if line.begins_with("FAIL") else (WARN_COLOR if line.begins_with("WARN") else Color.WHITE))
				_pipe_box.add_child(l)
	else:
		_pipe_box.add_child(_wrapped("No animation check log yet."))


func _py_tuple(src: String, var_name: String) -> PackedStringArray:
	var rx := RegEx.create_from_string(var_name + "\\s*=\\s*\\(([^)]*)\\)")
	var mt := rx.search(src)
	var out := PackedStringArray()
	if mt != null:
		for part in mt.get_string(1).split(","):
			var t := part.strip_edges().trim_prefix("\"").trim_suffix("\"")
			if t != "":
				out.append(t)
	return out


func _wrapped(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(LEFT_PANEL_WIDTH - 50, 0)
	return l


# =====================================================================
# Display toggles
# =====================================================================
func _on_textures_toggled(_on: bool) -> void:
	_apply_display_toggles()


func _apply_display_toggles() -> void:
	for m in _meshes:
		m.material_override = null if _chk_textures.button_pressed else _flat_mat


func _on_wire_toggled(on: bool) -> void:
	_vp.debug_draw = Viewport.DEBUG_DRAW_WIREFRAME if on else Viewport.DEBUG_DRAW_DISABLED


func _on_turn() -> void:
	_turned = not _turned
	_pivot.rotation.y = PI if _turned else 0.0
	_refresh_facts()
	_refresh_bounds()
	_build_ruler()


func _on_rest_pose() -> void:
	_stop_playback()
	for s in _skeletons:
		s.reset_bone_poses()
	_say("Showing the rest pose (no animation).")


# =====================================================================
# Animations
# =====================================================================
func _fill_clips() -> void:
	_clips.clear()
	_clip_tree.clear()
	var root := _clip_tree.create_item()
	if _model == null:
		return
	for ap in _model.find_children("*", "AnimationPlayer", true, false):
		var player := ap as AnimationPlayer
		for key in player.get_animation_list():
			var a := player.get_animation(key)
			# Viewer default: every clip loops, so you can watch it again and again. The Loop box turns it off.
			a.loop_mode = Animation.LOOP_LINEAR
			var label := String(key)
			_clips.append({"player": player, "key": key, "label": label, "length": a.length, "loops": a.loop_mode != Animation.LOOP_NONE})
	if _clips.is_empty():
		var it := _clip_tree.create_item(root)
		it.set_text(0, "This model has no animations.")
		return
	for i in _clips.size():
		var c: Dictionary = _clips[i]
		var it := _clip_tree.create_item(root)
		it.set_text(0, c["label"])
		it.set_text(1, H.format_time(c["length"]))
		it.set_text(2, "yes" if c["loops"] else "no")
		it.set_metadata(0, i)


func _on_clip_selected() -> void:
	if _updating_ui:
		return
	var it := _clip_tree.get_selected()
	if it == null or it.get_metadata(0) == null:
		return
	_play_all = false
	_start_clip(int(it.get_metadata(0)), true)


func _start_clip(index: int, play: bool) -> void:
	if index < 0 or index >= _clips.size():
		return
	_halt_players()
	_clip_index = index
	var c: Dictionary = _clips[index]
	var player: AnimationPlayer = c["player"]
	var anim := player.get_animation(c["key"])
	_scrub.max_value = maxf(anim.length, 0.001)
	_updating_ui = true
	_loop_check.button_pressed = anim.loop_mode != Animation.LOOP_NONE
	_updating_ui = false
	_time = 0.0
	player.speed_scale = _speed
	player.play(c["key"])
	player.seek(0.0, true)
	if play:
		_state = PlayState.PLAYING
	else:
		player.pause()
		_state = PlayState.PAUSED
	if _clip_tree.get_root() != null and index < _clip_tree.get_root().get_child_count():
		_updating_ui = true
		_clip_tree.get_root().get_child(index).select(0)
		_updating_ui = false
	_update_transport()


func _halt_players() -> void:
	if _model == null:
		return
	for ap in _model.find_children("*", "AnimationPlayer", true, false):
		(ap as AnimationPlayer).stop()


func _current_player() -> AnimationPlayer:
	if _clip_index < 0 or _clip_index >= _clips.size():
		return null
	return _clips[_clip_index]["player"]


func _clip_length() -> float:
	return _clips[_clip_index]["length"] if _clip_index >= 0 else 0.0


func _seek(t: float) -> void:
	var ap := _current_player()
	if ap == null:
		return
	_time = clampf(t, 0.0, _clip_length())
	var key: String = _clips[_clip_index]["key"]
	ap.play(key)
	ap.seek(_time, true)
	if _state != PlayState.PLAYING:
		ap.pause()
		_state = PlayState.PAUSED
	_update_transport()


func _on_play_pause() -> void:
	var ap := _current_player()
	if ap == null:
		if not _clips.is_empty():
			_start_clip(0, true)
		return
	if _state == PlayState.PLAYING:
		_time = ap.current_animation_position
		ap.pause()
		_state = PlayState.PAUSED
	else:
		var t := _time
		if t >= _clip_length() - 0.001 and not _loop_check.button_pressed:
			t = 0.0
		_state = PlayState.PLAYING
		ap.speed_scale = _speed
		ap.play(_clips[_clip_index]["key"])
		ap.seek(t, true)
	_update_transport()


func _on_stop() -> void:
	_play_all = false
	if _clip_index >= 0:
		_state = PlayState.PAUSED
		_seek(0.0)
		_state = PlayState.STOPPED


func _stop_playback() -> void:
	_play_all = false
	_state = PlayState.STOPPED
	_halt_players()
	_update_transport()


func _step_frames(n: int) -> void:
	if _clip_index < 0:
		return
	var ap := _current_player()
	if _state == PlayState.PLAYING and ap != null:
		_time = ap.current_animation_position
	_state = PlayState.PAUSED
	_seek(_time + float(n) / H.FPS)


func _on_scrub(v: float) -> void:
	if _updating_ui or _clip_index < 0:
		return
	_state = PlayState.PAUSED
	_seek(v)


func _on_loop_toggled(on: bool) -> void:
	if _updating_ui or _clip_index < 0:
		return
	var c: Dictionary = _clips[_clip_index]
	var anim: Animation = (c["player"] as AnimationPlayer).get_animation(c["key"])
	anim.loop_mode = Animation.LOOP_LINEAR if on else Animation.LOOP_NONE
	c["loops"] = on
	_say("Loop is only changed in this window, not in the saved file.")


func _on_speed(v: float) -> void:
	_speed = v
	_speed_label.text = "%.1fx" % v
	var ap := _current_player()
	if ap != null:
		ap.speed_scale = v


func _on_play_all() -> void:
	if _clips.is_empty():
		return
	_play_all = true
	_start_clip(0, true)


func _process(_delta: float) -> void:
	var ap := _current_player()
	if ap != null and _state == PlayState.PLAYING:
		if ap.is_playing():
			_time = ap.current_animation_position
		else:
			# the clip reached its end
			_time = _clip_length()
			if _play_all and _clip_index + 1 < _clips.size():
				_start_clip(_clip_index + 1, true)
			else:
				_play_all = false
				_state = PlayState.PAUSED
		_update_transport()
	_draw_skeleton()


func _update_transport() -> void:
	if _clip_index < 0:
		_time_label.text = "No animation chosen"
		_play_btn.text = "Play"
		return
	_updating_ui = true
	_scrub.set_value_no_signal(_time)
	_updating_ui = false
	_play_btn.text = "Pause" if _state == PlayState.PLAYING else "Play"
	var total := _clip_length()
	_time_label.text = "%s    %s / %s    frame %d / %d" % [
		_clips[_clip_index]["label"], H.format_time(_time), H.format_time(total),
		H.frame_of(_time), H.frame_of(total)]
	_numbers.text = _motion_numbers()


## Hips height and the lowest foot, so floating or sinking feet are easy to see.
func _motion_numbers() -> String:
	if _skeletons.is_empty():
		return ""
	var s := _skeletons[0]
	var hips := -1
	var low := INF
	for i in s.get_bone_count():
		var n := s.get_bone_name(i)
		var hn := _humanoid_name_of(n)
		if hn == "Hips" and hips < 0:
			hips = i
		var ln := n.to_lower()
		if "toe" in ln or "foot" in ln:
			low = minf(low, _bone_world(s, i).y)
	if hips < 0:
		hips = 0
	return "Hips height: %.2f m     Lowest foot bone: %s" % [
		_bone_world(s, hips).y, ("%.2f m" % low) if low != INF else "unknown"]


func _bone_world(s: Skeleton3D, i: int) -> Vector3:
	return s.global_transform * s.get_bone_global_pose(i).origin


func _on_tab_changed(_i: int) -> void:
	_update_transport_visibility()


func _update_transport_visibility() -> void:
	if _transport == null:
		return
	_transport.visible = _tabs.current_tab == 1 and _model != null and not _clips.is_empty()


func _input(event: InputEvent) -> void:
	if _tabs != null and _tabs.current_tab == 1:
		_handle_key(event)


func _handle_key(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if _tabs.current_tab != 1:
		return
	match k.keycode:
		KEY_SPACE: _on_play_pause()
		KEY_LEFT: _step_frames(-1)
		KEY_RIGHT: _step_frames(1)
		KEY_UP: _next_clip(-1)
		KEY_DOWN: _next_clip(1)
		_: return
	get_viewport().set_input_as_handled()


func _next_clip(d: int) -> void:
	if _clips.is_empty():
		return
	_play_all = false
	var i := clampi(_clip_index + d, 0, _clips.size() - 1) if _clip_index >= 0 else 0
	_start_clip(i, _state == PlayState.PLAYING)


# =====================================================================
# Skeleton overlay (redrawn every frame, so it follows the pose)
# =====================================================================
func _draw_skeleton() -> void:
	var im := _skel_overlay.mesh as ImmediateMesh
	im.clear_surfaces()
	_bone_label.visible = false
	if not _chk_skeleton.button_pressed or _skeletons.is_empty():
		return
	var mat := _line_material()
	mat.no_depth_test = true
	mat.render_priority = 100
	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	for si in _skeletons.size():
		var s := _skeletons[si]
		for i in s.get_bone_count():
			var p := _bone_world(s, i)
			var parent := s.get_bone_parent(i)
			if parent >= 0:
				_line(im, _bone_world(s, parent), p, BONE_COLOR)
			_cross(im, p, JOINT_SIZE, JOINT_COLOR)
	if _selected_bone >= 0 and _selected_bone < _skeletons[0].get_bone_count():
		var s0 := _skeletons[0]
		var sp := _bone_world(s0, _selected_bone)
		_cross(im, sp, SELECTED_JOINT_SIZE, HIGHLIGHT_COLOR)
		var par := s0.get_bone_parent(_selected_bone)
		if par >= 0:
			_line(im, _bone_world(s0, par), sp, HIGHLIGHT_COLOR)
		_bone_label.global_position = sp + Vector3(0, SELECTED_JOINT_SIZE * 2.0, 0)
		_bone_label.visible = true
	im.surface_end()


func _cross(im: ImmediateMesh, p: Vector3, r: float, c: Color) -> void:
	_line(im, p - Vector3(r, 0, 0), p + Vector3(r, 0, 0), c)
	_line(im, p - Vector3(0, r, 0), p + Vector3(0, r, 0), c)
	_line(im, p - Vector3(0, 0, r), p + Vector3(0, 0, r), c)


# =====================================================================
# Screenshot mode (for testing the viewer itself)
# =====================================================================
func _run_screenshot() -> void:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	if _args.get("tab", "model") == "animations":
		_tabs.current_tab = 1
	match String(_args.get("sub", "pieces")):
		"skeleton": _sub_tabs.current_tab = 1
		"pipeline": _sub_tabs.current_tab = 2
	if _args.get("skeleton", "") == "1":
		_chk_skeleton.button_pressed = true
	if _args.get("wire", "") == "1":
		_chk_wire.button_pressed = true
	if _args.get("flat", "") == "1":
		_chk_textures.button_pressed = false
	if _args.get("turn", "") == "1":
		_on_turn()
	if _args.has("view"):
		match String(_args["view"]):
			"side": _set_view(PI * 0.5, DEFAULT_PITCH)
			"back": _set_view(PI, DEFAULT_PITCH)
			"three": _set_view(THREE_QUARTER_YAW, THREE_QUARTER_PITCH)
	if _args.has("select"):
		for it in _piece_tree.get_root().get_children():
			if it.get_text(0) == String(_args["select"]):
				it.select(0)
	if _args.has("bone") and not _skeletons.is_empty():
		var bi := _skeletons[0].find_bone(String(_args["bone"]))
		if bi >= 0:
			_select_bone(bi)
	if _args.has("clip"):
		var want := String(_args["clip"])
		for i in _clips.size():
			if _clips[i]["label"] == want or String(_clips[i]["label"]).ends_with("/" + want):
				_start_clip(i, false)
				_seek(float(_args.get("time", 0.0)))
				break
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(String(_args["shot"]))
	print("viewer: saved ", _args["shot"], " err=", err)
	get_tree().quit(0 if err == OK else 1)

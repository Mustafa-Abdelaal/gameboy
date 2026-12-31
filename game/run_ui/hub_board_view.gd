class_name HubBoardView
extends Control
## The team board seen from a high camera: 9 tiles (front row, back row, support) with each hero's 3D
## model standing on its tile, a name tag with rank pips under it, and the tile highlights for the
## selection. Clicking a tile emits slot_clicked(index); so does pressing confirm while the tile has the
## keyboard or gamepad focus (each tile has an invisible button over it, "Tile_<index>"). Dragging from a
## tile and dropping on one is handed to the screen through `drag_from` and `dropped`.
## Look only: the screen decides what a click or a drop does.
## Tile and camera numbers come from the HubPresentationConfig.

signal slot_clicked(index: int)
signal dropped(data: Variant, index: int)

## Set by the screen: func(slot: int) -> Variant, the drag data for that slot (null = nothing to drag).
var drag_from: Callable

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")

var _state: RunState
var _cfg: HubPresentationConfig
var _battle_cfg: BattlePresentationConfig
var _svc: SubViewportContainer
var _vp: SubViewport
var _camera: Camera3D
var _world: Node3D
var _tile_pos: Array[Vector3] = []
var _tile_mats: Array[StandardMaterial3D] = []
var _tile_base: Array[Color] = []
var _views: Array = []  # per slot: {"id": StringName, "view": CombatantView} or null
var _overlay: Control
var _tags: Array[Label] = []
var _captions: Array = []  # [Label, Vector3]
var _hover := -1
var _selected := -1
var _focused := -1
var _pressed_slot := -1
var _proxies: Array[Button] = []
var _valid: Array[int] = []
var _heroes_by_slot: Array[OwnedHero] = []


func setup(run: RunState, config: HubPresentationConfig, battle_config: BattlePresentationConfig) -> void:
	_state = run
	_cfg = config
	_battle_cfg = battle_config
	clip_contents = true
	_svc = SubViewportContainer.new()
	_svc.stretch = true
	_svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.handle_input_locally = false
	_svc.add_child(_vp)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_build_world()
	_vp.size_changed.connect(_on_resized)
	refresh()


func _build_world() -> void:
	_world = Node3D.new()
	_vp.add_child(_world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _cfg.board_background_color
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = _cfg.ambient_color
	env.ambient_light_energy = _cfg.ambient_energy
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_world.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.light_energy = _cfg.sun_energy
	sun.rotation_degrees = _cfg.sun_angle_degrees
	sun.shadow_enabled = true
	_world.add_child(sun)
	var board := _state.team.board
	var pitch := _cfg.tile_size + _cfg.tile_gap
	var half_rows := 0.0
	var min_x := INF
	var max_x := -INF
	# Front row far from the camera (z negative), back row near it, support to the right of both.
	var rows := [[Board.Zone.FRONT, board.front_size, -_cfg.row_gap / 2.0], [Board.Zone.BACK, board.back_size, _cfg.row_gap / 2.0]]
	for row in rows:
		half_rows = maxf(half_rows, (row[1] - 1) * pitch / 2.0)
	for row in rows:
		for i in row[1]:
			_add_tile(row[0], Vector3((i - (row[1] - 1) / 2.0) * pitch, 0.0, row[2]))
	var support_x := half_rows + _cfg.tile_size / 2.0 + _cfg.support_gap + _cfg.tile_size / 2.0
	for i in board.support_size:
		_add_tile(Board.Zone.SUPPORT, Vector3(support_x, 0.0, _cfg.row_gap / 2.0 + (i - (board.support_size - 1) / 2.0) * pitch))
	for p in _tile_pos:
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
	var middle := Vector3((min_x + max_x) / 2.0, 0.0, 0.0) + _cfg.camera_target
	var pitch_rad := deg_to_rad(_cfg.camera_pitch_degrees)
	var at := middle + Vector3(0.0, sin(pitch_rad), cos(pitch_rad)) * _cfg.camera_distance
	_camera = Camera3D.new()
	_camera.fov = _cfg.camera_fov
	_camera.transform = Transform3D(Basis.looking_at(middle - at, Vector3.UP), at)
	_world.add_child(_camera)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)  # tune-ok: look only
	floor_mesh.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = _cfg.floor_color
	floor_mesh.material_override = floor_mat
	floor_mesh.position.y = -_cfg.tile_thickness
	_world.add_child(floor_mesh)
	_views.resize(_tile_pos.size())
	_heroes_by_slot.resize(_tile_pos.size())
	_captions_for(rows, support_x, pitch)
	for i in _tile_pos.size():
		_add_proxy(i)


## A board narrower than the config's shape (a tall window) keeps the width it shows at that shape,
## so the row names and the support tile stay on screen.
func _on_resized() -> void:
	if _camera == null or _vp.size.y <= 0:
		return
	var narrow := float(_vp.size.x) / _vp.size.y < _cfg.board_min_aspect
	_camera.keep_aspect = Camera3D.KEEP_WIDTH if narrow else Camera3D.KEEP_HEIGHT
	_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_cfg.camera_fov) / 2.0) * _cfg.board_min_aspect)) if narrow else _cfg.camera_fov  # tune-ok: half angles
	_layout_overlay()


func _add_tile(zone: Board.Zone, at: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(_cfg.tile_size, _cfg.tile_thickness, _cfg.tile_size)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	var base := _cfg.tile_front_color
	if zone == Board.Zone.BACK:
		base = _cfg.tile_back_color
	elif zone == Board.Zone.SUPPORT:
		base = _cfg.tile_support_color
	mat.albedo_color = base
	mesh.material_override = mat
	mesh.position = at + Vector3(0.0, -_cfg.tile_thickness / 2.0, 0.0)
	_world.add_child(mesh)
	_tile_pos.append(at)
	_tile_mats.append(mat)
	_tile_base.append(base)


## The button over a tile that the keyboard and gamepad move to. The mouse goes through it.
func _add_proxy(index: int) -> void:
	var b := Button.new()
	b.name = "Tile_%d" % index
	b.set_meta("no_fx", true)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for style in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	var frame := StyleBoxFlat.new()
	frame.draw_center = false
	frame.set_border_width_all(4)  # tune-ok: look only
	frame.border_color = Color.WHITE
	b.add_theme_stylebox_override("focus", frame)
	b.pressed.connect(func() -> void: slot_clicked.emit(index))
	b.focus_entered.connect(func() -> void:
		_focused = index
		_recolor())
	b.focus_exited.connect(func() -> void:
		if _focused == index:
			_focused = -1
			_recolor())
	_overlay.add_child(b)
	_proxies.append(b)


func _captions_for(rows: Array, support_x: float, pitch: float) -> void:
	var names := {Board.Zone.FRONT: "FRONT", Board.Zone.BACK: "BACK"}
	for row in rows:
		var x: float = -(row[1] - 1) * pitch / 2.0 - _cfg.tile_size / 2.0 - 0.25
		_add_caption(names[row[0]], Vector3(x, 0.0, row[2]), true)
	_add_caption("SUPPORT", Vector3(support_x, 0.0, _cfg.row_gap / 2.0 - _cfg.tile_size / 2.0 - 0.9), false)


func _add_caption(text: String, at: Vector3, align_right: bool) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", _cfg.caption_font_size)
	l.add_theme_color_override("font_color", _cfg.caption_color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_meta("right", align_right)
	_overlay.add_child(l)
	_captions.append([l, at])


# --- showing the team --------------------------------------------------------------------------

## Highlights: `selected` is the board slot that is selected (-1 none); `valid` the slots the selected hero may move to.
func set_highlight(selected: int, valid: Array[int]) -> void:
	_selected = selected
	_valid = valid
	_recolor()


## Brings the heroes, tags and tile colours in line with the run's board.
func refresh() -> void:
	var board := _state.team.board
	for i in _tile_pos.size():
		var hero := board.slots[i]
		_heroes_by_slot[i] = hero
		var entry = _views[i]
		if hero == null or (entry != null and entry["id"] != hero.data.id):
			if entry != null:
				entry["view"].queue_free()
			_views[i] = null
			entry = null
		if hero != null and entry == null:
			_views[i] = {"id": hero.data.id, "view": _make_view(hero, i), "weapon": hero.weapon, "rank": hero.weapon.rank if hero.weapon != null else 0}
			_show_weapon(_views[i]["view"], hero)
		elif hero != null and (entry["weapon"] != hero.weapon or entry["rank"] != (hero.weapon.rank if hero.weapon != null else 0)):
			entry["weapon"] = hero.weapon
			entry["rank"] = hero.weapon.rank if hero.weapon != null else 0
			_show_weapon(entry["view"], hero)
	for t in _tags:
		t.queue_free()
	_tags.clear()
	for i in _tile_pos.size():
		var hero := _heroes_by_slot[i]
		var l := Label.new()
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # long weapon names wrap instead of touching the next tag
		l.add_theme_font_size_override("font_size", _cfg.tag_font_size)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 6)  # tune-ok: look only
		if hero != null:
			l.text = "%s\n%s" % [hero.data.display_name, HubCard.pips(hero.rank, _state.config.max_rank)]
			if hero.weapon != null:  # weapon name on its own line (it wraps), its pips below
				l.text += "\n%s\n%s" % [WeaponText.short_name(hero.weapon.data), HubCard.pips(hero.weapon.rank, _state.config.weapon_max_rank)]
			l.add_theme_color_override("font_color", Color.WHITE)
		_overlay.add_child(l)
		_tags.append(l)
	_recolor()
	_layout_overlay.call_deferred()


func _show_weapon(view: CombatantView, hero: OwnedHero) -> void:
	view.set_run_weapon(hero.weapon, Content.registry.weapon_looks())


func _make_view(hero: OwnedHero, slot: int) -> CombatantView:
	var zone := _state.team.board.zone_of(slot)
	var unit := Combatant.from_character(hero.data, slot, zone == Board.Zone.BACK)
	HeroLooks.dress([unit])
	var view: CombatantView = VIEW_SCENE.instantiate()
	_world.add_child(view)
	view.setup(unit, _battle_cfg)
	if view.companion() != null:
		view.companion().stay_shown()
	view.position = _tile_pos[slot]
	view.rotation_degrees.y = _cfg.hero_yaw_degrees
	view.scale = Vector3.ONE * _cfg.hero_scale
	return view


func _recolor() -> void:
	for i in _tile_mats.size():
		var color := _tile_base[i]
		if _heroes_by_slot[i] == null:
			color = color.darkened(1.0 - _cfg.tile_empty_dim)
		if _valid.has(i):
			color = color.lerp(_cfg.tile_valid_color, 0.55)  # tune-ok: look only
		if i == _hover or i == _focused:
			color = color.lerp(_cfg.tile_hover_color, 0.4)  # tune-ok: look only
		if i == _selected:
			color = _cfg.tile_selected_color
		_tile_mats[i].albedo_color = color


func _layout_overlay() -> void:
	if _camera == null or not is_inside_tree():
		return
	for c in _captions:
		var l: Label = c[0]
		l.reset_size()
		var p := _camera.unproject_position(c[1])
		l.position = p - Vector2(l.size.x if l.get_meta("right") else l.size.x / 2.0, l.size.y / 2.0)
	var tag_width := 0.0  # a tag is at most one tile pitch wide on screen, so neighbours never touch
	if not _tile_pos.is_empty():
		var z := _tile_pos[0].z
		tag_width = _camera.unproject_position(Vector3(_cfg.tile_size + _cfg.tile_gap, 0.0, z)).distance_to(_camera.unproject_position(Vector3(0.0, 0.0, z)))
	var half := _cfg.tile_size / 2.0
	for i in _proxies.size():
		var rect := Rect2(_camera.unproject_position(_tile_pos[i] + Vector3(-half, 0.0, -half)), Vector2.ZERO)
		for corner: Vector3 in [Vector3(half, 0.0, -half), Vector3(-half, 0.0, half), Vector3(half, 0.0, half)]:
			rect = rect.expand(_camera.unproject_position(_tile_pos[i] + corner))
		_proxies[i].position = rect.position
		_proxies[i].size = rect.size
	for i in _tags.size():
		var l := _tags[i]
		l.custom_minimum_size.x = maxf(tag_width * 0.94, 0.0)  # tune-ok: look only
		l.reset_size()
		var p := _camera.unproject_position(_tile_pos[i] + Vector3(0.0, 0.0, _cfg.tile_size / 2.0 + _cfg.tag_front_offset))
		l.position = p - Vector2(l.size.x / 2.0, 0.0)
		l.add_theme_color_override("font_color", _cfg.tile_selected_color if i == _selected else Color.WHITE)


# --- mouse -------------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if _camera == null:
		return
	if event is InputEventMouseMotion:
		var slot := _slot_at(event.position)
		if slot != _hover:
			_hover = slot
			_recolor()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var slot := _slot_at(event.position)
		if event.pressed:
			_pressed_slot = slot
		elif slot >= 0 and slot == _pressed_slot:  # a click is press and release on one tile; else it is a drag
			_pressed_slot = -1
			slot_clicked.emit(slot)
			accept_event()


func _get_drag_data(at_position: Vector2) -> Variant:
	var slot := _slot_at(at_position)
	return drag_from.call(slot) if slot >= 0 and drag_from.is_valid() else null


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("hub_hero") and _slot_at(at_position) >= 0


func _drop_data(at_position: Vector2, data: Variant) -> void:
	dropped.emit(data, _slot_at(at_position))


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_pressed_slot = -1
	elif what == NOTIFICATION_MOUSE_EXIT and _hover != -1:
		_hover = -1
		_recolor()


## The tile under a mouse position: a hero's body first (the ray against a plane at chest height),
## then the ground.
func _slot_at(pos: Vector2) -> int:
	var origin := _camera.project_ray_origin(pos)
	var dir := _camera.project_ray_normal(pos)
	var half := _cfg.tile_size / 2.0
	for plane_y: float in [_battle_cfg.capsule_height * 0.5 * _cfg.hero_scale, 0.0]:  # tune-ok: half the height
		if absf(dir.y) < 0.0001:  # tune-ok: parallel ray
			continue
		var t: float = (plane_y - origin.y) / dir.y
		if t < 0.0:
			continue
		var p: Vector3 = origin + dir * t
		for i in _tile_pos.size():
			if plane_y > 0.0 and _heroes_by_slot[i] == null:
				continue
			if absf(p.x - _tile_pos[i].x) <= half and absf(p.z - _tile_pos[i].z) <= half:
				return i
	return -1

class_name HubBoardView
extends Control
## The team board seen from a high camera: one tile per place (front row, back row in lines, support) with each hero's 3D
## model standing on its tile, a name tag with rank pips under it, and the tile highlights for the
## selection. Clicking a tile emits slot_clicked(index); so does pressing confirm while the tile has the
## keyboard or gamepad focus (each tile has an invisible button over it, "Tile_<index>"). Dragging from a
## tile and dropping on one is handed to the screen through `drag_from` and `dropped`.
## Look only: the screen decides what a click or a drop does.
## The camera moves itself so the whole board fills the view. Tile and camera numbers come from the
## HubPresentationConfig.

signal slot_clicked(index: int)
signal dropped(data: Variant, index: int)
## The mouse or the keyboard highlight has come to a slot with a hero, or gone from one (-1).
signal looked_at(index: int)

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
var _tags: Array[PanelContainer] = []
var _carrying := false
var _captions: Array = []  # [Label, Vector3]
var _hover := -1
var _selected := -1
var _focused := -1
var _pressed_slot := -1
var _proxies: Array[Button] = []
var _valid: Array[int] = []
var _heroes_by_slot: Array[OwnedHero] = []
var _head_top := 0.0  # the tallest hero on the board, metres above its tile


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
	_vp.transparent_bg = true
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
	# Front row far from the camera (z negative), the lines of the back row near it, support to the right of those.
	var rows := [[Board.Zone.FRONT, board.front_size, 0.0]]
	var left := board.back_size
	while left > 0:
		rows.append([Board.Zone.BACK, mini(left, _cfg.back_line_size), rows.size() * _cfg.row_gap])
		left -= _cfg.back_line_size
	for row in rows:
		row[2] -= (rows.size() - 1) * _cfg.row_gap / 2.0
	var support_z: float = (rows[mini(1, rows.size() - 1)][2] + rows[-1][2]) / 2.0
	for row in rows:
		half_rows = maxf(half_rows, (row[1] - 1) * pitch / 2.0)
	for row in rows:
		for i in row[1]:
			_add_tile(row[0], Vector3((i - (row[1] - 1) / 2.0) * pitch, 0.0, row[2]))
	var support_x := half_rows + _cfg.tile_size / 2.0 + _cfg.support_gap + _cfg.tile_size / 2.0
	for i in board.support_size:
		_add_tile(Board.Zone.SUPPORT, Vector3(support_x, 0.0, support_z + (i - (board.support_size - 1) / 2.0) * pitch))
	for p in _tile_pos:
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
	_camera = Camera3D.new()
	_camera.fov = _cfg.camera_fov
	_world.add_child(_camera)
	_add_floor(Vector3((min_x + max_x) / 2.0, -_cfg.tile_thickness, 0.0))
	_views.resize(_tile_pos.size())
	_heroes_by_slot.resize(_tile_pos.size())
	_captions_for(rows, Vector3(support_x, 0.0, support_z), pitch)
	for i in _tile_pos.size():
		_add_proxy(i)


func _add_floor(at: Vector3) -> void:
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.45, 1.0])  # tune-ok: look only
	fade.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)  # tune-ok: the middle
	fade.fill_to = Vector2(1.0, 0.5)  # tune-ok: to the edge
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _cfg.floor_color
	mat.albedo_texture = fade
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var plane := PlaneMesh.new()
	plane.size = _cfg.floor_size
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	mesh.material_override = mat
	mesh.position = at
	_world.add_child(mesh)


## Puts the camera at the distance where every tile and hero just fits the view, in the middle.
func _fit_camera() -> void:
	var view := Vector2(_vp.size)
	if view.x <= _cfg.board_side_pad * 2.0 or view.y <= _cfg.board_tag_pad:
		return
	var angle := deg_to_rad(_cfg.camera_pitch_degrees)
	var back := Vector3(0.0, sin(angle), cos(angle))
	var up := Vector3(0.0, cos(angle), -sin(angle))
	var half_fov := tan(deg_to_rad(_cfg.camera_fov) / 2.0)
	var tan_x := half_fov * view.x / view.y * (view.x - _cfg.board_side_pad * 2.0) / view.x
	var tan_y := half_fov * (view.y - _cfg.board_top_pad - _cfg.board_tag_pad) / view.y
	var half := Vector3(_cfg.tile_size / 2.0, 0.0, _cfg.tile_depth / 2.0)
	var points: Array[Vector3] = []
	for at in _tile_pos:
		for side: Vector3 in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
			points.append(at + half * side)
		points.append(at + Vector3.UP * _head_top)
		points.append(at + Vector3.BACK * (_cfg.tile_depth / 2.0 + _cfg.tag_front_offset))  # a tag hangs here
	for c in _captions:
		points.append(c[1])
	var most: Array[float] = [-INF, -INF, -INF, -INF]  # right, left, top, bottom
	for point in points:
		var depth := point.dot(back)
		most[0] = maxf(most[0], depth + point.x / tan_x)
		most[1] = maxf(most[1], depth - point.x / tan_x)
		most[2] = maxf(most[2], depth + point.dot(up) / tan_y)
		most[3] = maxf(most[3], depth - point.dot(up) / tan_y)
	var distance := maxf(most[0] + most[1], most[2] + most[3]) / 2.0
	var target := Vector3.RIGHT * (most[0] - most[1]) * tan_x / 2.0
	target += up * ((most[2] - most[3]) * tan_y / 2.0 - distance * half_fov * (_cfg.board_tag_pad - _cfg.board_top_pad) / view.y)
	_camera.transform = Transform3D(Basis.looking_at(-back, Vector3.UP), target + back * distance)


func _on_resized() -> void:
	if _camera == null or _vp.size.y <= 0:
		return
	_fit_camera()
	_layout_overlay()


func _add_tile(zone: Board.Zone, at: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(_cfg.tile_size, _cfg.tile_thickness, _cfg.tile_depth)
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
	var rim := MeshInstance3D.new()
	var base_box := BoxMesh.new()
	base_box.size = box.size + Vector3(_cfg.tile_rim, 0.0, _cfg.tile_rim) * 2.0
	rim.mesh = base_box
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = _cfg.tile_rim_color
	rim.material_override = rim_mat
	rim.position = mesh.position + Vector3.DOWN * _cfg.tile_thickness / 2.0
	_world.add_child(rim)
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
		_recolor()
		looked_at.emit(index if _heroes_by_slot[index] != null else -1))
	b.focus_exited.connect(func() -> void:
		if _focused == index:
			_focused = -1
			_recolor())
	_overlay.add_child(b)
	_proxies.append(b)


func _captions_for(rows: Array, support: Vector3, pitch: float) -> void:
	var names := {Board.Zone.FRONT: "FRONT", Board.Zone.BACK: "BACK"}
	for row in rows.slice(0, 2):  # one name for all the lines of the back row
		var x: float = -(row[1] - 1) * pitch / 2.0 - _cfg.tile_size / 2.0 - 0.25
		_add_caption(names[row[0]], Vector3(x, 0.0, row[2]), true)
	# Right of its tile, where no hero stands in front of it.
	_add_caption("SUPPORT", support + Vector3(_cfg.tile_size / 2.0 + 0.25, 0.0, 0.0), false)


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
func set_highlight(selected: int, valid: Array[int], carrying: bool) -> void:
	_carrying = carrying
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
			_views[i]["top"] = _top_of(_views[i]["view"])
		elif hero != null and (entry["weapon"] != hero.weapon or entry["rank"] != (hero.weapon.rank if hero.weapon != null else 0)):
			entry["weapon"] = hero.weapon
			entry["rank"] = hero.weapon.rank if hero.weapon != null else 0
			_show_weapon(entry["view"], hero)
			entry["top"] = _top_of(entry["view"])
	for t in _tags:
		_overlay.remove_child(t)  # so the new tags get the names
		t.queue_free()
	_tags.clear()
	for i in _tile_pos.size():
		var tag := _make_tag(_heroes_by_slot[i])
		tag.name = "Tag_%d" % i
		_overlay.add_child(tag)
		_tags.append(tag)
	_head_top = _battle_cfg.capsule_height * _cfg.hero_scale
	for entry in _views:
		if entry != null:
			_head_top = maxf(_head_top, entry["top"])
	_recolor()
	_on_resized.call_deferred()


## Name, then rank dots, the weapon's picture and a mark when one more copy would merge.
func _make_tag(hero: OwnedHero) -> PanelContainer:
	var tag := PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate := StyleBoxFlat.new()
	plate.bg_color = _cfg.tag_plate_color
	plate.set_content_margin_all(2)  # tune-ok: look only
	plate.content_margin_left = 8  # tune-ok: look only
	plate.content_margin_right = 8  # tune-ok: look only
	tag.add_theme_stylebox_override("panel", plate)
	tag.visible = hero != null
	if hero == null:
		return tag
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)  # tune-ok: look only
	tag.add_child(box)
	var title := _tag_text(hero.data.display_name, Color.WHITE)
	box.add_child(title)
	tag.set_meta("title", title)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	row.add_child(_tag_text(HubCard.pips(hero.rank, _state.config.max_rank), _cfg.gold_color))
	if hero.weapon != null:
		row.add_child(WeaponGlyph.make(hero.weapon.data.picture_id(), _cfg.tag_icon_size))
	if can_merge(_state, hero):
		row.add_child(picture("merge", _cfg.tag_icon_size, _cfg.tile_valid_color))
	return tag


## Keeps a tag no wider than the room to the next tile: a long name gets smaller letters, then ends in "…".
func _fit_name(index: int) -> void:
	var tag := _tags[index]
	if not tag.has_meta("title"):
		return
	var title: Label = tag.get_meta("title")
	var at := _tile_pos[index] + Vector3(0.0, 0.0, _cfg.tile_depth / 2.0 + _cfg.tag_front_offset)
	if _state.team.board.zone_of(index) == Board.Zone.FRONT:
		at = _tile_pos[index] + Vector3.UP * _views[index]["top"]
	var step := Vector3.RIGHT * (_cfg.tile_size + _cfg.tile_gap) / 2.0
	var room := _camera.unproject_position(at + step).x - _camera.unproject_position(at - step).x
	var plate := tag.get_theme_stylebox("panel")
	room = floorf(room - plate.get_margin(SIDE_LEFT) - plate.get_margin(SIDE_RIGHT) - 4.0)  # tune-ok: air between tags
	var font := title.get_theme_font("font")
	var size := _cfg.tag_font_size
	var width := font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	while width > room and size > 14:  # tune-ok: the smallest letters that still read
		size -= 1
		width = font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	title.add_theme_font_size_override("font_size", size)
	# The label takes this width and no more: left to itself it can keep the width it had at the bigger size.
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.custom_minimum_size.x = minf(ceilf(width) + 2.0, room)  # tune-ok: rounding


func _tag_text(text: String, color: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", _cfg.tag_font_size)
	l.add_theme_color_override("font_color", color)
	l.text = text
	return l


## True when one more copy of this hero at this rank makes it merge.
static func can_merge(run: RunState, hero: OwnedHero) -> bool:
	if hero.rank >= run.config.max_rank:
		return false
	var copies := 0
	for other in run.all_heroes():
		if other.data.id == hero.data.id and other.rank == hero.rank:
			copies += 1
	return copies == run.config.merge_copies - 1


## One of MenuGlyph's small drawn pictures; an empty Control for a shape it does not have.
static func picture(shape: String, side: int, color: Color) -> Control:
	if not MenuGlyph.SHAPES.has(shape):
		return Control.new()
	var rect := TextureRect.new()
	rect.texture = MenuGlyph.texture(shape, side)
	rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.modulate = color
	return rect


## Where a tile is on this Control.
func tile_rect(index: int) -> Rect2:
	return Rect2(_proxies[index].position, _proxies[index].size)


## The small hop of a hero just put down.
func bounce(index: int) -> void:
	if _views[index] == null:
		return
	var view: CombatantView = _views[index]["view"]
	var rest := Vector3.ONE * _cfg.hero_scale
	view.scale = rest * _cfg.bounce_scale
	view.create_tween().tween_property(view, "scale", rest, _cfg.bounce_seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A merge: the hero hops and its tag flashes and pops.
func flash(index: int) -> void:
	bounce(index)
	var tag := _tags[index]
	tag.pivot_offset = tag.size / 2.0
	tag.modulate = _cfg.flash_color
	tag.scale = Vector2.ONE * _cfg.bounce_scale
	var tween := tag.create_tween().set_parallel()
	tween.tween_property(tag, "modulate", Color.WHITE, _cfg.flash_seconds)
	tween.tween_property(tag, "scale", Vector2.ONE, _cfg.flash_seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_weapon(view: CombatantView, hero: OwnedHero) -> void:
	view.set_run_weapon(hero.weapon, Content.registry.weapon_looks())


func _make_view(hero: OwnedHero, slot: int) -> CombatantView:
	var zone := _state.team.board.zone_of(slot)
	var unit := Combatant.from_character(hero.data, slot, zone == Board.Zone.BACK)
	HeroLooks.dress([unit])
	var view: CombatantView = VIEW_SCENE.instantiate()
	_world.add_child(view)
	view.setup(unit, _battle_cfg)
	view.position = _tile_pos[slot]
	view.rotation_degrees.y = _cfg.hero_yaw_degrees
	view.scale = Vector3.ONE * _cfg.hero_scale
	return view


## How high a hero reaches above its tile: hats, wings, shields and held weapons count.
func _top_of(view: CombatantView) -> float:
	var top := BodyMeasure.height_of(view, _battle_cfg, Content.registry)
	var to_view := view.global_transform.affine_inverse()
	for mesh: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh != null and mesh.is_visible_in_tree():
			top = maxf(top, ((to_view * mesh.global_transform) * mesh.get_aabb()).end.y)
	return top * _cfg.hero_scale * _cfg.board_head_margin


## Where a slot's hero has its head on this Control (the top of the model and the face under it).
func head_rect(index: int) -> Rect2:
	var entry = _views[index]
	if entry == null:
		return Rect2()
	var crown := _camera.unproject_position(_tile_pos[index] + Vector3.UP * entry["top"] / _cfg.board_head_margin)
	var chin := _camera.unproject_position(_tile_pos[index] + Vector3.UP * entry["top"] * 0.75)  # tune-ok: the top quarter
	var side := chin.y - crown.y
	return Rect2(crown.x - side / 2.0, crown.y, side, side)


func _recolor() -> void:
	for i in _tile_mats.size():
		var color := _tile_base[i]
		if _heroes_by_slot[i] == null:
			color = color.darkened(1.0 - _cfg.tile_empty_dim)
		if _valid.has(i):
			color = color.lerp(_cfg.tile_valid_color, 0.55)  # tune-ok: look only
		if _carrying and not _valid.has(i):
			color = color.darkened(_cfg.tile_carry_dim)
		if i == _hover or i == _focused:
			color = color.lerp(_cfg.tile_hover_color, 0.4)  # tune-ok: look only
			if _carrying and _valid.has(i) and _heroes_by_slot[i] != null:  # a swap: both ends show
				color = _cfg.tile_selected_color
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
		l.position = p - Vector2(l.size.x if l.get_meta("right") else 0.0, l.size.y / 2.0)
	var half := Vector3(_cfg.tile_size / 2.0, 0.0, _cfg.tile_depth / 2.0)
	var board := _state.team.board
	for i in _proxies.size():
		var rect := Rect2(_camera.unproject_position(_tile_pos[i] - half), Vector2.ZERO)
		for side: Vector3 in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1)]:
			rect = rect.expand(_camera.unproject_position(_tile_pos[i] + half * side))
		_proxies[i].position = rect.position
		_proxies[i].size = rect.size
	for i in _tags.size():
		var tag := _tags[i]
		_fit_name(i)
		tag.reset_size()
		if board.zone_of(i) == Board.Zone.FRONT and _views[i] != null:
			# Above the head, so it never lies over the faces of the row in front of it.
			var above := _camera.unproject_position(_tile_pos[i] + Vector3.UP * _views[i]["top"])
			tag.position = above - Vector2(tag.size.x / 2.0, tag.size.y)
			continue
		var p := _camera.unproject_position(_tile_pos[i] + Vector3(0.0, 0.0, _cfg.tile_depth / 2.0 + _cfg.tag_front_offset))
		tag.position = p - Vector2(tag.size.x / 2.0, 0.0)
		var below := i + _cfg.back_line_size
		if board.zone_of(i) == Board.Zone.BACK and below < board.front_size + board.back_size and _views[below] != null:
			# A hero stands right in front: end above their head, over this hero's own feet.
			var heads := _camera.unproject_position(_tile_pos[below] + Vector3.UP * _views[below]["top"])
			tag.position.y = minf(p.y, heads.y - tag.size.y)


# --- mouse -------------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if _camera == null:
		return
	if event is InputEventMouseMotion:
		var slot := _slot_at(event.position)
		if slot != _hover:
			_look(slot)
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
	var slot := _slot_at(at_position)
	if slot != _hover:
		_look(slot)
	return data is Dictionary and data.has("hub_hero") and slot >= 0


func _drop_data(at_position: Vector2, data: Variant) -> void:
	dropped.emit(data, _slot_at(at_position))


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_pressed_slot = -1
	elif what == NOTIFICATION_MOUSE_EXIT and _hover != -1:
		_hover = -1
		_recolor()
		looked_at.emit(-1)


func _look(slot: int) -> void:
	_hover = slot
	_recolor()
	looked_at.emit(slot if slot >= 0 and _heroes_by_slot[slot] != null else -1)


## The tile under a mouse position: a hero's body first (the ray against a plane at chest height),
## then the ground.
func _slot_at(pos: Vector2) -> int:
	var origin := _camera.project_ray_origin(pos)
	var dir := _camera.project_ray_normal(pos)
	var half := _cfg.tile_size / 2.0
	var half_depth := _cfg.tile_depth / 2.0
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
			if absf(p.x - _tile_pos[i].x) <= half and absf(p.z - _tile_pos[i].z) <= half_depth:
				return i
	return -1

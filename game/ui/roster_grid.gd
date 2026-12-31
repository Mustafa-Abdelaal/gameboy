class_name RosterGrid
extends ScrollContainer
## The grid of hero tiles for team select and Collection. It only shows and reports: the screen says
## which hero has which place (set_badges) and who cannot be picked (set_blocked).

## The highlight (focus) moved to a hero, by keys, gamepad or mouse hover.
signal highlighted(hero: CharacterData)
## The hero was pressed (ui_accept or left click).
signal chosen(hero: CharacterData)
## Right click on a tile.
signal remove_requested(hero: CharacterData)
## A blocked hero was pressed; the tile has shaken.
signal refused(hero: CharacterData, reason: String)
## The highlight tried to leave the grid. The focus has not moved: the screen moves it.
signal edge_left(side: Side)

var _config := TeamSelectConfig.get_config()
var _grid := GridContainer.new()
var _mark := GridMark.new()
var _order: Array[CharacterData] = []
var _tiles := {}  # hero id -> Tile
var _highlighted: CharacterData


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = true
	theme = Theme.new()
	theme.default_font = _config.font
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, _config.grid_padding)
	add_child(margin)
	_grid.columns = _config.columns
	_grid.add_theme_constant_override("h_separation", _config.tile_gap)
	_grid.add_theme_constant_override("v_separation", _config.tile_gap)
	margin.add_child(_grid)
	margin.add_child(_mark)  # after the grid: over the tiles, in the same box


## Finished heroes first, the stand-in dummies after them; each group by id.
static func ordered(heroes: Array[CharacterData]) -> Array[CharacterData]:
	var out := heroes.duplicate()
	out.sort_custom(func(a: CharacterData, b: CharacterData) -> bool:
		var a_done := is_finished(a)
		if a_done != is_finished(b):
			return a_done
		return String(a.id) < String(b.id))
	return out


## True when the hero's default look has a model of its own (not none, not a dummy) and move animations.
static func is_finished(hero: CharacterData) -> bool:
	if hero.default_skin == null:
		return false
	var skin := hero.default_skin.worn()
	var model := skin.model_scene
	return model != null and not TeamSelectConfig.get_config().dummy_models.has(model) and not skin.move_anims.is_empty()


## The heroes a menu may list: a hero without a body or without moves is offered nowhere, in developer
## mode too. Every screen that lists heroes asks here (or is_finished).
static func offered(heroes: Array[CharacterData]) -> Array[CharacterData]:
	return heroes.filter(is_finished)


## The first word of the display name: what fits under a tile.
static func short_name(hero: CharacterData) -> String:
	return hero.display_name.get_slice(" ", 0)


func set_heroes(heroes: Array[CharacterData]) -> void:
	for tile: Tile in _tiles.values():
		_grid.remove_child(tile)
		tile.queue_free()
	_tiles.clear()
	_highlighted = null
	_order = ordered(heroes)
	for hero in _order:
		var tile := Tile.new(hero)
		_grid.add_child(tile)
		_tiles[hero.id] = tile
		tile.focus_entered.connect(_on_focused.bind(hero))
		tile.pressed.connect(activate.bind(hero.id))
		tile.right_clicked.connect(func() -> void: remove_requested.emit(hero))
		tile.step.connect(move_focus.bind(hero.id))


## The heroes in the order shown.
func heroes() -> Array[CharacterData]:
	return _order


func highlighted_hero() -> CharacterData:
	return _highlighted


func tile(id: StringName) -> Tile:
	return _tiles.get(id)


## Focuses a hero's tile (the first tile when `id` is not there). False when the grid is empty.
func focus_hero(id: StringName = &"") -> bool:
	var found: Tile = _tiles.get(id)
	if found == null or not found.visible:
		var shown := shown_heroes()
		found = null if shown.is_empty() else _tiles[shown[0].id]
	if found == null:
		return false
	found.grab_focus()
	return true


## Puts the place marks on the tiles: hero id -> "1".."4", "B" or "S". Heroes not listed have none.
func set_badges(badges: Dictionary) -> void:
	for id in _tiles:
		(_tiles[id] as Tile).set_badge(String(badges.get(id, "")))


## Greys a hero with a reason ("No support move"); an empty reason frees it.
func set_blocked(id: StringName, reason: String) -> void:
	if _tiles.has(id):
		(_tiles[id] as Tile).set_reason(reason)


## Shows only the heroes with this element or class; &"" shows everyone.
func set_filter(id: StringName) -> void:
	for hero in _order:
		(_tiles[hero.id] as Tile).visible = id == &"" or hero.elements.has(id) or hero.combat_class == id
	scroll_vertical = 0


## The heroes the filter lets through, in the order shown.
func shown_heroes() -> Array[CharacterData]:
	return _order.filter(func(h: CharacterData) -> bool: return (_tiles[h.id] as Tile).visible)


## What ui_accept or a click on this hero does.
func activate(id: StringName) -> void:
	var found: Tile = _tiles.get(id)
	if found == null:
		return
	if found.reason.is_empty():
		_mark.flash()
		chosen.emit(found.hero)
	else:
		found.shake()
		refused.emit(found.hero, found.reason)


## One step of the highlight from the tile of `from`. Left wraps round inside the row; right past the
## row's end and down past the last row report edge_left.
func move_focus(side: Side, from: StringName) -> void:
	var found: Tile = _tiles.get(from)
	if found == null:
		return
	var shown := shown_heroes()
	var at := shown.find(found.hero)
	if at < 0:
		return
	var count := shown.size()
	var cols := _grid.columns
	var row := at / cols
	var col := at % cols
	var to := -1
	match side:
		SIDE_LEFT:
			to = at - 1 if col > 0 else mini(at + cols - 1, count - 1)
		SIDE_RIGHT:
			if col < cols - 1 and at + 1 < count:
				to = at + 1
		SIDE_TOP:
			if row > 0:
				to = at - cols
		SIDE_BOTTOM:
			if row < (count - 1) / cols:
				to = mini(at + cols, count - 1)
	if to < 0:
		edge_left.emit(side)
	else:
		focus_hero(shown[to].id)


## The light corner with the place a hero has ("1" to "4", "B", "S"), at the top right of a leaning box.
static func draw_place_badge(canvas: CanvasItem, box: Rect2, text: String, size_px: int) -> void:
	var config := TeamSelectConfig.get_config()
	var style := UiStyle.get_style()
	var side := config.badge_side
	var corner := Slant.slice(Rect2(box.end.x - side, box.position.y, side, box.size.y), 0.0, side)
	canvas.draw_colored_polygon(corner, style.text_main)
	var middle := (corner[0] + corner[2]) / 2.0
	var y := middle.y + (config.font.get_ascent(size_px) - config.font.get_descent(size_px)) / 2.0
	canvas.draw_string(config.font, Vector2(middle.x - side / 2.0, y), text, HORIZONTAL_ALIGNMENT_CENTER, side,
			size_px, style.highlight_text)


func _on_focused(hero: CharacterData) -> void:
	_highlighted = hero
	_mark.go_to(_tiles[hero.id])
	highlighted.emit(hero)


## One tile. Picked = a light name strip and a light badge with the place. The gold frame around the
## focused tile is the grid's one travelling GridMark, so gold only ever means "this one".
class Tile extends Control:
	signal pressed
	signal right_clicked
	signal step(side: Side)

	const STEPS := {&"ui_left": SIDE_LEFT, &"ui_right": SIDE_RIGHT, &"ui_up": SIDE_TOP, &"ui_down": SIDE_BOTTOM}

	var hero: CharacterData
	var badge := ""
	var reason := ""
	var _config := TeamSelectConfig.get_config()
	var _face := Control.new()  # everything visible, so it can grow and shake inside the grid's cell
	var _icon: CharacterIcon  # only for a hero without a picture
	var _picture: Texture2D
	var _over := Control.new()  # drawn above the portrait
	var _stamp := 1.0  # the place number's size while it stamps on

	func _init(who: CharacterData) -> void:
		hero = who
		name = String(who.id)
		custom_minimum_size = _config.tile_size
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_PASS  # the wheel still scrolls the grid
		_face.size = _config.tile_size
		_face.pivot_offset = _config.tile_size / 2.0  # tune-ok
		_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_face.draw.connect(_draw_back)
		add_child(_face)
		_icon = CharacterIcon.make(who, _config.tile_size.x)
		_icon.leaning = true
		_icon.size = _config.tile_size
		_picture = CharacterIcon.texture_for(who)
		_icon.visible = _picture == null
		_face.add_child(_icon)
		_over.size = _config.tile_size
		_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_over.draw.connect(_draw_front)
		_face.add_child(_over)
		focus_entered.connect(_show_focus.bind(true))
		pressed.connect(UiFx.bump.bind(self))
		focus_exited.connect(_show_focus.bind(false))
		UiFx.focus_on_hover(self)

	## Only the leaning shape counts: the boxes of two neighbours overlap at their corners.
	func _has_point(point: Vector2) -> bool:
		return Slant.has(Rect2(Vector2.ZERO, size), point)

	func set_badge(text: String) -> void:
		badge = text
		_over.queue_redraw()

	## The number lands on the tile from above its size.
	func stamp() -> void:
		if not is_inside_tree():
			return
		var style := UiStyle.get_style()
		var step := func(value: float) -> void:
			_stamp = value
			_over.queue_redraw()
		create_tween().tween_method(step, style.stamp_scale, 1.0, style.stamp_time)

	func set_reason(text: String) -> void:
		reason = text
		tooltip_text = text
		_icon.modulate.a = 1.0 if text.is_empty() else _config.blocked_opacity
		_face.queue_redraw()
		_over.queue_redraw()

	func shake() -> void:
		if not is_inside_tree():
			return
		var tween := create_tween()
		var part := _config.shake_time / 3.0  # tune-ok
		tween.tween_property(_face, "position:x", _config.shake_distance, part)
		tween.tween_property(_face, "position:x", -_config.shake_distance, part)
		tween.tween_property(_face, "position:x", 0.0, part)

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			grab_focus()
			pressed.emit()
		elif click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
			accept_event()
			right_clicked.emit()
		elif event.is_action_pressed(&"ui_accept"):
			accept_event()
			pressed.emit()
		else:
			for action: StringName in STEPS:
				if event.is_action_pressed(action, true):
					accept_event()  # a held stick sends many events: only its first crossing moves
					if not event is InputEventJoypadMotion or Input.is_action_just_pressed(action):
						step.emit(STEPS[action])
					return

	func _show_focus(on: bool) -> void:
		var style := UiStyle.get_style()
		var to := Vector2.ONE * (style.hover_scale if on else 1.0)
		if is_inside_tree():
			create_tween().tween_property(_face, "scale", to, style.hover_time)
		else:
			_face.scale = to
		_face.queue_redraw()
		_over.queue_redraw()

	func _draw_back() -> void:
		var rect := Rect2(Vector2.ZERO, _config.tile_size)
		var low := _config.panel_color
		if not hero.elements.is_empty():
			low = low.lerp(AttributeIcons.get_icons().colour_of(hero.elements[0]), _config.tile_tint)
		low.a = 1.0
		var high := Color(_config.panel_color, 1.0)
		_face.draw_polygon(Slant.points(rect), PackedColorArray([high, high, low, low]))
		if _picture != null:
			Slant.picture(_face, rect, _picture, Color(1.0, 1.0, 1.0, 1.0 if reason.is_empty() else _config.blocked_opacity),
					CharacterIcon.face_for(hero), _config.face_size, _config.face_middle, rect.size.y - _config.tile_name_height)

	func _draw_front() -> void:
		var style := UiStyle.get_style()
		var rect := Rect2(Vector2.ZERO, _config.tile_size)
		var font := _config.font
		var size_px := _config.name_font_size
		var picked := not badge.is_empty()
		var strip_top := rect.size.y - _config.tile_name_height
		_over.draw_colored_polygon(Slant.slice(rect, strip_top, rect.size.y), style.text_main if picked else style.strip_color)
		var middle := _config.tile_name_height / 2.0
		var lean := style.slant * (rect.size.y / 2.0 - middle)  # the strip sits this far left of the tile's middle
		var baseline := strip_top + middle + (font.get_ascent(size_px) - font.get_descent(size_px)) / 2.0
		var text_color := style.highlight_text if picked else (style.text_main if reason.is_empty() else style.text_dim)
		_over.draw_string(font, Vector2(-lean, baseline), RosterGrid.short_name(hero), HORIZONTAL_ALIGNMENT_CENTER,
				rect.size.x, size_px, text_color)
		if not reason.is_empty():  # a dark band over the greyed portrait
			var lines := font.get_multiline_string_size(reason, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size_px)
			var top := (strip_top - lines.y) / 2.0
			_over.draw_colored_polygon(Slant.slice(rect, top, top + lines.y), _config.panel_color)
			_over.draw_multiline_string(font, Vector2(0, top + font.get_ascent(size_px)), reason,
					HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size_px, -1, style.text_main)
		var side := Vector2.ONE * _config.element_side
		var from := Vector2(style.slant * rect.size.y / 2.0 + _config.badge_inset, _config.badge_inset)
		for i in hero.elements.size():
			AttributeBadge.paint(_over, Rect2(from + Vector2(0, i * side.y).rotated(atan(style.slant)), side), hero.elements[i])
		Slant.frame(_over, rect, style.text_main if picked else _config.panel_border,
				_config.picked_border_width if picked else _config.panel_border_width)
		if picked:
			var corner := Vector2(rect.end.x - _config.badge_side / 2.0, _config.badge_side / 2.0)  # tune-ok
			_over.draw_set_transform(corner * (1.0 - _stamp), 0.0, Vector2.ONE * _stamp)
			RosterGrid.draw_place_badge(_over, rect, badge, size_px)
			_over.draw_set_transform(Vector2.ZERO)

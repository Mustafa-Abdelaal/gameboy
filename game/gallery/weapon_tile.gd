class_name WeaponTile
extends Button
## One weapon in the characters page's grid, leaning like the hero tiles: its owner's face, the class badge, and a
## dark strip with stars, class and name. Grows on the highlight; the grid's one gold frame (GridMark) marks it.

const BOX_STYLES := ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]

var weapon: WeaponData
var _owner: CharacterData
var _picture: Texture2D
var _config := TeamSelectConfig.get_config()
var _face := Control.new()  # everything visible, so it can grow inside the grid's cell


func _init(shown: WeaponData, belongs_to: CharacterData) -> void:
	weapon = shown
	_owner = belongs_to
	_picture = CharacterIcon.texture_for(belongs_to)
	name = String(weapon.id)
	toggle_mode = true
	custom_minimum_size = _config.weapon_tile_size
	mouse_filter = Control.MOUSE_FILTER_PASS  # the wheel still scrolls the grid
	set_meta("no_fx", true)  # it draws itself: no gold bar from the menu theme
	for box: String in BOX_STYLES:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())
	_face.size = _config.weapon_tile_size
	_face.pivot_offset = _face.size / 2.0  # tune-ok
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	add_child(_face)
	focus_entered.connect(_grow.bind(true))
	focus_exited.connect(_grow.bind(false))
	UiFx.focus_on_hover(self)


## Only the leaning shape counts: the boxes of two neighbours overlap at their corners.
func _has_point(point: Vector2) -> bool:
	return Slant.has(Rect2(Vector2.ZERO, size), point)


func _grow(on: bool) -> void:
	var style := UiStyle.get_style()
	var to := Vector2.ONE * (style.hover_scale if on else 1.0)
	if is_inside_tree():
		create_tween().tween_property(_face, "scale", to, style.hover_time)
	else:
		_face.scale = to


func _draw_face() -> void:
	var style := UiStyle.get_style()
	var icons := AttributeIcons.get_icons()
	var rect := Rect2(Vector2.ZERO, _config.weapon_tile_size)
	var strip_top := rect.size.y - _config.weapon_strip_height
	var high := Color(_config.panel_color, 1.0)
	var low := high
	if _owner != null and not _owner.elements.is_empty():
		low = high.lerp(icons.colour_of(_owner.elements[0]), _config.tile_tint)
	_face.draw_polygon(Slant.points(rect), [high, high, low, low])
	var side := Vector2.ONE * _config.element_side
	if _picture != null:
		Slant.picture(_face, rect, _picture, Color.WHITE, CharacterIcon.face_for(_owner), _config.face_size,
				strip_top / 2.0, strip_top)  # tune-ok: the middle of what the strip leaves free
	_face.draw_colored_polygon(Slant.slice(rect, strip_top, rect.size.y), style.strip_color)
	var from := Vector2(style.slant * rect.size.y / 2.0 + _config.badge_inset, _config.badge_inset)
	AttributeBadge.paint(_face, Rect2(from, side), weapon.weapon_class)

	var font := _config.font
	var size_px := _config.name_font_size
	var line := font.get_height(size_px)
	var width := rect.size.x - _config.slant_box_side
	var top := strip_top + (_config.weapon_strip_height - line * 3.0) / 2.0  # tune-ok: three lines of text
	var stars := WeaponText.stars(weapon) + " "
	var kind := WeaponText.class_label(weapon.weapon_class)
	var stars_width := font.get_string_size(stars, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var both := stars_width + font.get_string_size(kind, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var at := Vector2(_text_left(rect, width, top + line / 2.0) + (width - both) / 2.0, top + font.get_ascent(size_px))  # tune-ok
	_face.draw_string(font, at, stars, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, style.accent)
	_face.draw_string(font, at + Vector2(stars_width, 0.0), kind, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, style.text_dim)
	var tall := font.get_multiline_string_size(weapon.display_name, HORIZONTAL_ALIGNMENT_CENTER, width, size_px).y
	var name_top := top + line + maxf(line * 2.0 - tall, 0.0) / 2.0  # tune-ok: a one-line name sits in the middle
	_face.draw_multiline_string(font, Vector2(_text_left(rect, width, name_top + tall / 2.0), name_top + font.get_ascent(size_px)),
			weapon.display_name, HORIZONTAL_ALIGNMENT_CENTER, width, size_px, 2, style.text_main)  # tune-ok
	Slant.frame(_face, rect, _config.panel_border, _config.panel_border_width)


## Where centred text of `width` starts at height `at`, following the lean.
func _text_left(rect: Rect2, width: float, at: float) -> float:
	return (rect.size.x - width) / 2.0 + UiStyle.get_style().slant * (rect.size.y / 2.0 - at)  # tune-ok

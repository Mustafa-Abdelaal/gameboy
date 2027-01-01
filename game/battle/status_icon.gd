class_name StatusIcon
extends Control
## One square of the status row: green for a good status, red for a bad one, its kind's picture, an arrow
## up for a stat change that helps its holder and down for one that doesn't, the turns left bottom right and the stacks top left. With no effect it is
## the "+2" square.

var effect: StatusEffect
var stacks := 1
var turns := 0
## Only on the "+N" square.
var more_text := ""
var _config: BattlePresentationConfig
var _icons: StatusIcons


func setup(config: BattlePresentationConfig, side: float, status: StatusEffect, count: int, turns_left: int, more := "") -> void:
	_config = config
	_icons = StatusIcons.get_icons()
	effect = status
	stacks = count
	turns = turns_left
	more_text = more
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * side


func _draw() -> void:
	var back := _config.hud.panel_color
	if effect != null:
		back = _config.status_good_color if effect.good else _config.status_bad_color
	draw_rect(Rect2(Vector2.ZERO, size), back)
	draw_rect(Rect2(Vector2.ZERO, size), _config.hud.panel_border_color, false, 1.0)  # tune-ok
	if effect == null:
		_write(more_text, Vector2(0.5, 0.5))  # tune-ok
		return
	var picture := _icons.picture_of(effect)
	if picture != null:
		var side := size.x * _icons.picture_share
		draw_texture_rect(picture, Rect2(size * _icons.picture_at - Vector2.ONE * side / 2.0, Vector2.ONE * side), false)  # tune-ok
	var stat := effect as StatChangeEffect
	if stat != null:
		_draw_arrow(stat.helps_holder())
	if turns > 0:
		_write(str(turns), Vector2.ONE)
	if stacks > 1:
		_write("x%d" % stacks, Vector2.ZERO)


## In the top right corner.
func _draw_arrow(up: bool) -> void:
	var height := size.y * _icons.arrow_share
	var half := height / 2.0  # tune-ok
	var middle := size.x - half
	var tip := Vector2(middle, 0.0 if up else height)
	var base := height if up else 0.0
	draw_colored_polygon(PackedVector2Array([tip, Vector2(middle + half, base), Vector2(middle - half, base)]), _icons.arrow_colour)


## `corner` is 0 or 1 on each axis (0.5 the middle).
func _write(text: String, corner: Vector2) -> void:
	var font := _icons.font
	var font_size := HudKit.drawn_size(_config.hud, _config.hud.min_font_size)
	var box := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var digit := font_size * _icons.digit_height_share
	# The baseline: a bottom number stands on the edge, the "+2" sits in the middle.
	var at := Vector2((size.x - box.x) * corner.x, digit + (size.y - digit) * corner.y)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _icons.number_outline, _config.hud.panel_color.darkened(0.6))  # tune-ok
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _config.status_text_color)

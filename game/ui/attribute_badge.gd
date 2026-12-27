class_name AttributeBadge
extends Control
## One element, class or combat type as a round badge. A missing picture draws the first letter in a
## diamond of the same colour, never a hole.

var id: StringName


static func make(of: StringName, side: float) -> AttributeBadge:
	var badge := AttributeBadge.new()
	badge.id = of
	badge.custom_minimum_size = Vector2.ONE * side
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.tooltip_text = AttributeIcons.get_icons().name_of(of)
	return badge


## Draws the badge of `of` into `rect` on any canvas item (tiles and squad places paint it themselves).
static func paint(on: CanvasItem, rect: Rect2, of: StringName) -> void:
	var icons := AttributeIcons.get_icons()
	var found := icons.entry(of)
	var colour := icons.colour_of(of)
	var center := rect.get_center()
	var half := rect.size.x / 2.0  # tune-ok
	if found != null and found.icon != null:
		on.draw_circle(center, half, icons.back_colour)
		var side := rect.size * icons.picture_share
		on.draw_texture_rect(found.icon, Rect2(center - side / 2.0, side), false, colour)  # tune-ok
		return
	var diamond := PackedVector2Array([center + Vector2(0, -half), center + Vector2(half, 0),
			center + Vector2(0, half), center + Vector2(-half, 0)])
	on.draw_colored_polygon(diamond, icons.back_colour)
	diamond.append(diamond[0])
	on.draw_polyline(diamond, colour, 2.0)  # tune-ok
	var size_px := int(rect.size.y * icons.letter_share)
	var baseline := center.y + (icons.font.get_ascent(size_px) - icons.font.get_descent(size_px)) / 2.0  # tune-ok
	on.draw_string(icons.font, Vector2(rect.position.x, baseline), icons.name_of(of).left(1),
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size_px, colour)


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), id)

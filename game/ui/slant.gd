class_name Slant
extends RefCounted
## The one leaning shape of every menu: a box whose upright sides lean to the right like this: /
## How far it leans is UiStyle.slant (sideways pixels for each pixel of height).


## The four corners of `box` leaned over. The middle of the box stays where it is.
static func points(box: Rect2) -> PackedVector2Array:
	var lean := UiStyle.get_style().slant * box.size.y / 2.0
	return PackedVector2Array([
		box.position + Vector2(lean, 0.0),
		Vector2(box.end.x + lean, box.position.y),
		box.end - Vector2(lean, 0.0),
		Vector2(box.position.x - lean, box.end.y),
	])


## Draws the leaning box on `canvas`, with smooth edges. Call it from that node's _draw.
static func fill(canvas: CanvasItem, box: Rect2, color: Color) -> void:
	if box.size.x <= 0.0 or box.size.y <= 0.0 or color.a <= 0.0:
		return
	var corners := points(box)
	canvas.draw_colored_polygon(corners, color)
	corners.append(corners[0])
	canvas.draw_polyline(corners, color, 1.0, true)

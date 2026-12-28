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


## The part of the leaning `box` between two heights, measured from its top: a name strip or a corner badge.
static func slice(box: Rect2, top: float, bottom: float) -> PackedVector2Array:
	var slant := UiStyle.get_style().slant
	var high := slant * (box.size.y / 2.0 - top)
	var low := slant * (box.size.y / 2.0 - bottom)
	return PackedVector2Array([
		box.position + Vector2(high, top),
		Vector2(box.end.x + high, box.position.y + top),
		Vector2(box.end.x + low, box.position.y + bottom),
		box.position + Vector2(low, bottom),
	])


## The outline of the leaning box. It starts in the middle of the top edge, so all four corners are sharp.
static func frame(canvas: CanvasItem, box: Rect2, color: Color, width: float) -> void:
	if color.a <= 0.0 or width <= 0.0:
		return
	var c := points(box)
	var start := (c[0] + c[1]) / 2.0
	canvas.draw_polyline(PackedVector2Array([start, c[1], c[2], c[3], c[0], start]), color, width, true)


## A picture that fills the leaning box: whole in width, from its top down, never stretched.
##
## With a `face` (its box as shares of the picture) the picture is laid so that the face is `face_size` pixels tall with
## its middle `face_middle` pixels under the box's top, and the picture still reaches down to `bottom`.
static func picture(canvas: CanvasItem, box: Rect2, texture: Texture2D, color := Color.WHITE, face := Rect2(),
		face_size := 0.0, face_middle := 0.0, bottom := 0.0) -> void:
	var corners := points(box)
	var width := corners[1].x - corners[3].x
	var shown := Vector2(width, width * texture.get_height() / maxf(texture.get_width(), 1.0))
	if shown.y < box.size.y:
		shown *= box.size.y / shown.y
	var from := Vector2(box.get_center().x - shown.x / 2.0, box.position.y)
	if face.has_area():
		shown = Vector2(texture.get_width() / maxf(texture.get_height(), 1.0), 1.0) * face_size / face.size.y
		var middle := Vector2(box.get_center().x + UiStyle.get_style().slant * (box.size.y / 2.0 - face_middle),
				box.position.y + face_middle)
		from = middle - face.get_center() * shown
		from.y = maxf(from.y, box.position.y + bottom - shown.y)
	var uvs := PackedVector2Array()
	for corner in corners:
		uvs.append((corner - from) / shown)
	canvas.draw_colored_polygon(corners, color, uvs, texture)


## True when `point` is inside the leaning box.
static func has(box: Rect2, point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point, points(box))

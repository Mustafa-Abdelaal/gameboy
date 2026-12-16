class_name HudBoxes
extends Resource
## The screen rectangles the battle HUD covers, in design pixels (the game is laid out for
## 1920x1080): content/presentation/hud_boxes.tres. Only the framing test reads it (B20): when a
## HUD panel moves, change its box here and the test shows which camera shots now hide a fighter.
## The boxes are read from a real 1920x1080 battle capture.

## Design resolution the boxes are measured in.
@export var screen_size: Vector2i
## Box name -> rectangle (x, y, width, height) of one HUD panel.
@export var boxes: Dictionary[StringName, Rect2]
## Pixels kept clear between a fighter and the screen edge or a HUD box.
@export var margin: float


## Names of the boxes that contain `point`, grown by `margin`.
func covering(point: Vector2) -> PackedStringArray:
	var out := PackedStringArray()
	for box_name in boxes:
		if (boxes[box_name] as Rect2).grow(margin).has_point(point):
			out.append(String(box_name))
	return out


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if screen_size.x <= 0 or screen_size.y <= 0 or margin < 0.0:
		out.append("hud boxes: screen_size must be above 0 and margin not negative")
	for box_name in boxes:
		var r: Rect2 = boxes[box_name]
		if r.size.x <= 0.0 or r.size.y <= 0.0 or not Rect2(Vector2.ZERO, Vector2(screen_size)).encloses(r):
			out.append("hud boxes: '%s' must have a size and sit inside the screen" % box_name)
	return out

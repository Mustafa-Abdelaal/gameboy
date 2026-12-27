class_name SlantStrip
extends Control
## A dark leaning strip with a gold leading edge, for a line of text to stand on. Put a Label inside.


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var style := UiStyle.get_style()
	Slant.fill(self, Rect2(Vector2.ZERO, size), style.strip_color)
	Slant.fill(self, Rect2(size.x + style.strip_edge_width, 0.0, style.strip_edge_width, size.y), style.accent)

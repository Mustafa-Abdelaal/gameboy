class_name FollowingNumber
extends Control
## Holds one damage number and keeps it at the place in the world where it appeared, also when the camera cuts to another
## picture. The number plays its own rise and fade inside; this only moves what holds it, and goes when the number goes.

var _camera: Camera3D
var _place: Vector3
var _start: Vector2
var _label: Label
var _bounds: Rect2


func _init(label: Label, camera: Camera3D, place: Vector3, bounds := Rect2()) -> void:
	_label = label
	_bounds = bounds
	_camera = camera
	_place = place
	_start = camera.unproject_position(place)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.tree_exited.connect(queue_free)
	add_child(label)


func _process(_delta: float) -> void:
	visible = not _camera.is_position_behind(_place)
	if visible:
		position = _camera.unproject_position(_place) - _start
		if _bounds.has_area() and is_instance_valid(_label):  # held at the edge when a cut would carry it off
			var at := _label.position + position
			position += at.clamp(_bounds.position, _bounds.end - _label.size) - at

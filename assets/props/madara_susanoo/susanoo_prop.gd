extends PropScene
## The root of Madara's Susanoo (content/presentation/props/madara_susanoo.tscn). Two knobs for the whole giant,
## so that a clip needs one track for each and not one per piece.

## 0 nothing, 1 all of it: ribs first, then the body and head, then the arms and blades.
@export_range(0.0, 1.0) var build := 1.0:
	set(value):
		build = value
		_send(&"build", value)
## 0 whole, 1 gone: it burns away from the floor upward.
@export_range(0.0, 1.0) var dissolve := 0.0:
	set(value):
		dissolve = value
		_send(&"dissolve", value)


func _ready() -> void:
	_send(&"build", build)
	_send(&"dissolve", dissolve)


func _send(knob: StringName, value: float) -> void:
	for piece: Node in find_children("*", "MeshInstance3D", true, false):
		(piece as MeshInstance3D).set_instance_shader_parameter(knob, value)

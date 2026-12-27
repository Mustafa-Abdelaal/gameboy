extends PropScene
## The root of Madara's Susanoo (content/presentation/props/madara_susanoo.tscn). Sliders for the whole giant,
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
## 0 no blades, 1 all four at full length: they shoot out of the fists.
@export_range(0.0, 1.0) var blades := 1.0:
	set(value):
		blades = value
		_send(&"blades", value)
## The torn flames round the arms and beside the waist: 0 none, 1 the big ones of the hand signs.
@export_range(0.0, 1.0) var flames := 0.35:
	set(value):
		flames = value
		_send(&"flames", value)

## The second of the clip "four_blades" that shows: the light trails behind the blades read it.
@export var moment := -10.0:
	set(value):
		moment = value
		_send(&"moment", value)


func _ready() -> void:
	for knob: StringName in [&"build", &"dissolve", &"blades", &"flames", &"moment"]:
		_send(knob, get(knob))


func _send(knob: StringName, value: float) -> void:
	for piece: Node in find_children("*", "MeshInstance3D", true, false):
		(piece as MeshInstance3D).set_instance_shader_parameter(knob, value)

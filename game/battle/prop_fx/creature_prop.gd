class_name CreatureProp
extends PropScene
## The root of a prop cue's scene that is a creature: a model with a skeleton that plays its own clips by name (the `clip`
## words of a line, PropPath), stands on the floor and dissolves in and out. It needs no children: the look builds it.
## The sizes in its lines are times its own size (1 = as CompanionLook.scale says), not metres.

@export var look: CompanionLook
## Metres of floor it needs around its middle: that much further from the hero or the target it stands.
@export var room: float

var body: CompanionBody


func _init() -> void:
	turns_itself = true


func _ready() -> void:
	if look != null and look.model_scene != null:
		body = CompanionBody.create(look)
		add_child(body)

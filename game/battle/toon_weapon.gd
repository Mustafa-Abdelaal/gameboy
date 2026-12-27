extends Node3D
## A weapon scene that wears its own toon materials, wherever it is instanced: ToonLook matches the
## preset's surfaces to the names of the meshes below this node. Presentation only.

@export var preset: ToonPreset


func _ready() -> void:
	ToonLook.apply(find_children("*", "MeshInstance3D", true, false), preset)

class_name PropScene
extends Node3D
## The root of a prop cue's scene (content/presentation/props/) whose own clips do more than the shared rules
## (PropCueConfig). Optional: a scene with a plain root follows the shared rules in everything.

## It keeps its front to the target: the shared `spin_turns` leave it alone, its parts turn by themselves.
@export var turns_itself := false
## The verbs during which it keeps the size it had when the line began: its clip makes it smaller.
@export var keeps_size: Array[StringName] = []

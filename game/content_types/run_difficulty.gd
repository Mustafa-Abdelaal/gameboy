class_name RunDifficulty
extends Resource
## One run length option (Short, Normal, Long). Lives inside content/run/run.tres.

@export var id: StringName
@export var display_name: String
## Total nodes on the map, boss included.
@export var node_count: int = 0
## Id of the difficulty that must have been won before this one opens (empty = always open).
@export var unlock_requires: StringName = &""

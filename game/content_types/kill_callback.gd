class_name KillCallback
extends Resource
## After `killer` lands the killing blow, the killer plays `clip` (spec 06, part C piece 4).

## Character or enemy id of the one who lands the kill. Required.
@export var killer: StringName
## Id of the one who dies. Empty = any target.
@export var victim: StringName
## Id of the move that killed. Empty = any move.
@export var move_id: StringName
## Clip name as `library/clip`, for example `custom/Taunt`.
@export var clip: StringName
@export var note: String = ""


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if killer.is_empty():
		problems.append("kill callback: killer is empty")
	var parts := String(clip).split("/")
	if parts.size() != 2 or parts[0].is_empty() or parts[1].is_empty():  # tune-ok
		problems.append("kill callback for '%s': clip '%s' must look like library/clip" % [killer, clip])
	return problems

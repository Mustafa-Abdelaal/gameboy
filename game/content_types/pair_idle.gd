class_name PairIdle
extends Resource
## Two characters that share an idle while both are on the battlefield and alive (spec 06, part C).
## A plays clip_a and B plays clip_b; the two may be the same clip.

@export var character_a: StringName
@export var character_b: StringName
## Clip names as `library/clip`, for example `custom/DanceLeft`.
@export var clip_a: StringName
@export var clip_b: StringName
@export var note: String = ""


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if character_a.is_empty() or character_b.is_empty():
		problems.append("pair idle: a character id is empty")
	elif character_a == character_b:
		problems.append("pair idle: '%s' is paired with itself" % character_a)
	for clip in [clip_a, clip_b]:
		var parts := String(clip).split("/")
		if parts.size() != 2 or parts[0].is_empty() or parts[1].is_empty():  # tune-ok
			problems.append("pair idle %s + %s: clip '%s' must look like library/clip" % [character_a, character_b, clip])
	return problems

class_name AnimationMap
extends Resource
## Which clip a character plays in which situation: an ordered list of
## AnimationRules. The first rule of a slot whose conditions hold wins.
## File: content/animation_map/<character_id>.tres (see spec 06).

@export var id: StringName
@export var character_id: StringName
@export var rules: Array[AnimationRule] = []

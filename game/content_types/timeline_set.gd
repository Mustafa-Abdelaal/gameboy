class_name TimelineSet
extends Resource
## Which MoveTimeline a move gets when its skin has no override: archetype -> MoveTimeline.
## The archetype is the move kind and delivery in lowercase joined by an underscore, for example
## `basic_melee` or `heavy_projectile` (`TimelineSet.archetype_of`). File: content/presentation/
## timelines/defaults.tres. An archetype with no entry plays the old code path.

@export var id: StringName
@export var timelines: Dictionary = {}


static func archetype_of(move: MoveData) -> StringName:
	if move == null:
		return &""
	return StringName("%s_%s" % [String(MoveData.Kind.keys()[move.kind]).to_lower(), move.delivery_name()])


## The timeline for `archetype`, or null.
func for_archetype(archetype: StringName) -> MoveTimeline:
	var found = timelines.get(archetype)
	if found == null:
		found = timelines.get(String(archetype))
	return found as MoveTimeline


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for key in timelines:
		if not timelines[key] is MoveTimeline:
			out.append("%s is not a MoveTimeline" % key)
		elif String(key) != String(key).to_lower() or not String(key).contains("_"):
			out.append("archetype '%s' must be lowercase kind_delivery, like basic_melee" % key)
	return out

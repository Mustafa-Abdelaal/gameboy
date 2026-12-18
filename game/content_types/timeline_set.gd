class_name TimelineSet
extends Resource
## Which MoveTimeline a move gets when its skin has no override: archetype -> MoveTimeline.
## The archetype is the move kind and delivery in lowercase joined by an underscore, for example
## `basic_melee` or `heavy_projectile` (`TimelineSet.archetype_of`); a key that is only a
## kind (`ultimate`) covers every delivery of that kind. File: content/presentation/timelines/
## defaults.tres. An archetype with no entry plays the old code path.

@export var id: StringName
@export var timelines: Dictionary = {}
## Enemies' attacks by delivery (melee, projectile, area, magic), so their turn is timed apart from a
## hero's. A delivery with no entry falls back to `timelines`.
@export var enemy_timelines: Dictionary = {}


static func archetype_of(move: MoveData) -> StringName:
	if move == null:
		return &""
	return StringName("%s_%s" % [String(MoveData.Kind.keys()[move.kind]).to_lower(), move.delivery_name()])


## The timeline for `move`: its archetype's, else the one for its kind alone (`ultimate`: one file for
## every delivery), else null.
func for_move(move: MoveData) -> MoveTimeline:
	var found := for_archetype(archetype_of(move))
	if found == null and move != null:
		found = for_archetype(StringName(String(MoveData.Kind.keys()[move.kind]).to_lower()))
	return found


## The timeline for an enemy using `move`.
func for_enemy_move(move: MoveData) -> MoveTimeline:
	if move == null:
		return null
	var found = enemy_timelines.get(move.delivery_name())
	if found == null:
		found = enemy_timelines.get(String(move.delivery_name()))
	return found as MoveTimeline if found != null else for_move(move)


## The timeline for `archetype`, or null.
func for_archetype(archetype: StringName) -> MoveTimeline:
	var found = timelines.get(archetype)
	if found == null:
		found = timelines.get(String(archetype))
	return found as MoveTimeline


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for key in enemy_timelines:
		if not enemy_timelines[key] is MoveTimeline or not MoveData.DELIVERY_NAMES.has(StringName(key)):
			out.append("enemy timeline '%s' must be a delivery name mapped to a MoveTimeline" % key)
	for key in timelines:
		if not timelines[key] is MoveTimeline:
			out.append("%s is not a MoveTimeline" % key)
		elif String(key) != String(key).to_lower() or not (String(key).contains("_") or MoveData.Kind.keys().has(String(key).to_upper())):
			out.append("archetype '%s' must be lowercase kind_delivery, like basic_melee, or a lone move kind like ultimate" % key)
	return out

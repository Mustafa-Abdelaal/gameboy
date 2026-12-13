class_name TuningRanges
extends Resource
## Slider ranges of the rehearsal tuning panel (spec 07 job 5): content/presentation/tuning_ranges.tres.
## Look only. Each range is a Vector3(min, max, step). A field name is looked up exactly first, then
## by suffix (a key starting with "*", like "*_frames"), then falls back to the default for its type.
## The panel widens a range when the value in the resource is outside it.

@export var id: StringName
@export var default_int: Vector3
@export var default_float: Vector3
@export var by_field: Dictionary = {}
## Fields the panel never shows (for example the frame rate of a timeline).
@export var hidden: PackedStringArray = PackedStringArray()


## The (min, max, step) for a field.
func range_for(field: String, is_int: bool) -> Vector3:
	if by_field.has(field):
		return by_field[field]
	var best := ""
	for key in by_field:
		var k := String(key)
		if k.begins_with("*") and field.ends_with(k.substr(1)) and k.length() > best.length():
			best = k
	if not best.is_empty():
		return by_field[best]
	return default_int if is_int else default_float


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	var all := [default_int, default_float]
	for key in by_field:
		if not by_field[key] is Vector3:
			out.append("tuning ranges: %s is not a Vector3(min, max, step)" % key)
		else:
			all.append(by_field[key])
	for r in all:
		if r.x >= r.y or r.z <= 0.0:
			out.append("tuning ranges: %s needs min below max and a step above 0" % str(r))
	return out

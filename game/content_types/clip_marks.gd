class_name ClipMarks
extends Resource
## Hit marks: the moments inside an attack clip where its blows land, in seconds from the clip
## start. The battle fires hit number i's feedback (damage number, flash, effect, hit-stop,
## target reaction, sound) at mark i. One file per character, content/clip_marks/<id>.tres, and
## content/clip_marks/_stock.tres for the stock catalog clips (`stock/...`), which have the same
## timing on every character. Look only, never rules.

## File name without extension: the character's id, or `_stock`. This is the registry key.
@export var id: StringName
@export var character_id: StringName
## Clip name as the skin uses it (`library/Clip`, or just `Clip` for the model's own player)
## -> PackedFloat32Array of seconds, ascending.
@export var marks: Dictionary
## Seconds between hits that have no mark of their own (more hits than marks).
@export var extra_hit_gap: float


## The marks of `clip`, or an empty array.
func marks_of(clip: StringName) -> PackedFloat32Array:
	var value: Variant = marks.get(clip, marks.get(String(clip)))
	return value if value is PackedFloat32Array else PackedFloat32Array()


## Checks the data; returns one sentence per problem.
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id != character_id:
		out.append("clip_marks %s: id and character_id differ (%s)" % [id, character_id])
	for clip in marks:
		var value: Variant = marks[clip]
		if not value is PackedFloat32Array:
			out.append("clip_marks %s: %s is not a PackedFloat32Array" % [id, clip])
			continue
		var list: PackedFloat32Array = value
		for i in list.size():
			if list[i] < 0.0:
				out.append("clip_marks %s: %s mark %d is negative" % [id, clip, i])
			if i > 0 and list[i] < list[i - 1]:
				out.append("clip_marks %s: %s marks are not ascending at %d" % [id, clip, i])
	if extra_hit_gap < 0.0:
		out.append("clip_marks %s: extra_hit_gap is negative" % id)
	return out


## When each of `hits` hits lands. Equal counts: one to one. Fewer hits than marks: the first
## `hits` marks. More hits than marks: the extra hits are spread evenly between the last mark and
## the end of the clip (`clip_length`, 0 = unknown), or `extra_gap` apart when the clip has no
## room left. No marks (or no hits) gives an empty array: the caller keeps its old timing.
static func hit_times(clip_marks: PackedFloat32Array, hits: int, clip_length: float, extra_gap: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if clip_marks.is_empty() or hits <= 0:
		return out
	for i in mini(hits, clip_marks.size()):
		out.append(clip_marks[i])
	var extra := hits - clip_marks.size()
	if extra <= 0:
		return out
	var last := clip_marks[clip_marks.size() - 1]
	var step := extra_gap
	if clip_length > last:
		step = (clip_length - last) / float(extra + 1)
	for i in extra:
		out.append(last + step * float(i + 1))
	return out

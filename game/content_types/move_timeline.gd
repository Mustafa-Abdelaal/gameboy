class_name MoveTimeline
extends Resource
## The beat sheet of one kind of attack as data (spec 07 job 3): beats (named spans, for the
## strip and for lengths) and cues (what fires, relative to the moment of contact). Files live in
## content/presentation/timelines/; defaults.tres (TimelineSet) says which move gets which, and a
## skin can override one move (`SkinData.timelines`). Look and timing only, never rules.

@export var id: StringName
## Frames per second the frame numbers are counted in (the unit of the owner's beat sheets).
@export var fps: int = 30  # tune-ok
## Frame of the first hit's contact. Used as the contact time when the clip has no hit marks.
@export var contact_frame: int
## Frames between two hits when the clip has no hit marks.
@export var fallback_hit_gap_frames: int
@export var beats: Array[TimelineBeat] = []
@export var cues: Array[TimelineCue] = []


## The beat called `beat_name`, or null.
func beat(beat_name: StringName) -> TimelineBeat:
	for b in beats:
		if b != null and b.name == beat_name:
			return b
	return null


## Length of the beat called `beat_name` in seconds, or `fallback` when there is none.
func beat_seconds(beat_name: StringName, fallback: float) -> float:
	var b := beat(beat_name)
	if b == null or fps <= 0:
		return fallback
	return float(b.end_frame - b.start_frame) / float(fps)


## The last frame of the sheet (end of the last beat).
func total_frames() -> int:
	var last := contact_frame
	for b in beats:
		if b != null:
			last = maxi(last, b.end_frame)
	return last


## Errors, one sentence each. Unknown cue kinds are not errors (see `warnings`).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if fps <= 0:
		out.append("fps must be above 0")
	if fallback_hit_gap_frames < 0:
		out.append("fallback_hit_gap_frames must not be negative")
	var previous_end := -1
	var contact_inside := false
	for b in beats:
		if b == null:
			out.append("a beat is empty")
			continue
		if b.end_frame < b.start_frame:
			out.append("beat %s ends before it starts" % b.name)
		if b.start_frame < previous_end:
			out.append("beat %s overlaps or comes before the beat above it" % b.name)
		previous_end = maxi(previous_end, b.end_frame)
		if contact_frame >= b.start_frame and contact_frame <= b.end_frame:
			contact_inside = true
	if beats.is_empty():
		out.append("has no beats")
	elif not contact_inside:
		out.append("contact_frame %d is not inside any beat" % contact_frame)
	var has_number := false
	for cue in cues:
		if cue == null:
			out.append("a cue is empty")
			continue
		if int(cue.scope) < 0 or int(cue.scope) >= TimelineCue.Scope.size():
			out.append("cue %s has an unknown scope" % cue.kind)
		if (cue.kind == &"hitstop" or cue.kind == &"shake") and not cue.tier.is_empty() and FeedbackLibrary.tier_from_name(cue.tier) < 0:
			out.append("cue %s has an unknown tier '%s'" % [cue.kind, cue.tier])
		if cue.distance < 0.0 or cue.amount < 0.0:
			out.append("cue %s: distance and amount must not be negative" % cue.kind)
		if cue.kind == &"number":
			has_number = true
	if not has_number:
		out.append("has no number cue: the damage number and HP bars would never update")
	return out


## Guideline breaks that are not errors: cue kinds this build does not know.
func warnings() -> PackedStringArray:
	var out := PackedStringArray()
	for cue in cues:
		if cue != null and not cue.is_known_kind():
			out.append("cue kind '%s' is unknown and will be skipped" % cue.kind)
	return out

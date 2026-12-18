class_name FaceSet
extends Resource
## One character's face: the expressions it has and which battle moment plays which one
## (content/presentation/face_expressions.tres lists one FaceSet per skin; the player is FacePlayer).
## Look only: nothing here touches gameplay.

## The skin this face belongs to (content/skins/<id>.tres), e.g. welt_default.
@export var skin_id: StringName
## The expressions: an AnimationLibrary of face-bone clips (tools/anim/face_import.sh builds it).
## A clip name is an expression id.
@export var library: AnimationLibrary
## The expression the face rests in, and returns to once a held expression has run out.
@export var idle: StringName = &"neutral"
## Battle moment -> expression id. A moment is one of FaceExpressions.MOMENTS; one not listed changes nothing.
@export var moments: Dictionary = {}
## Expression id -> how long it stays (seconds) before the face returns to `idle`. An expression not
## listed stays until the next moment.
@export var hold_seconds: Dictionary = {}
## Seconds the face takes to fade from one expression to the next.
@export var blend_seconds: float = 0.1  # tune-ok
## The blink clip in the library (it moves the eyelids only, so it plays over any expression), and the
## shortest and longest wait in seconds between two blinks (a random time in between each round).
@export var blink_clip: StringName = &"blink"
@export var blink_min_seconds: float = 2.0  # tune-ok
@export var blink_max_seconds: float = 5.0  # tune-ok
## The expressions the character blinks in (eyes shut or squeezed already: no blink).
@export var blink_in: Array[StringName] = []


func validate() -> Array[String]:
	var out: Array[String] = []
	var who := "face set %s" % skin_id
	if skin_id == &"":
		out.append("face set: skin_id is empty")
	if library == null:
		out.append("%s: no library" % who)
		return out
	if not library.has_animation(idle):
		out.append("%s: idle expression '%s' is not in the library" % [who, idle])
	for moment in moments:
		if not FaceExpressions.MOMENTS.has(StringName(moment)):
			out.append("%s: moment '%s' is not one of %s" % [who, moment, FaceExpressions.MOMENTS])
		if not library.has_animation(StringName(moments[moment])):
			out.append("%s: moment '%s' plays '%s', which is not in the library" % [who, moment, moments[moment]])
	for id in hold_seconds:
		if not library.has_animation(StringName(id)):
			out.append("%s: hold_seconds names '%s', which is not in the library" % [who, id])
		elif float(hold_seconds[id]) <= 0.0:
			out.append("%s: hold_seconds of '%s' must be above 0 (leave it out to hold it)" % [who, id])
	if blend_seconds < 0.0:
		out.append("%s: blend_seconds cannot be negative" % who)
	if blink_clip != &"":
		if not library.has_animation(blink_clip):
			out.append("%s: blink clip '%s' is not in the library" % [who, blink_clip])
		if blink_min_seconds <= 0.0 or blink_max_seconds < blink_min_seconds:
			out.append("%s: blink seconds need 0 < min <= max" % who)
	for id in blink_in:
		if not library.has_animation(id):
			out.append("%s: blink_in names '%s', which is not in the library" % [who, id])
	return out

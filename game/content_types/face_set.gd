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
## How long the one slow blink of a `face` cue named `blink` takes, in seconds: long enough to be a joke of its own.
@export var slow_blink_seconds: float = 0.3  # tune-ok
## The expressions the character blinks in (eyes shut or squeezed already: no blink).
@export var blink_in: Array[StringName] = []
## Words of the move forms -> the expression of this character that shows them (wide_smile -> big_grin). A `face`
## cue takes these words and the expressions' own names. A word it has nothing for is left out: the validator says so.
@export var words: Dictionary[StringName, StringName] = {}
## Expressions with the eyes shut or squeezed. A `face` cue keeps the blink running in every other one.
@export var eyes_shut: Array[StringName] = []
## How this face speaks its voice lines. Empty: the mouth stays as the expression has it.
@export var mouth: FaceMouth


## The expression that shows `word` (an expression's own name or one of `words`), empty when this face has none.
func expression_for(word: StringName) -> StringName:
	if library != null and library.has_animation(word) and word != blink_clip:
		return word
	return words.get(word, &"")


## Can a `face` cue ask for `word`? An expression, or one slow blink.
func can_show(word: StringName) -> bool:
	return not expression_for(word).is_empty() or word == &"blink" and blink_clip != &""


## What a `face` cue may ask for, for a message.
func known_words() -> String:
	var own := PackedStringArray()
	for id in library.get_animation_list():
		if id != blink_clip:
			own.append(id)
	return ", ".join(own) + (" (also understood: %s)" % ", ".join(words.keys()) if not words.is_empty() else "")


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
		if slow_blink_seconds <= 0.0:
			out.append("%s: slow_blink_seconds must be above 0" % who)
	for id in blink_in:
		if not library.has_animation(id):
			out.append("%s: blink_in names '%s', which is not in the library" % [who, id])
	for word in words:
		if not library.has_animation(words[word]):
			out.append("%s: the word '%s' shows '%s', which is not in the library" % [who, word, words[word]])
	if mouth != null:
		for p in mouth.validate(library):
			out.append("%s: %s" % [who, p])
	for id in eyes_shut:
		if not library.has_animation(id):
			out.append("%s: eyes_shut names '%s', which is not in the library" % [who, id])
	return out

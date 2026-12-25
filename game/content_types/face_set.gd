class_name FaceSet
extends Resource
## One character's face: the expressions it has and which battle moment plays which one
## (content/presentation/face_expressions.tres lists one FaceSet per skin; the player is FacePlayer).
## Look only: nothing here touches gameplay.

## The parts of a face. Each one changes on its own time.
const PARTS: Array[StringName] = [&"lids", &"brows", &"mouth", &"gaze"]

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
## Beginning of a channel's name -> the part it belongs to (one of PARTS). A channel is one face shape, one
## face bone or one face setting of the shader. When two beginnings fit, the longer one wins.
@export var parts: Dictionary[String, StringName] = {}
## One channel's full name -> its part, for a channel the beginnings get wrong (face_close is a lid).
@export var part_of_shape: Dictionary[StringName, StringName] = {}
## How fast the face changes into an expression that has no pace of its own.
@export var pace: FacePace
## Expression id -> how fast the face changes into it.
@export var paces: Dictionary[StringName, FacePace] = {}
## How fast the face goes back to `idle`.
@export var back_pace: FacePace
## Expression id -> how fast the face goes back to `idle` from that one (pain lets go lids first).
@export var leave_paces: Dictionary[StringName, FacePace] = {}
## The expression that means "nothing on the face": a `face` cue's strength is counted from it.
@export var rest_clip: StringName = &"neutral"
## The weakest strength a `face` cue may ask for (the strongest is 1).
@export var min_strength: float = 1.0  # tune-ok
## The blink clip in the library (it moves the eyelids only, so it plays over any expression), and the
## shortest and longest wait in seconds between two blinks (a random time in between each round).
@export var blink_clip: StringName = &"blink"
@export var blink_min_seconds: float = 2.0  # tune-ok
@export var blink_max_seconds: float = 5.0  # tune-ok
## One blink, in frames at 60 a second: the lids close, stay shut, open.
@export var blink_close_frames: int = 1
@export var blink_shut_frames: int = 0
@export var blink_open_frames: int = 1
## No blink from this many frames before a blow to this many after it.
@export var blink_frames_before_contact: int = 0
@export var blink_frames_after_contact: int = 0
## A shader setting that shuts the eye (eye_shut_l) switches on only from this far shut, 0 to 1.
@export var eye_shut_from: float = 1.0  # tune-ok
## How long the one slow blink of a `face` cue named `blink` takes, in seconds: long enough to be a joke of its own.
@export var slow_blink_seconds: float = 0.3  # tune-ok
## The expressions the character blinks in (eyes shut or squeezed already: no blink).
@export var blink_in: Array[StringName] = []
## Words of the move forms -> the expression of this character that shows them (wide_smile -> big_grin). A `face`
## cue takes these words and the expressions' own names. A word it has nothing for is left out: the validator says so.
@export var words: Dictionary[StringName, StringName] = {}
## Expressions with the eyes shut or squeezed. A `face` cue keeps the blink running in every other one.
@export var eyes_shut: Array[StringName] = []
## The eyes: where they look and how far. Empty: the eyes stay as the clips have them.
@export var gaze: FaceGaze
## Expression id -> where the eyes go while it shows and no cue says (one of TimelineCue.LOOKS).
@export var looks: Dictionary[StringName, StringName] = {}
## Expression id -> size of the iris (1 = as modelled; not listed = 1).
@export var iris_sizes: Dictionary[StringName, float] = {}
## Expressions that stare: no glance while one is held.
@export var stare: Array[StringName] = []
## How this face speaks its voice lines. Empty: the mouth stays as the expression has it.
@export var mouth: FaceMouth


## The expression that shows `word` (an expression's own name or one of `words`), empty when this face has none.
func expression_for(word: StringName) -> StringName:
	if library != null and library.has_animation(word) and word != blink_clip:
		return word
	return words.get(word, &"")


## The part of the face a channel belongs to, empty when the tables have nothing for it.
func part_of(channel: StringName) -> StringName:
	if part_of_shape.has(channel):
		return part_of_shape[channel]
	var best := ""
	for prefix: String in parts:
		if prefix.length() > best.length() and String(channel).begins_with(prefix):
			best = prefix
	return parts[best] if best != "" else &""


## The pace of the change from `from` to `to`.
func pace_between(from: StringName, to: StringName) -> FacePace:
	if to == idle:
		return leave_paces.get(from, back_pace if back_pace != null else pace)
	return paces.get(to, pace)


## A channel's name, from the path of its track: the shape, the bone, or the last word of a shader setting.
static func channel_of(path: NodePath) -> StringName:
	return StringName(String(path.get_concatenated_subnames()).get_file())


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
	_validate_motion(who, out)
	_validate_gaze(who, out)
	if blink_clip != &"":
		if not library.has_animation(blink_clip):
			out.append("%s: blink clip '%s' is not in the library" % [who, blink_clip])
		if blink_min_seconds <= 0.0 or blink_max_seconds < blink_min_seconds:
			out.append("%s: blink seconds need 0 < min <= max" % who)
		if slow_blink_seconds <= 0.0:
			out.append("%s: slow_blink_seconds must be above 0" % who)
		if blink_close_frames <= 0 or blink_shut_frames < 0 or blink_open_frames <= 0:
			out.append("%s: a blink needs close and open frames above 0, shut frames 0 or more" % who)
		if blink_frames_before_contact < 0 or blink_frames_after_contact < 0:
			out.append("%s: the blink frames around a contact cannot be negative" % who)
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


## Eye limits, and what the looks, iris sizes and stare list name.
func _validate_gaze(who: String, out: Array[String]) -> void:
	if gaze != null:
		for problem in gaze.validate():
			out.append("%s: %s" % [who, problem])
	for id in looks:
		if not library.has_animation(id):
			out.append("%s: looks names '%s', which is not in the library" % [who, id])
		if not TimelineCue.LOOKS.has(looks[id]):
			out.append("%s: looks sends '%s' to '%s', not one of %s" % [who, id, looks[id], TimelineCue.LOOKS])
	for id in iris_sizes:
		if not library.has_animation(id):
			out.append("%s: iris_sizes names '%s', which is not in the library" % [who, id])
		if gaze == null or iris_sizes[id] < gaze.iris_smallest or iris_sizes[id] > gaze.iris_largest:
			out.append("%s: the iris size of '%s' is outside the gaze's smallest and largest" % [who, id])
	for id in stare:
		if not library.has_animation(id):
			out.append("%s: stare names '%s', which is not in the library" % [who, id])


## Parts, paces and the limits of the motion.
func _validate_motion(who: String, out: Array[String]) -> void:
	for prefix in parts:
		if not PARTS.has(parts[prefix]):
			out.append("%s: part '%s' of '%s' is not one of %s" % [who, parts[prefix], prefix, PARTS])
	for channel in part_of_shape:
		if not PARTS.has(part_of_shape[channel]):
			out.append("%s: part '%s' of '%s' is not one of %s" % [who, part_of_shape[channel], channel, PARTS])
	var lost := {}
	for clip in library.get_animation_list():
		var anim := library.get_animation(clip)
		for t in anim.get_track_count():
			var channel := channel_of(anim.track_get_path(t))
			if part_of(channel) == &"":
				lost[channel] = true
	if not lost.is_empty():
		out.append("%s: no part (lids, brows, mouth, gaze) for %s" % [who, ", ".join(lost.keys())])
	var named := {"pace": pace, "back_pace": back_pace}
	for table: Dictionary in [paces, leave_paces]:
		for id in table:
			if not library.has_animation(id):
				out.append("%s: a pace is for '%s', which is not in the library" % [who, id])
			named[id] = table[id]
	for id in named:
		if named[id] != null:
			for problem in (named[id] as FacePace).validate():
				out.append("%s: %s %s" % [who, id, problem])
	if eye_shut_from <= 0.0 or eye_shut_from > 1.0:
		out.append("%s: eye_shut_from must be above 0, at most 1" % who)
	if min_strength <= 0.0 or min_strength > 1.0:
		out.append("%s: min_strength must be above 0, at most 1" % who)

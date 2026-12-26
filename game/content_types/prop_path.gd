class_name PropPath
extends RefCounted
## What a `prop` cue's thing does (TimelineCue.path), read from its text lines. A line is one thing it does:
##   "<frame> <verb> <where> <size from> [<size to>]"      e.g. "-11.5 appear R_hand 0.03 0.12"
## Frames count from the hit (0), 30 a second; halves are allowed. A line lasts until the next one begins. The last
## one may say when it ends ("8>30 fade on_target 0.6 0"), else it lasts PropCueConfig.last_frames. Sizes are the
## thing's width in metres. A `grow` at another place than the line before glides there.
## A line may end in the clip the thing plays meanwhile (ClipWords): "-40 appear front_of_target 1 clip Ani_Skill01 hit 32".
## Without one it plays the clip named like the verb, and a creature (CreatureProp) goes on with the clip before.
## `where` is a place, for `fly` a way through the air. A flight starts where the line before it left the thing
## (drift_off: slowly at first, then faster and faster) and lands at the place of the line after it, or in the target's chest when it is the last.

const VERBS: Array[StringName] = [&"appear", &"grow", &"rattle", &"spin", &"held", &"fly", &"open", &"hover", &"lock", &"burst", &"fade"]
const FLY := &"fly"
const HANDS: Array[StringName] = [&"R_hand", &"L_hand", &"between_hands"]
const ON_TARGET := &"on_target"
## around_target: a ring at the target's waist. floor: the ground at the target's feet.
## beside_hero: in the air next to the attacker, on the side the cameras do not stand, further out the bigger it is.
## between_enemies: the ground in the middle of all the move's enemies.
## front_of_target: the ground before the target, on the attacker's side. above_hero: over the attacker's head.
const PLACES: Array[StringName] = [&"R_hand", &"L_hand", &"between_hands", &"above_target", &"around_target", ON_TARGET, &"floor", &"between_enemies", &"above_enemies", &"behind_hero", &"beside_hero", &"front_of_target", &"above_hero"]
## Where a creature stands on the ground, whatever the height of the place is for a thing.
const GROUND: Array[StringName] = [ON_TARGET, &"around_target", &"floor", &"between_enemies", &"behind_hero", &"beside_hero", &"front_of_target"]
const WAYS: Array[StringName] = [&"straight", &"low_arc", &"high_arc", &"drift_off"]
## Where `_read` finds each word of a line.
enum Word { FRAME, VERB, WHERE, FROM, TO, TOO_MANY }

var frames := PackedFloat32Array()
var last_end := INF  # the last line's own end, INF = it has none
var verbs: Array[StringName] = []
var places: Array[StringName] = []
var sizes_from := PackedFloat32Array()
var sizes_to := PackedFloat32Array()
var clips: Array[ClipWords] = []  # per line, null = none written
## What is wrong with the lines, one plain sentence each. Lines with problems are not played.
var problems := PackedStringArray()


static func parse(lines: PackedStringArray) -> PropPath:
	var path := PropPath.new()
	if lines.is_empty():
		path.problems.append("the thing does nothing: write one line per thing it does in 'path', like \"-11 appear R_hand 0.03 0.12\"")
	for line in lines:
		path._read(line)
	return path


## The line that is running at `frame`, -1 before the first.
func line_at(frame: float) -> int:
	var found := -1
	for i in frames.size():
		if frame >= frames[i]:
			found = i
	return found


## The frame line `i` ends at. A last flight before the hit without an end of its own ends on the hit.
func end_of(i: int, last_frames: Dictionary[StringName, int]) -> float:
	if i + 1 < frames.size():
		return frames[i + 1]
	if last_end < INF:
		return last_end
	if verbs[i] == FLY and frames[i] < 0.0:
		return 0.0
	return frames[i] + last_frames.get(verbs[i], 1)


## The line whose clip runs in line `i`: the last one up to it that names a clip, -1 when there is none.
func clip_line(i: int) -> int:
	while i >= 0 and clips[i] == null:
		i -= 1
	return i


func in_hand(i: int) -> bool:
	return places[i] in HANDS


## Where the flight in line `i` lands.
func landing_of(i: int) -> StringName:
	return places[i + 1] if i + 1 < places.size() else ON_TARGET


func _read(line: String) -> void:
	var words := line.strip_edges().split(" ", false)
	var clip: ClipWords = null
	var clip_at := words.find(ClipWords.WORD)
	if clip_at >= 0:
		clip = ClipWords.read(words.slice(clip_at))
		words = words.slice(0, clip_at)
		if not clip.problem.is_empty():
			problems.append("prop line \"%s\": %s" % [line, clip.problem])
	if words.size() <= Word.FROM or words.size() > Word.TOO_MANY:
		problems.append("prop line \"%s\" must be: frame, verb, where, size, and a second size if it changes, like \"-11 appear R_hand 0.03 0.12\"" % line)
		return
	var span := words[Word.FRAME].split(">")
	if span.size() > 2 or not span[0].is_valid_float() or not span[-1].is_valid_float():  # start and end # tune-ok
		problems.append("prop line \"%s\" must start with a frame number counted from the hit, like -11 or -11.5" % line)
		return
	var frame := span[0].to_float()
	if last_end < INF:
		problems.append("prop line \"%s\": only the last line may have an end, the others last until the next one begins" % line)
	if span.size() > 1:
		last_end = span[1].to_float()
		if last_end <= frame:
			problems.append("prop line \"%s\" must end later than it starts" % line)
	if not frames.is_empty() and frame <= frames[-1]:
		problems.append("prop line \"%s\": its frame must be later than the %s of the line before" % [line, frames[-1]])
	var verb := StringName(words[Word.VERB])
	var where := StringName(words[Word.WHERE])
	if not verb in VERBS:
		problems.append("prop line \"%s\": unknown verb '%s' (known: %s)" % [line, verb, ", ".join(VERBS)])
	elif verb == FLY:
		if not where in WAYS:
			problems.append("prop line \"%s\": fly needs a way, not '%s' (known: %s). It lands at the place of the next line" % [line, where, ", ".join(WAYS)])
		if verbs.is_empty() or verbs[-1] == FLY:
			problems.append("prop line \"%s\": before a flight there must be a line that says where the thing is, like appear R_hand" % line)
	elif not where in PLACES:
		problems.append("prop line \"%s\": unknown place '%s' (known: %s)" % [line, where, ", ".join(PLACES)])
	var sizes := words.slice(Word.FROM)
	for size in sizes:
		if not size.is_valid_float() or size.to_float() < 0.0:
			problems.append("prop line \"%s\": '%s' is not a size in metres, 0 or more" % [line, size])
	frames.append(frame)
	verbs.append(verb)
	places.append(where)
	sizes_from.append(sizes[0].to_float())
	sizes_to.append(sizes[-1].to_float())
	clips.append(clip)

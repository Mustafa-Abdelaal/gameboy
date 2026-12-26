class_name CompanionPath
extends RefCounted
## What a `companion` cue makes the hero's companion do (TimelineCue.path), read from its text lines. A line is one thing:
##   "<frame> <verb> <place> [<metres>] [clip ...]"      e.g. "-24 rush front_of_target 0.9 clip Ani_Skill01 hit 32"
## Frames count from the hit (0), 30 a second; halves are allowed. A line lasts until the next one begins, the last one says
## when it ends ("20>34 go home"). `metres` is how far from the enemy it stops. The clip words are ClipWords'; without them
## it goes on with the clip before. The last line brings it home, so it always ends where it lives: beside its hero.

## stay: stands there. go: glides, slow at both ends. rush: faster and faster, arrives at full speed. leap: the same way in a
## high arc. blink: dissolves where it was and comes back out of nothing at the place.
const VERBS: Array[StringName] = [&"stay", &"go", &"rush", &"leap", &"blink"]
const HOME := &"home"
## front_of_target and behind_target: on the ground before and behind the enemy. above_target: over their head.
## between_enemies: the middle of all the move's enemies. front_of_hero, beside_hero: next to the hero, beside = the side it lives on.
const PLACES: Array[StringName] = [HOME, &"front_of_target", &"behind_target", &"above_target", &"between_enemies", &"front_of_hero", &"beside_hero"]
## The places whose distance `metres` sets.
const MEASURED: Array[StringName] = [&"front_of_target", &"behind_target", &"above_target", &"front_of_hero", &"beside_hero"]
enum Word { FRAME, VERB, PLACE, METRES, TOO_MANY }
const EXAMPLE := "\"-24 rush front_of_target 0.9 clip Ani_Skill01 hit 32\""

var frames := PackedFloat32Array()
var last_end := INF
var verbs: Array[StringName] = []
var places: Array[StringName] = []
var metres := PackedFloat32Array()  # below 0 = the usual distance (CompanionConfig)
var clips: Array[ClipWords] = []  # per line, null = none written
## What is wrong with the lines, one plain sentence each. Lines with problems are not played.
var problems := PackedStringArray()


static func parse(lines: PackedStringArray) -> CompanionPath:
	var path := CompanionPath.new()
	for line in lines:
		path._read(line)
	if lines.is_empty():
		path.problems.append("the companion does nothing: write one line per thing it does in 'path', like %s" % EXAMPLE)
	elif path.problems.is_empty() and (path.last_end == INF or path.places[-1] != HOME):
		path.problems.append("the last companion line must bring it home and say when it is there, like \"20>34 go home\"")
	return path


## The line that is running at `frame`; before the first it is the first.
func line_at(frame: float) -> int:
	var found := 0
	for i in frames.size():
		if frame >= frames[i]:
			found = i
	return found


func end_of(i: int) -> float:
	return frames[i + 1] if i + 1 < frames.size() else last_end


## Where the companion is when line `i` begins.
func place_before(i: int) -> StringName:
	return places[i - 1] if i > 0 else HOME


## The line whose clip runs at `frame`: the newest that names one and has begun, -1 when there is none.
func clip_line_at(frame: float) -> int:
	var i := line_at(frame)
	while i >= 0 and (clips[i] == null or clips[i].second_at(frame, frames[i], INF, false) < 0.0):
		i -= 1
	return i


func _read(line: String) -> void:
	var words := line.strip_edges().split(" ", false)
	var clip: ClipWords = null
	var clip_at := words.find(ClipWords.WORD)
	if clip_at >= 0:
		clip = ClipWords.read(words.slice(clip_at))
		words = words.slice(0, clip_at)
		if not clip.problem.is_empty():
			problems.append("companion line \"%s\": %s" % [line, clip.problem])
	if words.size() <= Word.PLACE or words.size() > Word.TOO_MANY:
		problems.append("companion line \"%s\" must be: frame, verb, place, metres if wanted, clip if wanted, like %s" % [line, EXAMPLE])
		return
	var span := words[Word.FRAME].split(">")
	if span.size() > 1 + 1 or not span[0].is_valid_float() or not span[-1].is_valid_float():
		problems.append("companion line \"%s\" must start with a frame number counted from the hit, like -24" % line)
		return
	var frame := span[0].to_float()
	if last_end < INF:
		problems.append("companion line \"%s\": only the last line may have an end, the others last until the next one begins" % line)
	if span.size() > 1:
		last_end = span[1].to_float()
		if last_end <= frame:
			problems.append("companion line \"%s\" must end later than it starts" % line)
	if not frames.is_empty() and frame <= frames[-1]:
		problems.append("companion line \"%s\": its frame must be later than the %s of the line before" % [line, frames[-1]])
	var verb := StringName(words[Word.VERB])
	var place := StringName(words[Word.PLACE])
	var far := words[Word.METRES] if words.size() > Word.METRES else ""
	if not verb in VERBS:
		problems.append("companion line \"%s\": unknown verb '%s' (known: %s)" % [line, verb, ", ".join(VERBS)])
	if not place in PLACES:
		problems.append("companion line \"%s\": unknown place '%s' (known: %s)" % [line, place, ", ".join(PLACES)])
	elif verb == &"stay" and place != (places[-1] if not places.is_empty() else HOME):
		problems.append("companion line \"%s\": it is not there yet. stay keeps the place of the line before; go, rush, leap or blink bring it to another" % line)
	if not far.is_empty() and (not far.is_valid_float() or far.to_float() < 0.0 or not place in MEASURED):
		problems.append("companion line \"%s\": '%s' must be metres, 0 or more, and only for %s" % [line, far, ", ".join(MEASURED)])
	var metre := far.to_float() if not far.is_empty() else -1.0
	if verb == &"stay" and metre < 0.0 and not metres.is_empty():
		metre = metres[-1]  # stays exactly where it stopped
	frames.append(frame)
	verbs.append(verb)
	places.append(place)
	metres.append(metre)
	clips.append(clip)

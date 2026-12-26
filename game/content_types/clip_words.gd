class_name ClipWords
extends RefCounted
## The clip a line of a cue plays (PropPath, CompanionPath), written behind the line's other words:
##   "clip <name> [hit <clip frame>] [on <frame>] [x<speed>]"      e.g. "clip Ani_Skill01 hit 32"
## `hit 32` puts frame 32 of the clip on the hit of the move (or on the frame after `on`, counted from the hit). Without
## `hit` the clip starts with the line. x1.5 plays it one and a half times as fast. `name` may leave the folder out.

const WORD := &"clip"
## Clip frames and timeline frames are both counted at 30 a second.
const FPS := 30.0  # tune-ok
const FORM := "clip <name>, then if wanted: hit <clip frame>, on <frame>, x<speed>, like \"clip Ani_Skill01 hit 32\""

var name: StringName
var hit := -1.0  # the clip's own frame, below 0 = the clip starts with its line
var on := 0.0  # the move's frame the hit falls on
var speed := 1.0
var problem := ""


## Reads `words`, the first of which is `clip`.
static func read(words: PackedStringArray) -> ClipWords:
	var clip := ClipWords.new()
	if words.size() <= 1:
		clip.problem = "after 'clip' comes the clip: %s" % FORM
		return clip
	clip.name = StringName(words[1])
	var said_on := false
	var i := 1 + 1
	while i < words.size():
		var word := words[i]
		var number := words[i + 1] if i + 1 < words.size() else ""
		if word in ["hit", "on"] and not number.is_valid_float():
			clip.problem = "'%s' needs a frame number behind it" % word
			return clip
		if word == "hit":
			clip.hit = number.to_float()
			i += 1
		elif word == "on":
			clip.on = number.to_float()
			said_on = true
			i += 1
		elif word.begins_with("x") and word.substr(1).is_valid_float():
			clip.speed = word.substr(1).to_float()
		else:
			clip.problem = "'%s' is not known here: %s" % [word, FORM]
			return clip
		i += 1
	if clip.speed <= 0.0:
		clip.problem = "the speed of a clip must be above 0"
	elif clip.hit < 0.0 and (said_on or "hit" in words):
		clip.problem = "'hit' needs a clip frame of 0 or more, and 'on' only goes with 'hit'"
	return clip


## Second of the clip shown at `frame` of the move when its line began at `start`. Below 0 = a clip with a `hit` that has
## not begun yet. Never past the end of a clip of `length` seconds that does not `loop`.
func second_at(frame: float, start: float, length: float, loop: bool) -> float:
	var second := (frame - start) / FPS * speed
	if hit >= 0.0:
		second = (hit + (frame - on) * speed) / FPS
	return fposmod(second, length) if loop and hit < 0.0 else minf(second, length)


## The full name in `clips` that `short` means: itself, or the one clip whose name behind the folder is `short`.
static func full_name(short: StringName, clips: Array) -> StringName:
	if short.is_empty() or short in clips:
		return short
	for clip in clips:
		if String(clip).get_slice("/", String(clip).get_slice_count("/") - 1) == String(short):
			return StringName(clip)
	return &""

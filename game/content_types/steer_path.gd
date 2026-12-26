class_name SteerPath
extends RefCounted
## What a `steer` cue does with the held weapon (TimelineCue.path), read from its text lines. One line is one point:
##   "<frame> <hold> [<ease>]"
## e.g. "8 carry", "40 coil in_out", "52 bash in", "70 free". A hold is a name of the fighter's WeaponHolds, or free: the
## weapon hangs in the hand as the clip has it. The frames count from the cue's own frame and run on the fighter's own
## clock, so a freeze holds the weapon too. The weapon starts free; the last point must be free.

## linear: steady. in: starts slowly. out: ends slowly. in_out (when none is written): both. cut: at once on that frame.
const EASES: Array[StringName] = [&"linear", &"in", &"out", &"in_out", &"cut"]

var frames := PackedInt32Array()
var holds: Array[StringName] = []
var eases: Array[StringName] = []
## What is wrong with the lines, one plain sentence each. A path with problems is not played.
var problems := PackedStringArray()


static func parse(lines: PackedStringArray) -> SteerPath:
	var path := SteerPath.new()
	for line in lines:
		path._read(line)
	if path.problems.is_empty() and (path.holds.is_empty() or path.holds[-1] != WeaponHolds.FREE):
		path.problems.append("the last line must give the weapon back to the hand: \"<frame> free\"")
	return path


func last_frame() -> int:
	return frames[-1] if not frames.is_empty() else 0


## Where the weapon is at `frame`: between the holds [0] and [1], and how far on the way (0 to 1) in [2].
func at(frame: float) -> Array:
	var before := WeaponHolds.FREE
	var before_frame := 0
	for i in frames.size():
		if frame < frames[i]:
			return [before, holds[i], _eased(clampf((frame - before_frame) / float(frames[i] - before_frame), 0.0, 1.0), eases[i])]
		before = holds[i]
		before_frame = frames[i]
	return [before, before, 0.0]


static func _eased(k: float, ease_name: StringName) -> float:
	match ease_name:
		&"in":
			return k * k
		&"out":
			return 1.0 - (1.0 - k) * (1.0 - k)
		&"cut":
			return 0.0
		&"linear":
			return k
	return smoothstep(0.0, 1.0, k)


func _read(line: String) -> void:
	var words := line.strip_edges().split(" ", false)
	var shaped := words.size() in [2, 3] and words[0].is_valid_int()  # tune-ok
	if not shaped or (words.size() == 3 and not EASES.has(StringName(words[-1]))):  # tune-ok
		problems.append("steer line \"%s\" must be \"<frame> <hold>\", with one of %s behind it if you like" % [line, ", ".join(EASES)])
		return
	var frame := words[0].to_int()
	if frame < 0 or (not frames.is_empty() and frame <= frames[-1]):
		problems.append("steer line \"%s\": the frames must count upwards from 0" % line)
	frames.append(frame)
	holds.append(StringName(words[1]))
	eases.append(StringName(words[-1]) if words.size() == 3 else &"in_out")  # tune-ok

class_name SetPath
extends RefCounted
## What a `set` cue's scenery does (TimelineCue.path), one state a line:
##   "<frame>[>end] <state>"      e.g. "-71>-50 unfold", "-50 idle", "1>34 shatter"
## Frames count from the hit (0), 30 a second. A state is stretched over its line; one that repeats, like `idle`,
## keeps its own speed. Without an end a line lasts until the next begins. The last line needs an end: then the set is
## gone and the real arena is back. Between an end and the next line the set stays as it was.

var frames := PackedFloat32Array()
var ends := PackedFloat32Array()
var states: Array[StringName] = []
## What is wrong with the lines, one plain sentence each. Lines with problems are not played.
var problems := PackedStringArray()


static func parse(lines: PackedStringArray) -> SetPath:
	var path := SetPath.new()
	if lines.is_empty():
		path.problems.append("the set does nothing: write one line per state in 'path', like \"-71>-50 unfold\"")
	for line in lines:
		path._read(line)
	if path.problems.is_empty() and path.ends[-1] == INF:
		path.problems.append("the last line needs an end, like \"1>34 shatter\": then the set is gone and the real arena is back")
	return path


## The line that is running at `frame`, -1 before the first.
func line_at(frame: float) -> int:
	var found := -1
	for i in frames.size():
		if frame >= frames[i]:
			found = i
	return found


## How much of line `i` has passed at `frame`, 0 to 1.
func share_at(i: int, frame: float) -> float:
	var end := minf(ends[i], frames[i + 1]) if i + 1 < frames.size() else ends[i]
	return clampf((frame - frames[i]) / (end - frames[i]), 0.0, 1.0)


func _read(line: String) -> void:
	var words := line.strip_edges().split(" ", false)
	var span := words[0].split(">") if not words.is_empty() else PackedStringArray()
	if words.size() != 2 or span.size() > 2 or not span[0].is_valid_float() or not span[-1].is_valid_float():  # tune-ok
		problems.append("set line \"%s\" must be: frame, or start and end, then the state, like \"-71>-50 unfold\"" % line)
		return
	var frame := span[0].to_float()
	var end := span[1].to_float() if span.size() > 1 else INF
	if end <= frame:
		problems.append("set line \"%s\" must end later than it starts" % line)
	if not frames.is_empty() and (frame <= frames[-1] or (ends[-1] < INF and frame < ends[-1])):
		problems.append("set line \"%s\" must start after the line before it is over" % line)
	frames.append(frame)
	ends.append(end)
	states.append(StringName(words[1]))

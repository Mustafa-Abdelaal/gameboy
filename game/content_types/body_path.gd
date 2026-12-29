class_name BodyPath
extends RefCounted
## The way a `path` cue moves one body (TimelineCue.path), read from its text lines. One line is one point:
##   "<frame> <direction> <metres> [<direction> <metres> ...] [<ease>]"   or   "<frame> home [<ease>]"
## e.g. "6 up 1.1 away 0.4 rise". Frames count from the cue's own frame. The metres are measured from the
## body's own place, so every point stands alone: a direction that is left out is 0. The body starts from
## where it is now. The last point must be home. The ease says how it gets to this point from the one before.
## `spin <turns>` on a point lets the body tumble backwards over its own middle: the turns it has made by then since the
## path began, e.g. "9 up 5 away 3 spin 1 rise". A point without it keeps the turns; home ends on whole turns.
## A point may lie below the floor only as far as the tumble brings the body's middle down: `down 0.7 spin 0.25` lays it
## on its back. A body that cannot lie like that gets the path without its tumble (CuePlayer).
## The first line may be `for <metres>`, e.g. "for 11.5": the distance between the two fighters' places the path was
## planned for. The attacker's path (hero or enemy) is then fitted to the real distance (`fitted`), and he turns to the other fighter on it.

## Direction words -> x = to the right of the way to the other fighter, y = up, z = toward the other fighter.
const DIRECTIONS := {
	&"right": Vector3.RIGHT,
	&"left": Vector3.LEFT,
	&"up": Vector3.UP,
	&"down": Vector3.DOWN,
	&"toward": Vector3.BACK,
	&"away": Vector3.FORWARD,
}
const HOME := &"home"
const SPIN := &"spin"
const FOR := &"for"
## linear: steady. in: starts slowly. out: ends slowly. in_out: both. rise: thrown up, the height slows down
## like a ball, sideways stays steady. fall: the height speeds up, sideways stays steady. cut: waits, then
## stands there at once on that frame (a blink).
const EASES: Array[StringName] = [&"linear", &"in", &"out", &"in_out", &"rise", &"fall", &"cut"]

var frames := PackedInt32Array()
var points := PackedVector3Array()
var eases: Array[StringName] = []
var spins := PackedFloat32Array()
## The metres of the `for` line, 0 = none.
var planned_gap := 0.0
## True for a path made by `fitted`: the body turns to the other fighter while it is on it.
var faces_other := false
## What is wrong with the lines, one plain sentence each. A path with problems is not played.
var problems := PackedStringArray()


static func parse(lines: PackedStringArray) -> BodyPath:
	var path := BodyPath.new()
	for line in lines:
		path._read(line)
	if path.frames.is_empty() and path.problems.is_empty():
		path.problems.append("the path has no points: write one line per point, like \"6 up 1.1 rise\" and last \"40 home\"")
	if path.problems.is_empty() and path.points[-1] != Vector3.ZERO:
		path.problems.append("the path does not end at home: the last line must be \"<frame> home\", not \"%s\"" % lines[-1])
	return path


## This path for two fighters who stand `real_gap` metres apart (flat). The points up to the other fighter are
## stretched or squeezed so that the nearest one keeps its planned distance to it; a point behind it keeps its distance
## too. Sideways and up stay as written. A path without a `for` line comes back as it is.
## `body_extra`: how much deeper the other body is than a normal human's (SkinData.front_extra). The points in front
## of it stop that much earlier and the points behind it go that much further.
func fitted(real_gap: float, body_extra := 0.0) -> BodyPath:
	if planned_gap <= 0.0 or real_gap <= 0.0:
		return self
	var out := BodyPath.new()
	out.frames = frames
	out.points = points.duplicate()
	out.eases = eases
	out.spins = spins
	out.planned_gap = real_gap
	out.faces_other = true
	var more := real_gap - body_extra - planned_gap
	var more_behind := real_gap + body_extra - planned_gap
	var nearest := 0.0
	for point in points:
		if point.z <= planned_gap:
			nearest = maxf(nearest, point.z)
	var stretch := maxf(nearest + more, 0.0) / nearest if nearest > 0.0 else 1.0
	for i in points.size():
		out.points[i].z = points[i].z + more_behind if points[i].z > planned_gap else points[i].z * stretch
	return out


## This path for a body too heavy to be tossed: `share` of its heights, and no tumbling.
func lifted(share: float) -> BodyPath:
	var out := BodyPath.new()
	out.frames = frames
	out.points = points.duplicate()
	out.eases = eases
	out.planned_gap = planned_gap
	out.faces_other = faces_other
	for i in out.points.size():
		out.points[i].y = points[i].y * share
		out.spins.append(0.0)
	return out


func last_frame() -> int:
	return frames[-1] if not frames.is_empty() else 0


## Where the body is at `frame`, when it stood at `from` at frame 0 (x right, y up, z toward; metres).
func at(frame: float, from: Vector3) -> Vector3:
	var before := from
	var before_frame := 0
	for i in frames.size():
		if frame < frames[i]:
			var k := clampf((frame - before_frame) / float(frames[i] - before_frame), 0.0, 1.0)
			return _between(before, points[i], k, eases[i])
		before = points[i]
		before_frame = frames[i]
	return before


## True for a path that lays the body on the ground.
func lies_down() -> bool:
	for point in points:
		if point.y < 0.0:
			return true
	return false


## The turns the body has tumbled at `frame`, steady between two points.
func spin_at(frame: float) -> float:
	var before := 0.0
	var before_frame := 0
	for i in frames.size():
		if frame < frames[i]:
			return lerpf(before, spins[i], clampf((frame - before_frame) / float(frames[i] - before_frame), 0.0, 1.0))
		before = spins[i]
		before_frame = frames[i]
	return before


## True when a `cut` point lies after `from_frame` and not after `to_frame`: the body jumped.
func jumps_between(from_frame: float, to_frame: float) -> bool:
	for i in frames.size():
		if eases[i] == &"cut" and frames[i] > from_frame and frames[i] <= to_frame:
			return true
	return false


static func _between(a: Vector3, b: Vector3, k: float, ease_name: StringName) -> Vector3:
	var speeding := k * k
	var slowing := 1.0 - (1.0 - k) * (1.0 - k)
	match ease_name:
		&"in":
			return a.lerp(b, speeding)
		&"out":
			return a.lerp(b, slowing)
		&"in_out":
			return a.lerp(b, smoothstep(0.0, 1.0, k))
		&"cut":
			return a
		&"rise", &"fall":
			var out := a.lerp(b, k)
			out.y = lerpf(a.y, b.y, slowing if ease_name == &"rise" else speeding)
			return out
	return a.lerp(b, k)


func _read(line: String) -> void:
	var words := line.strip_edges().split(" ", false)
	if not words.is_empty() and StringName(words[0]) == FOR:
		if frames.is_empty() and planned_gap == 0.0 and words.size() == 2 and words[1].is_valid_float() and words[1].to_float() > 0.0:  # two words  # tune-ok
			planned_gap = words[1].to_float()
		else:
			problems.append("path line \"%s\": only the first line may be \"for <metres>\", the distance between the fighters the path was planned for, above 0" % line)
		return
	if words.is_empty() or not words[0].is_valid_int():
		problems.append("path line \"%s\" must start with a whole frame number, like \"6 up 1.1\"" % line)
		return
	var frame := words[0].to_int()
	if frame < 0 or (not frames.is_empty() and frame <= frames[-1]):
		problems.append("path line \"%s\": the frames must count upwards from 0" % line)
	var ease_name := &"linear"
	var last := words.size()
	if EASES.has(StringName(words[-1])):
		ease_name = StringName(words[-1])
		last -= 1
	var point := Vector3.ZERO
	var i := 1
	var turns := spins[-1] if not spins.is_empty() else 0.0
	if last == 1:
		problems.append("path line \"%s\" says no place: add \"home\" or a direction and metres" % line)
	elif StringName(words[1]) == HOME:
		i += 1
		turns = roundf(turns)
		if i < last:
			problems.append("path line \"%s\": after home only an ease may follow (%s)" % [line, ", ".join(EASES)])
	else:
		while i < last:
			var spins_here := StringName(words[i]) == SPIN
			if not spins_here and not DIRECTIONS.has(StringName(words[i])):
				problems.append("path line \"%s\": unknown word '%s' (directions: %s; spin; eases, at the end of the line: %s)" % [line, words[i], ", ".join(DIRECTIONS.keys()), ", ".join(EASES)])
				break
			if i + 1 >= last or not words[i + 1].is_valid_float() or words[i + 1].to_float() < 0.0:
				problems.append("path line \"%s\": '%s' needs a number of %s after it, 0 or more" % [line, words[i], "turns" if spins_here else "metres"])
				break
			if spins_here:
				turns = words[i + 1].to_float()
			else:
				point += DIRECTIONS[StringName(words[i])] * words[i + 1].to_float()
			i += 1 + 1
	frames.append(frame)
	points.append(point)
	eases.append(ease_name)
	spins.append(turns)

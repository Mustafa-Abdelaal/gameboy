extends RefCounted
## In-between movement made by code: what happens between two key poses.
##
## A move gets this only when it asks for it ("motion" in its recipe or .move.json, or a hero script calling these
## functions). Without it every joint goes from one key pose to the next at the same time; with it
##   - a pose that is only passed through is not stopped at, a pose that is a rest is eased into and out of,
##   - the body moves in order: hips first, then chest, shoulder, elbow and wrist, the head a few frames late (delay),
##   - a fast stop swings a little past the pose and settles (a spring, so the speed never jumps),
##   - a key may carry one word for the feel of the change into it: snap, drift, heavy,
##   - a wrist follows a curve through the places the key poses put it (hand_on_curve, hermite_path).
## Every number is in tools/anim/motion.json. How to use it: docs/pipeline/authoring-animations.md, "Motion".

const DATA_FILE := "res://tools/anim/motion.json"
const OLD_WORDS: PackedStringArray = ["linear", "in", "out", "inout", "over", "hold"]   # these keep their old shape


## The numbers of motion.json, with what the move itself wrote under "motion" laid on top. `asked`: true or a Dictionary.
static func load_data(asked: Variant = true) -> Dictionary:
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_FILE))
	if asked is Dictionary:
		for k: String in asked:
			if m.get(k) is Dictionary and asked[k] is Dictionary:
				m[k] = (m[k] as Dictionary).merged(asked[k], true)
			else:
				m[k] = asked[k]
	return m


## The motion numbers a recipe asks for; empty when it does not ask (the move is then built as it always was).
static func of_recipe(r: Dictionary) -> Dictionary:
	var asked: Variant = r.get("motion", false)
	return load_data(asked) if asked is Dictionary or (asked is bool and asked) else {}


## The words a key may carry in a move that asked for motion, besides the old ease names.
static func feel_words() -> PackedStringArray:
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_FILE))
	return PackedStringArray((m["feels"] as Dictionary).keys())


## A channel that turns a bone (degrees); the others are places (metres) or finger curls.
static func is_turn(channel: String) -> bool:
	return not (channel.ends_with("_pos") or channel.ends_with("Pos") or channel.ends_with("curl") or channel.ends_with("Blade"))


## Seconds this part of the body is behind the typed times at time t (negative = ahead). Ask for the value at t - delay.
## Fades in after the start and out before the end, so the clip still begins and ends on its typed poses.
static func delay(m: Dictionary, channel: String, t: float, length: float) -> float:
	var kind := channel.trim_prefix("L_").trim_prefix("R_").trim_prefix("Left").trim_prefix("Right")
	var order: Dictionary = m["order_frames"]
	if not order.has(kind):
		return 0.0
	var fps := float(m["fps"])
	var late := (float(order[kind]) - float(order.get(m["on_time"], 0.0))) / fps
	var fade := minf(float(m["order_fade_frames"]) / fps, length * 0.5)
	if fade <= 0.0:
		return 0.0
	return late * smoothstep(0.0, fade, t) * (1.0 - smoothstep(length - fade, length, t))


## Value of one channel at time t. keys: sorted [[t, Vector3, word (optional)]]. `turns`: the channel is in degrees,
## so a fast stop with no word gets its small swing past. `old_ease`: PoseLib.ease_amount, for the old words.
static func eval(keys: Array, t: float, m: Dictionary, old_ease: Callable, turns: bool = true) -> Vector3:
	var n := keys.size()
	if n == 1:
		return keys[0][1]
	t = clampf(t, keys[0][0], keys[n - 1][0])
	var i := 0
	while i < n - 2 and t >= keys[i + 1][0]:
		i += 1
	var v := _segment(keys, i, t, m, old_ease, turns)
	var fade := float(m["settle_fade_frames"]) / float(m["fps"])
	var left := 1.0 - smoothstep(float(keys[n - 1][0]) - fade, float(keys[n - 1][0]), t)
	for back in int(m["settle_keys"]):    # what the arrivals before this moment still swing
		var j := i - back
		if j < 1 or left <= 0.0:
			break
		v += _swing(keys, j, t, m, turns) * left
	return v


## The feel of the change into key k: one of the "feels" of motion.json. Empty for an old ease word.
static func _feel(keys: Array, k: int, m: Dictionary, turns: bool) -> Dictionary:
	var key: Array = keys[k]
	var word := String(key[2]) if key.size() > 2 else ""
	var feels: Dictionary = m["feels"]
	if feels.has(word):
		return feels[word]
	if word != "":
		return {}
	if turns and k >= 1 and _rests(keys, k, m):
		var change: Vector3 = (key[1] as Vector3) - (keys[k - 1][1] as Vector3)
		var fastest := maxf(absf(change.x), maxf(absf(change.y), absf(change.z))) / maxf(float(key[0]) - float(keys[k - 1][0]), 0.0001)
		if fastest >= float(m["fast_deg_s"]):
			return feels[m["fast_feel"]]
	return feels["plain"]


## True when the body stays on key k: it is the last one, or the next one is the same pose.
static func _rests(keys: Array, k: int, m: Dictionary) -> bool:
	if k >= keys.size() - 1:
		return true
	var d: Vector3 = (keys[k + 1][1] as Vector3) - (keys[k][1] as Vector3)
	return maxf(absf(d.x), maxf(absf(d.y), absf(d.z))) <= float(m["still_deg"])


## Speed through key k, a second: zero at a rest, a turning point, a worded key and both ends; else a speed that never
## lets the curve swing past a key (the harmonic mean of the speeds before and after it).
static func _slope(keys: Array, k: int, m: Dictionary, turns: bool) -> Vector3:
	var n := keys.size()
	if k <= 0 or k >= n - 1:
		return Vector3.ZERO
	var feel := _feel(keys, k, m, turns)
	if feel.is_empty() or float(feel.get("past", 0.0)) > 0.0 or bool(feel.get("stop", false)):
		return Vector3.ZERO
	var next := _feel(keys, k + 1, m, turns)
	if next.is_empty() or float(next.get("in", 1.0)) > 1.0:    # an old word, or a change that waits before it goes
		return Vector3.ZERO
	var a: Vector3 = ((keys[k][1] as Vector3) - (keys[k - 1][1] as Vector3)) / maxf(float(keys[k][0]) - float(keys[k - 1][0]), 0.0001)
	var b: Vector3 = ((keys[k + 1][1] as Vector3) - (keys[k][1] as Vector3)) / maxf(float(keys[k + 1][0]) - float(keys[k][0]), 0.0001)
	var out := Vector3.ZERO
	for c in 3:
		if a[c] * b[c] > 0.0:
			out[c] = 2.0 * a[c] * b[c] / (a[c] + b[c])
	return out


## The spring behind a swing past a pose: [arrival speed as a multiple of the even speed, omega, damped omega, damp].
static func _spring(feel: Dictionary, span: float, m: Dictionary) -> Array:
	var damp := clampf(float(feel.get("damp", 0.6)), 0.05, 0.95)
	var root := sqrt(1.0 - damp * damp)
	var angle := acos(damp)    # the swing is widest when the damped wave has turned this far
	var wd := angle / (float(feel["peak_frames"]) / float(m["fps"]))
	var w := wd / root
	var arrive := minf(float(feel["past"]) * w * span / exp(-damp * angle / root), float(m["max_arrive"]))
	return [arrive, w, wd, damp]


## From key i to key i + 1.
static func _segment(keys: Array, i: int, t: float, m: Dictionary, old_ease: Callable, turns: bool) -> Vector3:
	var t0: float = keys[i][0]
	var t1: float = keys[i + 1][0]
	var p0: Vector3 = keys[i][1]
	var p1: Vector3 = keys[i + 1][1]
	var span := maxf(t1 - t0, 0.0001)
	var u := clampf((t - t0) / span, 0.0, 1.0)
	var feel := _feel(keys, i + 1, m, turns)
	if feel.is_empty():
		return p0 + (p1 - p0) * float(old_ease.call(String(keys[i + 1][2]), u))
	var even := (p1 - p0) / span
	var from := _slope(keys, i, m, turns)
	if float(feel.get("start", 0.0)) > 0.0:
		from = even * float(feel["start"])
	var to := _slope(keys, i + 1, m, turns)
	if float(feel.get("past", 0.0)) > 0.0:
		to = even * float(_spring(feel, span, m)[0])
	var wait := maxf(float(feel.get("in", 1.0)), 1.0)
	var soft := maxf(float(feel.get("out", 1.0)), 1.0)
	var x := 1.0 - pow(1.0 - pow(u, wait), soft)
	# the speeds are per second of real time: undo what the bent time does to them at each end
	from = from / soft if wait == 1.0 else Vector3.ZERO
	to = to / wait if soft == 1.0 else Vector3.ZERO
	var x2 := x * x
	var x3 := x2 * x
	return p0 * (2.0 * x3 - 3.0 * x2 + 1.0) + from * span * (x3 - 2.0 * x2 + x) + p1 * (-2.0 * x3 + 3.0 * x2) + to * span * (x3 - x2)


## What the arrival at key j still adds at time t: it came in with speed, goes past and comes back like a damped spring.
static func _swing(keys: Array, j: int, t: float, m: Dictionary, turns: bool) -> Vector3:
	var feel := _feel(keys, j, m, turns)
	if feel.is_empty() or float(feel.get("past", 0.0)) <= 0.0:
		return Vector3.ZERO
	var span := maxf(float(keys[j][0]) - float(keys[j - 1][0]), 0.0001)
	var s := _spring(feel, span, m)
	var since := t - float(keys[j][0])
	var speed: Vector3 = ((keys[j][1] as Vector3) - (keys[j - 1][1] as Vector3)) / span * float(s[0])
	return speed / float(s[2]) * exp(-float(s[3]) * float(s[1]) * since) * sin(float(s[2]) * since)


## Share (0 to 1) of a change between two joined parts that one kind of bone has done at share x of the time: the body
## starts in order, each part eases in and out. `seconds`: how long the change lasts.
static func blend_share(m: Dictionary, kind: String, x: float, seconds: float) -> float:
	var order: Dictionary = m["order_frames"]
	if not order.has(kind):
		return smoothstep(0.0, 1.0, x)
	var last := 0.0
	for k: String in order:
		last = maxf(last, float(order[k]))
	var spread := minf(last / float(m["fps"]) / maxf(seconds, 0.0001), float(m["blend_spread"]))
	var late := float(order[kind]) / maxf(last, 1.0) * spread
	return smoothstep(0.0, 1.0, clampf((x - late) / (1.0 - spread), 0.0, 1.0))


## A place on the curve from `a` to `b` at share x: it leaves with speed `va` and arrives with speed `vb` (both per
## second, the change lasts `seconds`), and keeps its distance from the origin (the shoulder) the way m["arc"] says.
static func hermite_path(m: Dictionary, a: Vector3, va: Vector3, b: Vector3, vb: Vector3, x: float, seconds: float) -> Vector3:
	var most := a.distance_to(b) * float(m["carry"])
	var ta := (va * seconds).limit_length(most)
	var tb := (vb * seconds).limit_length(most)
	var x2 := x * x
	var x3 := x2 * x
	var p := a * (2.0 * x3 - 3.0 * x2 + 1.0) + ta * (x3 - 2.0 * x2 + x) + b * (-2.0 * x3 + 3.0 * x2) + tb * (x3 - x2)
	return _on_arc(m, p, lerpf(a.length(), b.length(), smoothstep(0.0, 1.0, x)))


static func _on_arc(m: Dictionary, p: Vector3, far: float) -> Vector3:
	if p.length() < 0.0001:
		return p
	return p.normalized() * lerpf(p.length(), far, clampf(float(m["arc"]), 0.0, 1.0))


## Elbow place for a two-bone arm: the wrist goes to `joint + to`, the elbow keeps the side it bent to (`bend`, the old
## elbow seen from the joint, with `old` the old way to the wrist). Returns [elbow, wrist] in the same space as joint.
static func bend_arm(joint: Vector3, to: Vector3, upper: float, lower: float, old: Vector3, bend: Vector3) -> Array:
	var dist := clampf(to.length(), 0.0001, (upper + lower) * 0.9995)
	var dir := to.normalized()
	var way := old.normalized()
	var pole := bend - way * way.dot(bend)
	if way.dot(dir) > -0.999:
		pole = Quaternion(way, dir) * pole
	pole -= dir * dir.dot(pole)
	if pole.length() < 0.0001:
		pole = dir.cross(Vector3.UP) if absf(dir.y) < 0.99 else dir.cross(Vector3.RIGHT)
	var along := (upper * upper - lower * lower + dist * dist) / (2.0 * dist)
	var out := sqrt(maxf(upper * upper - along * along, 0.0))
	return [joint + dir * along + pole.normalized() * out, joint + dir * dist]


## Recipes: an arm typed as joint angles has its wrist led along a curve through the places its key poses put it,
## seen from the shoulder. `rig`: the PoseLib of the model, `solved`: its pose at each of `times` (changed in place),
## `chans`: the recipe's channels as PoseLib.build made them.
static func hand_on_curve(rig: RefCounted, solved: Array, times: Array, chans: Dictionary, side: String, m: Dictionary, length: float, old_ease: Callable) -> void:
	var s := side.left(1) + "_"
	if not (rig.hmap.has(side + "UpperArm") and rig.hmap.has(side + "LowerArm") and rig.hmap.has(side + "Hand")):
		return
	var up: int = rig.hmap[side + "UpperArm"]
	var low: int = rig.hmap[side + "LowerArm"]
	var hand: int = rig.hmap[side + "Hand"]
	var root: int = rig.parent[up]
	if root < 0:
		return
	var words := {}    # key time -> word; the upper arm's word wins
	for ch: String in [s + "LowerArm", s + "UpperArm"]:
		for kv: Array in chans.get(ch, []):
			words[float(kv[0])] = String(kv[2]) if kv.size() > 2 else String(words.get(float(kv[0]), ""))
	if words.size() < 2:
		return
	var key_times: Array = words.keys()
	key_times.sort()
	var places: Array = []
	var fars: Array = []
	var moved := false
	for kt: float in key_times:
		var pose := {}
		for ch: String in chans:
			pose[ch] = eval(chans[ch], kt, m, old_ease, is_turn(ch))
		var g: Array = rig.solve(pose)["g"]
		var off: Vector3 = (g[root] as Transform3D).basis.inverse() * ((g[hand] as Transform3D).origin - (g[up] as Transform3D).origin)
		moved = moved or (not places.is_empty() and off.distance_to(places[0][1]) > 0.001)
		var word := String(words[kt])
		places.append([kt, off] if word == "" else [kt, off, word])
		fars.append([kt, Vector3(off.length(), 0, 0)] if word == "" else [kt, Vector3(off.length(), 0, 0), word])
	if not moved:
		return
	for f in times.size():
		var t: float = times[f]
		var at := t - delay(m, s + "LowerArm", t, length)
		var g: Array = solved[f]["g"]
		var q: Array = solved[f]["q"]
		var joint: Vector3 = (g[up] as Transform3D).origin
		var elbow: Vector3 = (g[low] as Transform3D).origin
		var wrist: Vector3 = (g[hand] as Transform3D).origin
		var want := _on_arc(m, eval(places, at, m, old_ease, false), eval(fars, at, m, old_ease, false).x)
		var bent := bend_arm(joint, (g[root] as Transform3D).basis * want, joint.distance_to(elbow), elbow.distance_to(wrist), wrist - joint, elbow - joint)
		var up_g := Quaternion((elbow - joint).normalized(), ((bent[0] as Vector3) - joint).normalized()) * (g[up] as Transform3D).basis.get_rotation_quaternion()
		var low_g := Quaternion((wrist - elbow).normalized(), ((bent[1] as Vector3) - (bent[0] as Vector3)).normalized()) * (g[low] as Transform3D).basis.get_rotation_quaternion()
		q[up] = ((g[root] as Transform3D).basis.get_rotation_quaternion().inverse() * up_g).normalized()
		q[low] = (up_g.inverse() * low_g).normalized()
		solved[f]["g"] = rig._globals(q, solved[f]["hips"])

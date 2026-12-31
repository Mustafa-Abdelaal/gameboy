extends RefCounted
## A fingerprint of a built clip: for every track, how many keys it has and weighted sums of the key times and
## values. Two builds of the same move give the same fingerprint; any change to a key or to an in-between frame
## that was baked moves a sum. Used to prove that a change to the move tools left the other moves alone
## (tests/unit/animation/test_motion_unchanged.gd, tools/anim/clip_prints.gd).

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const WEIGHTS := 5    # key i counts 1 + (i mod 5) times, so two keys that swap places still change the sum


## {"track path|track type": [key count, sum of times, sum x, sum y, sum z, sum w]}. The type is part of the name because the hips
## have two tracks on one path (their turn and their place).
static func of(anim: Animation) -> Dictionary:
	var out := {}
	for tr in anim.get_track_count():
		var row: Array = [anim.track_get_key_count(tr), 0.0, 0.0, 0.0, 0.0, 0.0]
		for k in anim.track_get_key_count(tr):
			var w := 1.0 + float(k % WEIGHTS)
			row[1] += anim.track_get_key_time(tr, k) * w
			var v: Variant = anim.track_get_key_value(tr, k)
			if v is Quaternion:
				row[2] += v.x * w
				row[3] += v.y * w
				row[4] += v.z * w
				row[5] += v.w * w
			elif v is Vector3:
				row[2] += v.x * w
				row[3] += v.y * w
				row[4] += v.z * w
			elif v is float or v is int:
				row[2] += float(v) * w
		out["%s|%d" % [anim.track_get_path(tr), anim.track_get_type(tr)]] = row
	return out


## What differs between two fingerprints, one line a track. Empty = the same clip.
static func differ(was: Dictionary, now: Dictionary, tolerance: float) -> PackedStringArray:
	var bad := PackedStringArray()
	for path in was:
		if not now.has(path):
			bad.append("%s: the track is gone" % path)
			continue
		var a: Array = was[path]
		var b: Array = now[path]
		if int(a[0]) != int(b[0]):
			bad.append("%s: %d keys, was %d" % [path, int(b[0]), int(a[0])])
			continue
		for i in range(1, a.size()):
			if absf(float(a[i]) - float(b[i])) > tolerance:
				bad.append("%s: sum %d is %.5f, was %.5f" % [path, i, float(b[i]), float(a[i])])
				break
	for path in now:
		if not was.has(path):
			bad.append("%s: a new track" % path)
	return bad


## Builds each case ({"model": scene path, "recipe": name, "mirror": bool}) and returns {case name: fingerprint}.
## A case that cannot be built gives {"error": text}.
static func build_all(cases: Array) -> Dictionary:
	var out := {}
	for c: Dictionary in cases:
		var label := "%s on %s%s" % [c["recipe"], String(c["model"]).get_file(), " mirrored" if c.get("mirror", false) else ""]
		var packed := load(String(c["model"])) as PackedScene
		if packed == null:
			out[label] = {"error": "cannot load the model"}
			continue
		var model: Node = packed.instantiate()
		var skel := PoseLib.find_skeleton(model)
		var rig := PoseLib.new()
		var err := "no skeleton" if skel == null else rig.setup(skel, "")
		var recipes := PoseLib.load_all_recipes(String(c["model"]))
		if err == "" and not recipes.has(c["recipe"]):
			err = "no such recipe"
		if err != "":
			out[label] = {"error": err}
			model.free()
			continue
		var res: Dictionary = rig.build(recipes[c["recipe"]], PoseLib.default_skel_path(model, skel), bool(c.get("mirror", false)))
		out[label] = {"error": res["error"]} if res.has("error") else of(res["anim"])
		model.free()
	return out

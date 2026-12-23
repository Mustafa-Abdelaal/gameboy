extends SceneTree
## Make a looping clip out of a calm stretch of another clip: play the stretch forward, then back,
## easing at both ends like a breath. For "show" idles that hold a nice pose but never loop.
##   tools/godot.sh headless --script res://tools/anim/swing_loop.gd -- --in=res://<library>.res
##     --clip=<name> --range=3.6,5.1 --length=4 --out=res://<library>.res --name=<new clip>
## The new clip is added to (or replaced in) the --out library; other clips are not touched.

const FPS := 30.0


func _init() -> void:
	quit(_run())


func _run() -> int:
	var o := {}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	for k in ["--in", "--clip", "--range", "--length", "--out", "--name"]:
		if not o.has(k):
			printerr("swing_loop: missing %s (see the top of tools/anim/swing_loop.gd)" % k)
			return 2
	var lib := load(o["--in"]) as AnimationLibrary
	if lib == null or not lib.has_animation(o["--clip"]):
		printerr("swing_loop: no clip %s in %s" % [o["--clip"], o["--in"]])
		return 2
	var src := lib.get_animation(o["--clip"])
	var r: PackedFloat64Array = String(o["--range"]).split_floats(",")
	var length := float(o["--length"])
	if r.size() != 2 or r[0] < 0.0 or r[1] <= r[0] or r[1] > src.length or length <= 0.0:
		printerr("swing_loop: --range must lie inside the clip (0 to %.2f s) and --length above 0" % src.length)
		return 2
	var out := Animation.new()
	out.length = length
	out.loop_mode = Animation.LOOP_LINEAR
	var steps := int(round(length * FPS))
	for i in src.get_track_count():
		var type := src.track_get_type(i)
		if type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_POSITION_3D:
			continue
		var t := out.add_track(type)
		out.track_set_path(t, src.track_get_path(i))
		for f in steps + 1:
			var at := lerpf(r[0], r[1], 0.5 - 0.5 * cos(TAU * f / steps))
			if type == Animation.TYPE_ROTATION_3D:
				out.rotation_track_insert_key(t, length * f / steps, src.rotation_track_interpolate(i, at))
			else:
				out.position_track_insert_key(t, length * f / steps, src.position_track_interpolate(i, at))
	var target := load(o["--out"]) as AnimationLibrary if ResourceLoader.exists(o["--out"]) else AnimationLibrary.new()
	if target.has_animation(o["--name"]):
		target.remove_animation(o["--name"])
	target.add_animation(o["--name"], out)
	var err := ResourceSaver.save(target, o["--out"])
	print("SWING LOOP %s: '%s' into %s, %d tracks, %.2f s" % ["OK" if err == OK else "FAILED", o["--name"], o["--out"], out.get_track_count(), length])
	return 0 if err == OK else 1

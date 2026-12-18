extends SceneTree
## Applies the per-clip fixes listed in pipeline/<id>/fixes.json to the character's imported
## clip library (assets/characters/<id>/<id>_imported.res). Run it again after every re-import
## of clips (a re-import brings back the unfixed keys). `--report=1` shows numbers, saves nothing.
##
## Usage: tools/godot.sh headless --script res://tools/anim/fix_clips.gd -- --character=welt [--report=1]
##
## fixes.json:
## {
##   "clearance": ["Ani_StandBy"],        // run the body-clearance arm fix (body_clearance.gd) on these clips
##   "bone_offsets": [                    // a constant turn of one bone, put on top of the clip's own key
##     {"clip": "Ani_StandBy", "bone": "RightUpperArm", "euler_degrees": [0, 0, 8],
##      "from": 0.0, "to": -1.0, "fade": 0.2}   // seconds; to -1 = end of clip; fade = ramp in/out (0 = none)
##   ],
##   "smooth": [                          // one even turn of a bone from its key at "from" to its key at "to" (removes a snap)
##     {"clip": "Ani_Die", "bone": "EarlobeR_a_01_JNT", "from": 0.0, "to": 0.1}
##   ],
##   "drop_tracks": [                     // remove a bone's tracks (it stays at rest): only for a bone no mesh hangs on
##     {"clip": "Ani_Skill03", "bone": "Weapon_a_02_JNT"}
##   ]
## }
## euler_degrees is a turn in the bone's parent frame (applied as turn * the clip's key).
const PoseLib := preload("res://tools/anim/pose_lib.gd")
const BodyClearance := preload("res://tools/anim/body_clearance.gd")


func _init() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var cid := String(a.get("character", ""))
	var report := a.has("report")
	var fpath := "res://pipeline/%s/fixes.json" % cid
	var data = JSON.parse_string(FileAccess.get_file_as_string(fpath))
	if cid == "" or not (data is Dictionary):
		printerr("fix_clips: need --character=<id> and a readable ", fpath)
		quit(2)
		return
	var model_path := "res://assets/characters/%s/%s_model.tscn" % [cid, cid]
	var lib_path := "res://assets/characters/%s/%s_imported.res" % [cid, cid]
	var model: Node = (load(model_path) as PackedScene).instantiate()
	root.add_child(model)
	var skel := PoseLib.find_skeleton(model)
	var rig := PoseLib.new()
	var err: String = rig.setup(skel, "")
	if err != "":
		printerr("fix_clips: ", err)
		quit(2)
		return
	var lib := ResourceLoader.load(lib_path, "AnimationLibrary", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
	var clearance := BodyClearance.new()
	clearance.setup(model, rig)
	for clip in data.get("clearance", []):
		var anim := lib.get_animation(clip)
		if report:
			var c := clearance.count(anim)
			print("clearance %s: %d of %d frames inside, worst %.3f m %s" % [clip, c["frames"], c["total"], c["worst"], c["where"]])
		else:
			print(clearance.fix_note(clip, anim))
	for o in data.get("bone_offsets", []):
		_offset(lib, o)
	for o in data.get("smooth", []):
		_smooth(lib, o)
	for o in data.get("drop_tracks", []):
		_drop(lib, o)
	if not report:
		var e := ResourceSaver.save(lib, lib_path)
		print("saved ", lib_path, " (error ", e, ")")
	quit(0)


func _smooth(lib: AnimationLibrary, o: Dictionary) -> void:
	var anim := lib.get_animation(String(o["clip"]))
	var ti := anim.find_track(_track_path(anim, String(o["bone"])), Animation.TYPE_ROTATION_3D)
	if ti < 0:
		printerr("fix_clips: no rotation track for ", o["bone"], " in ", o["clip"])
		return
	var t0 := float(o["from"])
	var t1 := float(o["to"])
	var a := anim.rotation_track_interpolate(ti, t0)
	var b := anim.rotation_track_interpolate(ti, t1)
	for k in anim.track_get_key_count(ti):
		var t := anim.track_get_key_time(ti, k)
		if t > t0 and t < t1:
			anim.track_set_key_value(ti, k, a.slerp(b, (t - t0) / (t1 - t0)).normalized())
	print("smooth %s %s over %.2f-%.2f s" % [o["clip"], o["bone"], t0, t1])


func _drop(lib: AnimationLibrary, o: Dictionary) -> void:
	var anim := lib.get_animation(String(o["clip"]))
	var n := 0
	for i in range(anim.get_track_count() - 1, -1, -1):
		if anim.track_get_path(i).get_concatenated_subnames() == String(o["bone"]):
			anim.remove_track(i)
			n += 1
	print("drop %s %s: %d track(s)" % [o["clip"], o["bone"], n])


func _track_path(anim: Animation, bone: String) -> NodePath:
	for i in anim.get_track_count():
		if anim.track_get_path(i).get_concatenated_subnames() == bone:
			return anim.track_get_path(i)
	return NodePath()


func _offset(lib: AnimationLibrary, o: Dictionary) -> void:
	var anim := lib.get_animation(String(o["clip"]))
	var bone := String(o["bone"])
	var ti := -1
	for i in anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_ROTATION_3D and anim.track_get_path(i).get_concatenated_subnames() == bone:
			ti = i
	if ti < 0:
		printerr("fix_clips: no rotation track for ", bone, " in ", o["clip"])
		return
	var e: Array = o["euler_degrees"]
	var q := Basis.from_euler(Vector3(deg_to_rad(e[0]), deg_to_rad(e[1]), deg_to_rad(e[2]))).get_rotation_quaternion()
	var t0 := float(o.get("from", 0.0))
	var t1 := float(o.get("to", -1.0))
	if t1 < 0.0:
		t1 = anim.length
	var fade := float(o.get("fade", 0.0))
	for k in anim.track_get_key_count(ti):
		var t := anim.track_get_key_time(ti, k)
		if t < t0 or t > t1:
			continue
		var w := 1.0
		if fade > 0.0:
			w = clampf(minf(t - t0, t1 - t) / fade, 0.0, 1.0)
		var key: Quaternion = anim.track_get_key_value(ti, k)
		anim.track_set_key_value(ti, k, (Quaternion.IDENTITY.slerp(q, w) * key).normalized())
	print("offset %s %s %s over %.2f-%.2f s" % [o["clip"], bone, e, t0, t1])

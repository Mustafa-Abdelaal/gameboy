extends "res://tools/anim/import_clip.gd"
## Makes the boss's imported clips again from pipeline/flame_reaver/clips.json, in one Godot run.
## Only the helper bones' (cloth, armour, sword...) position and scale tracks are replaced; every other
## track of the old clip is kept as it is. Then it prints old and new error against the source file.
##   GODOT_BIN=... tools/heavy.sh tools/godot.sh headless --script res://pipeline/flame_reaver/reimport_clips.gd -- --old=res://<copy of the library>
## Add --check=1 to print the error numbers only (nothing written).
## The copy must be made first (cp of flame_reaver_imported.res into reports/); it is never written.
## Source file: reports/port_pack/flame_reaver/anim_converted.glb (not in git). Its bone map is saved: pipeline/flame_reaver/bonemaps/.

const CID := "flame_reaver"
const LIB := "res://assets/characters/flame_reaver/flame_reaver_imported.res"
const FRESH := "res://reports/port_pack/flame_reaver/fresh.res"
const PROBE := 0.1     # metres: how far from the bone the test points sit

var _cur := {}
var _src: Node3D = null


func _args() -> Dictionary:
	return _cur


## The source file is read once.
func _load_foreign(file: String) -> Dictionary:
	if _src == null:
		var loaded := super._load_foreign(file)
		if loaded.has("error"):
			return loaded
		_src = loaded["root"]
	return {"root": _src.duplicate()}


func _main() -> void:
	var opt := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			opt[p[0]] = p[1]
	quit(_check(String(opt["old"])) if opt.has("check") else _go(String(opt.get("old", ""))))


## --check=1: only the error numbers, the library on disk against the old copy. Writes nothing.
func _check(old_path: String) -> int:
	var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pipeline/%s/clips.json" % CID))["clips"]
	var sources := {}
	for cname in clips:
		sources[cname] = String(clips[cname]["source_animation"])
	var model := (load("res://assets/characters/%s/%s_model.tscn" % [CID, CID]) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	t_skel = PoseLib.find_skeleton(model)
	var err := rig.setup(t_skel, "")
	_cur = clips.values()[0]["options"]
	var loaded := _load_foreign("res://" + String(clips.values()[0]["source_file"]))
	if err != "" or loaded.has("error"):
		return _fail(1, err + String(loaded.get("error", "")))
	(loaded["root"] as Node).free()
	_measure(clips, sources, ResourceLoader.load(old_path) as AnimationLibrary, ResourceLoader.load(LIB) as AnimationLibrary)
	return 0


func _go(old_path: String) -> int:
	if not ResourceLoader.exists(old_path):
		return _fail(2, "--old=<copy of the old library> is missing")
	var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pipeline/%s/clips.json" % CID))["clips"]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FRESH))
	var sources := {}
	for cname in clips:
		var rec: Dictionary = clips[cname]
		_cur = (rec["options"] as Dictionary).duplicate()
		_cur.merge({"character": CID, "file": "res://" + String(rec["source_file"]), "name": cname,
			"out-lib": FRESH, "no-attach": "1", "no-record": "1"})
		sources[cname] = String(rec["source_animation"])
		var before := root.get_children()
		var code := _run()
		for n in root.get_children():
			if n not in before:
				n.queue_free()
				root.remove_child(n)
		if code != 0:
			return _fail(1, "%s failed with code %d" % [cname, code])
	var fresh := ResourceLoader.load(FRESH, "", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
	var old := ResourceLoader.load(old_path, "", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
	var out := ResourceLoader.load(old_path, "", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
	print("CLIPS old %d, json %d, fresh %d" % [old.get_animation_list().size(), clips.size(), fresh.get_animation_list().size()])
	if old.get_animation_list() != fresh.get_animation_list():
		return _fail(1, "clip names differ: %s / %s" % [old.get_animation_list(), fresh.get_animation_list()])
	var worst := {"rot_body": 0.0, "rot_helper": 0.0, "hips": 0.0, "len": 0.0}
	for cname in out.get_animation_list():
		var o := out.get_animation(cname)
		var f := fresh.get_animation(cname)
		worst["len"] = maxf(worst["len"], absf(o.length - f.length))
		if o.loop_mode != f.loop_mode:
			return _fail(1, "loop setting differs on " + cname)
		_compare(cname, o, f, worst)
		var removed := 0
		for i in range(o.get_track_count() - 1, -1, -1):
			if _is_helper_move(o, i):
				o.remove_track(i)
				removed += 1
		var added := 0
		for i in f.get_track_count():
			if _is_helper_move(f, i):
				f.copy_track(i, o)
				added += 1
		print("SPLICE %s: %.3f s loop %d, position/scale tracks old %d new %d" % [cname, o.length, o.loop_mode, removed, added])
	print("SAME old vs fresh: body rotation %.4f deg, helper rotation %.4f deg, hips %.6f, length %.6f" % [worst["rot_body"], worst["rot_helper"], worst["hips"], worst["len"]])
	var serr := ResourceSaver.save(out, LIB)
	if serr != OK:
		return _fail(1, "could not save (error %d)" % serr)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FRESH))
	print("REIMPORT DONE: now run again with --check=1 for the error numbers")
	return 0


func _is_helper_move(a: Animation, i: int) -> bool:
	var t := a.track_get_type(i)
	return (t == Animation.TYPE_POSITION_3D or t == Animation.TYPE_SCALE_3D) and String(a.track_get_path(i)).get_slice(":", 1) != "Hips"


func _compare(cname: String, o: Animation, f: Animation, worst: Dictionary) -> void:
	var seen := 0
	for i in o.get_track_count():
		var type := o.track_get_type(i)
		var path := o.track_get_path(i)
		var bone := String(path).get_slice(":", 1)
		if type == Animation.TYPE_ROTATION_3D:
			var j := f.find_track(path, type)
			if j < 0:
				print("MISSING rotation track %s %s" % [cname, bone])
				worst["rot_body"] = 999.0
				continue
			seen += 1
			var key: String = "rot_body" if rig.hmap.has(bone) else "rot_helper"
			for k in o.track_get_key_count(i):
				var t := o.track_get_key_time(i, k)
				var a: Quaternion = o.track_get_key_value(i, k)
				var deg := rad_to_deg(a.normalized().angle_to(f.rotation_track_interpolate(j, t).normalized()))
				worst[key] = maxf(worst[key], minf(deg, 360.0 - deg))
		elif type == Animation.TYPE_POSITION_3D and bone == "Hips":
			var j := f.find_track(path, type)
			for k in o.track_get_key_count(i):
				var a: Vector3 = o.track_get_key_value(i, k)
				worst["hips"] = maxf(worst["hips"], a.distance_to(f.position_track_interpolate(j, o.track_get_key_time(i, k))))
	var rots := 0
	for i in f.get_track_count():
		if f.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			rots += 1
	if rots != seen:
		print("TRACKS %s: rotation tracks old %d, fresh %d" % [cname, seen, rots])


func _pose(a: Animation, t: float) -> void:
	t_skel.reset_bone_poses()
	for i in a.get_track_count():
		var b := t_skel.find_bone(String(a.track_get_path(i)).get_slice(":", 1))
		if b < 0:
			continue
		match a.track_get_type(i):
			Animation.TYPE_ROTATION_3D:
				t_skel.set_bone_pose_rotation(b, a.rotation_track_interpolate(i, t))
			Animation.TYPE_POSITION_3D:
				t_skel.set_bone_pose_position(b, a.position_track_interpolate(i, t) * t_skel.motion_scale)
			Animation.TYPE_SCALE_3D:
				t_skel.set_bone_pose_scale(b, a.scale_track_interpolate(i, t))


## Where the mesh points tied to each helper bone end up (metres, seen from the hips): ours against the file.
func _measure(clips: Dictionary, sources: Dictionary, old: AnimationLibrary, new: AnimationLibrary) -> void:
	var s_root: Node3D = _src
	root.add_child(s_root)
	var s_skel := PoseLib.find_skeleton(s_root)
	var player := s_root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var bonemap: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(clips.values()[0]["options"]["bonemap"])))["map"]
	var sidx: Array[int] = []
	for i in t_skel.get_bone_count():
		var n := t_skel.get_bone_name(i)
		sidx.append(s_skel.find_bone(String(bonemap.get(n, n))))
	var s_rest := _rest_globals(s_skel)
	var sw := s_skel.global_transform
	var tw := t_skel.global_transform
	var hips := t_skel.find_bone("Hips")
	var offs := [Vector3.ZERO, Vector3(PROBE, 0, 0), Vector3(0, PROBE, 0), Vector3(0, 0, PROBE)]
	# helper bones that either library moves or hides
	var names := {}
	for lib in [old, new]:
		for cname in lib.get_animation_list():
			var a: Animation = lib.get_animation(cname)
			for i in a.get_track_count():
				if _is_helper_move(a, i):
					names[t_skel.find_bone(String(a.track_get_path(i)).get_slice(":", 1))] = true
	var total := {"old": [0.0, 0, 0.0, ""], "new": [0.0, 0, 0.0, ""], "old_sword": [0.0, 0, 0.0, ""], "new_sword": [0.0, 0, 0.0, ""]}
	var hidden_bad := {"old": 0, "new": 0}
	var hidden_n := 0
	var sword: PackedStringArray = []
	for b in names:
		var n := t_skel.get_bone_name(b)
		if n.to_lower().contains("weapon") or n.to_lower().contains("sword"):
			sword.append(n)
	print("moved helper bones: %d, sword bones among them: %s; motion scale %.3f" % [names.size(), ", ".join(sword), t_skel.motion_scale])
	for cname in new.get_animation_list():
		var opts: Dictionary = clips[cname]["options"]
		var t0 := float(String(opts.get("trim", "0,0")).split(",")[0])
		var pick := &""
		for n in player.get_animation_list():
			if String(n) == sources[cname] or String(n).ends_with("/" + sources[cname]):
				pick = n
		if pick == &"":
			print("NO SOURCE animation for ", cname)
			continue
		player.assigned_animation = pick
		player.play(pick)
		player.pause()
		var libs := {"old": old.get_animation(cname), "new": new.get_animation(cname)}
		var here := {"old": [0.0, 0, 0.0], "new": [0.0, 0, 0.0]}
		var len: float = new.get_animation(cname).length
		var steps := maxi(int(round(len * 30.0)), 1)
		for step in steps + 1:
			var t := len * float(step) / float(steps)
			player.seek(minf(t0 + t, player.get_animation(pick).length), true)
			player.advance(0.0)
			var sg := _pose_globals(s_skel)
			var s_hips := sw * sg[sidx[hips]].origin
			for key in libs:
				_pose(libs[key], t)
				var t_hips := tw * t_skel.get_bone_global_pose(hips).origin
				for b in names:
					var si := sidx[b]
					var g := t_skel.get_bone_global_pose(b)
					if sg[si].basis.get_scale().length() < 0.01:
						if key == "new":
							hidden_n += 1
						if g.basis.get_scale().length() > 0.05:
							hidden_bad[key] += 1
						continue
					var rest_w: Vector3 = tw * rig.rest_g[b].origin
					var rest_s: Vector3 = sw * s_rest[si].origin
					for off in offs:
						var mine: Vector3 = tw * (g * (rig.rest_g[b].affine_inverse() * (tw.affine_inverse() * (rest_w + off)))) - t_hips
						var theirs: Vector3 = sw * (sg[si] * (s_rest[si].affine_inverse() * (sw.affine_inverse() * (rest_s + off)))) - s_hips
						var e := mine.distance_to(theirs)
						var keys := [key]
						if sword.has(t_skel.get_bone_name(b)):
							keys.append(key + "_sword")
						for k in keys:
							total[k][0] += e
							total[k][1] += 1
							if e > total[k][2]:
								total[k][2] = e
								total[k][3] = "%s %s t=%.2f" % [cname, t_skel.get_bone_name(b), t]
						here[key][0] += e
						here[key][1] += 1
						here[key][2] = maxf(here[key][2], e)
		print("ERR %s: old mean %.4f max %.3f | new mean %.4f max %.3f (m)" % [cname, here["old"][0] / maxi(here["old"][1], 1), here["old"][2], here["new"][0] / maxi(here["new"][1], 1), here["new"][2]])
	for k in total:
		print("TOTAL %s: mean %.4f m, max %.3f m (%s)" % [k, total[k][0] / maxi(total[k][1], 1), total[k][2], total[k][3]])
	print("HIDDEN: %d bone-moments hidden in the file; shown by old %d, by new %d" % [hidden_n, hidden_bad["old"], hidden_bad["new"]])

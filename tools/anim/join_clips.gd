extends SceneTree
## Joins parts of clips of one animation library into ONE new clip (a move that plays two source clips
## back to back, so marks, blend and return-to-idle all work on a single clip). Optional yaw fix per part
## (turns Hips rotation and Hips position about the up axis; for source clips that have a baked camera cut).
##   godot --headless --script res://tools/anim/join_clips.gd -- --spec=res://pipeline/welt/joins.json
## Spec: {"library": "res://...imported.res", "joins": {"Ani_Ultimate": {"blend": 0.2, "parts": [
##   {"clip": "Ani_Skill03", "from": 0.0, "to": 1.5, "yaw": 0.0}, {"clip": "Ani_Skill03_End", "from": 0.0, "to": 1.7, "yaw": -124.0}]}}}
## Time between two parts is `blend` seconds: the keys interpolate linearly across it (a cross blend).
## Run again after the parts change; the joined clip is replaced. tools/anim/port_pack.sh runs
## pipeline/<id>/joins.json by itself after an import, so a rebuild keeps the joined clips.

const WeaponTracks := preload("res://tools/anim/weapon_tracks.gd")
const STEP := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var spec_path := ""
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--spec="):
			spec_path = s.substr(7)
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(spec_path))
	var lib_path := String(spec["library"])
	var lib := load(lib_path) as AnimationLibrary
	for name in spec["joins"]:
		var j: Dictionary = spec["joins"][name]
		var missing: Array = j["parts"].filter(func(p: Dictionary) -> bool: return not lib.has_animation(String(p["clip"])))
		if not missing.is_empty():  # a partial import (--only) may not have a source yet
			printerr("join_clips: %s skipped, no clip %s in the library" % [name, missing[0]["clip"]])
			continue
		var out := _join(lib, j)
		if lib.has_animation(name):
			lib.remove_animation(name)
		lib.add_animation(name, out)
		print("joined %s: %.3f s, %d tracks" % [name, out.length, out.get_track_count()])
	print("save ", ResourceSaver.save(lib, lib_path))
	quit(0)


func _join(lib: AnimationLibrary, j: Dictionary) -> Animation:
	var out := Animation.new()
	var blend := float(j.get("blend", 0.2))
	var tracks := {}  # "path|type" -> track index in out
	var offset := 0.0
	for pi in j["parts"].size():
		var part: Dictionary = j["parts"][pi]
		var src := lib.get_animation(String(part["clip"]))
		var a := float(part.get("from", 0.0))
		var b := minf(float(part.get("to", src.length)), src.length)
		var yaw := deg_to_rad(float(part.get("yaw", 0.0)))
		var fix := Quaternion(Vector3.UP, yaw)
		for i in src.get_track_count():
			var type := src.track_get_type(i)
			if type != Animation.TYPE_POSITION_3D and type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_SCALE_3D:
				continue
			var path := String(src.track_get_path(i))
			var key := "%s|%d" % [path, type]
			if not tracks.has(key):
				var t := out.add_track(type)
				out.track_set_path(t, src.track_get_path(i))
				tracks[key] = t
			var ot: int = tracks[key]
			var is_hips := path.ends_with(":Hips")
			var times := PackedFloat32Array([a])
			for k in src.track_get_key_count(i):
				var kt := src.track_get_key_time(i, k)
				if kt > a + 0.0001 and kt < b - 0.0001:
					times.append(kt)
			times.append(b)
			for kt in times:
				var v: Variant
				if type == Animation.TYPE_POSITION_3D:
					v = src.position_track_interpolate(i, kt)
					if is_hips:
						v = fix * (v as Vector3)
					out.position_track_insert_key(ot, offset + kt - a, v)
				elif type == Animation.TYPE_ROTATION_3D:
					v = src.rotation_track_interpolate(i, kt)
					if is_hips:
						v = fix * (v as Quaternion)
					out.rotation_track_insert_key(ot, offset + kt - a, v)
				else:
					out.scale_track_insert_key(ot, offset + kt - a, src.scale_track_interpolate(i, kt))
		offset += (b - a) + blend
	out.length = offset - blend
	# the parts' own weapon keys are not carried over: a joined clip starts from the default places
	WeaponTracks.add(out, lib.resource_path)
	return out

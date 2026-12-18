extends SceneTree
## Builds a face library from converted Star Rail "Emo_*" face clips (docs/pipeline/face-expressions.md).
## Use tools/anim/face_import.sh. Args after "--": --map=<res:// json>   (default res://pipeline/welt/face_clips.json)
##
## The json says: "glb" (the converted clips, see unity_anim_to_glb.py), "model" (the character scene),
## "out" (the AnimationLibrary to write) and "clips": { "<expression id>": {"from": "<clip name in the glb>",
## "loop": true|false, "bones": ["eyeup_", "eyedn_"] (optional: only bones whose name starts with one of
## these), "trim": [start, end] (optional seconds), "add": [{"bone": "JawdnEnd_M", "move": [x, y, z] (metres),
## "turn_degrees": [x, y, z]}] (optional: a pose added on top of every key of that bone, for the open mouth
## of a shout, which no game clip has)} }.
## The clips drive face BONES (the model has no blend shapes). Their bone rest poses equal the model's, so
## the keys are copied as they are into the track paths the body clips use (%GeneralSkeleton:<bone>).
## Exit codes: 0 ok, 1 failed, 2 bad usage.

const SKELETON_PATH := "%GeneralSkeleton"
## A scale track is kept only when a key is further than this from 1 (the clips key scale at 1 everywhere).
const SCALE_EPSILON := 0.001

func _initialize() -> void:
	_main.call_deferred()

func _main() -> void:
	quit(_run())

func _args() -> Dictionary:
	var r := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var p := a.substr(2).split("=", true, 1)
			r[p[0]] = p[1] if p.size() > 1 else "1"
	return r

func _fail(code: int, msg: String) -> int:
	printerr("face_import: ", msg)
	return code

func _run() -> int:
	var args := _args()
	var map_path := String(args.get("map", "res://pipeline/welt/face_clips.json"))
	var map = JSON.parse_string(FileAccess.get_file_as_string(map_path))
	if not (map is Dictionary) or not map.has("clips"):
		return _fail(2, "cannot read the map " + map_path)
	var model := (load(String(map["model"])) as PackedScene).instantiate()
	var tsk := _find(model, "Skeleton3D") as Skeleton3D
	if tsk == null:
		return _fail(1, "no skeleton in the model")
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var glb := ProjectSettings.globalize_path(String(map["glb"]))
	if doc.append_from_file(glb, st, 0, glb.get_base_dir()) != OK:
		return _fail(1, "cannot read " + glb)
	var src := doc.generate_scene(st, 60.0)
	var ap := _find(src, "AnimationPlayer") as AnimationPlayer
	if ap == null:
		return _fail(1, "the glb has no animations")
	var lib := AnimationLibrary.new()
	for id in map["clips"]:
		var spec: Dictionary = map["clips"][id]
		var from := StringName(spec["from"])
		if not ap.has_animation(from):
			return _fail(1, "no clip %s in the glb (has %s)" % [from, ap.get_animation_list()])
		var a := _convert(ap.get_animation(from), tsk, spec)
		a.loop_mode = Animation.LOOP_LINEAR if bool(spec.get("loop", false)) else Animation.LOOP_NONE
		lib.add_animation(StringName(id), a)
		print("%s <- %s: %d tracks, %.2f s" % [id, from, a.get_track_count(), a.length])
	var out := String(map["out"])
	var err := ResourceSaver.save(lib, out)
	if err != OK:
		return _fail(1, "save failed %d" % err)
	print("saved ", out)
	return 0

func _convert(src: Animation, tsk: Skeleton3D, spec: Dictionary) -> Animation:
	var prefixes: Array = spec.get("bones", [])
	var t0 := 0.0
	var t1 := src.length
	if spec.has("trim"):
		t0 = float(spec["trim"][0])
		t1 = float(spec["trim"][1])
	var add := {}
	for entry in spec.get("add", []):
		add[String(entry["bone"])] = entry
	var a := Animation.new()
	a.length = t1 - t0
	for t in src.get_track_count():
		var type := src.track_get_type(t)
		if type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_POSITION_3D and type != Animation.TYPE_SCALE_3D:
			continue
		var bone := String(src.track_get_path(t)).get_slice(":", 1)
		if tsk.find_bone(bone) < 0:
			continue
		if not prefixes.is_empty():
			var ok := false
			for p in prefixes:
				ok = ok or bone.begins_with(String(p))
			if not ok:
				continue
		if type == Animation.TYPE_SCALE_3D and not _scale_moves(src, t):
			continue
		var nt := a.add_track(type)
		a.track_set_path(nt, NodePath("%s:%s" % [SKELETON_PATH, bone]))
		a.track_set_interpolation_type(nt, src.track_get_interpolation_type(t))
		for k in src.track_get_key_count(t):
			var time := src.track_get_key_time(t, k)
			if time < t0 or time > t1:
				continue
			var value = src.track_get_key_value(t, k)
			if add.has(bone):
				value = _added(value, type, add[bone])
			a.track_insert_key(nt, time - t0, value)
		if a.track_get_key_count(nt) == 0:
			a.remove_track(nt)
	return a

func _added(value, type: int, entry: Dictionary):
	if type == Animation.TYPE_POSITION_3D and entry.has("move"):
		var m: Array = entry["move"]
		return (value as Vector3) + Vector3(float(m[0]), float(m[1]), float(m[2]))
	if type == Animation.TYPE_ROTATION_3D and entry.has("turn_degrees"):
		var r: Array = entry["turn_degrees"]
		var e := Vector3(deg_to_rad(float(r[0])), deg_to_rad(float(r[1])), deg_to_rad(float(r[2])))
		return (value as Quaternion) * Quaternion.from_euler(e)
	return value

func _scale_moves(src: Animation, t: int) -> bool:
	for k in src.track_get_key_count(t):
		if (src.track_get_key_value(t, k) as Vector3).distance_to(Vector3.ONE) > SCALE_EPSILON:
			return true
	return false

func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls):
		return n
	for c in n.get_children():
		var r := _find(c, cls)
		if r != null:
			return r
	return null

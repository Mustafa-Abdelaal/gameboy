extends SceneTree
## Builds a face library from converted Star Rail "Emo_*" face clips (docs/pipeline/face-expressions.md).
## Use tools/anim/face_import.sh. Args after "--": --map=<res:// json>   (default res://pipeline/welt/face_clips.json)
##
## The json says: "glb" (the converted clips, see unity_anim_to_glb.py), "model" (the character scene),
## "out" (the AnimationLibrary to write) and "clips": { "<expression id>": {"from": "<clip name in the glb>",
## "loop": true|false, "bones": ["eyeup_", "eyedn_"] (optional: only bones whose name starts with one of
## these), "trim": [start, end] (optional seconds), "weight" (with "rest": how far from the rest clip, 1 = as the
## clip has it), "parts": [{"from", "bones", "weight"}] (those bones taken from another clip instead),
## "shapes": {"Mouth_A01": 0.5} (face shapes of "shape_mesh"), "add"/"rest"/"onto_rest" at the top: see below, "add": [{"bone": "JawdnEnd_M", "move": [x, y, z] (metres),
## "turn_degrees": [x, y, z]}] (optional: a pose added on top of every key of that bone, for the open mouth
## of a shout, which no game clip has)} }.
## "onto_rest": true (top level) borrows another character's clips: their moves from "rest", on this model's rest.
## The clips drive face BONES; the mouth shapes come from tools/pipeline/mouth_shapes.sh. Their bone rest poses equal the model's, so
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
		if map.has("rest"):
			var rest := ap.get_animation(StringName(map["rest"]))
			_weaken(a, rest, float(spec.get("weight", 1.0)))
			for part: Dictionary in spec.get("parts", []):
				var source := ap.get_animation(StringName(part["from"]))
				var piece := _convert(source, tsk, part)
				_weaken(piece, rest, float(part.get("weight", 1.0)))
				# A part taken from the rest clip stills those bones, also the ones the rest clip has no track for.
				if String(part["from"]) == String(map["rest"]):
					_drop(a, part.get("bones", []))
				_replace(a, piece)
			if bool(map.get("onto_rest", false)):
				_onto_rest(a, rest, tsk)
		a.loop_mode = Animation.LOOP_LINEAR if bool(spec.get("loop", false)) else Animation.LOOP_NONE
		lib.add_animation(StringName(id), a)
		print("%s <- %s: %d tracks, %.2f s" % [id, from, a.get_track_count(), a.length])
	_complete(lib, map, tsk)
	if map.has("shape_mesh") and not _add_shapes(lib, model, map):
		return _fail(1, "a shape or the mesh %s is not on the model (tools/pipeline/mouth_shapes.sh)" % map["shape_mesh"])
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

## Moves every key towards the rest clip's pose: weight 1 = as the clip has it, 0 = rest.
func _weaken(a: Animation, rest: Animation, weight: float) -> void:
	if is_equal_approx(weight, 1.0):
		return
	for t in a.get_track_count():
		var type := a.track_get_type(t)
		var bone := String(a.track_get_path(t)).get_slice(":", 1)
		var at := -1
		for r in rest.get_track_count():
			if rest.track_get_type(r) == type and String(rest.track_get_path(r)).get_slice(":", 1) == bone:
				at = r
		if at < 0:
			continue
		var base = rest.track_get_key_value(at, 0)
		for k in a.track_get_key_count(t):
			var value = a.track_get_key_value(t, k)
			if type == Animation.TYPE_ROTATION_3D:
				a.track_set_key_value(t, k, (base as Quaternion).slerp(value, weight))
			else:
				a.track_set_key_value(t, k, (base as Vector3).lerp(value, weight))


## For clips borrowed from another character: keeps how far each key is from that character's rest clip and
## lays that same move on this model's own bone rest.
func _onto_rest(a: Animation, rest: Animation, tsk: Skeleton3D) -> void:
	for t in a.get_track_count():
		var type := a.track_get_type(t)
		var at := -1
		var bone := String(a.track_get_path(t)).get_slice(":", 1)
		for r in rest.get_track_count():
			if rest.track_get_type(r) == type and String(rest.track_get_path(r)).get_slice(":", 1) == bone:
				at = r
		if at < 0:
			continue
		var base = rest.track_get_key_value(at, 0)
		var own := tsk.get_bone_rest(tsk.find_bone(bone))
		for k in a.track_get_key_count(t):
			var value = a.track_get_key_value(t, k)
			if type == Animation.TYPE_ROTATION_3D:
				var turn: Quaternion = (base as Quaternion).inverse() * (value as Quaternion)
				a.track_set_key_value(t, k, own.basis.get_rotation_quaternion() * turn)
			elif type == Animation.TYPE_POSITION_3D:
				a.track_set_key_value(t, k, own.origin + (value as Vector3) - (base as Vector3))


## Each track of `piece` takes the place of the same bone's track in `a`.
func _replace(a: Animation, piece: Animation) -> void:
	for t in piece.get_track_count():
		var old := a.find_track(piece.track_get_path(t), piece.track_get_type(t))
		if old >= 0:
			a.remove_track(old)
		piece.copy_track(t, a)


## Takes out every track of a bone whose name starts with one of `prefixes`.
func _drop(a: Animation, prefixes: Array) -> void:
	for t in range(a.get_track_count() - 1, -1, -1):
		var bone := String(a.track_get_path(t)).get_slice(":", 1)
		for p in prefixes:
			if bone.begins_with(String(p)):
				a.remove_track(t)
				break


## The game clips do not all key the same bones. Every clip but the blink gets every track any clip has, at the
## model's bone rest where it had none, so nothing of the last expression stays.
func _complete(lib: AnimationLibrary, map: Dictionary, tsk: Skeleton3D) -> void:
	var tracks := {}
	for id in map["clips"]:
		var a := lib.get_animation(StringName(id))
		for t in a.get_track_count():
			tracks[[a.track_get_path(t), a.track_get_type(t)]] = true
	for id in map["clips"]:
		if (map["clips"][id] as Dictionary).has("bones"):
			continue
		var a := lib.get_animation(StringName(id))
		for key: Array in tracks:
			if a.find_track(key[0], key[1]) >= 0:
				continue
			var rest := tsk.get_bone_rest(tsk.find_bone(String(key[0]).get_slice(":", 1)))
			var t := a.add_track(key[1])
			a.track_set_path(t, key[0])
			match int(key[1]):
				Animation.TYPE_ROTATION_3D:
					a.track_insert_key(t, 0.0, rest.basis.get_rotation_quaternion())
				Animation.TYPE_POSITION_3D:
					a.track_insert_key(t, 0.0, rest.origin)
				_:
					a.track_insert_key(t, 0.0, rest.basis.get_scale())


## Face shapes ("shapes": {"Mouth_A01": 0.5} per clip). Every clip but the blink keys every shape any clip uses,
## at 0 when it does not use it, so nothing of the last expression stays.
func _add_shapes(lib: AnimationLibrary, model: Node, map: Dictionary) -> bool:
	var mesh := model.find_child(String(map["shape_mesh"]), true, false) as MeshInstance3D
	var body := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if mesh == null or body == null:
		return false
	var path := String(body.get_node(body.root_node).get_path_to(mesh))
	var names := {}
	for id in map["clips"]:
		for shape: String in map["clips"][id].get("shapes", {}):
			if mesh.find_blend_shape_by_name(shape) < 0:
				return false
			names[shape] = true
	for id in map["clips"]:
		var spec: Dictionary = map["clips"][id]
		if spec.has("bones"):
			continue
		var a := lib.get_animation(StringName(id))
		for shape: String in names:
			var t := a.add_track(Animation.TYPE_BLEND_SHAPE)
			a.track_set_path(t, NodePath("%s:%s" % [path, shape]))
			a.blend_shape_track_insert_key(t, 0.0, float(spec.get("shapes", {}).get(shape, 0.0)))
	return true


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

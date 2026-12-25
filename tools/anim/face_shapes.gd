extends SceneTree
## Builds a character's face library from its face SHAPES (a shape, or blend shape, is a stored change of a mesh,
## such as "left eye shut", that can be mixed in from 0 to 1). For characters whose face is moved by bones
## (Star Rail) use face_import.gd instead. The game's FacePlayer plays both kinds.
## Use tools/anim/face_shapes.sh. Args after "--": --character=<id> [--map=res://pipeline/<id>/face_shapes.json]
##   [--model=res://x.tscn] [--out=res://assets/characters/<id>/<id>_face.res]
##
## The map file:
##   "meshes": ["Face", ...]           the meshes whose shapes this face uses
##   "expressions": {"smug": {"shapes": {"Face": {"Mouth_Doya01": 0.8}}}, ...}
## Every expression keys EVERY shape of those meshes, the ones it does not name at 0, so nothing of the last
## expression stays behind. Optional at the top: "params": {"Face_Eye": ["eye_shut_l"]}, per-mesh shader
## settings (instance uniforms) an expression may also name among its shapes; they are keyed the same way.
## Two optional fields per expression:
##   "only": ["Face_Eye"]              key just these meshes (a blink: it runs on top of another expression)
##   "times": [[0, 0], [0.06, 1], ...] how far in the expression is, by [seconds, amount]; without it: held still
##   "tracks": {"Face": {"Mouth_A01": [[0, 0.7], [0.4, 0.3]]}}  a shape with keys of its own, by [seconds, weight];
##                                     each stretch between two keys follows the S curve. Instead of "shapes" for it
##   "length": 0.9                     seconds the clip lasts, for one with "tracks"

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const HELD_SECONDS := 0.5      # length of a still expression; the player holds the last pose after it
const S_CURVE := -1.7          # Godot's key easing that lands within 1% of x*x*(3-2x)


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	quit(_run())


func _fail(msg: String) -> int:
	printerr("face_shapes: ", msg)
	return 1


func _run() -> int:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			args[p[0]] = p[1]
	if not args.has("character"):
		return _fail("usage: --character=<id>")
	var cid := String(args["character"])
	var map: Variant = PoseLib.load_json(String(args.get("map", "res://pipeline/%s/face_shapes.json" % cid)))
	if not (map is Dictionary) or not map.has("meshes") or not map.has("expressions"):
		return _fail("no map, or it lacks \"meshes\" or \"expressions\"")
	var model := (load(String(args.get("model", "res://assets/characters/%s/%s_model.tscn" % [cid, cid]))) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	var body := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if body == null:
		return _fail("the model has no AnimationPlayer")
	var player_root := body.get_node(body.root_node)
	var shapes := {}               # mesh name -> its shape names
	var paths := {}                # mesh name -> path from the player's root
	for mesh_name in map["meshes"]:
		var mi := model.find_child(String(mesh_name), true, false) as MeshInstance3D
		if mi == null or mi.get_blend_shape_count() == 0:
			return _fail("mesh '%s' is missing or has no shapes" % mesh_name)
		shapes[mesh_name] = []
		for i in mi.get_blend_shape_count():
			shapes[mesh_name].append(String((mi.mesh as ArrayMesh).get_blend_shape_name(i)))
		paths[mesh_name] = String(player_root.get_path_to(mi))
	var params: Dictionary = map.get("params", {})
	for mesh_name in params:
		if shapes.has(mesh_name):
			shapes[mesh_name].append_array(params[mesh_name])
	var lib := AnimationLibrary.new()
	var problems: PackedStringArray = []
	for id in map["expressions"]:
		var spec: Dictionary = map["expressions"][id]
		var wanted: Dictionary = spec.get("shapes", {})
		var only: Array = spec.get("only", map["meshes"])
		for mesh_name in wanted:
			if not only.has(mesh_name) or not shapes.has(mesh_name):
				problems.append("%s: mesh '%s' is not one it may use" % [id, mesh_name])
				continue
			for shape in wanted[mesh_name]:
				if not shapes[mesh_name].has(shape):
					problems.append("%s: '%s' has no shape '%s'" % [id, mesh_name, shape])
		var times: Array = spec.get("times", [[0.0, 1.0]])
		var tracks: Dictionary = spec.get("tracks", {})   # {mesh: {shape: [[seconds, weight], ...]}}
		for mesh_name in tracks:
			for shape in tracks[mesh_name]:
				if not only.has(mesh_name) or not shapes.has(mesh_name) or not shapes[mesh_name].has(shape):
					problems.append("%s: '%s' has no shape '%s' it may use" % [id, mesh_name, shape])
		var anim := Animation.new()
		anim.length = float(spec.get("length", times[-1][0] if times.size() > 1 else HELD_SECONDS))
		for mesh_name in only:
			if not shapes.has(mesh_name):
				problems.append("%s: \"only\" names '%s', which is not in \"meshes\"" % [id, mesh_name])
				continue
			for shape in shapes[mesh_name]:
				var amount := float(wanted.get(mesh_name, {}).get(shape, 0.0))
				var is_param: bool = params.get(mesh_name, []).has(shape)
				var t := anim.add_track(Animation.TYPE_VALUE if is_param else Animation.TYPE_BLEND_SHAPE)
				anim.track_set_path(t, "%s:%s%s" % [paths[mesh_name], "instance_shader_parameters/" if is_param else "", shape])
				var own: Array = tracks.get(mesh_name, {}).get(shape, [])
				for key in own:
					anim.track_insert_key(t, float(key[0]), float(key[1]), S_CURVE)
				if not own.is_empty():
					continue
				for key in (times if amount != 0.0 else [[0.0, 0.0]]):
					anim.track_insert_key(t, float(key[0]), amount * float(key[1]))
		lib.add_animation(StringName(id), anim)
	if not problems.is_empty():
		return _fail("\n  ".join(problems))
	var out := String(args.get("out", "res://assets/characters/%s/%s_face.res" % [cid, cid]))
	var err := ResourceSaver.save(lib, out)
	if err != OK:
		return _fail("could not save %s (error %d)" % [out, err])
	print("FACE OK %s: %s" % [out, ", ".join(lib.get_animation_list())])
	return 0

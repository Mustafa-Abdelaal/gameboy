extends SceneTree
## Builds a face library from HAND-WRITTEN bone poses, for a face that moves by bones and has no face clips of
## its own (Gintoki). For face shapes use face_shapes.gd, for Star Rail clips face_import.gd.
## Run: tools/godot.sh headless --script res://tools/anim/face_bones.gd -- --character=<id>
##   [--map=res://pipeline/<id>/face_bones.json] [--out=res://assets/characters/<id>/<id>_face.res]
##
## The map file:
##   "model": the character scene
##   "shapes": ["<shape>"] (optional) stored shapes of the model, keyed at 0 so that speaking can open them
##   "groups": {"<name>": {"<bone>": {"move_mm": [x, y, z], "turn": [x, y, z]}}}   a piece of a face
##   "expressions": {"<id>": {"use": ["<group>", ...], "only": ["<bone beginning>", ...] (optional: key only these)}}
## Offsets are from the model's rest pose, on the MODEL's axes: x to his left, y up, z forward. "turn" is in
## degrees about those axes, around the bone's own point (the jaw opens with +x). The offsets of the groups an
## expression uses are added up. A bone name ending in "*" means both sides: "_L" as written, "_R" mirrored.
## Every expression keys every bone any group names (at rest when it does not move it), so nothing of the
## last expression stays behind.

const SKELETON_PATH := "%GeneralSkeleton"
const SECONDS := 0.5  # length of a held pose; the player holds the last key after it


func _initialize() -> void:
	_main.call_deferred()


func _fail(msg: String) -> void:
	printerr("face_bones: ", msg)
	quit(1)


func _vector(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


## The bones of a group with "*" written out: bone -> [metres, degrees].
func _spread(group: Dictionary) -> Dictionary:
	var out := {}
	for key: String in group:
		var move := _vector(group[key].get("move_mm", [0, 0, 0])) / 1000.0
		var turn := _vector(group[key].get("turn", [0, 0, 0]))
		if key.ends_with("*"):
			var base := key.trim_suffix("*")
			out[base + "_L"] = [move, turn]
			out[base + "_R"] = [move * Vector3(-1, 1, 1), turn * Vector3(1, -1, -1)]
		else:
			out[key] = [move, turn]
	return out


func _main() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			args[p[0]] = p[1]
	if not args.has("character"):
		return _fail("usage: --character=<id>")
	var cid := String(args["character"])
	var map: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(args.get("map", "res://pipeline/%s/face_bones.json" % cid))))
	if not (map is Dictionary) or not map.has("groups") or not map.has("expressions"):
		return _fail("no map, or it lacks \"groups\" or \"expressions\"")
	var model := (load(String(map["model"])) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var groups := {}
	var all := {}  # bone name -> its index
	for name: String in map["groups"]:
		groups[name] = _spread(map["groups"][name])
		for bone: String in groups[name]:
			all[bone] = skel.find_bone(bone)
			if all[bone] < 0:
				return _fail("group '%s': no bone '%s'" % [name, bone])
	var world := skel.global_transform.basis
	var shaped: Array = []  # [path, shape] of every stored shape the map names, on every mesh that has it
	for shape: String in map.get("shapes", []):
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if mesh.find_blend_shape_by_name(shape) >= 0:
				shaped.append([NodePath("%s/%s:%s" % [SKELETON_PATH, skel.get_path_to(mesh), shape]), shape])
		if not shaped.any(func(s: Array) -> bool: return s[1] == shape):
			return _fail("no mesh has the shape '%s'" % shape)
	var lib := AnimationLibrary.new()
	for id: String in map["expressions"]:
		var spec: Dictionary = map["expressions"][id]
		var sum := {}  # bone -> [metres, degrees]
		for name: String in spec.get("use", []):
			if not groups.has(name):
				return _fail("%s: no group '%s'" % [id, name])
			for bone: String in groups[name]:
				var had: Array = sum.get(bone, [Vector3.ZERO, Vector3.ZERO])
				sum[bone] = [had[0] + groups[name][bone][0], had[1] + groups[name][bone][1]]
		var only: Array = spec.get("only", [])
		var anim := Animation.new()
		anim.length = SECONDS
		for bone: String in all:
			if not only.is_empty() and not only.any(func(p: String) -> bool: return bone.begins_with(p)):
				continue
			var index: int = all[bone]
			var offset: Array = sum.get(bone, [Vector3.ZERO, Vector3.ZERO])
			var rest := skel.get_bone_rest(index)
			# the parent's frame at rest, as the model stands: model axes are turned into the bone's own
			var parent := (world * skel.get_bone_global_rest(skel.get_bone_parent(index)).basis).orthonormalized()
			var degrees: Vector3 = offset[1]
			var turn := Basis.from_euler(degrees * (PI / 180.0))
			var rotation := (parent.inverse() * turn * parent).get_rotation_quaternion() * rest.basis.get_rotation_quaternion()
			var position := rest.origin + (world * skel.get_bone_global_rest(skel.get_bone_parent(index)).basis).inverse() * (offset[0] as Vector3)
			# Godot multiplies position keys by the skeleton's motion_scale when it plays them (Kenshiro: 1.15). Without
			# this every keyed bone stands that much too far from its parent: lips pushed out, brows over the nose.
			position /= skel.motion_scale
			var path := NodePath("%s:%s" % [SKELETON_PATH, bone])
			var t := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(t, path)
			anim.rotation_track_insert_key(t, 0.0, rotation.normalized())
			t = anim.add_track(Animation.TYPE_POSITION_3D)
			anim.track_set_path(t, path)
			anim.position_track_insert_key(t, 0.0, position)
		if only.is_empty():
			for entry: Array in shaped:
				var t := anim.add_track(Animation.TYPE_BLEND_SHAPE)
				anim.track_set_path(t, entry[0])
				anim.blend_shape_track_insert_key(t, 0.0, 0.0)
		lib.add_animation(StringName(id), anim)
	var out := String(args.get("out", "res://assets/characters/%s/%s_face.res" % [cid, cid]))
	var err := ResourceSaver.save(lib, out)
	if err != OK:
		return _fail("could not save %s (error %d)" % [out, err])
	print("FACE OK %s: %d bones, %s" % [out, all.size(), ", ".join(lib.get_animation_list())])
	for clip_lib in ["anims", "imported", "stock"]:  # body clips that key a face bone too: the face writes after them
		var body := load("res://assets/characters/%s/%s_%s.res" % [cid, cid, clip_lib]) as AnimationLibrary
		if body == null:
			continue
		var hit := 0
		for clip in body.get_animation_list():
			var a := body.get_animation(clip)
			for t in a.get_track_count():
				if all.has(String(a.track_get_path(t).get_concatenated_subnames())):
					hit += 1
					break
		print("body clips of %s that key face bones: %d of %d" % [clip_lib, hit, body.get_animation_list().size()])
	quit()

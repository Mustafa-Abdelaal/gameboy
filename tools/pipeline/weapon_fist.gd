extends SceneTree
## Measures the fist of a hero's right hand in one pose of a clip, for tools/pipeline/weapon_setup.py (Welt's method).
## Run: tools/godot.sh headless --script res://tools/pipeline/weapon_fist.gd -- --model=res://x_model.tscn --lib=res://x_imported.res
##        [--clip=imported/Ani_StandBy] [--time=0.5] [--hand=RightHand] --fingers=RightIndexProximal,...
## Prints one line  WEAPON_FIST {json}  with, all in the hand bone's own space (the space the skin's weapon_offset uses):
##   center    the middle of the finger joints (where a held shaft passes)
##   across    unit direction from the little finger's first joint to the index finger's first joint (the fist's axis)
##   up_world  where the hand bone's x, y and z axes point in the skeleton's space (to choose which way the tip hangs)
## The fingers come from the first joint of each name in --fingers, then the two joints after it (Intermediate, Distal).

func _initialize() -> void:
	_run.call_deferred()


func _args() -> Dictionary:
	var r := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var p := a.substr(2).split("=", true, 1)
			r[p[0]] = p[1] if p.size() > 1 else "true"
	return r


func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skeleton(c)
		if s != null:
			return s
	return null


func _run() -> void:
	var args := _args()
	var scene := load(String(args.get("model", ""))) as PackedScene
	if scene == null:
		printerr("weapon_fist: need --model=res://...tscn")
		quit(2)
		return
	var model: Node3D = scene.instantiate()
	root.add_child(model)
	var skeleton := _find_skeleton(model)
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null:
		player = AnimationPlayer.new()
		model.add_child(player)
		player.root_node = player.get_path_to(model)
	var clip := String(args.get("clip", "imported/Ani_StandBy"))
	if args.has("lib"):
		var lib := load(String(args["lib"])) as AnimationLibrary
		var lib_name := clip.get_slice("/", 0) if "/" in clip else ""
		if not player.has_animation_library(lib_name):
			player.add_animation_library(lib_name, lib)
	if skeleton == null or not player.has_animation(clip):
		printerr("weapon_fist: no skeleton or no clip %s" % clip)
		quit(2)
		return
	player.play(clip)
	player.seek(float(args.get("time", "0.5")), true)
	skeleton.force_update_all_bone_transforms()
	var hand := skeleton.find_bone(String(args.get("hand", "RightHand")))
	if hand < 0:
		printerr("weapon_fist: no hand bone")
		quit(2)
		return
	var inv := skeleton.get_bone_global_pose(hand).affine_inverse()
	var points: Array[Vector3] = []
	var firsts: Array[Vector3] = []
	var names := String(args.get("fingers", "")).split(",", false)
	for nm in names:
		var b := skeleton.find_bone(nm)
		if b < 0:
			printerr("weapon_fist: no bone %s" % nm)
			quit(2)
			return
		firsts.append(inv * skeleton.get_bone_global_pose(b).origin)
		# the first joint, and the joints below it (children, then their children)
		var chain: Array[int] = [b]
		for i in 2:
			var kids := skeleton.get_bone_children(chain[-1])
			if kids.is_empty():
				break
			chain.append(kids[0])
		for c in chain:
			points.append(inv * skeleton.get_bone_global_pose(c).origin)
	var center := Vector3.ZERO
	for p in points:
		center += p
	center /= maxf(1.0, points.size())
	# names[0] is the index finger, names[-1] the little finger (the order in hsr_guess_limits.tres)
	var across := (firsts[0] - firsts[-1]).normalized() if firsts.size() >= 2 else Vector3.RIGHT
	var basis := skeleton.get_bone_global_pose(hand).basis
	var out := {"center": [center.x, center.y, center.z], "across": [across.x, across.y, across.z],
		"hand_axes_in_skeleton": [[basis.x.x, basis.x.y, basis.x.z], [basis.y.x, basis.y.y, basis.y.z], [basis.z.x, basis.z.y, basis.z.z]],
		"fingers_found": names.size(), "clip": clip}
	print("WEAPON_FIST " + JSON.stringify(out))
	quit(0)

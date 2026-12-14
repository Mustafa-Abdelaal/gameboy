# Scratch test: build one scene from a Mesh2Motion creature model.glb plus
# its per-clip animation .glb files, then check each clip moves the skeleton.
# Usage: godot --headless --path <proj> -s merge_creature_clips.gd -- <model.glb> <anim_dir> <out.tscn>
extends SceneTree

func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls): return n
	for c in n.get_children():
		var r := _find(c, cls)
		if r: return r
	return null

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var model: Node3D = (load(a[0]) as PackedScene).instantiate()
	var skel: Skeleton3D = _find(model, "Skeleton3D")
	var ap: AnimationPlayer = _find(model, "AnimationPlayer")
	if ap == null:
		ap = AnimationPlayer.new(); ap.name = "AnimationPlayer"; model.add_child(ap); ap.owner = model
	var lib := AnimationLibrary.new()
	var skel_path := String(model.get_path_to(skel))
	for f in DirAccess.get_files_at(a[1]):
		if not f.ends_with(".glb"): continue
		var s: Node = (load(a[1].path_join(f)) as PackedScene).instantiate()
		var sap: AnimationPlayer = _find(s, "AnimationPlayer")
		var ss: Skeleton3D = _find(s, "Skeleton3D")
		var src_path := String(s.get_path_to(ss))
		for n in sap.get_animation_list():
			var anim: Animation = sap.get_animation(n).duplicate(true)
			var missing := 0
			for t in anim.get_track_count():
				var p := String(anim.track_get_path(t))
				var bone := p.get_slice(":", 1)
				anim.track_set_path(t, NodePath(skel_path + ":" + bone))
				if skel.find_bone(bone) < 0: missing += 1
			lib.add_animation(n, anim)
			print("clip %s len=%.2fs tracks=%d unmatched_bones=%d (src %s)" % [n, anim.length, anim.get_track_count(), missing, src_path])
		s.free()
	ap.add_animation_library("", lib)
	# Check each clip moves bones: compare pose at t=0 vs mid.
	ap.root_node = ap.get_path_to(model)
	for n in ap.get_animation_list():
		ap.play(n); ap.seek(0.0, true); var p0 := []
		for b in skel.get_bone_count(): p0.append(skel.get_bone_pose_rotation(b))
		ap.seek(ap.get_animation(n).length * 0.5, true)
		var moved := 0
		for b in skel.get_bone_count():
			if not skel.get_bone_pose_rotation(b).is_equal_approx(p0[b]): moved += 1
		print("  %s: %d of %d bones move by mid-clip" % [n, moved, skel.get_bone_count()])
	var ps := PackedScene.new(); _own(model, model); ps.pack(model)
	print("save ", ResourceSaver.save(ps, a[2]))
	quit()

func _own(n: Node, root: Node) -> void:
	for c in n.get_children():
		if c.owner == null: c.owner = root
		_own(c, root)

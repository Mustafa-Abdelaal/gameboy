extends SceneTree
## Prints what a hero's hair and cloth chains and body shapes look like inside the imported model (bone spaces, metres).
## Start: tools/heavy.sh tools/godot.sh headless --script res://pipeline/madara/cloth/measure.gd -- --skin=madara_default --bones=<regex>


func _initialize() -> void:
	var args := {"skin": "madara_default", "bones": "Armer|back_wear|cape|hair_"}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0).trim_prefix("--")] = a.substr(a.find("=") + 1)
	var skin := load("res://content/skins/%s.tres" % args["skin"]) as SkinData
	var model: Node3D = skin.model_scene.instantiate()
	root.add_child(model)
	var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	print("skeleton in model: ", _to_model(sk, model), " scale ", _to_model(sk, model).basis.get_scale())
	var verts := {}  # bone -> its own vertices in its own space
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if m.skin == null or not m.visible:
			continue
		for s in m.mesh.get_surface_count():
			var arrays := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / v.size()
			for i in v.size():
				var best := 0
				for k in per:
					if weights[i * per + k] > weights[i * per + best]:
						best = k
				var bind := bones[i * per + best]
				var bone := m.skin.get_bind_bone(bind)
				if bone < 0:
					bone = sk.find_bone(m.skin.get_bind_name(bind))
				if not verts.has(bone):
					verts[bone] = PackedVector3Array()
				verts[bone].append(m.skin.get_bind_pose(bind) * v[i])
	var want := RegEx.create_from_string(args["bones"])
	for b in sk.get_bone_count():
		if want.search(sk.get_bone_name(b)) == null:
			continue
		var mine: PackedVector3Array = verts.get(b, PackedVector3Array())
		var centre := Vector3.ZERO
		var box := AABB(mine[0] if mine.size() > 0 else Vector3.ZERO, Vector3.ZERO)
		for p in mine:
			centre += p / mine.size()
			box = box.expand(p)
		var g := sk.get_bone_global_rest(b)
		print("%s < %s  at %.2v  long %.3f  verts %d  middle %.3v  box %.2v .. %.2v  hangs %.2v" % [sk.get_bone_name(b),
			sk.get_bone_name(sk.get_bone_parent(b)), g.origin, sk.get_bone_rest(b).origin.length(), mine.size(), centre,
			box.position, box.end, (g.basis * centre).normalized()])
	print("--- body shapes: distance of the mesh from the shape's axis")
	if skin.skirt_physics != null:
		for c in skin.skirt_physics.colliders:
			var b := sk.find_bone(c["bone"])
			var mine: PackedVector3Array = verts.get(b, PackedVector3Array())
			var turn := Quaternion.from_euler(c.get("rotation", Vector3.ZERO) * PI / 180.0)
			var half: Vector3 = turn * Vector3.UP * (c["height"] / 2.0 - c["radius"])
			var far: Array[float] = []
			for p in mine:
				far.append(p.distance_to(Geometry3D.get_closest_point_to_segment(p, c["offset"] - half, c["offset"] + half)))
			far.sort()
			var g := sk.get_bone_global_rest(b)
			var seg := "%.2v .. %.2v" % [g * (c["offset"] - half), g * (c["offset"] + half)]
			var box := AABB(mine[0], Vector3.ZERO) if mine.size() > 0 else AABB()
			for p in mine:
				box = box.expand(p)
			print("%s r %.3f  mesh %s  world %s  box %.2v .. %.2v" % [c["bone"], c["radius"],
				[far[far.size() / 10], far[far.size() / 2], far[far.size() * 9 / 10]] if far.size() > 9 else [], seg, box.position, box.end])
	quit()


func _to_model(node: Node3D, model: Node3D) -> Transform3D:
	return model.global_transform.affine_inverse() * node.global_transform

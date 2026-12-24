class_name FaceSticker
## Copies the skin triangles around a spot into a thin second mesh with its own 0..1 picture coordinates (UV2). It keeps bones,
## weights and blend shapes, so the picture bends with the face. `centre` and `half` are metres in the mesh's rest space.
static func make(face: MeshInstance3D, surface: int, centre: Vector3, half: Vector2, material: Material, lift := 0.0006, min_z := 0.2) -> MeshInstance3D:
	var src := face.mesh as ArrayMesh
	var a := src.surface_get_arrays(surface)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var lo := Vector3.INF; var hi := -Vector3.INF; var front := true
		for k in 3: lo = lo.min(v[idx[t + k]]); hi = hi.max(v[idx[t + k]]); front = front and n[idx[t + k]].z > min_z
		if front and hi.x > centre.x - half.x and lo.x < centre.x + half.x and hi.y > centre.y - half.y and lo.y < centre.y + half.y and hi.z > centre.z - 0.03:
			keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
	var uv := PackedVector2Array(); uv.resize(v.size())
	var shapes := src.surface_get_blend_shape_arrays(surface)
	for i in v.size():
		uv[i] = Vector2(v[i].x - centre.x, centre.y - v[i].y) / (half * 2.0) + Vector2(0.5, 0.5)
		for s in shapes: s[Mesh.ARRAY_VERTEX][i] += n[i] * lift
		v[i] += n[i] * lift
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV2] = uv; a[Mesh.ARRAY_INDEX] = keep
	var m := ArrayMesh.new()
	for b in src.get_blend_shape_count(): m.add_blend_shape(src.get_blend_shape_name(b))
	m.blend_shape_mode = src.blend_shape_mode
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, shapes, {}, src.surface_get_format(surface) & ~((1 << Mesh.ARRAY_MAX) - 1))
	var o := MeshInstance3D.new(); o.name = "Sticker"; o.mesh = m; o.material_override = material; o.skin = face.skin
	face.add_sibling(o); o.skeleton = face.skeleton; o.transform = face.transform
	return o

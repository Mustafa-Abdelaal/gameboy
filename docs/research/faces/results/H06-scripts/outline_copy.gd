class_name OutlineCopy
## Replacement for ToonLook.smoothed_mesh(): same smoothed normals in TANGENT, but the blend shapes stay. Tested in Godot 4.8-stable.
const WELD := 0.0001
static func keep_shapes(source: Mesh) -> ArrayMesh:
	var copy := ArrayMesh.new()
	if source is ArrayMesh:
		for b in source.get_blend_shape_count(): copy.add_blend_shape(source.get_blend_shape_name(b))
		copy.blend_shape_mode = source.blend_shape_mode
	for si in source.get_surface_count():
		var arrays := source.surface_get_arrays(si)
		var shapes := source.surface_get_blend_shape_arrays(si)
		var keys := weld(arrays[Mesh.ARRAY_VERTEX])
		arrays[Mesh.ARRAY_TANGENT] = smooth(arrays[Mesh.ARRAY_NORMAL], keys)
		for sh in shapes: sh[Mesh.ARRAY_TANGENT] = smooth(sh[Mesh.ARRAY_NORMAL], keys)
		var flags: int = source.surface_get_format(si) & ~((1 << Mesh.ARRAY_MAX) - 1)
		copy.add_surface_from_arrays(source.surface_get_primitive_type(si), arrays, shapes, {}, flags)
		copy.surface_set_material(si, source.surface_get_material(si))
	return copy
static func weld(v: PackedVector3Array) -> PackedInt32Array:
	var ids := {}; var k := PackedInt32Array()
	for p in v:
		var q := Vector3i((p / WELD).round())
		if not ids.has(q): ids[q] = ids.size()
		k.append(ids[q])
	return k
static func smooth(n: PackedVector3Array, k: PackedInt32Array) -> PackedFloat32Array:
	var s := {}; var o := PackedFloat32Array()
	for i in n.size(): s[k[i]] = s.get(k[i], Vector3.ZERO) + n[i]
	for i in n.size():
		var a: Vector3 = s[k[i]].normalized()
		if a == Vector3.ZERO: a = n[i]
		o.append_array([a.x, a.y, a.z, 1.0])
	return o

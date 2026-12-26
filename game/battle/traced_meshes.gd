class_name TracedMeshes
extends RefCounted
## Builds the two meshes a traced weapon needs besides itself (TracedWeapons): its outline as strips of light, and its shards.

const SAME_SPOT := 0.0002  # corners closer than this (metres) are one corner, though the picture is cut there  # tune-ok
const MOST_CUTS := 5  # how often one triangle may be halved  # tune-ok


## The lines along the open borders of `mesh` and along the folds sharper than `fold_degrees`. Null when it has none.
static func lines(mesh: Mesh, fold_degrees: float) -> ArrayMesh:
	var faces := mesh.get_faces()
	var normals := {}  # the edge (two corners, in order) -> the normals of its triangles
	var ends := {}
	for i in range(0, faces.size(), 3):  # tune-ok
		var normal := (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i]).normalized()  # tune-ok
		if normal.is_zero_approx():
			continue
		for k in 3:  # tune-ok
			var a := faces[i + k]
			var b := faces[i + (k + 1) % 3]  # tune-ok
			var ka := Vector3i((a / SAME_SPOT).round())
			var kb := Vector3i((b / SAME_SPOT).round())
			var key := [ka, kb] if ka < kb else [kb, ka]
			normals.get_or_add(key, []).append(normal)
			ends[key] = [a, b]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var found := false
	for key: Array in normals:
		var sides: Array = normals[key]
		if sides.size() == 2 and rad_to_deg(sides[0].angle_to(sides[1])) < fold_degrees:  # tune-ok
			continue
		found = true
		var a: Vector3 = ends[key][0]
		var b: Vector3 = ends[key][1]
		for corner: Array in [[a, b, 1.0], [a, b, -1.0], [b, a, 1.0], [b, a, 1.0], [a, b, -1.0], [b, a, -1.0]]:
			var from: Vector3 = corner[0]
			var to: Vector3 = corner[1]
			tool.set_normal(Vector3.RIGHT if from == a else Vector3.LEFT)
			tool.set_custom(0, Color(to.x, to.y, to.z, corner[2]))  # tune-ok
			tool.add_vertex(from)
	return tool.commit() if found else null


## `mesh` cut into loose triangles no longer than `most` metres, each with its middle and its dice in CUSTOM0.
static func shards(mesh: Mesh, most: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var dice := RandomNumberGenerator.new()
	dice.seed = 1  # the same weapon always breaks the same way  # tune-ok
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		if uvs.is_empty():
			uvs.resize(points.size())
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		for i in range(0, order.size(), 3):  # tune-ok
			_cut(tool, [points[order[i]], points[order[i + 1]], points[order[i + 2]]], [uvs[order[i]], uvs[order[i + 1]], uvs[order[i + 2]]], most, MOST_CUTS, dice)  # tune-ok
	return tool.commit()


## Halves the longest side until the triangle is small enough.
static func _cut(tool: SurfaceTool, p: Array, uv: Array, most: float, cuts: int, dice: RandomNumberGenerator) -> void:
	var longest := 0
	for k in 3:  # tune-ok
		if p[k].distance_to(p[(k + 1) % 3]) > p[longest].distance_to(p[(longest + 1) % 3]):  # tune-ok
			longest = k
	var next := (longest + 1) % 3  # tune-ok
	var last := (longest + 2) % 3  # tune-ok
	if cuts > 0 and p[longest].distance_to(p[next]) > most:
		var middle: Vector3 = p[longest].lerp(p[next], 0.5)  # tune-ok
		var middle_uv: Vector2 = uv[longest].lerp(uv[next], 0.5)  # tune-ok
		_cut(tool, [p[longest], middle, p[last]], [uv[longest], middle_uv, uv[last]], most, cuts - 1, dice)
		_cut(tool, [middle, p[next], p[last]], [middle_uv, uv[next], uv[last]], most, cuts - 1, dice)
		return
	var centre: Vector3 = (p[0] + p[1] + p[2]) / 3.0  # tune-ok
	var own := Color(centre.x, centre.y, centre.z, dice.randf())
	for k in 3:  # tune-ok
		tool.set_custom(0, own)
		tool.set_uv(uv[k])
		tool.add_vertex(p[k])

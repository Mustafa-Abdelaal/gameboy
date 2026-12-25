extends SceneTree
## Turns the Star Rail crystal shapes in assets/effects/mydei/hsr/ into the meshes the crystal shaders
## (game/battle/gravity_fx_shard.gdshaderinc) read, saved in assets/effects/mydei/crystals/.
## Run after an import: tools/godot.sh headless --script res://tools/hsr/bake_crystal_meshes.gd
##
## Every corner carries: NORMAL the flat facet, COLOR the smooth normal (0.5 = none), UV the facet
## painting, UV2 (height along its own shard 0 to 1, a random number per facet), CUSTOM0 (its shard's
## base, and 0 to 1 how late that shard grows), CUSTOM1 metres to each edge of the triangle, where an
## edge inside a flat facet counts as far away.

const FROM := "res://assets/effects/mydei/hsr/"
const TO := "res://assets/effects/mydei/crystals/"
const FAR := 100.0  # metres: no edge here  # tune-ok
## Two triangles closer than this (cosine of the angle) are one facet.
const FLAT := 0.985  # tune-ok

## out name: {file, z_up (the export lies on its back), unit (scale to one metre tall, base on the
## floor), root (where the growth starts)}.
const JOBS := {
	"throne_fan": {"file": "skill03_throne.fbx", "root": Vector3(0.0, -1.2, -0.8)},
	"throne_steps": {"file": "skill03_throne02.fbx", "root": Vector3(0.0, -4.0, 0.0)},
	"shard_blade": {"file": "crystal_yd_288_429.fbx", "unit": true},
	"shard_long": {"file": "crystal_yd_288_501.fbx", "unit": true, "z_up": true},
	"shard_cluster": {"file": "crystal_yd_288_355.fbx", "unit": true},
	"shard_low": {"file": "crystal_yd_288_466.fbx", "unit": true},
}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TO))
	for out: String in JOBS:
		var job: Dictionary = JOBS[out]
		var points := PackedVector3Array()
		var uvs := PackedVector2Array()
		var scene: Node3D = (load(FROM + job.file) as PackedScene).instantiate()
		_collect(scene, Transform3D.IDENTITY, points, uvs)
		scene.free()
		if job.get("z_up", false):
			for i in points.size():
				points[i] = Vector3(points[i].x, points[i].z, -points[i].y)
		if job.get("unit", false):
			var box := AABB(points[0], Vector3.ZERO)
			for p in points:
				box = box.expand(p)
			var centre := box.get_center()
			for i in points.size():
				points[i] = (points[i] - Vector3(centre.x, box.position.y, centre.z)) / box.size.y
		_save(out, points, uvs, job.get("root", Vector3.ZERO))
	var gem := _gem()
	_save("gem", gem[0], gem[1], Vector3(0.0, -0.5, 0.0))  # tune-ok
	quit()


func _collect(node: Node, at: Transform3D, points: PackedVector3Array, uvs: PackedVector2Array) -> void:
	var here := at * (node as Node3D).transform if node is Node3D else at
	if node is MeshInstance3D:
		var mesh: Mesh = node.mesh
		for s in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			for i: int in arrays[Mesh.ARRAY_INDEX]:
				points.append(here * v[i])
				uvs.append(uv[i])
	for child in node.get_children():
		_collect(child, here, points, uvs)


## Our own cut stone for his hand, one metre tall: a slim five-sided splinter, sharp at both ends, its
## waist a little uneven so every side catches the light differently.
func _gem() -> Array:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var waist: Array[Vector3] = [Vector3(0.0, 0.06, 0.13), Vector3(0.135, -0.03, 0.03), Vector3(0.075, 0.03, -0.11), Vector3(-0.085, -0.02, -0.1), Vector3(-0.125, 0.04, 0.045)]  # tune-ok
	for i in waist.size():
		var a := waist[i]
		var b := waist[(i + 1) % waist.size()]
		for tri: Array in [[a, Vector3(0.0, 0.5, 0.0), b], [b, Vector3(0.0, -0.5, 0.0), a]]:  # tune-ok
			for p: Vector3 in tri:
				points.append(p)
				uvs.append(Vector2(i * 0.2 + p.x * 0.4, p.y * 0.5 + 0.5))  # tune-ok
	return [points, uvs]


func _save(out: String, points: PackedVector3Array, uvs: PackedVector2Array, root_at: Vector3) -> void:
	var ids := PackedInt32Array()
	var known := {}
	for p in points:
		var key := Vector3i((p * 500.0).round())  # 2 mm  # tune-ok
		if not known.has(key):
			known[key] = known.size()
		ids.append(known[key])
	var parent := PackedInt32Array(range(known.size()))
	var normals := PackedVector3Array()
	var smooth := PackedVector3Array()
	smooth.resize(known.size())
	var edges := {}  # Vector2i of two corner ids -> the facets' normals
	for t in range(0, points.size(), 3):
		var cross := (points[t + 2] - points[t]).cross(points[t + 1] - points[t])
		normals.append(cross.normalized())
		for k in 3:
			var a := ids[t + k]
			var b := ids[t + (k + 1) % 3]
			smooth[a] += cross
			edges.get_or_add(Vector2i(mini(a, b), maxi(a, b)), []).append(cross.normalized())
			var ra := _find(parent, a)
			var rb := _find(parent, b)
			if ra != rb:
				parent[ra] = rb

	# Each connected piece is one shard: it starts at its corner nearest to the root and ends farthest from there.
	var base := {}
	var tip := {}
	for i in points.size():
		var g := _find(parent, ids[i])
		if not base.has(g) or points[i].distance_to(root_at) < base[g].distance_to(root_at):
			base[g] = points[i]
	var reach := 0.001  # tune-ok
	for i in points.size():
		var g := _find(parent, ids[i])
		if not tip.has(g) or points[i].distance_to(base[g]) > tip[g].distance_to(base[g]):
			tip[g] = points[i]
	for g: int in base:
		reach = maxf(reach, base[g].distance_to(root_at))

	var rng := RandomNumberGenerator.new()
	rng.seed = 7  # tune-ok
	var facet_random := {}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for t in range(0, points.size(), 3):
		var normal := normals[t / 3]
		if normal == Vector3.ZERO:
			continue
		var g := _find(parent, ids[t])
		var axis: Vector3 = tip[g] - base[g]
		var custom := Color(base[g].x, base[g].y, base[g].z, base[g].distance_to(root_at) / reach if base.size() > 1 else 0.0)
		# One random number for the whole flat facet, not per triangle.
		var facet := Vector4i(Vector3i((normal * 20.0).round()).x, Vector3i((normal * 20.0).round()).y, Vector3i((normal * 20.0).round()).z, g)  # tune-ok
		if not facet_random.has(facet):
			facet_random[facet] = rng.randf()
		var area := (points[t + 1] - points[t]).cross(points[t + 2] - points[t]).length()
		for k in 3:
			var far := [FAR, FAR, FAR]
			for e in 3:  # edge e lies opposite corner e
				var a := ids[t + (e + 1) % 3]
				var b := ids[t + (e + 2) % 3]
				var sides: Array = edges[Vector2i(mini(a, b), maxi(a, b))]
				var flat := sides.size() >= 2 and absf((sides[0] as Vector3).dot(sides[1])) > FLAT
				if not flat:
					far[e] = area / points[t + (e + 1) % 3].distance_to(points[t + (e + 2) % 3]) if e == k else 0.0
			var p := points[t + k]
			var soft := smooth[ids[t + k]].normalized() * 0.5 + Vector3.ONE * 0.5  # tune-ok
			st.set_normal(normal)
			st.set_color(Color(soft.x, soft.y, soft.z))
			st.set_uv(uvs[t + k])
			st.set_uv2(Vector2(clampf((p - base[g]).dot(axis) / maxf(axis.length_squared(), 0.000001), 0.0, 1.0), facet_random[facet]))  # tune-ok
			st.set_custom(0, custom)
			st.set_custom(1, Color(far[0], far[1], far[2]))
			st.add_vertex(p)
	st.generate_tangents()
	var mesh := st.commit()
	var error := ResourceSaver.save(mesh, TO + out + ".res", ResourceSaver.FLAG_COMPRESS)
	print("%s: %d triangles, %d shards, %s, saved %s" % [out, points.size() / 3, base.size(), mesh.get_aabb(), error_string(error)])


func _find(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		i = parent[i]
	return i

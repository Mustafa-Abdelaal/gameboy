extends SceneTree
## Builds two meshes of the storybook arena and saves them in assets/props/storybook/: the giant seal (a thick cake of
## sealing wax, 1 m in radius; its stamped star is drawn by storybook_wax.gdshader) and the dust that shoots out from
## under it (cards that storybook_dust.gdshader turns to the camera).
## Run after a change of shape: tools/godot.sh headless -s res://tools/fx/make_storybook_seal.gd

const OUT := "res://assets/props/storybook"
const ROUND := 160
## Half a cut through the cake: distance from the middle, half the thickness there. The rim is a poured, round bulge.
const CUT := [[0.0, 0.066], [0.3, 0.066], [0.6, 0.066], [0.79, 0.066], [0.815, 0.076], [0.84, 0.1], [0.87, 0.122], [0.905, 0.13],
		[0.94, 0.122], [0.97, 0.098], [0.99, 0.06], [1.0, 0.0]]
const PUFFS := 150


func _initialize() -> void:
	_seal()
	_dust()
	print("make_storybook_seal: RESULT ok")
	quit()


## Wax runs out unevenly under a stamp: wide soft bulges, only on the rim.
func _spill(angle: float, out: float) -> float:
	var bulge := 0.03 * sin(angle * 5.0 + 0.9) + 0.022 * sin(angle * 3.0 - 1.1) + 0.014 * sin(angle * 11.0 + 2.0)
	return 1.0 + bulge * smoothstep(0.8, 1.0, out)


func _seal() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = CUT.map(func(c: Array) -> Vector2: return Vector2(c[0], c[1]))
	for i in range(CUT.size() - 2, -1, -1):
		rings.append(Vector2(CUT[i][0], -CUT[i][1]))
	for r: Vector2 in rings:
		for k in ROUND + 1:
			var a := TAU * k / ROUND
			tool.set_smooth_group(0)
			tool.add_vertex(Vector3(cos(a) * r.x * _spill(a, r.x), r.y, sin(a) * r.x * _spill(a, r.x)))
	for i in rings.size() - 1:
		for k in ROUND:
			var p := i * (ROUND + 1) + k
			for q: int in [p, p + ROUND + 1, p + 1, p + 1, p + ROUND + 1, p + ROUND + 2]:
				tool.add_index(q)
	tool.generate_normals()
	_store(tool.commit(), "storybook_seal")


## One card a puff. CUSTOM0 = the way it goes (turns), when it starts, its size and a number of its own, all 0 to 1.
func _dust() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var points := PackedVector3Array()
	var starts := PackedFloat32Array()
	for i in PUFFS:
		var jet := float(i % 25) / 25.0 + rng.randf_range(-0.012, 0.012)  # they come in 25 bundles, so jets, not a ring
		var start := [jet, floorf(i / 25.0) / 6.0 + rng.randf() * 0.1, rng.randf(), rng.randf()]
		for p: Vector3 in [Vector3(-1, -1, 0), Vector3(1, 1, 0), Vector3(1, -1, 0), Vector3(-1, -1, 0), Vector3(-1, 1, 0), Vector3(1, 1, 0)]:
			points.append(p)
			starts.append_array(start)
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_CUSTOM0] = starts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 25, 60))
	_store(mesh, "storybook_dust")


func _store(mesh: ArrayMesh, mesh_name: String) -> void:
	var error := ResourceSaver.save(mesh, "%s/%s.res" % [OUT, mesh_name], ResourceSaver.FLAG_COMPRESS)
	print("%s: %s" % [mesh_name, error_string(error)])

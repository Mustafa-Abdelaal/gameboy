extends SceneTree
## Opens the eyes of a Genshin NPC model. Its face mesh has a closed-eyelid skin patch in front of the
## real eye white and pupils. This writes a copy of the face picture that is see-through (alpha 0)
## wherever that patch lies over the eye white, so an alpha-scissor material shows the eyes behind.
## The patch and the white are picked by the UV rectangles in pipeline/<id>/manifest.json "eye_holes".
## The eye white reaches past the lids, so "opening" (optional) gives the outline of the open eye: points
## [x, y] in the model's own space for the eye on the +x side, mirrored for the other. Only that is cut.
##   tools/godot.sh headless --script res://tools/pipeline/genshin_eyes.gd -- --id=alice

const SUB := 4  # samples per texel side, for a smooth edge


func _initialize() -> void:
	var id := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--id="):
			id = a.substr(5)
	var man: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://pipeline/%s/manifest.json" % id))
	if man == null or not man.has("eye_holes"):
		_fail("pipeline/%s/manifest.json has no eye_holes" % id)
		return
	var cfg: Dictionary = man["eye_holes"]
	var dir := "res://assets/characters/%s/" % id
	var model: Node = (load(dir + id + ".glb") as PackedScene).instantiate()
	var mi := model.find_child(cfg["mesh"], true, false) as MeshInstance3D
	var img := Image.load_from_file(ProjectSettings.globalize_path(dir + cfg["source"]))
	if mi == null or img == null:
		_fail("mesh %s or picture %s not found" % [cfg["mesh"], cfg["source"]])
		return
	img.convert(Image.FORMAT_RGBA8)
	var arr := mi.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]

	# Connected pieces of the mesh (shared vertex indices) and each piece's UV bounds.
	var parent := range(pos.size())
	for t in range(0, idx.size(), 3):
		parent[_root(parent, idx[t + 1])] = _root(parent, idx[t])
		parent[_root(parent, idx[t + 2])] = _root(parent, idx[t])
	var bounds := {}
	for v in pos.size():
		var r := _root(parent, v)
		bounds[r] = (bounds[r] as Rect2).expand(uv[v]) if bounds.has(r) else Rect2(uv[v], Vector2.ZERO)

	var lids: Array[PackedInt32Array] = []
	var whites: Array[PackedVector2Array] = []
	for t in range(0, idx.size(), 3):
		var box: Rect2 = bounds[_root(parent, idx[t])]
		if cfg.has("opening"):  # the patch may be part of the whole-face piece: pick it triangle by triangle
			box = Rect2(uv[idx[t]], Vector2.ZERO).expand(uv[idx[t + 1]]).expand(uv[idx[t + 2]])
		if _in_any(box, cfg["lid_uv"]):
			lids.append(PackedInt32Array([idx[t], idx[t + 1], idx[t + 2]]))
		elif _in_any(box, cfg["white_uv"]):
			whites.append(PackedVector2Array([_xy(pos[idx[t]]), _xy(pos[idx[t + 1]]), _xy(pos[idx[t + 2]])]))
	if lids.is_empty() or whites.is_empty():
		_fail("found %d eyelid and %d eye white triangles: check the UV rectangles" % [lids.size(), whites.size()])
		return

	var opening := PackedVector2Array()
	for point: Array in cfg.get("opening", []):
		opening.append(Vector2(point[0], point[1]))

	var size := Vector2(img.get_size())
	var hit := {}  # texel -> {sample number: true}
	for tri in lids:
		var a := uv[tri[0]] * size
		var b := uv[tri[1]] * size
		var c := uv[tri[2]] * size
		var box := Rect2(a, Vector2.ZERO).expand(b).expand(c)
		for y in range(int(box.position.y), int(box.end.y) + 1):
			for x in range(int(box.position.x), int(box.end.x) + 1):
				for s in SUB * SUB:
					var p := Vector2(x, y) + (Vector2(s % SUB, s / SUB) + Vector2(0.5, 0.5)) / SUB
					var w := _bary(p, a, b, c)
					if w.x < -0.001 or w.y < -0.001 or w.z < -0.001:
						continue
					var at := _xy(pos[tri[0]]) * w.x + _xy(pos[tri[1]]) * w.y + _xy(pos[tri[2]]) * w.z
					if not opening.is_empty():
						if Geometry2D.is_point_in_polygon(Vector2(absf(at.x), at.y), opening):
							if not hit.has(Vector2i(x, y)):
								hit[Vector2i(x, y)] = {}
							hit[Vector2i(x, y)][s] = true
						continue
					for white in whites:
						if Geometry2D.point_is_inside_triangle(at, white[0], white[1], white[2]):
							var key := Vector2i(x, y)
							if not hit.has(key):
								hit[key] = {}
							hit[key][s] = true
							break
	for key: Vector2i in hit:
		var col := img.get_pixelv(key)
		col.a = 1.0 - float((hit[key] as Dictionary).size()) / (SUB * SUB)
		img.set_pixelv(key, col)
	var out := ProjectSettings.globalize_path(dir + cfg["out"])
	img.save_png(out)
	print("eye holes: %d eyelid and %d eye white triangles, %d texels cut, wrote %s" % [lids.size(), whites.size(), hit.size(), out])
	quit()


func _fail(msg: String) -> void:
	printerr("genshin_eyes: " + msg)
	quit(1)


func _root(parent: Array, v: int) -> int:
	while parent[v] != v:
		parent[v] = parent[parent[v]]
		v = parent[v]
	return v


func _in_any(box: Rect2, rects: Array) -> bool:
	for r: Array in rects:
		if box.position.x >= r[0] and box.position.y >= r[1] and box.end.x <= r[2] and box.end.y <= r[3]:
			return true
	return false


func _xy(v: Vector3) -> Vector2:
	return Vector2(v.x, v.y)


func _bary(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> Vector3:
	var d := (b - a).cross(c - a)
	if absf(d) < 0.000001:
		return Vector3(-1, -1, -1)
	var v := (p - a).cross(c - a) / d
	var w := (b - a).cross(p - a) / d
	return Vector3(1.0 - v - w, v, w)

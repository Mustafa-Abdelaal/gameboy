extends SceneTree
## Turns the weapons built into a character model into props, from pipeline/<id>/weapons.json.
## Use tools/anim/weapons.sh <id> (it also puts the nodes into the model scene). This script:
## writes one mesh per weapon part (assets/characters/<id>/weapons/), writes the scene nodes to
## pipeline/<id>/weapons_nodes.json, and gives every clip in the character's libraries the default
## prop tracks it lacks. Safe to run again.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const WeaponTracks := preload("res://tools/anim/weapon_tracks.gd")

var skel: Skeleton3D
var model: Node3D


func _initialize() -> void:
	var cid := OS.get_cmdline_user_args()[0]
	var dir := "res://assets/characters/%s/" % cid
	var cfg := WeaponTracks.config_for(dir + "x")
	if cfg.is_empty():
		printerr("weapons: no pipeline/%s/weapons.json" % cid)
		quit(1)
		return
	model = (load(dir + cid + ".glb") as PackedScene).instantiate()
	skel = PoseLib.find_skeleton(model)
	var skel_path := "Wrap/Rig/" + String(model.get_path_to(skel))
	DirAccess.make_dir_recursive_absolute(dir + "weapons")
	var ext: PackedStringArray = []
	var nodes: PackedStringArray = []
	for mesh_name in cfg["hide"]:
		nodes.append("[node name=\"%s\" parent=\"%s\"]\nvisible = false" % [mesh_name, skel_path])
	var frames := {}
	for w in cfg["weapons"]:
		var def: Dictionary = cfg["weapons"][w]
		frames[w] = _weapon_frame(def["parts"][0]["meshes"][0], float(def["grip"]))
		for part in def["parts"]:
			var out := "%sweapons/%s_%s.res" % [dir, w, part["name"]]
			var err := ResourceSaver.save(_build_part(part, frames[w], float(def["grip"])), out)
			print("mesh ", out, " err=", err)
			ext.append("[ext_resource type=\"ArrayMesh\" path=\"%s\" id=\"wpn_%s_%s\"]" % [out, w, part["name"]])
	for place in cfg["places"]:
		var bone: String = cfg["places"][place]
		var bi := skel.find_bone(bone)
		if bi < 0:
			printerr("weapons: no bone ", bone)
			quit(1)
			return
		var holder := WeaponTracks.NODE_PREFIX + String(place)
		nodes.append("[node name=\"%s\" type=\"BoneAttachment3D\" parent=\"%s\"]\nbone_name = \"%s\"" % [holder, skel_path, bone])
		for w in cfg["weapons"]:
			var def: Dictionary = cfg["weapons"][w]
			var at: Dictionary = def["at"][place]
			var rest := skel.get_bone_global_rest(bi)
			var y := PoseLib.to_vec(at["tip"]).normalized()
			var z := PoseLib.to_vec(at["edge"])
			z = (z - y * y.dot(z)).normalized()
			var want := Transform3D(Basis(y.cross(z), y, z), rest.origin + PoseLib.to_vec(at["pos"]))
			nodes.append("[node name=\"%s\" type=\"Node3D\" parent=\"%s/%s\"]\ntransform = %s" % [w, skel_path, holder, var_to_str(rest.affine_inverse() * want)])
			for part in def["parts"]:
				var stays := String(part.get("stays_at", ""))
				if stays != "" and stays != place:
					continue
				var shown: bool = place == cfg["default"]
				nodes.append("[node name=\"%s\" type=\"MeshInstance3D\" parent=\"%s/%s/%s\"]\n%smesh = ExtResource(\"wpn_%s_%s\")" % [
					part["name"], skel_path, holder, w, "" if shown else "visible = false\n", w, part["name"]])
	var f := FileAccess.open("res://pipeline/%s/weapons_nodes.json" % cid, FileAccess.WRITE)
	f.store_string(JSON.stringify({"ext": ext, "nodes": nodes, "hide": cfg["hide"]}, "  ") + "\n")
	f.close()
	_patch_libraries(dir)
	model.free()
	quit(0)


## Vertices of a skinned mesh in model space at rest, per surface (positions and normals).
func _rest_surfaces(mesh_name: String) -> Array:
	var mi := skel.get_node_or_null(NodePath(mesh_name)) as MeshInstance3D
	assert(mi != null, "no mesh " + mesh_name)
	var out := []
	for s in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		# each weapon mesh hangs on one bone, so the first weight's bind moves all of it
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var per := weights.size() / v.size()
		var best := 0
		for k in per:
			if weights[k] > weights[best]:
				best = k
		var bind: int = a[Mesh.ARRAY_BONES][best]
		var bone := skel.find_bone(mi.skin.get_bind_name(bind))
		if bone < 0:
			bone = mi.skin.get_bind_bone(bind)
		var x := skel.get_bone_global_rest(bone) * mi.skin.get_bind_pose(bind)
		for i in v.size():
			v[i] = x * v[i]
			n[i] = (x.basis * n[i]).normalized()
		out.append({"v": v, "n": n, "uv": a[Mesh.ARRAY_TEX_UV], "i": a[Mesh.ARRAY_INDEX],
			"mat": mi.get_active_material(s), "hand": skel.get_bone_global_rest(bone).origin})
	return out


## The weapon's own space: origin where the fist holds (grip metres from the butt), +Y toward the
## tip, +Z toward the side the blade bulges to (the cutting edge).
func _weapon_frame(mesh_name: String, grip: float) -> Transform3D:
	var surf: Dictionary = _rest_surfaces(mesh_name)[0]
	var v: PackedVector3Array = surf["v"]
	var hand: Vector3 = surf["hand"]
	var a := _farthest(v, _farthest(v, v[0]))
	var b := _farthest(v, a)
	var butt := a if a.distance_to(hand) < b.distance_to(hand) else b
	var tip := b if butt == a else a
	var y := (tip - butt).normalized()
	var length := (tip - butt).length()
	var bow := Vector3.ZERO
	var count := 0
	for p in v:
		var u := (p - butt).dot(y) / length
		if u > 0.3 and u < 0.7:
			bow += p - butt - y * (p - butt).dot(y)
			count += 1
	var z := bow / maxi(count, 1)
	if z.length() < 0.0005:
		z = Vector3.UP - y * y.y
	z = z.normalized()
	return Transform3D(Basis(y.cross(z), y, z), butt + y * grip)


func _farthest(v: PackedVector3Array, from: Vector3) -> Vector3:
	var best := v[0]
	for p in v:
		if p.distance_squared_to(from) > best.distance_squared_to(from):
			best = p
	return best


func _build_part(part: Dictionary, frame: Transform3D, grip: float) -> ArrayMesh:
	var out := ArrayMesh.new()
	var inv := frame.affine_inverse()
	for mesh_name in part["meshes"]:
		for surf in _rest_surfaces(mesh_name):
			var v: PackedVector3Array = surf["v"]
			var n: PackedVector3Array = surf["n"]
			for i in v.size():
				v[i] = inv * v[i]
				n[i] = inv.basis * n[i]
			if part.has("wrap"):
				_wrap(v, part["wrap"], inv, grip)
			var index: PackedInt32Array = surf["i"]
			var plain := index
			var steel := PackedInt32Array()
			var st: Dictionary = part.get("steel", {})
			if String(st.get("mesh", "")) == mesh_name:
				plain = PackedInt32Array()
				for t in range(0, index.size(), 3):
					var mid: float = (v[index[t]].y + v[index[t + 1]].y + v[index[t + 2]].y) / 3.0
					var tri := index.slice(t, t + 3)
					if mid + grip > float(st["from"]):
						steel.append_array(tri)
					else:
						plain.append_array(tri)
			_add_surface(out, v, n, surf["uv"], plain, surf["mat"])
			if not steel.is_empty():
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(st["color"][0], st["color"][1], st["color"][2])
				m.metallic = 0.5
				m.roughness = 0.35
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				_add_surface(out, v, n, surf["uv"], steel, m)
	return out


func _add_surface(mesh: ArrayMesh, v: PackedVector3Array, n: PackedVector3Array, uv: Variant, index: PackedInt32Array, mat: Material) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = index
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


## Lays a thin curved tube (a sheath) around the blade it holds: ring by ring its centre moves onto
## the blade's centre line, it is made wider (x: flat side, z: edge side), and it is made long
## enough to cover the point. Without this the blade flickers through.
func _wrap(v: PackedVector3Array, wrap: Dictionary, inv: Transform3D, grip: float) -> void:
	var blade: PackedVector3Array = []
	for p in _rest_surfaces(String(wrap["mesh"]))[0]["v"]:
		var q: Vector3 = inv * p
		if q.y + grip > float(wrap["from"]):
			blade.append(q)
	var blade_line := _centre_line(blade)
	var own_line := _centre_line(v)
	var stretch: float = (blade_line[-1].y + 0.012) / own_line[-1].y
	for i in v.size():
		var own := _on_line(own_line, v[i].y)
		var y := v[i].y * (stretch if v[i].y > 0.0 else 1.0)
		var to := _on_line(blade_line, y)
		v[i] = Vector3(to.x + (v[i].x - own.x) * float(wrap["x"]), y, to.z + (v[i].z - own.z) * float(wrap["z"]))


## The middle of each ring of vertices along a tube, from grip end to tip.
func _centre_line(v: PackedVector3Array) -> PackedVector3Array:
	var sorted := Array(v)
	sorted.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	var out: PackedVector3Array = []
	var box := AABB(sorted[0], Vector3.ZERO)
	for p: Vector3 in sorted:
		if p.y - box.position.y > 0.04:
			out.append(box.get_center())
			box = AABB(p, Vector3.ZERO)
		box = box.expand(p)
	out.append(box.get_center())
	return out


func _on_line(line: PackedVector3Array, y: float) -> Vector3:
	var i := 0
	while i < line.size() - 2 and line[i + 1].y < y:
		i += 1
	return line[i].lerp(line[i + 1], (y - line[i].y) / (line[i + 1].y - line[i].y))


func _patch_libraries(dir: String) -> void:
	for file in DirAccess.get_files_at(dir):
		if not file.ends_with(".res"):
			continue
		var lib := ResourceLoader.load(dir + file) as AnimationLibrary
		if lib == null:
			continue
		var changed := 0
		for clip in lib.get_animation_list():
			var anim := lib.get_animation(clip)
			var before := anim.get_track_count()
			var err := WeaponTracks.add(anim, dir + file)
			if err != "":
				print("note: ", file, " ", clip, ": ", err)
			changed += int(anim.get_track_count() != before)
		if changed > 0:
			ResourceSaver.save(lib, dir + file)
		print("library ", file, ": default prop tracks added to ", changed, " of ", lib.get_animation_list().size(), " clips")

extends SceneTree
func stats(p: String):
	var n: Node = (load(p) as PackedScene).instantiate()
	var tot := 0; var neg := 0; var low := 0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var a = m.mesh.surface_get_arrays(s)
			var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var T: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
			if T.size() == 0: continue
			for i in N.size():
				var d := Vector3(T[i*4], T[i*4+1], T[i*4+2]).normalized().dot(N[i]); tot += 1
				if d < 0.0: neg += 1
				if d < 0.5: low += 1
	print("%s: vertices %d, outline dir points inward (dot<0): %.2f%%, more than 60 deg off (dot<0.5): %.2f%%" % [p.get_file(), tot, 100.0*neg/tot, 100.0*low/tot])
func _init():
	stats("res://models/vroid.glb"); stats("res://models/vroid_smooth.glb"); stats("res://models/vroid_smooth2.glb"); quit()

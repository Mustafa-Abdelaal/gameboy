extends SceneTree
# For each model's cloth .tres: per chain, segment lengths (root..end) and mean length.
func _init():
	for c in ["saber", "mydei", "phainon", "archer", "welt"]:
		var m = load("res://assets/characters/%s/%s_model.tscn" % [c, c]).instantiate()
		root.add_child(m)
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		var data = load("res://content/presentation/%s_cloth.tres" % c)
		for ch in data.chains:
			var e := sk.find_bone(ch["end"]); var r := sk.find_bone(ch["root"])
			var lens := []; var b := e
			while b != r and b >= 0:
				lens.push_front(sk.get_bone_rest(b).origin.length()); b = sk.get_bone_parent(b)
			var mean := 0.0
			for l in lens: mean += l
			mean = mean / max(1, lens.size())
			print("%s|%s|%d|%.3f|%.3f|%.2f|%.2f|%.2f" % [c, ch["root"], lens.size(), mean, lens.reduce(func(a, x): return a + x, 0.0), ch["stiffness"], ch["drag"], ch["gravity"]])
		m.queue_free()
	quit()

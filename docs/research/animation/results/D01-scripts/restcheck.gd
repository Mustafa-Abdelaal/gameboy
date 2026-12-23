extends SceneTree
## Static check: in the bind (rest) pose, which spring joints already sit inside a collider capsule
## (capsule radius + the chain's joint radius)? Those chains get shoved off their sculpted shape.
func _init(): call_deferred("_run")
func _run():
	for c in OS.get_cmdline_user_args():
		var m = load("res://assets/characters/%s/%s_model.tscn" % [c, c]).instantiate(); root.add_child(m)
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		var data = load("res://content/presentation/%s_cloth.tres" % c)
		var bad := {}
		for ch in data.chains:
			var bones := []; var b := sk.find_bone(ch["end"]); var r := sk.find_bone(ch["root"])
			while b != r and b >= 0: bones.push_front(b); b = sk.get_bone_parent(b)
			for bi in bones:
				var p: Vector3 = sk.get_bone_global_rest(bi).origin
				for col in data.colliders:
					var ci := sk.find_bone(col["bone"])
					if ci < 0: continue
					var t: Transform3D = sk.get_bone_global_rest(ci)
					var cen: Vector3 = t * Vector3(col["offset"])
					var up: Vector3 = t.basis.y.normalized() * (float(col["height"]) * 0.5 - float(col["radius"]))
					var a := cen - up; var e := cen + up; var ab := e - a
					var tt := clampf((p - a).dot(ab) / ab.length_squared(), 0, 1)
					var depth: float = float(col["radius"]) + float(ch["radius"]) - p.distance_to(a + ab * tt)
					if depth > 0.0:
						var key := "%s in %s" % [ch["root"], col["bone"]]
						bad[key] = maxf(bad.get(key, 0.0), depth)
		var chains_bad := {}
		for k in bad: chains_bad[k.get_slice(" in ", 0)] = true
		print("%s: %d of %d chains start with a joint inside a collider" % [c, chains_bad.size(), data.chains.size()])
		for k in bad: print("   %s  %.1f cm" % [k, bad[k] * 100])
		m.queue_free()
	quit()

extends SceneTree
# Lists clips per model and which secondary bones (hair, cloth, skirt, ribbon, belt) each clip keys.
func _init():
	for c in ["welt", "saber", "mydei", "phainon", "archer"]:
		var scn: PackedScene = load("res://assets/characters/%s/%s_model.tscn" % [c, c])
		var m = scn.instantiate()
		root.add_child(m)
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
		var sec := []
		var rx := RegEx.new(); rx.compile("(?i)hair|cloth|skirt|ribbon|belt|braid|pendant|cape|coat|tail|decor")
		for i in sk.get_bone_count():
			if rx.search(sk.get_bone_name(i)): sec.append(sk.get_bone_name(i))
		print("== %s bones %d secondary %d" % [c, sk.get_bone_count(), sec.size()])
		var lib := ap.get_animation_library("imported")
		if lib == null: print("  no imported lib"); continue
		for an in lib.get_animation_list():
			var a := lib.get_animation(an)
			var keyed := 0
			for t in a.get_track_count():
				var p := String(a.track_get_path(t))
				var b := p.get_slice(":", 1)
				if sec.has(b): keyed += 1
			print("  %s len %.2f tracks %d secondary-tracks %d" % [an, a.length, a.get_track_count(), keyed])
		m.queue_free()
	quit()

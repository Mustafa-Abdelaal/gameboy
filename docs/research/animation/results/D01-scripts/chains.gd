extends SceneTree
# Prints secondary chains (root -> ... -> leaf) with bone lengths, for one model.
func _init():
	var c: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "welt"
	var m = load("res://assets/characters/%s/%s_model.tscn" % [c, c]).instantiate()
	root.add_child(m)
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var rx := RegEx.new(); rx.compile("(?i)hair|cloth|skirt|ribbon|belt|braid|pendant|cape|coat|tail|decor")
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if not rx.search(n): continue
		var p := sk.get_bone_parent(i)
		if p >= 0 and rx.search(sk.get_bone_name(p)): continue  # not a chain root
		var chain := [n]; var lens := []
		var b := i
		while true:
			var kids := sk.get_bone_children(b)
			if kids.size() != 1: 
				if kids.size() > 1: chain.append("(+%d kids)" % kids.size())
				break
			lens.append("%.3f" % sk.get_bone_rest(kids[0]).origin.length())
			b = kids[0]; chain.append(sk.get_bone_name(b))
		print("%s  parent=%s  %s  lens=%s" % [c, sk.get_bone_name(p), " > ".join(chain), ",".join(lens)])
	quit()

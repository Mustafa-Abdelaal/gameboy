extends SceneTree
## Welt: can the spring be faded out so the source game's own keyed cloth shows on a hero moment?
## Variants on Welt's coat, belts and hair: keys only (reference), spring only (keys removed),
## keys + spring on top (Godot pulls toward the keyed pose), keys + spring whose influence fades
## 1 -> 0 over the first N frames of the clip. Measures angle error to the keyed pose and the worst
## per-frame turn of any segment. Clips are played after a 45-frame hold of Ani_StandBy's end.
var dt := 1.0 / 60.0
var segs := []
func _init(): call_deferred("_run")
func _mk(strip: bool, sim_on: bool, s: float, d: float, g: float) -> Dictionary:
	var m = load("res://assets/characters/welt/welt_model.tscn").instantiate(); root.add_child(m)
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	var rx := RegEx.new(); rx.compile("^(Cloth[A-G]|Belt[A-DG]|Hair[A-DG])1_JNT$")
	var chains := []
	for i in sk.get_bone_count():
		if rx.search(sk.get_bone_name(i)):
			var bs := [i]
			while sk.get_bone_children(bs[-1]).size() == 1: bs.append(sk.get_bone_children(bs[-1])[0])
			chains.append(bs)
	if strip:
		var lib := AnimationLibrary.new(); var src := ap.get_animation_library("imported")
		var sec := {}
		for bs in chains:
			for b in bs: sec[sk.get_bone_name(b)] = true
		for an in src.get_animation_list():
			var a: Animation = src.get_animation(an).duplicate(true)
			for t in range(a.get_track_count() - 1, -1, -1):
				if sec.has(String(a.track_get_path(t)).get_slice(":", 1)): a.remove_track(t)
			lib.add_animation(an, a)
		ap.remove_animation_library("imported"); ap.add_animation_library("imported", lib)
	var sim: SpringBoneSimulator3D = null
	if sim_on:
		sim = SpringBoneSimulator3D.new(); sk.add_child(sim); sim.setting_count = chains.size()
		for i in chains.size():
			var bs: Array = chains[i]
			sim.set_root_bone(i, bs[0]); sim.set_end_bone(i, bs[-1])
			var L := 0.0
			for k in range(1, bs.size()): L += sk.get_bone_rest(bs[k]).origin.length()
			L /= bs.size() - 1
			var name := sk.get_bone_name(bs[0])
			var K := 60.0 if name.begins_with("Hair") else (14.0 if name.begins_with("Cloth") else 10.0)
			sim.set_stiffness(i, K * L if s < 0 else s); sim.set_drag(i, d); sim.set_gravity(i, 0.1 * K * L if g < 0 else g)
			sim.set_center_from(i, SpringBoneSimulator3D.CENTER_FROM_NODE); sim.set_center_node(i, sim.get_path_to(m))
			sim.set_radius(i, 0.02)
	if segs.is_empty():
		for bs in chains:
			for k in bs.size() - 1: segs.append([sk.get_bone_parent(bs[0]), bs[k], bs[k + 1], sk.get_bone_name(bs[0])])
	var d0 := {"sk": sk, "ap": ap, "sim": sim, "cur": []}
	sk.skeleton_updated.connect(func():
		var out := []
		for sg in segs:
			var pb: Transform3D = sk.get_bone_global_pose(sg[0])
			out.append((pb.basis.inverse() * (sk.get_bone_global_pose(sg[2]).origin - sk.get_bone_global_pose(sg[1]).origin)).normalized())
		d0["cur"] = out)
	return d0
func _run():
	var fade := 12
	var V := {"keys": _mk(false, false, 0, 0, 0), "spring_only": _mk(true, true, -1, 0.35, -1),
		"keys+spring": _mk(false, true, -1, 0.35, -1), "keys+spring_fade12": _mk(false, true, -1, 0.35, -1),
		"keys+spring_fade4": _mk(false, true, -1, 0.35, -1), "keys+spring_cut": _mk(false, true, -1, 0.35, -1)}
	for clip in ["Ani_Die", "Ani_Skill03_Full", "Ani_Hit_H", "Ani_Skill01"]:
		var stats := {}
		for k in V:
			var d: Dictionary = V[k]
			d["ap"].play("imported/Ani_StandBy"); d["ap"].seek(1.0, true)
			if d["sim"]: d["sim"].influence = 1.0; d["sim"].reset()
		for f in 45:
			for k in V: V[k]["ap"].advance(dt * 0.0); V[k]["sk"].advance(dt)
			await process_frame
		for k in V: V[k]["ap"].play("imported/" + clip); V[k]["ap"].seek(0.0, true)
		var n := int(V["keys"]["ap"].current_animation_length / dt)
		var prev := {}
		for f in n:
			for k in V:
				var d: Dictionary = V[k]
				if d["sim"] != null:
					if k == "keys+spring_fade12": d["sim"].influence = clampf(1.0 - float(f) / 12.0, 0, 1)
					if k == "keys+spring_fade4": d["sim"].influence = clampf(1.0 - float(f) / 4.0, 0, 1)
					if k == "keys+spring_cut": d["sim"].influence = 0.0 if f > 0 else 1.0
				d["ap"].advance(dt); d["sk"].advance(dt)
			await process_frame
			var ref: Array = V["keys"]["cur"]
			for k in V:
				var cur: Array = V[k]["cur"]
				var st: Dictionary = stats.get_or_add(k, {"err": 0.0, "n": 0, "spd": 0.0, "errl": 0.0, "nl": 0})
				for i in segs.size():
					st["err"] += rad_to_deg(cur[i].angle_to(ref[i])); st["n"] += 1
					if f >= n - 30: st["errl"] += rad_to_deg(cur[i].angle_to(ref[i])); st["nl"] += 1
					if prev.has(k): st["spd"] = maxf(st["spd"], rad_to_deg(cur[i].angle_to(prev[k][i])))
				prev[k] = cur
		for k in stats:
			var st: Dictionary = stats[k]
			print("%-18s %-20s mean err to keys %5.1f deg, last 30 frames %5.1f, worst segment turn %5.1f deg/frame" % [clip, k, st["err"] / st["n"], st["errl"] / maxf(1, st["nl"]), st["spd"]])
	quit()

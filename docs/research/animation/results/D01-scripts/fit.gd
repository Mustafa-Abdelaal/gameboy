extends SceneTree
## Fits spring settings to a model's own keyed secondary motion.
## One "keyed" instance plays the clips with all keys (the reference). N "sim" instances play the
## same clips with the secondary tracks removed, so Godot's SpringBoneSimulator3D drives those
## chains from the body's motion alone, each with its own settings per group.
## For every chain segment (joint -> next joint) we compare its direction, in the frame of the
## body bone the chain hangs from, between the reference and each sim.
## Args (after --): config.json path. Output: JSON written to the config's "out" path.
## Stepping copies the game: AnimationPlayer and Skeleton3D on manual, anim.advance then skeleton.advance.

var cfg: Dictionary
var groups := []          # [{name, rx, radius}]
var chains := []          # [{root, end, group, bones:[idx], parent_idx}]
var inst := []            # [{model, sk, ap, sim, params, dirs:Array}]
var ref_dirs := []        # per frame: Array of Vector3 per segment
var seg_index := []       # [{chain, a, b}] segments
var clip_marks := []      # [{name, start_frame, frames}]
var frame := 0
var parent_ids := []
var dt := 1.0 / 60.0

func _init():
	var path: String = OS.get_cmdline_user_args()[0]
	cfg = JSON.parse_string(FileAccess.get_file_as_string(path))
	call_deferred("_run")

func _strip(a: Animation, sec: Dictionary) -> Animation:
	var b: Animation = a.duplicate(true)
	for t in range(b.get_track_count() - 1, -1, -1):
		var bone := String(b.track_get_path(t)).get_slice(":", 1)
		if sec.has(bone):
			b.remove_track(t)
	return b

func _make(model_id: String, keyed: bool, params) -> Dictionary:
	var m: Node3D = load("res://assets/characters/%s/%s_model.tscn" % [model_id, model_id]).instantiate()
	root.add_child(m)
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	var d := {"model": m, "sk": sk, "ap": ap, "sim": null, "params": params, "cur": [], "err": {}, "n": 0}
	sk.skeleton_updated.connect(_capture.bind(d))
	if not keyed:
		var sec := {}
		for c in chains:
			for bi in c["bones"]:
				sec[sk.get_bone_name(bi)] = true
		var lib := AnimationLibrary.new()
		var src := ap.get_animation_library("imported")
		for cn in cfg["clips"]:
			lib.add_animation(cn, _strip(src.get_animation(cn), sec))
		ap.add_animation_library("strip", lib)
		if params.has("off"):
			return d
		var sim := SpringBoneSimulator3D.new()
		sk.add_child(sim)
		sim.setting_count = chains.size()
		for i in chains.size():
			var c: Dictionary = chains[i]
			var p: Dictionary = params[c["group"]]
			sim.set_root_bone_name(i, c["root"])
			sim.set_end_bone_name(i, c["end"])
			var ebl: float = p.get("end_len", 0.0)
			sim.set_extend_end_bone(i, ebl > 0.0)
			if ebl > 0.0:
				sim.set_end_bone_length(i, ebl)
				sim.set_end_bone_direction(i, int(p.get("end_dir", SpringBoneSimulator3D.BONE_DIRECTION_FROM_PARENT)))
			sim.set_radius(i, p.get("radius", 0.02))
			sim.set_stiffness(i, p["s"])
			sim.set_drag(i, p["d"])
			sim.set_gravity(i, p["g"])
			sim.set_gravity_direction(i, Vector3(0, -1, 0))
			if cfg.get("center", "character") == "character":
				sim.set_center_from(i, SpringBoneSimulator3D.CENTER_FROM_NODE)
				sim.set_center_node(i, sim.get_path_to(m))
			else:
				sim.set_center_from(i, SpringBoneSimulator3D.CENTER_FROM_WORLD_ORIGIN)
		for col in cfg.get("colliders", []):
			var cap := SpringBoneCollisionCapsule3D.new()
			sim.add_child(cap)
			cap.bone_name = col["bone"]
			cap.radius = col["radius"]
			cap.height = col["height"]
			cap.position_offset = Vector3(col["offset"][0], col["offset"][1], col["offset"][2])
		d["sim"] = sim
	return d

func _capture(d: Dictionary) -> void:
	var sk: Skeleton3D = d["sk"]
	var cur := []
	for s in seg_index:
		var c: Dictionary = chains[s["chain"]]
		var pb: Transform3D = sk.get_bone_global_pose(c["parent_idx"])
		var a: Vector3 = sk.get_bone_global_pose(s["a"]).origin
		var b: Vector3 = sk.get_bone_global_pose(s["b"]).origin
		cur.append((pb.basis.inverse() * (b - a)).normalized())
	d["cur"] = cur
	if cfg.get("dump", false):
		var pq := []
		for pi in parent_ids:
			var q: Quaternion = sk.get_bone_global_pose(pi).basis.get_rotation_quaternion()
			pq.append([snapped(q.x, 0.0001), snapped(q.y, 0.0001), snapped(q.z, 0.0001), snapped(q.w, 0.0001)])
		d["pq"] = pq

func _run():
	var model_id: String = cfg["model"]
	# discover chains from a throwaway instance
	var probe: Node3D = load("res://assets/characters/%s/%s_model.tscn" % [model_id, model_id]).instantiate()
	root.add_child(probe)
	var sk: Skeleton3D = probe.find_children("*", "Skeleton3D", true, false)[0]
	for g in cfg["groups"]:
		var rx := RegEx.new(); rx.compile(g["rx"])
		for i in sk.get_bone_count():
			var n := sk.get_bone_name(i)
			if not rx.search(n): continue
			var bones := [i]
			var b := i
			while sk.get_bone_children(b).size() == 1:
				b = sk.get_bone_children(b)[0]; bones.append(b)
			if bones.size() < 2: continue
			chains.append({"root": n, "end": sk.get_bone_name(bones[-1]), "group": g["name"], "bones": bones, "parent_idx": sk.get_bone_parent(i)})
	for c in chains:
		if not parent_ids.has(c["parent_idx"]): parent_ids.append(c["parent_idx"])
	for ci in chains.size():
		var bs: Array = chains[ci]["bones"]
		for k in bs.size() - 1:
			seg_index.append({"chain": ci, "a": bs[k], "b": bs[k + 1], "k": k})
	# rest directions (the "no motion at all" baseline)
	var rest := []
	for s in seg_index:
		var c: Dictionary = chains[s["chain"]]
		var pb: Transform3D = sk.get_bone_global_rest(c["parent_idx"])
		rest.append((pb.basis.inverse() * (sk.get_bone_global_rest(s["b"]).origin - sk.get_bone_global_rest(s["a"]).origin)).normalized())
	probe.queue_free()
	print("chains %d segments %d" % [chains.size(), seg_index.size()])
	var keyed := _make(model_id, true, null)
	var hang := {}
	if cfg.has("hang_clip"):
		var ap: AnimationPlayer = keyed["ap"]
		var ksk: Skeleton3D = keyed["sk"]
		ap.play("imported/" + cfg["hang_clip"], 0.0)
		var hl: float = ap.current_animation_length
		var acc := {}
		var n := 0
		var t := 0.0
		while t < hl:
			ap.seek(t, true)
			for c in chains:
				for bi in c["bones"]:
					var q: Quaternion = ksk.get_bone_pose_rotation(bi)
					if acc.has(bi):
						if acc[bi].dot(Vector4(q.x, q.y, q.z, q.w)) < 0: q = -q
						acc[bi] += Vector4(q.x, q.y, q.z, q.w)
					else: acc[bi] = Vector4(q.x, q.y, q.z, q.w)
			n += 1
			t += dt
		for bi in acc:
			var v: Vector4 = acc[bi].normalized()
			hang[bi] = Quaternion(v.x, v.y, v.z, v.w)
	for p in cfg["grid"]:
		var d := _make(model_id, false, p)
		if not hang.is_empty():
			var ssk: Skeleton3D = d["sk"]
			for bi in hang:
				var r: Transform3D = ssk.get_bone_rest(bi)
				r.basis = Basis(hang[bi]).scaled(r.basis.get_scale())
				ssk.set_bone_rest(bi, r)
				ssk.reset_bone_pose(bi)
		inst.append(d)
	var hold := int(cfg.get("hold_frames", 45))
	var skip := int(cfg.get("skip_frames", 18))
	var dump: bool = cfg.get("dump", false)
	var bin := PackedFloat32Array()
	var bin_on: bool = cfg.has("bin")
	var pq_bin := PackedFloat32Array()
	var series := {"ref": [], "rest": [], "sims": [], "clips": []}
	for p in inst: series["sims"].append([])
	var base_err := {}  # per clip: sum over frames of angle(ref, rest) per group
	var all := [keyed] + inst
	for cn in cfg["clips"]:
		for d in all:
			var lib := "imported/" if d == keyed else "strip/"
			d["ap"].play(lib + cn, 0.0)
			d["ap"].seek(0.0, true)
			if d["sim"] != null: d["sim"].reset()
		var length: float = keyed["ap"].get_animation("imported/" + cn).length
		var nframes := int(length / dt)
		series["clips"].append({"name": cn, "start": series["ref"].size(), "frames": nframes, "scored": nframes - skip})
		for f in range(-hold, nframes):
			for d in all:
				if f >= 0: d["ap"].advance(dt)
				else: d["ap"].advance(0.0)
				d["sk"].advance(dt)
			await process_frame
			if keyed["cur"].is_empty():
				await process_frame
				if keyed["cur"].is_empty():
					push_error("no capture"); quit(); return
			if f < skip: continue
			var ref: Array = keyed["cur"]
			if bin_on:
				for d in all:
					for v in d["cur"]:
						bin.append(v.x); bin.append(v.y); bin.append(v.z)
				for pi in parent_ids:
					var q: Quaternion = keyed["sk"].get_bone_global_pose(pi).basis.get_rotation_quaternion()
					pq_bin.append(q.x); pq_bin.append(q.y); pq_bin.append(q.z); pq_bin.append(q.w)
			if dump:
				series["ref"].append(ref.map(func(v): return [snapped(v.x, 0.0001), snapped(v.y, 0.0001), snapped(v.z, 0.0001)]))
				series.get_or_add("pq", []).append(keyed["pq"])
			for si in seg_index.size():
				var g: String = String(chains[seg_index[si]["chain"]]["group"])
				var key: String = cn + "|" + g
				base_err[key] = base_err.get(key, 0.0) + rad_to_deg(ref[si].angle_to(rest[si]))
			for j in inst.size():
				var d: Dictionary = inst[j]
				var cur: Array = d["cur"]
				if dump:
					series["sims"][j].append(cur.map(func(v): return [snapped(v.x, 0.0001), snapped(v.y, 0.0001), snapped(v.z, 0.0001)]))
				for si in seg_index.size():
					var g: String = String(chains[seg_index[si]["chain"]]["group"])
					var key: String = cn + "|" + g
					d["err"][key] = d["err"].get(key, 0.0) + rad_to_deg(ref[si].angle_to(cur[si]))
	var out := {"clips": series["clips"], "segments": seg_index.map(func(s): return {"chain": chains[s["chain"]]["root"], "group": chains[s["chain"]]["group"], "k": s["k"]}),
		"base": base_err, "runs": []}
	for d in inst: out["runs"].append({"params": d["params"], "err": d["err"]})
	if dump:
		out["series"] = series
		out["rest"] = rest.map(func(v): return [v.x, v.y, v.z])
		out["parents"] = parent_ids
		out["seg_parent"] = seg_index.map(func(sg): return parent_ids.find(chains[sg["chain"]]["parent_idx"]))
	if bin_on:
		var fb := FileAccess.open(cfg["bin"], FileAccess.WRITE)
		fb.store_buffer(bin.to_byte_array()); fb.close()
		var fq := FileAccess.open(cfg["bin"] + ".pq", FileAccess.WRITE)
		fq.store_buffer(pq_bin.to_byte_array()); fq.close()
		out["parents"] = parent_ids
		out["seg_parent"] = seg_index.map(func(sg): return parent_ids.find(chains[sg["chain"]]["parent_idx"]))
		out["n_inst"] = all.size()
	var fa := FileAccess.open(cfg["out"], FileAccess.WRITE)
	fa.store_string(JSON.stringify(out))
	fa.close()
	print("wrote ", cfg["out"])
	quit()

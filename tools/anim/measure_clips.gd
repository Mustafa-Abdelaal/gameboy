extends SceneTree
## Measures the timing of animation clips. Read-only: it samples each clip 60 times a second and prints numbers.
## Usage: tools/godot.sh headless --script res://tools/anim/measure_clips.gd -- \
##          [--chars=welt,saber] [--clips=Ani_Skill01] [--md=res://out.md | /abs/out.md]
##          [--model=res://x.tscn --lib=res://x.res]   (measure one library instead, such as recipe clips)
## With no --chars it measures every Star Rail character below. A clip's "moment" (idle, basic, ...) comes from
## content/shared_moves/catalog.tres, else from the same clip name on another character. All limits are the
## constants below. Method and limits: docs/research/animation/first-pass/our-clips-measured.md.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const CATALOG := "res://content/shared_moves/catalog.tres"
const CHARS := ["welt", "saber", "archer", "mydei", "phainon", "gilgamesh", "flame_reaver", "aml_minion02", "aml_minion03"]
const FPS := 60.0
const STILL_SPEED := 0.25       # m/s: a hand or foot slower than this counts as still (about 4 mm a frame)
const BURST_EDGE := 0.25        # a burst lasts while speed stays above this share of its own peak
const EXTRA_BURST := 0.5        # further bursts: peak at least this share of the clip's biggest one
const EXTRA_BURST_MIN := 2.0    # ... and at least this many m/s
const BURST_MIN_PEAK := 1.0     # m/s: below this the clip has no burst (idle, loops)
const FOOT_LEADS := 1.25        # a foot is "leading" only if this many times faster than the faster hand
const ORDER_BEFORE := 20        # frames searched before / after the burst for each body part's fastest turn
const ORDER_AFTER := 6
const ORDER_MIN_DEG := 1.0      # a part turning less than this per frame has no meaningful peak
const POS_EPS := 0.002          # metres off rest before a position key counts as moving the bone
const SCALE_EPS := 0.01

var rig: RefCounted
var skel: Skeleton3D
var skel_xf := Transform3D.IDENTITY
var motion_scale := 1.0


func _args() -> Dictionary:
	var r := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var p := a.substr(2).split("=", true, 1)
			r[p[0]] = p[1] if p.size() > 1 else "true"
	return r


func _initialize() -> void:
	var args := _args()
	var chars: Array = Array(String(args["chars"]).split(",", false)) if args.has("chars") else CHARS
	var only: Array = Array(String(args.get("clips", "")).split(",", false))
	var moments := {}       # "char/clip" -> moment
	var by_name := {}       # clip -> moment
	for m in load(CATALOG).moves:
		moments[String(m.source)] = String(m.moment)
		var clip := String(m.source).get_slice("/", 1)
		if not by_name.has(clip):
			by_name[clip] = String(m.moment)
	var rows: Array = []
	if args.has("lib"):
		chars = [String(args["lib"]).get_file().get_basename()]
	for cid: String in chars:
		var model_path := "res://assets/characters/%s/%s_model.tscn" % [cid, cid]
		var lib_path := "res://assets/characters/%s/%s_imported.res" % [cid, cid]
		if args.has("lib"):
			model_path = String(args["model"])
			lib_path = String(args["lib"])
		if not ResourceLoader.exists(model_path) or not ResourceLoader.exists(lib_path):
			printerr("skip %s: no model or library" % cid)
			continue
		var model: Node = (load(model_path) as PackedScene).instantiate()
		skel = PoseLib.find_skeleton(model)
		var lib := load(lib_path) as AnimationLibrary
		rig = PoseLib.new()
		var err: String = rig.setup(skel)
		if err != "":
			printerr("skip %s: %s" % [cid, err])
			model.free()
			continue
		skel_xf = Transform3D.IDENTITY
		var n: Node = skel
		while n != null:
			if n is Node3D:
				skel_xf = (n as Node3D).transform * skel_xf
			n = n.get_parent()
		motion_scale = skel.motion_scale
		var clips: Array = Array(lib.get_animation_list())
		clips.sort()
		for c in clips:
			var cname := String(c)
			if cname == "RESET" or (not only.is_empty() and not only.has(cname)):
				continue
			var row := _measure(lib.get_animation(c))
			row["char"] = cid
			row["clip"] = cname
			row["moment"] = moments.get(cid + "/" + cname, by_name.get(cname, "other"))
			rows.append(row)
			print("%s/%s [%s] len %d f, %d keys/s, %s peak %.1f m/s, burst %s f" % [cid, cname, row["moment"], row["len"], row["kps"], row["limb"], row["peak"], str(row["dur"])])
		model.free()
	var md := _report(rows)
	if args.has("md"):
		var f := FileAccess.open(String(args["md"]), FileAccess.WRITE)
		f.store_string(md)
		f.close()
		print("wrote ", args["md"])
	else:
		print(md)
	quit(0)


# ------------------------------------------------------------------ sampling

func _measure(anim: Animation) -> Dictionary:
	var tracks := {}     # bone -> {type: track}
	for ti in anim.get_track_count():
		var bi := skel.find_bone(String(anim.track_get_path(ti).get_concatenated_subnames()))
		if bi >= 0:
			if not tracks.has(bi):
				tracks[bi] = {}
			tracks[bi][anim.track_get_type(ti)] = ti
	var length := anim.length
	var frames := int(floor(length * FPS + 0.01))
	var n: int = rig.n_bones
	var G: Array = []     # per frame: global transforms (model space, metres)
	var moved := {}       # bone -> true: position keys leave the rest place
	var hidden := {}      # bone -> true: scaled to (near) 0 at some frame
	var stretched := {}   # bone -> Vector2(min, max) scale relative to rest
	for f in frames + 1:
		var t := minf(f / FPS, length)
		var g: Array = []
		g.resize(n)
		for i in n:
			var rest: Transform3D = rig.rest_local[i]
			var q := rest.basis.get_rotation_quaternion()
			var o := rest.origin
			var rs := rest.basis.get_scale()
			var s := rs
			var tr: Dictionary = tracks.get(i, {})
			if tr.has(Animation.TYPE_ROTATION_3D):
				q = anim.rotation_track_interpolate(tr[Animation.TYPE_ROTATION_3D], t)
			if tr.has(Animation.TYPE_POSITION_3D):
				o = anim.position_track_interpolate(tr[Animation.TYPE_POSITION_3D], t) * motion_scale
				if i != rig.hips_idx and o.distance_to(rest.origin) * skel_xf.basis.get_scale().x > POS_EPS:
					moved[i] = true
			if tr.has(Animation.TYPE_SCALE_3D):
				s = anim.scale_track_interpolate(tr[Animation.TYPE_SCALE_3D], t)
				var ratio := s / rs
				var lo := minf(ratio.x, minf(ratio.y, ratio.z))
				var hi := maxf(ratio.x, maxf(ratio.y, ratio.z))
				if hi < 0.05:
					hidden[i] = true
				elif absf(lo - 1.0) > SCALE_EPS or absf(hi - 1.0) > SCALE_EPS:
					var old: Vector2 = stretched.get(i, Vector2(1, 1))
					stretched[i] = Vector2(minf(old.x, lo), maxf(old.y, hi))
			var local := Transform3D(Basis(q).scaled_local(s), o)
			var p: int = rig.parent[i]
			g[i] = local if p < 0 else (g[p] as Transform3D) * local
		G.append(g)

	var row := {"len": frames, "sec": length, "kps": _keys_per_second(anim, tracks)}
	# speed of each hand and foot, m/s; index f = movement from frame f-1 to f
	var speed := {}
	var peak := {}
	for h: String in ["LeftHand", "RightHand", "LeftFoot", "RightFoot"]:
		var sp: Array[float] = [0.0]
		for f in range(1, frames + 1):
			sp.append(_pos(G, f, h).distance_to(_pos(G, f - 1, h)) * FPS)
		speed[h] = sp
		peak[h] = sp.max()
	var hand := "RightHand" if peak["RightHand"] >= peak["LeftHand"] else "LeftHand"
	var foot := "RightFoot" if peak["RightFoot"] >= peak["LeftFoot"] else "LeftFoot"
	var limb: String = foot if peak[foot] > FOOT_LEADS * peak[hand] else hand
	var v: Array[float] = speed[limb]
	row["limb"] = ("R " if limb.begins_with("Right") else "L ") + ("hand" if limb.ends_with("Hand") else "foot")
	row["peak"] = peak[limb]
	row["hand_jump"] = float(peak[hand]) / FPS
	# the same jump measured from the hips, so a dash or teleport of the whole body does not count
	var rel := 0.0
	for f in range(1, frames + 1):
		rel = maxf(rel, (_pos(G, f, hand) - _pos(G, f, "Hips")).distance_to(_pos(G, f - 1, hand) - _pos(G, f - 1, "Hips")))
	row["hand_rel"] = rel
	var still := 0
	for f in range(1, frames + 1):
		if v[f] < STILL_SPEED:
			still += 1
	row["still"] = still
	row["still_pct"] = 100.0 * still / maxi(frames, 1)

	row["start"] = null
	row["dur"] = null
	row["windup"] = null
	row["settle"] = null
	row["hold"] = null
	row["order"] = null
	row["bursts"] = []
	if peak[limb] >= BURST_MIN_PEAK:
		var taken := {}
		var floor_peak := maxf(EXTRA_BURST * peak[limb], EXTRA_BURST_MIN)
		var bursts: Array = []
		while true:
			var best := -1
			for f in range(1, frames + 1):
				if not taken.has(f) and (best < 0 or v[f] > v[best]):
					best = f
			if best < 0 or (not bursts.is_empty() and v[best] < floor_peak):
				break
			var a := best
			while a > 1 and not taken.has(a - 1) and v[a - 1] >= BURST_EDGE * v[best]:
				a -= 1
			var b := best
			while b < frames and not taken.has(b + 1) and v[b + 1] >= BURST_EDGE * v[best]:
				b += 1
			# a few frames either side belong to the same swing
			for f in range(a - 3, b + 4):
				taken[f] = true
			# the shoulder of an already counted burst is not a new one
			var shoulder := (a > 1 and v[a - 1] > v[best]) or (b < frames and v[b + 1] > v[best])
			if bursts.is_empty() or not shoulder:
				bursts.append({"a": a, "b": b, "peak": v[best], "at": best})
		var main: Dictionary = bursts[0]
		var a0: int = main["a"]
		var b0: int = main["b"]
		row["start"] = a0 - 1          # frame the movement starts from
		row["dur"] = b0 - a0 + 1
		var w := a0 - 1
		while w >= 1 and v[w] >= STILL_SPEED:
			w -= 1
		row["windup"] = a0 - 1 - w
		var s := b0 + 1
		while s <= frames and v[s] >= STILL_SPEED:
			s += 1
		row["settle"] = s - b0 - 1
		var e := s
		while e <= frames and v[e] < STILL_SPEED:
			e += 1
		row["hold"] = e - s
		bursts.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["a"] < y["a"])
		row["bursts"] = bursts
		row["order"] = _order(G, limb, a0, b0, frames)

	# biggest one-frame turn per body part (the joint itself; hips: in the world)
	var turns := {}
	for part: String in ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot"]:
		var best := 0.0
		for side: String in (["Left", "Right"] if PoseLib.SIDE_BONES.has(part) else [""]):
			var h := side + part
			if rig.hmap.has(h):
				for f in range(1, frames + 1):
					best = maxf(best, _turn(G, f, h, part != "Hips"))
		turns[part] = best
	row["turns"] = turns

	var h0 := _pos(G, 0, "Hips")
	var far := 0.0
	var lo_y := h0.y
	var hi_y := h0.y
	for f in frames + 1:
		var p := _pos(G, f, "Hips")
		far = maxf(far, Vector2(p.x - h0.x, p.z - h0.z).length())
		lo_y = minf(lo_y, p.y)
		hi_y = maxf(hi_y, p.y)
	var last := _pos(G, frames, "Hips")
	row["hips_far"] = far
	row["hips_net"] = Vector2(last.x - h0.x, last.z - h0.z).length()
	row["hips_y"] = hi_y - lo_y

	row["pos_body"] = moved.keys().filter(func(i: int) -> bool: return rig.hname.has(i)).map(func(i: int) -> String: return rig.names[i])
	row["pos_other"] = moved.keys().filter(func(i: int) -> bool: return not rig.hname.has(i)).map(func(i: int) -> String: return rig.names[i])
	row["hidden"] = hidden.keys().map(func(i: int) -> String: return rig.names[i])
	row["stretch"] = stretched.keys().map(func(i: int) -> String: return "%s %.2f-%.2f" % [rig.names[i], stretched[i].x, stretched[i].y])
	row["stretch_body"] = stretched.keys().filter(func(i: int) -> bool: return rig.hname.has(i)).size()
	return row


func _keys_per_second(anim: Animation, tracks: Dictionary) -> int:
	var tr: Dictionary = tracks.get(rig.hips_idx, {})
	if not tr.has(Animation.TYPE_ROTATION_3D) or anim.length <= 0.0:
		return 0
	return roundi((anim.track_get_key_count(tr[Animation.TYPE_ROTATION_3D]) - 1) / anim.length)


func _pos(G: Array, f: int, h: String) -> Vector3:
	return skel_xf * (G[f][rig.hmap[h]] as Transform3D).origin


## Degrees the bone turned from frame f-1 to f: against its parent bone (local) or in the world.
func _turn(G: Array, f: int, h: String, local: bool) -> float:
	var i: int = rig.hmap[h]
	var p: int = rig.parent[i]
	var q: Array[Quaternion] = []
	for k in [f - 1, f]:
		var b: Basis = (G[k][i] as Transform3D).basis
		if local and p >= 0:
			var pb: Basis = (G[k][p] as Transform3D).basis
			if absf(pb.determinant()) < 1e-9:
				return 0.0
			b = pb.orthonormalized().inverse() * b
		if absf(b.determinant()) < 1e-9:
			return 0.0
		q.append(b.orthonormalized().get_rotation_quaternion())
	return rad_to_deg(2.0 * acos(clampf(absf(q[0].dot(q[1])), 0.0, 1.0)))


## Frame of each part's fastest turn around the burst, minus the hips' frame. null = that part barely turns.
func _order(G: Array, limb: String, a: int, b: int, frames: int) -> Array:
	var side := "Left" if limb.begins_with("Left") else "Right"
	var chest := "UpperChest" if rig.hmap.has("UpperChest") else ("Chest" if rig.hmap.has("Chest") else "Spine")
	var chain: Array = ["Hips", chest]
	for part: String in (["UpperArm", "LowerArm", "Hand"] if limb.ends_with("Hand") else ["UpperLeg", "LowerLeg", "Foot"]):
		chain.append(side + part)
	var at: Array = []
	for h: String in chain:
		var best := -1
		var best_v := ORDER_MIN_DEG
		for f in range(maxi(a - ORDER_BEFORE, 1), mini(b + ORDER_AFTER, frames) + 1):
			# chest: how it turns against the hips (all spine joints together)
			var d := _turn_between(G, f, "Hips", h) if h == chest else _turn(G, f, h, h != "Hips")
			if d > best_v:
				best_v = d
				best = f
		at.append(null if best < 0 else best)
	var hips: Variant = at[0]
	return at.map(func(x: Variant) -> Variant: return null if x == null or hips == null else x - hips)


func _turn_between(G: Array, f: int, base: String, h: String) -> float:
	var q: Array[Quaternion] = []
	for k in [f - 1, f]:
		var bb: Basis = (G[k][rig.hmap[base]] as Transform3D).basis.orthonormalized()
		var cb: Basis = (G[k][rig.hmap[h]] as Transform3D).basis.orthonormalized()
		q.append((bb.inverse() * cb).get_rotation_quaternion())
	return rad_to_deg(2.0 * acos(clampf(absf(q[0].dot(q[1])), 0.0, 1.0)))


# ------------------------------------------------------------------ report

func _fs(frames: Variant) -> String:
	return "-" if frames == null else "%d (%.2f s)" % [roundi(frames), float(frames) / FPS]


func _table(head: Array, lines: Array) -> String:
	var out := "| %s |\n|%s\n" % [" | ".join(PackedStringArray(head)), "---|".repeat(head.size())]
	for l in lines:
		out += "| %s |\n" % " | ".join(PackedStringArray(l))
	return out


func _names(a: Array, max_n: int = 4) -> String:
	if a.is_empty():
		return "-"
	var s := ", ".join(PackedStringArray(a.slice(0, max_n)))
	return s if a.size() <= max_n else "%s (+%d)" % [s, a.size() - max_n]


func _stat(values: Array, fmt: String) -> String:
	var v := values.filter(func(x: Variant) -> bool: return x != null)
	if v.is_empty():
		return "-"
	v.sort()
	var m := v.size() / 2
	var med: float = v[m] if v.size() % 2 == 1 else (float(v[m - 1]) + float(v[m])) / 2.0
	return (fmt + " (" + fmt + " to " + fmt + ")") % [med, float(v[0]), float(v[-1])]


func _report(rows: Array) -> String:
	var md := "## Per clip\n\n"
	for cid in CHARS + rows.map(func(r: Dictionary) -> String: return r["char"]).filter(func(c: String) -> bool: return not CHARS.has(c)):
		var mine := rows.filter(func(r: Dictionary) -> bool: return r["char"] == cid)
		if mine.is_empty():
			continue
		md += "### %s\n\nTiming (frames at 60 per second, seconds in brackets):\n\n" % cid
		md += _table(["Clip (moment)", "Length", "Limb", "Burst starts", "Burst lasts", "Peak m/s", "Wind-up", "Settle", "Hold", "Still (% of clip)"],
			mine.map(func(r: Dictionary) -> Array: return ["%s (%s)" % [r["clip"], r["moment"]], "%d (%.2f s)" % [r["len"], r["sec"]], r["limb"],
				_fs(r["start"]), _fs(r["dur"]), "%.1f" % r["peak"], _fs(r["windup"]), _fs(r["settle"]), _fs(r["hold"]),
				"%s, %d%%" % [_fs(r["still"]), roundi(r["still_pct"])]]))
		md += "\nBiggest jump in one frame, and body travel:\n\n"
		md += _table(["Clip", "Hand m", "Hand m from hips", "Upper arm", "Forearm", "Hand turn", "Spine/chest", "Neck/head", "Hips turn", "Thigh", "Shin", "Foot", "Hips far / end / up-down m", "Order: hips, chest, upper, lower, end"],
			mine.map(func(r: Dictionary) -> Array:
				var t: Dictionary = r["turns"]
				var order := "-" if r["order"] == null else ", ".join(PackedStringArray((r["order"] as Array).map(func(x: Variant) -> String: return "?" if x == null else "%+d" % x)))
				return [r["clip"], "%.2f" % r["hand_jump"], "%.2f" % r["hand_rel"], "%.0f°" % t["UpperArm"], "%.0f°" % t["LowerArm"], "%.0f°" % t["Hand"],
					"%.0f°" % maxf(t["Spine"], maxf(t["Chest"], t["UpperChest"])), "%.0f°" % maxf(t["Neck"], t["Head"]), "%.0f°" % t["Hips"],
					"%.0f°" % t["UpperLeg"], "%.0f°" % t["LowerLeg"], "%.0f°" % t["Foot"], "%.2f / %.2f / %.2f" % [r["hips_far"], r["hips_net"], r["hips_y"]], order]))
		md += "\n"
		var multi := mine.filter(func(r: Dictionary) -> bool: return (r["bursts"] as Array).size() > 1)
		if not multi.is_empty():
			md += "Clips with more than one fast burst (start frame / length in frames / peak m/s), biggest five in time order:\n\n"
			for r in multi:
				var bs: Array = (r["bursts"] as Array).duplicate()
				bs.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["peak"] > y["peak"])
				var top: Array = bs.slice(0, 5)
				top.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["a"] < y["a"])
				md += "- `%s` (%d in all): %s\n" % [r["clip"], bs.size(), "; ".join(PackedStringArray(top.map(func(b: Dictionary) -> String: return "%d / %d / %.1f" % [b["a"] - 1, b["b"] - b["a"] + 1, b["peak"]])))]
			md += "\n"
		md += "Stretch and prop tricks (clips with none are left out):\n\n"
		md += _table(["Clip", "Keys per second", "Body bones moved off place", "Other bones moved", "Bones hidden (size 0)", "Bones resized (smallest-largest)"],
			mine.filter(func(r: Dictionary) -> bool: return not (r["pos_body"].is_empty() and r["pos_other"].is_empty() and r["hidden"].is_empty() and r["stretch"].is_empty())).map(
				func(r: Dictionary) -> Array: return [r["clip"], str(r["kps"]), _names(r["pos_body"]), _names(r["pos_other"], 3), _names(r["hidden"], 3), _names(r["stretch"], 3)]))
		md += "\n"

	md += "## Median and range per moment\n\nEach cell: median (smallest to largest). The median is the middle value when sorted. Times are frames at 60 per second.\n\n"
	var order := ["idle", "basic", "light", "heavy", "ultimate", "light_hit", "heavy_hit", "stagger_start", "stagger_loop", "stagger_recover", "defeat", "revive", "victory", "entrance", "other"]
	var t1: Array = []
	var t2: Array = []
	for m: String in order:
		var mine := rows.filter(func(r: Dictionary) -> bool: return r["moment"] == m)
		if mine.is_empty():
			continue
		var col := func(k: String) -> Array: return mine.map(func(r: Dictionary) -> Variant: return r[k])
		var label := "%s, %d clips" % [m, mine.size()]
		t1.append([label, _stat(col.call("len"), "%.0f"), _stat(col.call("start"), "%.0f"), _stat(col.call("dur"), "%.0f"), _stat(col.call("peak"), "%.1f"),
			_stat(col.call("windup"), "%.0f"), _stat(col.call("settle"), "%.0f"), _stat(col.call("hold"), "%.0f")])
		var turn := func(k: String) -> Array: return mine.map(func(r: Dictionary) -> float: return r["turns"][k])
		t2.append([label, _stat(col.call("still_pct"), "%.0f"), _stat(col.call("hand_jump"), "%.2f"), _stat(col.call("hand_rel"), "%.2f"), _stat(turn.call("UpperArm"), "%.0f"),
			_stat(turn.call("LowerArm"), "%.0f"), _stat(turn.call("Hand"), "%.0f"), _stat(col.call("hips_far"), "%.2f"), _stat(col.call("hips_y"), "%.2f")])
	md += _table(["Moment", "Length", "Burst starts", "Burst lasts", "Peak m/s", "Wind-up", "Settle", "Hold"], t1) + "\n"
	md += _table(["Moment", "Still %", "Hand m in one frame", "Same, from the hips", "Upper arm ° in one frame", "Forearm °", "Hand °", "Hips far m", "Hips up-down m"], t2)

	md += "\n## Totals\n\n"
	md += "- Clips measured: %d. Keys per second stored: %s.\n" % [rows.size(), _counts(rows.map(func(r: Dictionary) -> String: return str(r["kps"])))]
	md += "- Clips with a fast burst: %d.\n" % rows.filter(func(r: Dictionary) -> bool: return r["start"] != null).size()
	md += "- Clips that resize (not just hide) a main body bone: %d. That resize any bone: %d. That hide a bone: %d.\n" % [
		rows.filter(func(r: Dictionary) -> bool: return r["stretch_body"] > 0).size(),
		rows.filter(func(r: Dictionary) -> bool: return not r["stretch"].is_empty()).size(),
		rows.filter(func(r: Dictionary) -> bool: return not r["hidden"].is_empty()).size()]
	md += "- Clips that move a main body bone (not the hips) off its place: %d. That move other bones: %d.\n" % [
		rows.filter(func(r: Dictionary) -> bool: return not r["pos_body"].is_empty()).size(),
		rows.filter(func(r: Dictionary) -> bool: return not r["pos_other"].is_empty()).size()]
	# attacks only: the order of the body parts, and how the burst compares with the rest
	var attacks := rows.filter(func(r: Dictionary) -> bool: return r["moment"] in ["basic", "light", "heavy"] and r["order"] != null)
	var names := ["chest", "upper arm or thigh", "forearm or shin", "hand or foot"]
	md += "- Attacks (basic, light, heavy), peak turn frame minus the hips' peak turn frame:\n"
	for i in 4:
		var d: Array = attacks.map(func(r: Dictionary) -> Variant: return r["order"][i + 1]).filter(func(x: Variant) -> bool: return x != null)
		md += "  - %s: %s; after the hips in %d of %d, same frame in %d, before in %d\n" % [names[i], _stat(d, "%+.0f"),
			d.filter(func(x: int) -> bool: return x > 0).size(), d.size(), d.filter(func(x: int) -> bool: return x == 0).size(), d.filter(func(x: int) -> bool: return x < 0).size()]
	var full := attacks.filter(func(r: Dictionary) -> bool: return not (r["order"] as Array).has(null))
	var in_order := full.filter(func(r: Dictionary) -> bool:
		var o: Array = r["order"]
		return o[0] <= o[1] and o[1] <= o[2] and o[2] <= o[3] and o[3] <= o[4])
	md += "  - full order hips, chest, upper, lower, end (ties allowed): %d of %d attacks\n" % [in_order.size(), full.size()]
	return md


func _counts(a: Array) -> String:
	var c := {}
	for x in a:
		c[x] = int(c.get(x, 0)) + 1
	return ", ".join(PackedStringArray(c.keys().map(func(k: String) -> String: return "%s in %d clips" % [k, c[k]])))

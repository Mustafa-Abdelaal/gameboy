extends SceneTree
## Regression check for import_clip: how close are two clips on the SAME model?
## For each humanoid bone it compares the world rotation at 12 moments and prints the worst angle.
## Usage: tools/godot.sh headless --script res://tools/anim/compare_clips.gd -- \
##   --model=res://x.tscn --lib-a=res://a.res --clip-a=Kiana_Slash --lib-b=res://b.res --clip-b=RT [--max-deg=15]
## Exit 1 if the arms, legs or spine are further apart than --max-deg (default 15) on average.
const PoseLib := preload("res://tools/anim/pose_lib.gd")


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--") and "=" in s:
			var p := s.substr(2).split("=", true, 1)
			a[p[0]] = p[1]
	var model := (load(a["model"]) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	var sk := PoseLib.find_skeleton(model)
	for n in model.find_children("*", "AnimationPlayer", true, false):
		n.get_parent().remove_child(n)
		n.free()
	var la := load(a["lib-a"]) as AnimationLibrary
	var lb := load(a["lib-b"]) as AnimationLibrary
	var aa := la.get_animation(a["clip-a"])
	var bb := lb.get_animation(a["clip-b"])
	var pr := PoseLib.player_root_for(model, sk, aa)
	var ap := AnimationPlayer.new()
	pr.add_child(ap)
	ap.add_animation_library("a", la)
	ap.add_animation_library("b", lb)
	var rig := PoseLib.new()
	rig.setup(sk, "")
	var worst := {}
	var sum := {}
	var steps := 12
	for k in steps + 1:
		var t := minf(aa.length, bb.length) * float(k) / steps
		var q := {}
		for which in ["a", "b"]:
			var nm: String = which + "/" + (a["clip-a"] if which == "a" else a["clip-b"])
			ap.play(nm)
			ap.seek(t, true)
			ap.advance(0.0)
			var g: Array[Quaternion] = []
			for i in sk.get_bone_count():
				var p := sk.get_bone_parent(i)
				var l := sk.get_bone_pose_rotation(i)
				g.append(l if p < 0 else g[p] * l)
			q[which] = g
		for h in rig.hmap:
			if PoseLib._is_finger(h):
				continue
			var i: int = rig.hmap[h]
			var ang := rad_to_deg((q["a"][i] as Quaternion).angle_to(q["b"][i]))
			worst[h] = maxf(worst.get(h, 0.0), ang)
			sum[h] = sum.get(h, 0.0) + ang / (steps + 1)
	var bad := false
	var keys: Array = worst.keys()
	keys.sort()
	var tot := 0.0
	for h in keys:
		print("%-16s mean %5.1f deg   worst %5.1f deg" % [h, sum[h], worst[h]])
		tot += sum[h]
		if sum[h] > float(a.get("max-deg", 15)) and (h.contains("Arm") or h.contains("Leg") or h.begins_with("Spine") or h == "Hips"):
			bad = true
	print("average over bones: %.1f deg. %s" % [tot / keys.size(), "FAIL" if bad else "PASS"])
	quit(1 if bad else 0)

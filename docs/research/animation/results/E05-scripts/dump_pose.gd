extends SceneTree
## E05 research helper (scratch only): per-frame skeleton-space positions of humanoid bones for one clip.
const PoseLib := preload("res://tools/anim/pose_lib.gd")
func _initialize() -> void:
	_main.call_deferred()
func _main() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var p := s.trim_prefix("--").split("=", true, 1)
		a[p[0]] = p[1]
	var model := (load(a["model"]) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	var sk := PoseLib.find_skeleton(model)
	for n in model.find_children("*", "AnimationPlayer", true, false):
		n.get_parent().remove_child(n)
		n.free()
	var lib := load(a["lib"]) as AnimationLibrary
	var anim := lib.get_animation(a["clip"])
	var pr := PoseLib.player_root_for(model, sk, anim)
	var ap := AnimationPlayer.new()
	pr.add_child(ap)
	ap.add_animation_library("x", lib)
	var rig := PoseLib.new()
	rig.setup(sk, "")
	var names := ["Hips","Spine","Chest","UpperChest","Neck","Head","LeftUpperArm","LeftLowerArm","LeftHand","RightUpperArm","RightLowerArm","RightHand","LeftUpperLeg","LeftLowerLeg","LeftFoot","RightUpperLeg","RightLowerLeg","RightFoot"]
	var idx := {}
	for h in names:
		if rig.hmap.has(h):
			idx[h] = rig.hmap[h]
	var out := {"rest": {}, "frames": []}
	for h in idx:
		out["rest"][h] = _v(sk.get_bone_global_rest(idx[h]).origin)
	var n := int(round(anim.length * 60.0))
	ap.play("x/" + a["clip"])
	for f in n + 1:
		ap.seek(f / 60.0, true)
		ap.advance(0.0)
		var fr := {}
		for h in idx:
			fr[h] = _v(sk.get_bone_global_pose(idx[h]).origin)
		out["frames"].append(fr)
	var fa := FileAccess.open(a["out"], FileAccess.WRITE)
	fa.store_string(JSON.stringify(out))
	fa.close()
	print("dumped ", n + 1, " frames, ", idx.size(), " bones")
	quit(0)
func _v(v: Vector3) -> Array:
	return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]

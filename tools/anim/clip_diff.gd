extends "res://tools/anim/move_clip.gd"
## The Godot half of tools/anim/clip_diff.sh (don't run it by hand): where the joints are in two clips at given times.
## `-- res://<job>.json`: {"model", "out", "ours": {"libs": [], "clip", "times": []}, "source": {the same}}.
## Writes metres in the world (x, y, z) and how far chest and head are turned from the rest pose. Reads only.

const JOINTS := ["Hips", "Neck", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm",
	"RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"]
const BodyMeasure := preload("res://tools/anim/body_measure.gd")


func _initialize() -> void:
	_dump.call_deferred()


func _dump() -> void:
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var model := _rig(job["model"]) as Node3D
	if model == null:
		quit(1)
		return
	root.add_child(model)
	var rig := PoseLib.new()
	rig.setup(skel, "")
	var world := skel.global_transform
	var turn := world.basis.orthonormalized()
	var out := {"height": BodyMeasure.measure(model, rig).height}
	for which: String in ["ours", "source"]:
		var spec: Dictionary = job[which]
		var lib: AnimationLibrary = null
		for path: String in spec["libs"]:
			var one := ResourceLoader.load(path) as AnimationLibrary
			if one != null and one.has_animation(spec["clip"]):
				lib = one
				break
		if lib == null:
			printerr("clip_diff: no clip '%s' in %s" % [spec["clip"], ", ".join(spec["libs"])])
			quit(1)
			return
		var anim := lib.get_animation(spec["clip"])
		var frames := []
		for t: float in spec["times"]:
			var time := clampf(t, 0.0, anim.length)
			var frame := {}
			for h: String in JOINTS:
				if not rig.hmap.has(h):
					printerr("clip_diff: the model has no %s bone" % h)
					quit(1)
					return
				var o := world * _global(anim, rig.hmap[h], time).origin
				frame[h] = [o.x, o.y, o.z]
			for h: String in ["Chest", "Head"]:
				var i: int = rig.hmap[h]
				var now := _global(anim, i, time).basis.orthonormalized()
				var q := (turn * now * skel.get_bone_global_rest(i).basis.orthonormalized().inverse() * turn.inverse()).get_rotation_quaternion()
				frame[h + "Turn"] = [q.x, q.y, q.z, q.w]
			frames.append(frame)
		out[which] = {"length": anim.length, "frames": frames}
	var f := FileAccess.open(job["out"], FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	root.remove_child(model)
	model.free()
	quit(0)

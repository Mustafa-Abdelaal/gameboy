extends SceneTree
## Builds one recipe twice into one library, to look at what "motion" (tools/anim/motion.gd) changes:
##   "<name>_before"  the same key poses with "motion" and the feel words taken out, eased the old way
##   "<name>_after"   the recipe as it is written
## It also prints, for both, how the right wrist travels: its top speed, how long the way is compared with the straight
## line between the key places (1.00 = a straight line), and how many frames the head is behind the chest at the hit.
## Usage (headless):
##   tools/godot.sh headless --script res://tools/anim/motion_demo.gd -- --model=res://assets/characters/mannequin/hero_model.tscn \
##     --recipe=res://tools/anim/_test/motion_demo.json --out=res://reports/motion_demo/motion_demo.res [--from=0.7 --to=1.3]

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const Motion := preload("res://tools/anim/motion.gd")
const STEP := 1.0 / 60.0


func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		args[p[0]] = p[1] if p.size() > 1 else "true"
	if not (args.has("model") and args.has("recipe") and args.has("out")):
		printerr("usage: --model=res://x.tscn --recipe=res://x.json --out=res://lib.res [--from=s --to=s]")
		quit(2)
		return
	var after: Variant = PoseLib.load_json(String(args["recipe"]))
	var packed := load(String(args["model"])) as PackedScene
	if after == null or packed == null:
		printerr("motion_demo: cannot read the recipe or the model")
		quit(2)
		return
	var before: Dictionary = (after as Dictionary).duplicate(true)
	before.erase("motion")
	before["interp"] = "eased"
	var feels := Motion.feel_words()
	for ch: String in before["keys"]:
		for key: Array in before["keys"][ch]:
			if key.size() > 0 and key[-1] is String and feels.has(key[-1]) and not PoseLib.EASES.has(key[-1]):
				key.pop_back()
	var model: Node = packed.instantiate()
	var skel := PoseLib.find_skeleton(model)
	var rig := PoseLib.new()
	var err := "no skeleton" if skel == null else rig.setup(skel, "")
	if err != "":
		printerr("motion_demo: ", err)
		quit(2)
		return
	var lib := AnimationLibrary.new()
	var from := float(args.get("from", 0.0))
	var to := float(args.get("to", float(after["length"])))
	for pair: Array in [["before", before], ["after", after]]:
		var res: Dictionary = rig.build(pair[1], PoseLib.default_skel_path(model, skel), false)
		if res.has("error"):
			printerr("motion_demo: ", pair[0], ": ", res["error"])
			quit(1)
			return
		var anim: Animation = res["anim"]
		lib.add_animation("%s_%s" % [after["name"], pair[0]], anim)
		print("%-6s %s" % [pair[0], _wrist(rig, skel, anim, from, to)])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(String(args["out"]).get_base_dir()))
	var saved := ResourceSaver.save(lib, String(args["out"]))
	print("saved ", args["out"], " err=", saved)
	model.free()
	quit(0 if saved == OK else 2)


## Where a bone is in the skeleton at one time of a clip (only turns and the hips' place are read).
func _at(skel: Skeleton3D, anim: Animation, bone: int, time: float) -> Transform3D:
	var at := Transform3D.IDENTITY
	while bone >= 0:
		var local := skel.get_bone_rest(bone)
		for i in anim.get_track_count():
			if String(anim.track_get_path(i).get_concatenated_subnames()) != skel.get_bone_name(bone):
				continue
			if anim.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				local.basis = Basis(anim.rotation_track_interpolate(i, time))
			elif anim.track_get_type(i) == Animation.TYPE_POSITION_3D:
				local.origin = anim.position_track_interpolate(i, time)
		at = local * at
		bone = skel.get_bone_parent(bone)
	return at


func _wrist(rig: RefCounted, skel: Skeleton3D, anim: Animation, from: float, to: float) -> String:
	var hand: int = rig.hmap.get("RightHand", -1)
	var head: int = rig.hmap.get("Head", -1)
	var chest: int = rig.hmap.get("Chest", -1)
	if hand < 0:
		return "(no right hand bone)"
	var way := 0.0
	var top := 0.0
	var turn := {head: [0.0, 0.0], chest: [0.0, 0.0]}    # bone -> [fastest turn a frame, its time]
	var was := _at(skel, anim, hand, from).origin
	var first := was
	var t := from + STEP
	while t <= to + 0.0001:
		var now := _at(skel, anim, hand, t).origin
		way += was.distance_to(now)
		top = maxf(top, was.distance_to(now) / STEP)
		was = now
		for b: int in turn:
			if b < 0:
				continue
			var a := _at(skel, anim, b, t - STEP).basis.get_rotation_quaternion()
			var moved := a.angle_to(_at(skel, anim, b, t).basis.get_rotation_quaternion())
			if moved > turn[b][0]:
				turn[b] = [moved, t]
		t += STEP
	return "right wrist %.2f to %.2f s: way %.2f m, straight line %.2f m (ratio %.2f), top speed %.1f m/s; fastest turn: chest at %.3f s, head at %.3f s" % [
		from, to, way, first.distance_to(was), way / maxf(first.distance_to(was), 0.001), top, turn[chest][1], turn[head][1]]

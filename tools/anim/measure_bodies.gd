extends SceneTree
## Measures each character's body once (rest pose) and writes content/body_profiles/<id>.tres
## (class BodyProfile), with its body type from content/body_profiles/body_types.tres.
## See docs/pipeline/body-profiles.md. Use tools/anim/measure_bodies.sh. Args after "--":
##   [--characters=welt,saber]  (default: every pipeline/<id> folder that has a model scene)
##   [--dry-run=1]              (print the table only, write nothing)
##   [--out-dir=res://...]      (write the profiles somewhere else, e.g. a scratch folder)

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const BodyMeasure := preload("res://tools/anim/body_measure.gd")
const OUT_DIR := "res://content/body_profiles"
const TYPES_PATH := "res://content/body_profiles/body_types.tres"


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var ids := PackedStringArray()
	if args.has("characters"):
		ids = String(args["characters"]).split(",", false)
	else:
		for d in DirAccess.get_directories_at("res://pipeline"):
			if find_model(d) != "":
				ids.append(d)
	var types := ResourceLoader.load(TYPES_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as BodyTypes
	if types == null:
		printerr("measure_bodies: cannot load %s" % TYPES_PATH)
		quit(1)
		return
	var out_dir := String(args.get("out-dir", OUT_DIR))
	var dry := args.has("dry-run")
	var failed := 0
	print("| Character | Height | Hips | Hip joints | Ankles | Leg | Arm | Hand | Shoulders | Hip width | Torso | Head | Type |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for cid in ids:
		var model := find_model(cid)
		if model == "":
			printerr("measure_bodies: no model scene for %s" % cid)
			failed += 1
			continue
		var n := (load(model) as PackedScene).instantiate() as Node3D
		root.add_child(n)
		await process_frame
		var sk := PoseLib.find_skeleton(n)
		var rig = PoseLib.new()
		var err: String = "no skeleton" if sk == null else rig.setup(sk, "")
		if err != "":
			printerr("measure_bodies: %s: %s" % [cid, err])
			failed += 1
			n.queue_free()
			continue
		sk.reset_bone_poses()
		var bp: BodyProfile = BodyMeasure.measure(n, rig)
		bp.id = StringName(cid)
		bp.model_scene = model
		bp.body_type = types.classify(bp)
		print("| %s | %.3f | %.3f | %.3f | %.3f | %.3f | %.3f | %.3f | %.3f | %.3f | %.3f | %.3f | %s |" % [
			cid, bp.height, bp.hips_height, bp.hip_joint_height, bp.ankle_height, bp.leg_length,
			bp.arm_length, bp.hand_length, bp.shoulder_width, bp.hip_width, bp.torso_length,
			bp.head_height, bp.body_type])
		print("  shares of hips height: shoulders %.3f  arms %.3f" % [bp.shoulder_share(), bp.arm_share()])
		var problems := bp.validate()
		if not problems.is_empty():
			printerr("measure_bodies: %s: %s" % [cid, "; ".join(problems)])
			failed += 1
		elif not dry:
			_round(bp)
			var path := "%s/%s.tres" % [out_dir, cid]
			var before := "%s/%s.tres" % [OUT_DIR, cid]  # the floor fields belong to measure_soles.sh: keep them
			if ResourceLoader.exists(before):
				var old := ResourceLoader.load(before, "", ResourceLoader.CACHE_MODE_IGNORE) as BodyProfile
				bp.floor_offset = old.floor_offset
				bp.floats = old.floats
			var serr := ResourceSaver.save(bp, path)
			if serr != OK:
				printerr("measure_bodies: could not save %s (error %d)" % [path, serr])
				failed += 1
		n.queue_free()
		await process_frame
	print("MEASURED %d, failed %d" % [ids.size() - failed, failed])
	quit(1 if failed > 0 else 0)


## Millimetres are plenty, and short numbers keep the .tres files readable.
func _round(bp: BodyProfile) -> void:
	for f in ["height", "hips_height", "hip_joint_height", "ankle_height", "leg_length", "arm_length",
			"hand_length", "shoulder_width", "hip_width", "torso_length", "head_height"]:
		bp.set(f, snappedf(float(bp.get(f)), 0.001))


static func find_model(cid: String) -> String:
	for p in ["res://assets/characters/%s/%s_model.tscn" % [cid, cid], "res://assets/characters/%s_model.tscn" % cid]:
		if ResourceLoader.exists(p):
			return p
	return ""

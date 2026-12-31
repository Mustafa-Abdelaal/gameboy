extends RefCounted
## Poses a hero's model through a finished clip and runs every kind of check in CHECKS on each sampled pose
## (clip_check.gd runs it over a hero's libraries, tests use it directly).
## A new kind of check: a script with the functions described in joint_check.gd, added to CHECKS.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const CHECKS: Array[GDScript] = [preload("res://tools/anim/joint_check.gd"), preload("res://tools/anim/inside_check.gd")]

var rig: RefCounted
var skel: Skeleton3D
var checks: Array = []
var fps := 60.0


## Sets the checks up on a hero's model. "" or what is wrong.
func load_model(model: Node) -> String:
	skel = PoseLib.find_skeleton(model)
	if skel == null:
		return "the model has no skeleton"
	rig = PoseLib.new()
	var err: String = rig.setup(skel, "")
	if err != "":
		return err
	checks = []
	for script in CHECKS:
		var check: RefCounted = script.new()
		err = check.setup(rig, model)
		if err != "":
			return err
		checks.append(check)
		if check.get("lim") is Dictionary:
			fps = float(check.lim.get("sample_fps", fps))
	return ""


## Every fault of one clip, from all checks. name: the clip's "library/name", for checks that care (a `clip` var).
func check_clip(anim: Animation, name := "") -> Array:
	var rot := {}
	var pos := {}
	for ti in anim.get_track_count():
		var bone := skel.find_bone(String(anim.track_get_path(ti).get_concatenated_subnames()))
		if bone < 0:
			continue
		if anim.track_get_type(ti) == Animation.TYPE_ROTATION_3D:
			rot[bone] = ti
		elif anim.track_get_type(ti) == Animation.TYPE_POSITION_3D:
			pos[bone] = ti
	for check in checks:
		if "clip" in check:
			check.clip = name
		check.start(anim)
	var n: int = rig.n_bones
	var g: Array = []
	g.resize(n)
	var steps := int(ceil(anim.length * fps))
	for si in steps + 1:
		var t := minf(si / fps, anim.length)
		for i in n:
			var rest: Transform3D = rig.rest_local[i]
			var q: Quaternion = anim.rotation_track_interpolate(rot[i], t) if rot.has(i) else rest.basis.get_rotation_quaternion()
			var o: Vector3 = anim.position_track_interpolate(pos[i], t) * skel.motion_scale if pos.has(i) else rest.origin
			var local := Transform3D(Basis(q), o)
			g[i] = local if rig.parent[i] < 0 else g[rig.parent[i]] * local
		for check in checks:
			check.sample(t, g)
	var faults: Array = []
	for check in checks:
		faults.append_array(check.finish())
	return faults

extends SceneTree
## Finds the moments an attack clip lands its blows ("hit marks"), headless.
## Use tools/anim/detect_hits.sh. Args after "--":
##   --model=res://x.tscn         the model scene (its AnimationPlayer or --lib supplies the clips)
##   --clip=Sword_Attack[,a,b]    clip name(s) as the skin uses them (library/Clip)
##   [--lib=res://lib.res]        an AnimationLibrary; the part of the clip before "/" is its name
##   [--hits=N]                   keep the N strongest candidates (default: all above the threshold)
##   [--min-score=0.15]           the threshold itself (default MIN_SCORE; lower it to find a weak second blow)
##   [--write --character=<id>]   store the marks in content/clip_marks/<id>.tres (stock/... clips
##                                go to _stock.tres by themselves)
## Method: sample at 60 fps the world position of both hands, both feet and a held weapon's
## Muzzle (if any), relative to the hips. A hit is a speed peak followed by a sharp slowdown
## (the strike lands and stops); its time is the frame of the sharpest slowdown. Prints times
## and scores (the slowdown as a share of the clip's top speed).

const SAMPLE_FPS := 60.0
## A candidate must lose this much speed (share of the clip's top speed) right after its peak.
const MIN_SCORE := 0.3
## Seconds after a peak in which the slowdown is looked for.
const DROP_WINDOW := 0.15
## Candidates closer than this (seconds) are one blow; the strongest stays.
const MERGE_WITHIN := 0.12
const TRACKED := ["hand_r", "hand_l", "foot_r", "foot_l", "righthand", "lefthand", "rightfoot", "leftfoot"]
var _debug := false
var _min_score := MIN_SCORE
const HIP_NAMES := ["pelvis", "hips", "hip"]


func _initialize() -> void:
	_run.call_deferred()


func _args() -> Dictionary:
	var r := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var p := a.substr(2).split("=", true, 1)
			r[p[0]] = p[1] if p.size() > 1 else "true"
	return r


func _run() -> void:
	var args := _args()
	_debug = args.has("debug")
	_min_score = float(args.get("min-score", MIN_SCORE))
	var scene := load(String(args.get("model", ""))) as PackedScene
	if scene == null or not args.has("clip"):
		printerr("detect_hits: need --model=res://... and --clip=Name")
		quit(2)
		return
	var model: Node3D = scene.instantiate()
	root.add_child(model)
	var skeleton := _find_skeleton(model)
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null:
		player = AnimationPlayer.new()
		model.add_child(player)
		player.root_node = player.get_path_to(model)
	if args.has("lib"):
		var lib := load(String(args["lib"])) as AnimationLibrary
		for clip_key in String(args["clip"]).split(","):
			var lib_name := clip_key.get_slice("/", 0) if "/" in clip_key else ""
			if not player.has_animation_library(lib_name):
				player.add_animation_library(lib_name, lib)
	if skeleton == null:
		printerr("detect_hits: model has no Skeleton3D")
		quit(2)
		return
	var points := _tracked_bones(skeleton)
	var hips := _hip_bone(skeleton)
	var muzzle := model.find_child("Muzzle", true, false) as Node3D
	var failed := false
	for clip_key in String(args["clip"]).split(","):
		if not player.has_animation(clip_key):
			printerr("detect_hits: clip %s not found. Clips: %s" % [clip_key, ", ".join(player.get_animation_list())])
			failed = true
			continue
		var hits := _detect(player, skeleton, points, hips, muzzle, clip_key, int(args.get("hits", 0)))
		if args.has("write") and not hits.is_empty():
			_write(String(args.get("character", "")), clip_key, hits)
	quit(1 if failed else 0)


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for c in node.get_children():
		var s := _find_skeleton(c)
		if s != null:
			return s
	return null


func _tracked_bones(skeleton: Skeleton3D) -> Array[int]:
	var out: Array[int] = []
	for i in skeleton.get_bone_count():
		var key := skeleton.get_bone_name(i).to_lower().replace("_", "").replace(".", "")
		for want in TRACKED:
			if key == String(want).replace("_", ""):
				out.append(i)
	return out


func _hip_bone(skeleton: Skeleton3D) -> int:
	for i in skeleton.get_bone_count():
		if skeleton.get_bone_name(i).to_lower() in HIP_NAMES:
			return i
	return 0


func _world(skeleton: Skeleton3D, bone: int) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin


## Prints and returns the hit times (ascending) of one clip.
func _detect(player: AnimationPlayer, skeleton: Skeleton3D, points: Array[int], hips: int, muzzle: Node3D, clip: String, wanted: int) -> PackedFloat32Array:
	var anim := player.get_animation(clip)
	var steps := int(ceil(anim.length * SAMPLE_FPS)) + 1
	var tracks := points.size() + (1 if muzzle != null else 0)
	var pos: Array = []  # per tracked point: Array[Vector3] over time
	for k in tracks:
		pos.append([])
	player.play(clip)
	for step in steps:
		player.seek(minf(float(step) / SAMPLE_FPS, anim.length), true)
		skeleton.force_update_all_bone_transforms()
		var hip := _world(skeleton, hips)
		for k in points.size():
			pos[k].append(_world(skeleton, points[k]) - hip)
		if muzzle != null:
			pos[points.size()].append(muzzle.global_position - hip)
	player.stop()
	# Speeds (metres per second), lightly smoothed.
	var speed: Array = []
	var top := 0.0
	for k in tracks:
		var v := PackedFloat32Array()
		v.append(0.0)
		for i in range(1, steps):
			v.append((pos[k][i] - pos[k][i - 1]).length() * SAMPLE_FPS)
		var sm := PackedFloat32Array()
		for i in steps:
			sm.append((v[maxi(i - 1, 0)] + v[i] + v[mini(i + 1, steps - 1)]) / 3.0)
			top = maxf(top, sm[i])
		speed.append(sm)
	if _debug:
		var line := ""
		for i in range(0, steps, 3):
			var m := 0.0
			for k in tracks:
				m = maxf(m, speed[k][i])
			line += "%.2f:%.1f " % [float(i) / SAMPLE_FPS, m]
		print("  speed (s:m/s, max over points) ", line)
	# Candidates: local speed peaks and the sharpest slowdown right after them.
	var window := int(DROP_WINDOW * SAMPLE_FPS)
	var found: Array = []  # [time, score]
	for k in tracks:
		var sp: PackedFloat32Array = speed[k]
		for i in range(1, steps - 1):
			if sp[i] < sp[i - 1] or sp[i] <= sp[i + 1] or sp[i] < top * _min_score:
				continue
			var low := sp[i]
			var at := i
			var worst_drop := 0.0
			for j in range(i + 1, mini(i + window, steps - 1) + 1):
				var drop := sp[j - 1] - sp[j]
				if drop > worst_drop:
					worst_drop = drop
					at = j
				low = minf(low, sp[j])
			var score := (sp[i] - low) / maxf(top, 0.0001)
			if score >= _min_score:
				found.append([float(at) / SAMPLE_FPS, score])
	found.sort_custom(func(a, b): return a[1] > b[1])
	var kept: Array = []
	for c in found:
		var clash := false
		for o in kept:
			if absf(o[0] - c[0]) < MERGE_WITHIN:
				clash = true
		if not clash:
			kept.append(c)
	if wanted > 0 and kept.size() > wanted:
		kept = kept.slice(0, wanted)
	kept.sort_custom(func(a, b): return a[0] < b[0])
	print("detect_hits: %s  length %.2fs  top speed %.2f m/s  tracked %d points" % [clip, anim.length, top, tracks])
	var out := PackedFloat32Array()
	for c in kept:
		print("  hit at %.3f s  score %.2f" % [c[0], c[1]])
		out.append(snappedf(c[0], 0.001))
	if kept.is_empty():
		print("  no hit found (try a lower threshold or check the clip)")
	return out


func _write(character: String, clip: String, hits: PackedFloat32Array) -> void:
	var file_id := "_stock" if clip.begins_with("stock/") else character
	if file_id.is_empty():
		printerr("detect_hits: --write needs --character=<id>")
		return
	var path := "res://content/clip_marks/%s.tres" % file_id
	var res: ClipMarks
	if ResourceLoader.exists(path):
		res = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as ClipMarks
	else:
		res = ClipMarks.new()
		res.id = StringName(file_id)
		res.character_id = StringName(file_id)
		res.extra_hit_gap = 0.12
	res.marks[clip] = hits
	var err := ResourceSaver.save(res, path)
	print("  wrote %s (%s)" % [path, "ok" if err == OK else "error %d" % err])

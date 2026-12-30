extends SceneTree
## Close-up strip of the face in several expressions (invisible capture, see tools/anim/face_sheet.sh).
## Args after "--": --model=res://x.tscn --lib=res://face.res --clips=neutral,hurt@0.5,smile --out=<png>
##   [--views=front,three] [--zoom=1] [--look=0.07 (metres above the head bone)] [--base=<clip name in the face library, played first as the base>]
## --mouth=<skin id> --say=<voice file of the hero, no .wav>: the speaking mouth, through the game's own FacePlayer.
## A column is then "<expression>/<share>": the face holds the expression, at the moment of that line where the mouth
## is nearest to <share> open (0 = no line sounds). --lib is still given, for the framing.
## A clip name may carry "@seconds" (the moment shown); without it the last pose of the clip is shown.
## One row per view, one column per clip.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const CELL := Vector2i(300, 360)
const FOV := 18.0
const DISTANCE := 1.0
## The camera looks a bit above the head bone (the head bone sits at the neck).
const LOOK_UP := 0.07
const STAGE := "res://content/stages/dirt_duel.tres"
const KEY_YAW := 35.0
const BACKDROP := Color(0.16, 0.18, 0.24)
var look_up := LOOK_UP


func _initialize() -> void:
	_run.call_deferred()


func _args() -> Dictionary:
	var r := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			r[p[0]] = p[1]
	return r


func _run() -> void:
	var args := _args()
	var clips: PackedStringArray = String(args["clips"]).split(",")
	var views: PackedStringArray = String(args.get("views", "front,three")).split(",")
	var zoom := float(args.get("zoom", 1.0))
	look_up = float(args.get("look", LOOK_UP))
	var vp := SubViewport.new()
	vp.size = CELL
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	# The battle's own light: the arena's environment and lighting preset, with the key light turned to the face.
	var stage := load(STAGE) as StageData
	var world := Node3D.new()
	var we := WorldEnvironment.new()
	var light := DirectionalLight3D.new()
	vp.add_child(world)
	vp.add_child(we)
	vp.add_child(light)
	StageBuilder.build(stage, world, we, light)
	var director := LightingDirector.new()
	vp.add_child(director)
	director.bind(we, light, world)
	director.set_base(stage.lighting)
	light.rotation_degrees = Vector3(stage.lighting.key_angle_degrees.x, KEY_YAW, 0.0)
	we.environment.background_mode = Environment.BG_COLOR  # a flat backdrop, so the face is all there is to look at
	we.environment.background_color = BACKDROP
	world.visible = false
	var model: Node3D = (load(String(args["model"])) as PackedScene).instantiate()
	vp.add_child(model)
	var skel := PoseLib.find_skeleton(model)
	var lib := load(String(args["lib"])) as AnimationLibrary
	if skel == null or lib == null:
		printerr("face_sheet: need a model with a skeleton and a library")
		quit(1)
		return
	var own := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var own_root: Node = own.get_node(own.root_node) if own != null else null
	var mouth: FacePlayer = null
	if args.has("mouth"):
		var ids: Array[StringName] = [StringName(args["mouth"])]
		mouth = FacePlayer.create(model, ids)
		if mouth == null:
			printerr("face_sheet: no face for ", args["mouth"])
			quit(1)
			return
		mouth.set_process(false)
	for n in model.find_children("*", "AnimationPlayer", true, false):
		n.get_parent().remove_child(n)
		n.free()
	var first := lib.get_animation(StringName(clips[0].get_slice("@", 0).get_slice("/", 0)))
	var proot := PoseLib.player_root_for(model, skel, first)
	if own_root != null and _all_resolve(own_root, first):
		proot = own_root      # bones and face shapes in one library: both are named from the body player's root
	if proot == null and first.get_track_count() > 0 and first.track_get_type(0) == Animation.TYPE_BLEND_SHAPE:
		proot = own_root      # face shapes (face_shapes.gd): the tracks name meshes, from the body player's root
	if proot == null:
		printerr("face_sheet: the track paths do not resolve on this model")
		quit(1)
		return
	var ap := AnimationPlayer.new()
	proot.add_child(ap)
	ap.add_animation_library("", lib)
	# The battle's cartoon look, so the ink outline is judged too.
	var preset: ToonPreset
	var skin_path := "res://content/skins/%s_default.tres" % String(args["model"]).get_base_dir().get_file()
	if not ResourceLoader.exists(skin_path):  # an outfit: assets/.../skins/<look>/<skin id>_model.tscn
		skin_path = "res://content/skins/%s.tres" % String(args["model"]).get_file().trim_suffix("_model.tscn")
	if ResourceLoader.exists(skin_path):
		preset = (load(skin_path) as SkinData).worn().toon_preset
	var toon: Array[MeshInstance3D] = ToonLook.apply(model.find_children("*", "MeshInstance3D", true, false), preset)
	var head := skel.find_bone("Head")
	var cam := Camera3D.new()
	cam.fov = FOV
	vp.add_child(cam)
	cam.current = true
	var sheet := Image.create(CELL.x * clips.size(), CELL.y * views.size(), false, Image.FORMAT_RGB8)
	for c in clips.size():
		if mouth != null:
			_say(mouth, String(args["mouth"]), String(args["say"]), clips[c])
		else:
			var name := StringName(clips[c].get_slice("@", 0))
			var anim := lib.get_animation(name)
			var t := anim.length - 0.001
			if "@" in clips[c]:
				t = float(clips[c].get_slice("@", 1))
			ap.play(name)
			ap.seek(t, true)
			ap.pause()
		await process_frame
		if preset != null and head >= 0:  # what CombatantView does every tick, for the shade on the face
			var vectors := ToonLook.head_vectors(skel, head, preset.head_forward_axis, preset.head_right_axis)
			for mesh in toon:
				mesh.set_instance_shader_parameter("head_forward", vectors[0])
				mesh.set_instance_shader_parameter("head_right", vectors[1])
		var center := (skel.global_transform * skel.get_bone_global_pose(head)).origin + Vector3(0, look_up, 0)
		for v in views.size():
			var dir := Vector3(0, 0, 1)
			if views[v] == "three":
				dir = Vector3(0.55, 0.05, 0.83).normalized()
			elif views[v] == "right25":
				dir = Vector3(-0.42, 0.0, 0.91).normalized()      # 25 degrees towards the character's right
			cam.position = center + dir * DISTANCE / zoom
			cam.look_at(center, Vector3.UP)
			await process_frame
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(c * CELL.x, v * CELL.y))
	var err := sheet.save_png(String(args["out"]))
	print("face_sheet ", args["out"], " err=", err)
	quit(0 if err == OK else 1)


## One column of the speaking sheet, "<expression>/<share open>".
func _say(face: FacePlayer, skin: String, line: String, column: String) -> void:
	var hero := skin.trim_suffix("_default")
	var timings := load("res://content/audio/mouth/%s.tres" % hero) as MouthTimings
	var path := timings.folder + line + ".wav"
	var want := float(column.get_slice("/", 1))
	var at := 0.0
	var steps: PackedFloat32Array = timings.lines[line]
	for i in steps.size():
		if absf(steps[i] - want) < absf(timings.open_at(path, at) - want):
			at = i * timings.step
	face.voice_now = func() -> Array: return [path, at] if want > 0.0 else ["", 0.0]
	face.hold(StringName(column.get_slice("/", 0)), true)
	face.tick(1.0)
	face.speak(1.0)
	print("%s: %s at %.2f s, mouth %.2f" % [column, line, at, timings.open_at(path, at) if want > 0.0 else 0.0])


func _all_resolve(from: Node, anim: Animation) -> bool:
	for t in anim.get_track_count():
		if from.get_node_or_null(NodePath(String(anim.track_get_path(t).get_concatenated_names()))) == null:
			return false
	return true

extends SceneTree
## Close-up strip of the face in several expressions (invisible capture, see tools/anim/face_sheet.sh).
## Args after "--": --model=res://x.tscn --lib=res://face.res --clips=neutral,hurt@0.5,smile --out=<png>
##   [--views=front,three] [--zoom=1] [--look=0.07 (metres above the head bone)] [--base=<clip name in the face library, played first as the base>]
## A clip name may carry "@seconds" (the moment shown); without it the last pose of the clip is shown.
## One row per view, one column per clip.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const CELL := Vector2i(300, 360)
const FOV := 18.0
const DISTANCE := 1.0
## The camera looks a bit above the head bone (the head bone sits at the neck).
const LOOK_UP := 0.07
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
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.55, 0.62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-25, 20, 0)
	vp.add_child(light)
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
	for n in model.find_children("*", "AnimationPlayer", true, false):
		n.get_parent().remove_child(n)
		n.free()
	var first := lib.get_animation(StringName(clips[0].get_slice("@", 0)))
	var proot := PoseLib.player_root_for(model, skel, first)
	if proot == null and first.get_track_count() > 0 and first.track_get_type(0) == Animation.TYPE_BLEND_SHAPE:
		proot = own_root      # face shapes (face_shapes.gd): the tracks name meshes, from the body player's root
	if proot == null:
		printerr("face_sheet: the track paths do not resolve on this model")
		quit(1)
		return
	var ap := AnimationPlayer.new()
	proot.add_child(ap)
	ap.add_animation_library("", lib)
	var head := skel.find_bone("Head")
	var cam := Camera3D.new()
	cam.fov = FOV
	vp.add_child(cam)
	cam.current = true
	var sheet := Image.create(CELL.x * clips.size(), CELL.y * views.size(), false, Image.FORMAT_RGB8)
	for c in clips.size():
		var name := StringName(clips[c].get_slice("@", 0))
		var anim := lib.get_animation(name)
		var t := anim.length - 0.001
		if "@" in clips[c]:
			t = float(clips[c].get_slice("@", 1))
		ap.play(name)
		ap.seek(t, true)
		ap.pause()
		await process_frame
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

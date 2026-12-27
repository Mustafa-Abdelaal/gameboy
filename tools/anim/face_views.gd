extends SceneTree
## Close-ups of heroes' faces from the front, three-quarter and side, one PNG per hero, face and view, in one film job.
## (face_sheet.gd shows one hero and has no side view; the side is where a pushed-out mouth shows.)
## Run: CAPTURE_GPU=1 tools/heavy.sh tools/capture_clip_script.sh <abs path>/tools/anim/face_views.gd --out=/absolute/folder --heroes=<spec>,<spec>...
## A spec is id[:zoom[:look[:label:res://face_library.res]]]; look = metres above the head bone. Files: <out>/<label>/<face>_<view>.png
## Optional: --clips=neutral,shout (default: every face of the library), --views=front,three,side

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const CELL := Vector2i(360, 420)
const FOV := 18.0
const DISTANCE := 1.0
## The camera looks a bit above the head bone (the head bone sits at the neck).
const LOOK_UP := 0.055
const ZOOM := 1.35
const DIRECTIONS := {"front": Vector3(0, 0, 1), "three": Vector3(0.55, 0.05, 0.83), "side": Vector3(1, 0, 0.02)}
const STAGE := "res://content/stages/dirt_duel.tres"
const KEY_YAW := 35.0
const BACKDROP := Color(0.16, 0.18, 0.24)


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
	var views: PackedStringArray = String(args.get("views", "front,three,side")).split(",")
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
	var cam := Camera3D.new()
	cam.fov = FOV
	vp.add_child(cam)
	cam.current = true
	for spec: String in String(args["heroes"]).split(","):
		await _film(vp, cam, spec, views, args)
	quit(0)


func _film(vp: SubViewport, cam: Camera3D, spec: String, views: PackedStringArray, args: Dictionary) -> void:
	var p := spec.split(":", true, 4)
	var id := p[0]
	var zoom := float(p[1]) if p.size() > 1 and p[1] != "" else ZOOM
	var look_up := float(p[2]) if p.size() > 2 and p[2] != "" else LOOK_UP
	var label := p[3] if p.size() > 3 else id
	var lib_path := p[4] if p.size() > 4 else "res://assets/characters/%s/%s_face.res" % [id, id]
	var model: Node3D = (load("res://assets/characters/%s/%s_model.tscn" % [id, id]) as PackedScene).instantiate()
	vp.add_child(model)
	var skel := PoseLib.find_skeleton(model)
	var lib := load(lib_path) as AnimationLibrary
	if skel == null or lib == null:
		printerr("face_sheet: need a model with a skeleton and a library")
		model.free()
		return
	var own := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var own_root: Node = own.get_node(own.root_node) if own != null else null
	for n in model.find_children("*", "AnimationPlayer", true, false):
		n.get_parent().remove_child(n)
		n.free()
	var clips: PackedStringArray = String(args["clips"]).split(",") if args.has("clips") else PackedStringArray(lib.get_animation_list())
	var first := lib.get_animation(StringName(clips[0]))
	var proot := PoseLib.player_root_for(model, skel, first)
	if own_root != null and _all_resolve(own_root, first):
		proot = own_root      # bones and face shapes in one library: both are named from the body player's root
	if proot == null and first.get_track_count() > 0 and first.track_get_type(0) == Animation.TYPE_BLEND_SHAPE:
		proot = own_root      # face shapes (face_shapes.gd): the tracks name meshes, from the body player's root
	if proot == null:
		printerr("face_sheet: the track paths do not resolve on this model")
		model.free()
		return
	var ap := AnimationPlayer.new()
	proot.add_child(ap)
	ap.add_animation_library("", lib)
	# The battle's cartoon look, so the ink outline is judged too.
	var preset: ToonPreset
	var skin_path := "res://content/skins/%s_default.tres" % id
	if ResourceLoader.exists(skin_path):
		preset = (load(skin_path) as SkinData).worn().toon_preset
	var toon: Array[MeshInstance3D] = ToonLook.apply(model.find_children("*", "MeshInstance3D", true, false), preset)
	var head := skel.find_bone("Head")
	var out := "%s/%s" % [String(args["out"]), label]
	DirAccess.make_dir_recursive_absolute(out)
	# A clip only names the face shapes it moves: put the rest back, or one face's mouth stays on the next.
	var rest := {}
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := n as MeshInstance3D
		var values: Array[float] = []
		for i in mesh.get_blend_shape_count():
			values.append(mesh.get_blend_shape_value(i))
		rest[mesh] = values
	for clip: String in clips:
		for mesh: MeshInstance3D in rest:
			for i: int in rest[mesh].size():
				mesh.set_blend_shape_value(i, rest[mesh][i])
		if not lib.has_animation(StringName(clip)):
			continue
		var anim := lib.get_animation(StringName(clip))
		skel.reset_bone_poses()
		ap.play(StringName(clip))
		ap.seek(anim.length - 0.001, true)
		ap.pause()
		await process_frame
		if preset != null and head >= 0:
			var vectors := ToonLook.head_vectors(skel, head, preset.head_forward_axis, preset.head_right_axis)
			for mesh in toon:
				mesh.set_instance_shader_parameter("head_forward", vectors[0])
				mesh.set_instance_shader_parameter("head_right", vectors[1])
		var center := (skel.global_transform * skel.get_bone_global_pose(head)).origin + Vector3(0, look_up, 0)
		for view: String in views:
			var aim := center + Vector3(0, 0, 0.03 if view == "side" else 0.0)
			cam.position = aim + (DIRECTIONS[view] as Vector3).normalized() * DISTANCE / zoom
			cam.look_at(aim, Vector3.UP)
			await process_frame
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.save_png("%s/%s_%s.png" % [out, clip, view])
	print("FACE VIEWS %s: %d faces" % [label, clips.size()])
	model.free()


func _all_resolve(from: Node, anim: Animation) -> bool:
	for t in anim.get_track_count():
		if from.get_node_or_null(NodePath(String(anim.track_get_path(t).get_concatenated_names()))) == null:
			return false
	return true

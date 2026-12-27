extends SceneTree
## Large close-ups of Kenshiro's face from the front, three-quarter and side: one PNG per face and view.
## (tools/anim/face_sheet.gd has no side view, and the side is where a pushed-out mouth shows.)
## Run: CAPTURE_GPU=1 tools/heavy.sh tools/capture_clip_script.sh ~/gameboy-work/helper-5/pipeline/kenshiro/face_views.gd \
##        --out=/absolute/folder [--clips=shout,angry] [--lib=res://...res] [--views=front,three,side] [--plain=1 (no outline)]

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const MODEL := "res://assets/characters/kenshiro/kenshiro_model.tscn"
const SKIN := "res://content/skins/kenshiro_default.tres"
const FACE := "res://assets/characters/kenshiro/kenshiro_face.res"
const STAGE := "res://content/stages/dirt_duel.tres"
const CELL := Vector2i(480, 560)
const FOV := 18.0
const DISTANCE := 0.92
const LOOK_UP := 0.045
const KEY_YAW := 35.0
const BACKDROP := Color(0.16, 0.18, 0.24)
const DIRECTIONS := {
	"front": Vector3(0, 0, 1), "three": Vector3(0.62, 0.03, 0.78), "side": Vector3(1, 0, 0.02),
	"low": Vector3(0.0, -0.35, 0.94),
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			args[p[0]] = p[1]
	var lib := load(String(args.get("lib", FACE))) as AnimationLibrary
	var clips: PackedStringArray = String(args["clips"]).split(",") if args.has("clips") else PackedStringArray(lib.get_animation_list())
	var views: PackedStringArray = String(args.get("views", "front,three,side")).split(",")
	ToonLook.outline_allowed = not args.has("plain")
	var vp := SubViewport.new()
	vp.size = CELL
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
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
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = BACKDROP
	world.visible = false
	var model := (load(MODEL) as PackedScene).instantiate() as Node3D
	vp.add_child(model)
	var skel := PoseLib.find_skeleton(model)
	for n in model.find_children("*", "AnimationPlayer", true, false):
		n.get_parent().remove_child(n)
		n.free()
	var ap := AnimationPlayer.new()
	PoseLib.player_root_for(model, skel, lib.get_animation(StringName(clips[0]))).add_child(ap)
	ap.add_animation_library("", lib)
	var preset := (load(SKIN) as SkinData).worn().toon_preset
	var toon: Array[MeshInstance3D] = ToonLook.apply(model.find_children("*", "MeshInstance3D", true, false), preset)
	var head := skel.find_bone("Head")
	var cam := Camera3D.new()
	cam.fov = FOV
	vp.add_child(cam)
	cam.current = true
	var out := String(args["out"])
	DirAccess.make_dir_recursive_absolute(out)
	for clip in clips:
		skel.reset_bone_poses()
		ap.play(StringName(clip))
		ap.seek(0.4, true)
		ap.pause()
		await process_frame
		var vectors := ToonLook.head_vectors(skel, head, preset.head_forward_axis, preset.head_right_axis)
		for mesh in toon:
			mesh.set_instance_shader_parameter("head_forward", vectors[0])
			mesh.set_instance_shader_parameter("head_right", vectors[1])
		var center := (skel.global_transform * skel.get_bone_global_pose(head)).origin + Vector3(0, LOOK_UP, 0.03)
		for view in views:
			cam.position = center + (DIRECTIONS[view] as Vector3).normalized() * DISTANCE
			cam.look_at(center, Vector3.UP)
			await process_frame
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.save_png("%s/%s_%s.png" % [out, clip, view])
	print("FACE VIEWS %d faces, %d views" % [clips.size(), views.size()])
	quit()

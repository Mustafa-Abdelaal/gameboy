extends SceneTree
## Close-up of Welt's face in the golden battle: shut, then moments of real spoken lines (the face is told
## which file sounds and how far in it is, so the picture does not depend on the sound card's clock).
## Run: tools/heavy.sh tools/capture_clip_script.sh pipeline/welt/mouth_still.gd --golden --out=/abs/welt_mouth.png

## Each shot: [the line ("" = silent), the expression held under it ("" = the battle's own)].
const SHOTS := [["", ""], ["welt_battle_start", ""], ["Ev_vo_avatar_ultra_skill_cast_welt_01", "shout"], ["Ev_vo_avatar_hit_heavy_welt_04", "hurt_heavy"]]
const DISTANCE := 0.75
const FOV := 28.0
const CROP := Rect2i(600, 180, 720, 720)

var out := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://game/battle/battle.tscn")
	while current_scene == null or not current_scene.scene_file_path.ends_with("battle.tscn") or not current_scene._choosing:
		await process_frame
	var battle := current_scene
	var view: Node3D = null
	for v in battle.views.values():
		if v._face != null and v._face.face_set().skin_id == &"welt_default":
			view = v
	for layer: CanvasLayer in battle.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var skeleton: Skeleton3D = view.find_children("*", "Skeleton3D", true, false)[0]
	var bone := skeleton.find_bone("Head")
	var camera := Camera3D.new()
	camera.fov = FOV
	battle._camera.get_parent().add_child(camera)
	var timings: Resource = view._face.face_set().mouth.timings
	var line := ["", 0.0]
	view._face.voice_now = func() -> Array: return line
	var sheet := Image.create(CROP.size.x * SHOTS.size(), CROP.size.y, false, Image.FORMAT_RGB8)
	for i in SHOTS.size():
		var file: String = SHOTS[i][0]
		if not String(SHOTS[i][1]).is_empty():
			view.hold_face(StringName(SHOTS[i][1]))
		if file.is_empty():
			line[0] = ""
			line[1] = 0.0
		else:
			var list: PackedFloat32Array = timings.lines[file]
			var best := 0
			for k in list.size():
				if list[k] > list[best]:
					best = k
			line[0] = "%s%s.wav" % [timings.folder, file]
			line[1] = best * timings.step
		for f in 24:
			var head: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(bone)
			var ahead := -view.global_basis.z.normalized()  # heroes face -z
			var at := head.origin + Vector3.UP * 0.035
			camera.global_position = at + ahead * DISTANCE
			camera.look_at(at)
			camera.make_current()
			view.show()
			await process_frame
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(shot, CROP, Vector2i(CROP.size.x * i, 0))
	sheet.save_png(out)
	quit()

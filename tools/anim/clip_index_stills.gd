extends SceneTree
## Small contact sheets (5 stills in a row) of many clips of many models in ONE Godot start. Needs a renderer:
## run it through tools/anim/clip_stills.sh, never headless.
##   --spec=<abs json> {"jobs":[{"model":"res://x.tscn or /abs/x.glb", "clips":[{"anim":"imported/Name","out":"/abs/x.jpg"}]}]}
## A sheet that is already there is kept, so a second run only makes the new ones. A model with no mesh is drawn as lines.

const FRAMES := 5
const CELL := Vector2i(96, 128)
const FOV := 28.0
const DIST_PER_HEIGHT := 2.6
const VIEW_TURN_DEG := 30.0

var vp: SubViewport
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.split("=", true, 1)[1]
	return ""


func _stage() -> void:
	vp = SubViewport.new()
	vp.size = CELL
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.55, 0.62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 25, 0)
	vp.add_child(light)
	cam = Camera3D.new()
	cam.fov = FOV
	vp.add_child(cam)


func _load_model(path: String) -> Node:
	if path.begins_with("res://"):
		var res := load(path) as PackedScene
		return null if res == null else res.instantiate()
	var doc: GLTFDocument = FBXDocument.new() if path.to_lower().ends_with(".fbx") else GLTFDocument.new()
	var state: GLTFState = FBXState.new() if doc is FBXDocument else GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		return null
	return doc.generate_scene(state)


func _run() -> void:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_arg("spec")))
	_stage()
	var made := 0
	for job: Dictionary in spec["jobs"]:
		var todo: Array = job["clips"].filter(func(c: Dictionary) -> bool: return not FileAccess.file_exists(c["out"]))
		if todo.is_empty():
			continue
		var model := _load_model(String(job["model"]))
		if model == null:
			printerr("CLIPSTILLS cannot load " + String(job["model"]))
			continue
		vp.add_child(model)
		var players := model.find_children("*", "AnimationPlayer", true, false)
		var skels := model.find_children("*", "Skeleton3D", true, false)
		var skel: Skeleton3D = null
		for s: Skeleton3D in skels:
			if skel == null or s.get_bone_count() > skel.get_bone_count():
				skel = s
		if players.is_empty() or skel == null:
			printerr("CLIPSTILLS no player or skeleton in " + String(job["model"]))
			model.free()
			continue
		var player: AnimationPlayer = players[0]
		var lines: MeshInstance3D = null
		if model.find_children("*", "MeshInstance3D", true, false).is_empty():
			lines = MeshInstance3D.new()
			lines.mesh = ImmediateMesh.new()
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(0.05, 0.05, 0.1)
			lines.material_override = mat
			vp.add_child(lines)
		# height of the body at rest, in world units
		var low := INF
		var high := -INF
		for i in skel.get_bone_count():
			var y := (skel.global_transform * skel.get_bone_global_rest(i)).origin.y
			low = minf(low, y)
			high = maxf(high, y)
		var height := maxf(high - low, 0.01)
		var hips := -1
		for wanted in ["Hips", "Root_M", "mixamorig_Hips", "pelvis", "Bip001 Pelvis", "hips"]:
			hips = skel.find_bone(wanted)
			if hips >= 0:
				break
		cam.near = height * 0.05
		for c: Dictionary in todo:
			var anim := String(c["anim"])
			if not player.has_animation(anim):
				continue
			var length := player.get_animation(anim).length
			var strip := Image.create_empty(CELL.x * FRAMES, CELL.y, false, Image.FORMAT_RGB8)
			for f in FRAMES:
				skel.reset_bone_poses()
				player.play(anim)
				player.seek(length * (f + 0.5) / FRAMES, true)
				player.pause()
				skel.force_update_all_bone_transforms()
				var at := (skel.global_transform * skel.get_bone_global_pose(maxi(hips, 0))).origin
				var mid := Vector3(at.x, low + height * 0.5, at.z)
				var dir := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(VIEW_TURN_DEG))
				cam.look_at_from_position(mid + dir * height * DIST_PER_HEIGHT, mid)
				if lines != null:
					_draw_bones(lines.mesh as ImmediateMesh, skel)
				await process_frame
				await RenderingServer.frame_post_draw
				var img := vp.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				strip.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(CELL.x * f, 0))
			strip.save_jpg(String(c["out"]), 0.8)
			made += 1
		print("CLIPSTILLS %d sheets so far, done %s" % [made, job["model"]])
		if lines != null:
			lines.free()
		model.free()
	print("CLIPSTILLS made %d" % made)
	quit()


func _draw_bones(mesh: ImmediateMesh, skel: Skeleton3D) -> void:
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in skel.get_bone_count():
		var p := skel.get_bone_parent(i)
		if p < 0:
			continue
		mesh.surface_add_vertex((skel.global_transform * skel.get_bone_global_pose(p)).origin)
		mesh.surface_add_vertex((skel.global_transform * skel.get_bone_global_pose(i)).origin)
	mesh.surface_end()

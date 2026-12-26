extends SceneTree
## Contact sheet of one clip from any animation library on any model. Needs a display.
## Use tools/anim/sheet.sh (it converts paths). Args after "--":
##   --model=res://x.tscn --lib=res://lib.res --clip=Slash|custom/Slash --out=<png>
##   [--frames=8] [--views=front,side] [--from=0] [--to=<len>] [--zoom=1]
##   [--out2=<png> --from2= --to2= --frames2=]  a second sheet of the same clip in the same run (loading is the slow part)
##   [--out3=<png> --from3= --to3= --focus3=RightHand]  a close-up that follows one bone, 8 columns
## Views: front, side (camera on the character's right), sideL (its left), back, three (3/4), battle: what the
## battle's camera sees (wired_camera.gd says with which args), the whole wide picture on top and, below it, the
## hero from that same spot. --cam-out=<json> writes where that camera stands, 60 times a second.
## One row per view, one column per frame, all frames evenly spaced over the clip.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const WiredCamera := preload("res://tools/anim/wired_camera.gd")
const CELL := Vector2i(360, 520)
const FOV := 28.0
## Camera distance per unit of character height so the whole body plus a lunge fits.
const DIST_PER_HEIGHT := 2.9
const CLOSE_UP := 4.5
const WIDE := Vector2i(360, 202)    # the battle's 16:9 picture on top of a cell
var zoom := 1.0
var _focus := -1    # the bone the camera follows, -1 for none
var _skel: Skeleton3D
var center := Vector3(0, 1.0, 0)
var dist0 := 4.8
var _battle: Array[CameraPose] = []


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
	var clip := String(args.get("clip", "Idle"))
	var out := String(args.get("out", "user://sheet.png"))
	var frames := int(args.get("frames", 8))
	var t_from := float(args.get("from", 0.0))
	var t_to := float(args.get("to", -1.0))
	zoom = float(args.get("zoom", 1.0))
	var views: PackedStringArray = String(args.get("views", "front,side")).split(",")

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
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 25, 0)
	vp.add_child(light)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6, 6)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.28, 0.3, 0.34)
	plane.material = fm
	floor_mesh.mesh = plane
	vp.add_child(floor_mesh)

	var model: Node3D = (load(String(args["model"])) as PackedScene).instantiate()
	vp.add_child(model)
	var skel := PoseLib.find_skeleton(model)
	var lib := load(String(args["lib"])) as AnimationLibrary
	if skel == null or lib == null:
		printerr("sheet: need a model with a skeleton and a library: ", args)
		quit(1)
		return
	var lib_name := ""
	var clip_name := clip
	if "/" in clip:
		lib_name = clip.get_slice("/", 0)
		clip_name = clip.get_slice("/", 1)
	if not lib.has_animation(clip_name):
		printerr("sheet: no clip '", clip_name, "' in library: ", lib.get_animation_list())
		quit(1)
		return
	var anim := lib.get_animation(clip_name)
	# the new player goes where the track paths resolve; old players are removed
	for n in model.find_children("*", "AnimationPlayer", true, false):
		n.get_parent().remove_child(n)
		n.free()
	var proot := PoseLib.player_root_for(model, skel, anim)
	if proot == null:
		printerr("sheet: the track paths of '", clip_name, "' do not resolve on this model")
		quit(1)
		return
	var ap := AnimationPlayer.new()
	proot.add_child(ap)
	ap.add_animation_library(lib_name, lib)
	var play_name := (lib_name + "/" if lib_name != "" else "") + clip_name

	# optional: hold the skin's weapon the way the battle view does (--skin=res://content/skins/x.tres).
	# --wbone= (default RightHand), --wofs=x,y,z and --wrot=x,y,z override the skin's own values for quick tuning.
	if args.has("skin"):
		_attach_skin_weapon(skel, args)

	# frame the character: height from the head bone
	var head_idx := skel.find_bone("Head")
	if head_idx < 0:
		head_idx = skel.get_bone_count() - 1
	var head_y := (skel.global_transform * skel.get_bone_global_rest(head_idx)).origin.y
	var height := maxf(head_y * 1.1, 0.5)
	center = Vector3(0, height * 0.5, 0)
	dist0 = height * DIST_PER_HEIGHT
	if "battle" in views:
		_battle = WiredCamera.poses(args, float(args.get("cam-height", height)), anim.length)
		if _battle.is_empty():
			quit(1)
			return
		if args.has("cam-out"):
			_write_cameras(String(args["cam-out"]))

	var cam := Camera3D.new()
	cam.fov = FOV
	vp.add_child(cam)
	cam.current = true
	var err := await _sheet(ap, play_name, anim, vp, cam, views, args, out, frames, t_from, t_to)
	if err == OK and args.has("out2"):
		err = await _sheet(ap, play_name, anim, vp, cam, views, args, String(args["out2"]), int(args.get("frames2", 8)),
				float(args.get("from2", 0.0)), float(args.get("to2", -1.0)))
	if err == OK and args.has("out3"):
		_focus = skel.find_bone(String(args.get("focus3", "RightHand")))
		_skel = skel
		if _focus < 0:
			printerr("sheet: no bone named ", args.get("focus3"))
			quit(1)
			return
		zoom = CLOSE_UP
		err = await _sheet(ap, play_name, anim, vp, cam, views, args, String(args["out3"]), 8, float(args.get("from3", 0.0)), float(args.get("to3", -1.0)))
	quit(0 if err == OK else 1)


## One picture: one column per frame, one row per view.
func _sheet(ap: AnimationPlayer, play_name: String, anim: Animation, vp: SubViewport, cam: Camera3D, views: PackedStringArray, args: Dictionary,
		out: String, frames: int, t_from: float, t_to: float) -> Error:
	var sheet := Image.create(CELL.x * frames, CELL.y * views.size(), false, Image.FORMAT_RGB8)
	for f in frames:
		var span := (anim.length if t_to < 0.0 else t_to) - t_from
		var t := t_from + span * float(f) / float(max(frames - 1, 1))
		if anim.loop_mode == Animation.LOOP_LINEAR and t_to < 0.0:
			t = t_from + span * float(f) / float(frames)
		ap.play(play_name)
		ap.seek(t, true)
		ap.pause()
		if f == 0 and _skin_weapon != null and args.has("debug"):
			await process_frame
			var wt := _skin_weapon.global_transform
			var bt := _skin_holder.global_transform
			print("DBG weapon origin ", wt.origin, " tip(-Y) dir ", -wt.basis.y.normalized(), " bone basis x ", bt.basis.x.normalized(), " y ", bt.basis.y.normalized(), " z ", bt.basis.z.normalized())
		if _focus >= 0:
			await process_frame    # the bone has to be in its new place before the camera follows it
			center = (_skel.global_transform * _skel.get_bone_global_pose(_focus)).origin
		for v in views.size():
			var at := Vector2i(f * CELL.x, v * CELL.y)
			if views[v] != "battle":
				_place_cam(cam, views[v])
				await _shoot(vp, sheet, at, CELL)
				continue
			var pose := _battle[clampi(roundi(t * WiredCamera.RATE), 0, _battle.size() - 1)]
			if _focus < 0:
				cam.fov = pose.fov
				cam.transform = BattleCamera.transform_for(pose.position, pose.look, pose.roll)
				await _shoot(vp, sheet, at, WIDE)
				at.y += WIDE.y
			# the lens narrows or widens until the hero (or the bone) fills the cell, the camera stays where it is
			var far := pose.position.distance_to(center)
			cam.fov = clampf(rad_to_deg(2.0 * atan(tan(deg_to_rad(FOV) * 0.5) * dist0 / far / zoom)), 1.0, 120.0)
			cam.transform = BattleCamera.transform_for(pose.position, center, 0.0)
			await _shoot(vp, sheet, at, CELL if _focus >= 0 else CELL - Vector2i(0, WIDE.y))
			cam.fov = FOV
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out.get_base_dir()))
	var err := sheet.save_png(out)
	print("sheet ", out, " err=", err, " len=", anim.length)
	return err


## Draws one picture of `size` and puts it at `at` on the sheet.
func _shoot(vp: SubViewport, sheet: Image, at: Vector2i, size: Vector2i) -> void:
	if vp.size != size:
		vp.size = size
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(img, Rect2i(Vector2i.ZERO, size), at)


func _write_cameras(path: String) -> void:
	var at := []
	for pose in _battle:
		at.append([snappedf(pose.position.x, 0.0001), snappedf(pose.position.y, 0.0001), snappedf(pose.position.z, 0.0001)])
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		printerr("sheet: cannot write ", path)
		return
	file.store_string(JSON.stringify({"fps": WiredCamera.RATE, "at": at}))


var _skin_weapon: Node3D
var _skin_holder: BoneAttachment3D


func _attach_skin_weapon(skel: Skeleton3D, args: Dictionary) -> void:
	var skin := load(String(args["skin"])) as SkinData
	skin = skin.worn() if skin != null else null
	if skin == null or skin.weapon_scene == null:
		printerr("sheet: that skin has no weapon_scene")
		return
	var bone := StringName(args.get("wbone", "RightHand"))
	if skel.find_bone(bone) < 0:
		printerr("sheet: no bone named ", bone)
		return
	var ofs := skin.weapon_offset if not args.has("wofs") else _parse_vec(String(args["wofs"]))
	var rot := skin.weapon_rotation_degrees if not args.has("wrot") else _parse_vec(String(args["wrot"]))
	var holder := BoneAttachment3D.new()
	holder.name = "SkinWeapon"
	holder.bone_name = bone
	skel.add_child(holder)
	var weapon := skin.weapon_scene.instantiate() as Node3D
	weapon.position = ofs
	weapon.rotation_degrees = rot
	holder.add_child(weapon)
	_skin_weapon = weapon
	_skin_holder = holder
	print("sheet: weapon on ", bone, " offset ", ofs, " rotation ", rot)


func _parse_vec(text: String) -> Vector3:
	var p := text.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


func _place_cam(cam: Camera3D, view: String) -> void:
	var dist := dist0 / zoom
	if _focus >= 0:
		# the close-up narrows the lens and stays at the full picture's distance: a camera moved in close would draw a
		# hand beside the face as if it were in front of it
		dist = dist0
		cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(FOV) * 0.5) / zoom))
	var dir := Vector3(0, 0, 1)
	match view:
		"front": dir = Vector3(0, 0, 1)
		"side": dir = Vector3(-1, 0, 0)
		"sideL": dir = Vector3(1, 0, 0)
		"back": dir = Vector3(0, 0, -1)
		"three": dir = Vector3(0.6, 0.1, 0.8).normalized()
	cam.position = center + dir * dist
	cam.look_at(center, Vector3.UP)

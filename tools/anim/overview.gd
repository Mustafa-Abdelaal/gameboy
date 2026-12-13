extends SceneTree
## Overview pictures of many clips of ONE character, labelled. Needs a renderer: run it through
## tools/anim/overview.sh (invisible: xvfb + software Vulkan), never headless.
##   --spec=res://x.json  {"model":"res://..tscn","layout":"rows"|"grid","per_image":10,"cols":4,
##       "cell":[200,280],"out":"/abs/path/prefix","title":"text",
##       "items":[{"clip":"imported/Name","label":"Name 2.1s","verdict":"PASS|WARN|FAIL|INFO","frames":4,"t":0.35}]}
## layout "rows": one row per item, `frames` frames spread over the clip, label on the left (clip porting).
## layout "grid": one cell per item, one frame at fraction `t` of the clip, label under it (ready check).
## Writes <out>_1.png, <out>_2.png ... and prints "OVERVIEW <path>" for each.

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const FOV := 28.0
const DIST_PER_HEIGHT := 2.9
const LABEL_W := 300
const COLORS := {"PASS": Color(0.45, 0.9, 0.5), "WARN": Color(1.0, 0.8, 0.3), "FAIL": Color(1.0, 0.4, 0.4), "INFO": Color(0.8, 0.85, 1.0)}

var vp: SubViewport
var cam: Camera3D
var model: Node3D
var skel: Skeleton3D
var libs := {}
var cell := Vector2i(200, 280)
var center := Vector3(0, 1.0, 0)
var dist0 := 4.8


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var spec: Variant = JSON.parse_string(FileAccess.get_file_as_string(_arg("spec")))
	if not (spec is Dictionary):
		printerr("overview: cannot read --spec")
		quit(2)
		return
	if spec.has("cell"):
		cell = Vector2i(int(spec["cell"][0]), int(spec["cell"][1]))
	vp = SubViewport.new()
	vp.size = cell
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
	var fl := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6, 6)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.28, 0.3, 0.34)
	plane.material = fm
	fl.mesh = plane
	vp.add_child(fl)
	model = (load(String(spec["model"])) as PackedScene).instantiate()
	vp.add_child(model)
	skel = PoseLib.find_skeleton(model)
	if skel == null:
		printerr("overview: the model has no skeleton")
		quit(1)
		return
	# take the libraries the model's own AnimationPlayer carries, then replace the player per clip
	for n in model.find_children("*", "AnimationPlayer", true, false):
		for ln in n.get_animation_library_list():
			libs[String(ln)] = n.get_animation_library(ln)
		n.get_parent().remove_child(n)
		n.free()
	var head_idx := skel.find_bone("Head")
	if head_idx < 0:
		head_idx = skel.get_bone_count() - 1
	var height := maxf((skel.global_transform * skel.get_bone_global_rest(head_idx)).origin.y * 1.1, 0.5)
	center = Vector3(0, height * 0.5, 0)
	dist0 = height * DIST_PER_HEIGHT
	cam = Camera3D.new()
	cam.fov = FOV
	vp.add_child(cam)
	cam.current = true
	cam.position = center + Vector3(0, 0, dist0)
	cam.look_at(center, Vector3.UP)

	var rows := String(spec.get("layout", "rows")) == "rows"
	var items: Array = spec["items"]
	var per_image := int(spec.get("per_image", 10 if rows else 12))
	var page := 0
	var i := 0
	while i < items.size():
		page += 1
		var chunk := items.slice(i, i + per_image)
		i += per_image
		var shots := []     # per item: Array of Image
		for it in chunk:
			shots.append(await _render_item(it, rows))
		var out := "%s_%d.png" % [String(spec["out"]), page]
		await _compose(chunk, shots, rows, int(spec.get("cols", 4)), String(spec.get("title", "")), page, out)
		print("OVERVIEW ", out)
	quit(0)


func _arg(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.substr(key.length() + 3)
	return ""


## Frames of one clip as Images (empty array + no picture when the clip cannot be shown).
func _render_item(it: Dictionary, rows: bool) -> Array:
	var clip := String(it["clip"])
	var lib_name := ""
	var clip_name := clip
	if "/" in clip:
		lib_name = clip.get_slice("/", 0)
		clip_name = clip.get_slice("/", 1)
	if not libs.has(lib_name) or not (libs[lib_name] as AnimationLibrary).has_animation(clip_name):
		return []
	var anim: Animation = (libs[lib_name] as AnimationLibrary).get_animation(clip_name)
	var proot := PoseLib.player_root_for(model, skel, anim)
	if proot == null:
		return []
	var ap := AnimationPlayer.new()
	proot.add_child(ap)
	ap.add_animation_library(lib_name, libs[lib_name])
	var n := int(it.get("frames", 4)) if rows else 1
	var imgs := []
	for f in n:
		var t: float
		if not rows:
			t = anim.length * float(it.get("t", 0.35))
		elif anim.loop_mode == Animation.LOOP_LINEAR:
			t = anim.length * float(f) / float(n)
		else:
			t = anim.length * float(f) / float(max(n - 1, 1))
		ap.play(clip)
		ap.seek(t, true)
		ap.pause()
		await process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		imgs.append(img)
	ap.get_parent().remove_child(ap)
	ap.free()
	return imgs


func _compose(chunk: Array, shots: Array, rows: bool, cols: int, title: String, page: int, out: String) -> void:
	var title_h := 34 if title != "" else 0
	var size := Vector2i()
	var label_h := 54
	if rows:
		var maxf := 1
		for s in shots:
			maxf = maxi(maxf, s.size())
		size = Vector2i(LABEL_W + maxf * cell.x, title_h + chunk.size() * cell.y)
	else:
		var c := mini(cols, chunk.size())
		size = Vector2i(c * cell.x, title_h + ((chunk.size() + cols - 1) / cols) * (cell.y + label_h))
	var cv := SubViewport.new()
	cv.size = size
	cv.transparent_bg = false
	cv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(cv)
	var bg := ColorRect.new()
	bg.color = Color(0.13, 0.14, 0.17)
	bg.size = Vector2(size)
	cv.add_child(bg)
	if title != "":
		cv.add_child(_label("%s   (page %d)" % [title, page], Vector2(8, 6), Vector2(size.x - 16, 28), 18, Color.WHITE))
	for k in chunk.size():
		var it: Dictionary = chunk[k]
		var color: Color = COLORS.get(String(it.get("verdict", "INFO")), Color.WHITE)
		var origin := Vector2(0, title_h + k * cell.y) if rows else Vector2((k % cols) * cell.x, title_h + (k / cols) * (cell.y + label_h))
		var imgs: Array = shots[k]
		for f in imgs.size():
			var tr := TextureRect.new()
			tr.texture = ImageTexture.create_from_image(imgs[f])
			tr.position = origin + (Vector2(LABEL_W + f * cell.x, 0) if rows else Vector2.ZERO)
			tr.size = Vector2(cell)
			cv.add_child(tr)
		var text := "%s\n%s" % [String(it.get("label", it["clip"])), String(it.get("verdict", ""))] if rows else "%s  %s" % [String(it.get("label", it["clip"])), String(it.get("verdict", ""))]
		if imgs.is_empty():
			text += "\n(no picture: clip missing)"
		if rows:
			var panel := ColorRect.new()
			panel.color = Color(0.2, 0.22, 0.27)
			panel.position = origin + Vector2(2, 2)
			panel.size = Vector2(LABEL_W - 4, cell.y - 4)
			cv.add_child(panel)
			cv.add_child(_label(text, origin + Vector2(10, 8), Vector2(LABEL_W - 20, cell.y - 16), 17, color))
		else:
			cv.add_child(_label(text, origin + Vector2(6, cell.y + 4), Vector2(cell.x - 12, label_h - 6), 16, color))
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := cv.get_texture().get_image()
	img.save_png(out)
	cv.queue_free()


func _label(text: String, pos: Vector2, sz: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = sz
	l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l

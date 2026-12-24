class_name UltWatchProbe
extends RefCounted
## Films one ultimate in the real battle (tools/ult/ult.sh <id> watch). Runs through the invisible capture route at
## `--fixed-fps 60`, in a rehearsal (`--rehearse=<hero> --watch-move=ultimate`). Judges nothing: on every picture,
## 60 a second, it writes where the camera, the bodies, the things and the stage sets are, and a tiny copy of the
## picture (for the flash test); tools/ult/watch_ult.py reads that. It also puts the pictures asked for on one sheet.
##   --watch=<out.json> --watch-strip=<out.png> --watch-frames=2,30,... (pictures since the start)
##   --watch-heads=9,20,... (pictures on which the slow eye test runs)
##   --watch-only=70:140,... (pictures since the start: nothing is drawn outside them, and the film ends with the last)
##   --watch-first=<card frame of the start> --watch-labels=<text>|<text>|... [--watch-cols=3]
##   --watch-pages=<pages.json> small picture files beside the sheet: [{out, head: [lines], stills: [numbers]}]

const SMALL := Vector2i(16, 9)  # tune-ok
const PAGE_WIDE := 1500  # tune-ok
const PAGE_LINE := 34  # tune-ok
const MAX_FRAMES := 900  # tune-ok
const REST_FRAMES := 20  # tune-ok
const FACE_EVERY := 6  # tune-ok
const FACE_PIXELS := 16  # tune-ok
const FACE_HALF := 0.055  # half the square cut out of the face, as a share of her height  # tune-ok
const FACE_LEAST := 4  # a face smaller than this many pixels says nothing about its light  # tune-ok


static func run(tree: SceneTree, args: Dictionary) -> int:
	if args.has("scene"):
		tree.change_scene_to_file(args["scene"])
	var wanted: String = args.get("scene", "")
	while tree.current_scene == null or (not wanted.is_empty() and tree.current_scene.scene_file_path != wanted):
		await tree.process_frame
	var scene := tree.current_scene
	if not args.has("rehearse") or not "_cues" in scene or not "views" in scene:
		printerr("watch: needs a battle scene in rehearsal (--rehearse=<hero>)")
		return 1
	for i in MoveWatchProbe.SETTLE_FRAMES:
		await tree.process_frame
	if scene._strip != null:
		scene._strip.modulate.a = 0.0
	var hint := scene.find_child("RehearsalHint", true, false) as Control
	if hint != null:
		hint.modulate.a = 0.0
	var before := _state(scene)
	scene._rehearsal_fire(args["watch-move"])
	var waited := 0
	while scene._cues.action() == null or scene._cues.active == null:
		await tree.process_frame
		waited += 1
		if waited > MoveWatchProbe.WAIT_FRAMES:
			printerr("watch: the ultimate never started, or it has no timeline")
			return 1
	var action: BattleEvent = scene._cues.action()
	var timeline: MoveTimeline = scene._cues.active
	var hero: CombatantView = scene.views[action.source.key]
	var enemies: Array[CombatantView] = []
	for key in scene.views:
		if not String(key).begins_with("party"):
			enemies.append(scene.views[key])
	var frames := (args.get("watch-frames", "") as String).split_floats(",", false)
	var heads := (args.get("watch-heads", "") as String).split(",", false)
	var only := (args.get("watch-only", "") as String).split(",", false)
	var stills: Array[Dictionary] = []
	var rows: Array[Dictionary] = []
	var rest := 0
	while rows.size() < MAX_FRAMES and rest < REST_FRAMES and (only.is_empty() or rows.size() < int(only[-1].get_slice(":", 1))):
		tree.root.disable_3d = not (only.is_empty() or _in_spans(rows.size(), only))
		await RenderingServer.frame_post_draw
		var image := tree.root.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		if stills.size() < frames.size() and rows.size() >= frames[stills.size()]:
			stills.append({"image": image.duplicate(), "frame": rows.size()})
		var face := _face_picture(hero, scene._cues._height_of(hero), scene._camera, image) if rows.size() % FACE_EVERY == 0 else ""
		image.resize(SMALL.x, SMALL.y, Image.INTERPOLATE_TRILINEAR)
		var row := {"camera": MoveWatchProbe._camera(scene._camera), "hero": MoveWatchProbe._body(hero), "enemies": [],
				"things": _things(scene), "sets": _sets(scene), "hud": scene.hud.visible, "dark": scene._takeover.is_on(),
				"hit": scene._cues._first_blow >= 0.0, "speed": Engine.time_scale, "on": scene._cues.action() == action,
				"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				"small": Marshalls.raw_to_base64(image.get_data())}
		if not face.is_empty():
			row["skin"] = face
		for enemy in enemies:
			var body := MoveWatchProbe._body(enemy)
			body.erase("all")
			row["enemies"].append(body)
		if str(rows.size()) in heads:
			row["head"] = MoveWatchProbe._head(hero, scene._camera.global_position)
			row["head"].erase("reach")
		rows.append(row)
		var quiet: bool = scene._cues._first_blow >= 0.0 and not scene._takeover.is_on() and scene.hud.visible \
				and not scene._director.is_moving() and not scene._director.is_blending() and _sets(scene) == 0
		rest = rest + 1 if quiet else 0
		await tree.process_frame
	var size := tree.root.get_visible_rect().size
	var data := {"aspect": size.x / size.y, "contact": timeline.contact_frame, "fps": timeline.fps, "rows": rows, "before": before, "after": _state(scene),
			"hero_height": scene._cues._height_of(hero), "small": [SMALL.x, SMALL.y], "ended": rest >= REST_FRAMES,
			"facing": MoveWatchProbe._numbers(enemies[0].home_position - hero.home_position)}
	var file := FileAccess.open(args["watch"], FileAccess.WRITE)
	if file == null:
		printerr("watch: could not write %s" % args["watch"])
		return 1
	file.store_string(JSON.stringify(data))
	file.close()
	if args.has("watch-strip") and not stills.is_empty() and not await _sheet(tree, stills, args):
		return 1
	if args.has("watch-pages"):
		for page: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(args["watch-pages"])):
			if not await _page(tree, stills, page, int(args.get("watch-first", "0"))):
				return 1
	print("watch: %d frames measured, %d pictures" % [rows.size(), stills.size()])
	return 0


static func _in_spans(frame: int, spans: PackedStringArray) -> bool:
	for span in spans:
		if frame >= int(span.get_slice(":", 0)) and frame < int(span.get_slice(":", 1)):
			return true
	return false


## A tiny copy of the picture where her face is ("" = not in the picture, turned away or too small), for the test whether
## the light burns it out.
static func _face_picture(hero: CombatantView, tall: float, camera: Camera3D, image: Image) -> String:
	var at := hero.head_position(Vector3.INF)  # the joint at the chin; the face is half a square above it
	if not at.is_finite():
		return ""
	at += Vector3.UP * tall * FACE_HALF
	if hero.is_cue_hidden() or camera.is_position_behind(at) or (camera.global_position - at).dot(MoveWatchProbe.face_way(hero)) <= 0.0:
		return ""
	var seen := Vector2(image.get_size()) / camera.get_viewport().get_visible_rect().size
	var middle := camera.unproject_position(at) * seen
	var edge := camera.unproject_position(at + camera.global_basis.y * tall * FACE_HALF) * seen
	var half := int(middle.distance_to(edge))
	var box := Rect2i(Vector2i(middle) - Vector2i(half, half), Vector2i(half, half) * 2)  # tune-ok
	var whole := box.get_area()
	box = box.intersection(Rect2i(Vector2i.ZERO, image.get_size()))  # a tight close-up cuts the forehead
	if half < FACE_LEAST or box.get_area() * 2 < whole:  # tune-ok
		return ""
	var cut := image.get_region(box)
	cut.resize(FACE_PIXELS, FACE_PIXELS, Image.INTERPOLATE_TRILINEAR)
	return Marshalls.raw_to_base64(cut.get_data())


static func _things(scene: Node) -> Array:
	var out := []
	for prop: PropPlayer.Prop in scene._cues.prop_player._live:
		if prop.line >= 0 and prop.node.visible:
			out.append({"at": MoveWatchProbe._numbers(prop.node.global_position), "size": snappedf(prop.size, 0.001),  # tune-ok
					"verb": String(prop.path.verbs[prop.line]), "place": String(prop.path.places[prop.line])})
	return out


static func _sets(scene: Node) -> int:
	return scene._cues.set_player.get_child_count()


## What must be the same after the ultimate as before it: what stands there, the light, the bars, the speed.
static func _state(scene: Node) -> Dictionary:
	var meshes: Array[String] = []
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var path := String(scene.get_path_to(mesh))
		if mesh.name == &"Ring":  # the mark under whoever may act now: it goes when the turn is spent
			continue
		if mesh.is_visible_in_tree() and not "/@" in path and not path.begins_with("@"):
			meshes.append(path)
	var lights := {}
	for light: Light3D in scene.find_children("*", "Light3D", true, false):
		if light.is_visible_in_tree() and light.light_energy > 0.001:  # tune-ok
			lights[String(light.name).lstrip("@")] = snappedf(light.light_energy, 0.001)  # tune-ok
	var bodies := {}
	for key in scene.views:
		var view: CombatantView = scene.views[key]
		bodies[String(key)] = {"at": MoveWatchProbe._numbers(view.global_position + view.path_offset()), "hidden": view.is_cue_hidden(), "alive": view.is_visible_in_tree()}
	var world: Environment = scene.get_viewport().find_world_3d().environment
	var env := scene.find_children("*", "WorldEnvironment", true, false)
	if not env.is_empty():
		world = (env[0] as WorldEnvironment).environment
	return {"meshes": meshes, "lights": lights, "bodies": bodies, "hud": scene.hud.visible, "speed": Engine.time_scale,
			"ambient": snappedf(world.ambient_light_energy, 0.001) if world != null else 0.0, "exposure": snappedf(world.tonemap_exposure, 0.001) if world != null else 0.0,  # tune-ok
			"sets": _sets(scene), "camera": MoveWatchProbe._camera(scene._camera)}


## One sheet: every picture with its card frame and the label it was asked for with.
static func _sheet(tree: SceneTree, stills: Array[Dictionary], args: Dictionary) -> bool:
	var cols := maxi(1, int(args.get("watch-cols", "3")))
	var labels := (args.get("watch-labels", "") as String).split("|")
	var cell: Vector2i = stills[0]["image"].get_size()
	var step := cell + Vector2i(0, MoveWatchProbe.LABEL_HEIGHT)
	var page := SubViewport.new()
	page.size = Vector2i(step.x * cols, step.y * ceili(stills.size() / float(cols)))
	page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(page)
	var order := range(stills.size()).filter(func(n: int) -> bool: return n >= labels.size() or labels[n] != "the blow")
	order.append_array(range(stills.size()).filter(func(n: int) -> bool: return n not in order))    # the blow gets the last row
	for place in order.size():
		var i: int = order[place]
		var at := Vector2(step.x * (place % cols), step.y * (place / cols))
		var picture := TextureRect.new()
		picture.texture = ImageTexture.create_from_image(stills[i]["image"])
		picture.position = at + Vector2(0, MoveWatchProbe.LABEL_HEIGHT)
		page.add_child(picture)
		var label := Label.new()
		label.text = "%d  %s" % [int(stills[i]["frame"]) + int(args.get("watch-first", "0")), labels[i] if i < labels.size() else ""]
		label.position = at + Vector2(8, 4)  # tune-ok
		label.add_theme_font_size_override("font_size", 18)  # tune-ok
		page.add_child(label)
	return await _save(tree, page, args["watch-strip"])


## One small file: the words above, then this shot's pictures side by side, each with its card frame.
static func _page(tree: SceneTree, stills: Array[Dictionary], wanted: Dictionary, first: int) -> bool:
	var mine := (wanted["stills"] as Array).filter(func(n: float) -> bool: return int(n) < stills.size())
	if mine.is_empty():
		return true
	var size: Vector2i = stills[0]["image"].get_size()
	var wide := PAGE_WIDE / mine.size()
	var cell := Vector2i(wide, wide * size.y / size.x)
	var top := PAGE_LINE * (wanted["head"] as Array).size()
	var page := SubViewport.new()
	page.size = Vector2i(PAGE_WIDE, top + MoveWatchProbe.LABEL_HEIGHT + cell.y)
	page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(page)
	_write(page, "\n".join(PackedStringArray(wanted["head"])), Vector2(8, 4), 22)  # tune-ok
	for place in mine.size():
		var still: Dictionary = stills[int(mine[place])]
		var image: Image = still["image"].duplicate()
		image.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		var picture := TextureRect.new()
		picture.texture = ImageTexture.create_from_image(image)
		picture.position = Vector2(cell.x * place, top + MoveWatchProbe.LABEL_HEIGHT)
		page.add_child(picture)
		_write(page, "frame %d" % (int(still["frame"]) + first), Vector2(cell.x * place + 8, top + 4), 18)  # tune-ok
	return await _save(tree, page, wanted["out"])


static func _write(page: SubViewport, text: String, at: Vector2, size: int) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	page.add_child(label)


static func _save(tree: SceneTree, page: SubViewport, path: String) -> bool:
	for i in 3:  # tune-ok
		await RenderingServer.frame_post_draw
	var error := page.get_texture().get_image().save_png(path)
	page.queue_free()
	if error != OK:
		printerr("watch: could not save %s" % path)
	return error == OK

class_name MoveWatchProbe
extends RefCounted
## Watches one move in the real battle, with the real camera (tools/anim/move.sh <id> watch). Needs a renderer, so
## it runs through the invisible capture route. The battle must be a rehearsal (`--rehearse=<hero>`), and
## `--watch-move=<basic|light|heavy>` says what is played. It judges nothing: it writes where the camera, the
## hero, the enemy and a thing in flight are on every game frame to a JSON file (tools/anim/watch_move.py
## reads it), and puts the frames asked for into one picture.
##   --watch=<out.json> [--watch-strip=<out.png> --watch-frames=0,2.5,...] (timeline frames, 0 = the move's start)
##   [--watch-beats=<from>:<to>:<name>|...] (form frames, 0 = the hit) [--watch-cols=4]
##   [--watch-zero=<form frame of the first hit>] (a form counts from its main hit, which need not be the first)
##   [--watch-faces=<timeline frame>]: what covers the eyes and the mouth is measured until then, not only until the hit

const BONES: Array[StringName] = [&"Hips", &"Spine", &"Chest", &"Neck", &"Head", &"LeftUpperArm", &"LeftLowerArm", &"LeftHand",
		&"RightUpperArm", &"RightLowerArm", &"RightHand", &"LeftUpperLeg", &"LeftLowerLeg", &"LeftFoot",
		&"RightUpperLeg", &"RightLowerLeg", &"RightFoot"]
const SETTLE_FRAMES := 60  # tune-ok
const WAIT_FRAMES := 600  # tune-ok
const MAX_FRAMES := 420  # tune-ok
## Frames recorded after the camera has come to rest.
const REST_FRAMES := 6  # tune-ok
const LABEL_HEIGHT := 34  # tune-ok
## So long after the film the hero may take to be home and in his idle.
const END_FRAMES := 90  # tune-ok
## What a hero hits with.
const LIMBS: Array[StringName] = [&"RightHand", &"LeftHand", &"RightFoot", &"LeftFoot"]
## The eye and mouth test: lines from the camera to points on the nearer eye and on the mouth. Meshes with one of these words in their
## name are the face itself and hide nothing (`turned away` is judged from the head's direction).
const FACE_PARTS: Array[String] = ["face", "eye", "brow", "pupil", "mouth", "teeth", "tongue"]
const SPOTS: Array[Vector2] = [Vector2.ZERO, Vector2(-0.014, 0), Vector2(0.014, 0), Vector2(0, -0.007), Vector2(0, 0.007),  # tune-ok
		Vector2(-0.008, -0.005), Vector2(0.008, -0.005), Vector2(-0.008, 0.005), Vector2(0.008, 0.005)]  # tune-ok
## How far around the head bone the hat and the hair on the head reach, in metres.
const HEAD_REACH := 0.42  # tune-ok
const HEAD_SIZE := 0.22  # tune-ok
## A picture point this bright in all three colours is burnt out.
const WHITE := 0.985  # tune-ok
## How far below the eyes the mouth is, in metres.
const MOUTH_DROP := 0.042  # tune-ok


## Runs the watch and returns the exit code: 0 done, 1 could not run.
static func run(tree: SceneTree, args: Dictionary) -> int:
	if args.has("scene"):
		tree.change_scene_to_file(args["scene"])
	var wanted: String = args.get("scene", "")
	while tree.current_scene == null or (not wanted.is_empty() and tree.current_scene.scene_file_path != wanted):
		await tree.process_frame
	var scene := tree.current_scene
	if not args.has("rehearse") or not args.has("watch-move") or not "_cues" in scene or not "views" in scene:
		printerr("watch: needs a battle scene in rehearsal (--rehearse=<hero> --watch-move=<move>)")
		return 1
	_draw(tree, false)
	for i in SETTLE_FRAMES:  # the battle has faded in and the camera is at the turn's view, as in a real turn
		await tree.process_frame
	var home := _camera(scene._camera)
	if scene._strip != null:
		scene._strip.modulate.a = 0.0  # the practice room's timeline bar is not in a real battle
	var hint := scene.find_child("RehearsalHint", true, false) as Control
	if hint != null:
		hint.modulate.a = 0.0
	scene._rehearsal_fire(args["watch-move"])
	var waited := 0
	while scene._cues.action() == null or scene._cues.active == null:
		await tree.process_frame
		waited += 1
		if waited > WAIT_FRAMES:
			printerr("watch: the move never started, or it has no timeline")
			return 1
	var action: BattleEvent = scene._cues.action()
	var timeline: MoveTimeline = scene._cues.active
	var hero: CombatantView = scene.views[action.source.key]
	var enemy: CombatantView = _enemy_of(scene, action)
	var frames := (args.get("watch-frames", "") as String).split_floats(",", false)
	var stills: Array[Dictionary] = []
	var rows: Array[Dictionary] = []
	var rest := 0
	var faces_until := float(args.get("watch-faces", "0"))
	while rows.size() < MAX_FRAMES and scene._cues.action() == action:
		var now: float = scene._cues.playhead_frame()
		var burnt := -1.0
		var grab := stills.size() < frames.size() and now >= frames[stills.size()]
		if grab:
			_draw(tree, true)
		await RenderingServer.frame_post_draw  # the bones and the camera are where the picture shows them
		if grab:
			_draw(tree, false)
			var image := tree.root.get_texture().get_image()
			image.convert(Image.FORMAT_RGB8)
			stills.append({"image": image, "frame": now})
			burnt = _burnt(image, scene._camera, hero)
			while stills.size() < frames.size() and now >= frames[stills.size()]:
				frames.remove_at(stills.size())  # two frames asked for fell on one game frame
		rows.append(_row(scene, now, hero, enemy))
		if burnt >= 0.0:
			rows[-1]["burnt"] = burnt
		if now <= maxf(timeline.contact_frame, faces_until):
			rows[-1]["head"] = _head(hero, scene._camera.global_position)
		if hero._face != null:
			rows[-1]["expression"] = String(hero._face.current_expression())
		var over := now > timeline.contact_frame
		var still_moving: bool = scene._director.is_moving() or scene._director.is_blending() or scene._director.is_tracking()
		rest = rest + 1 if over and not still_moving and stills.size() == frames.size() else 0
		if rest > REST_FRAMES:
			break
		await tree.process_frame
	var end := _end(hero)
	for i in END_FRAMES:
		if end["off"] == 0.0 and not end["hidden"] and end["idle"]:
			break
		await tree.process_frame
		end = _end(hero)
	_draw(tree, true)
	var size := tree.root.get_visible_rect().size
	var data := {"contact": timeline.contact_frame, "fps": timeline.fps, "aspect": size.x / size.y, "home": home, "rows": rows, "end": end,
			"hero_height": scene._cues._height_of(hero), "enemy_height": scene._cues._height_of(enemy),
			"facing": _numbers(enemy.home_position - hero.home_position)}
	if hero._face != null:
		data["words"] = hero._face.words()
	var file := FileAccess.open(args["watch"], FileAccess.WRITE)
	if file == null:
		printerr("watch: could not write %s" % args["watch"])
		return 1
	file.store_string(JSON.stringify(data))
	file.close()
	if args.has("watch-strip") and not stills.is_empty():
		if not await _strip(tree, stills, timeline, args):
			return 1
	print("watch: %d frames measured, %d pictures" % [rows.size(), stills.size()])
	return 0


static func _draw(tree: SceneTree, on: bool) -> void:
	RenderingServer.viewport_set_update_mode(tree.root.get_viewport_rid(),
			RenderingServer.VIEWPORT_UPDATE_ALWAYS if on else RenderingServer.VIEWPORT_UPDATE_DISABLED)


## The share of the picture of the head that is burnt out to plain white. -1 = the head is not in the picture.
static func _burnt(image: Image, camera: Camera3D, hero: CombatantView) -> float:
	var bone := hero._skeleton.find_bone(&"Head") if hero._skeleton != null else -1
	if bone < 0:
		return -1.0
	var middle := (hero._skeleton.global_transform * hero._skeleton.get_bone_global_pose(bone)).origin + Vector3.UP * HEAD_SIZE / 2.0  # tune-ok
	if camera.is_position_behind(middle):
		return -1.0
	var scale := image.get_size().y / camera.get_viewport().get_visible_rect().size.y
	var centre := camera.unproject_position(middle) * scale
	var half := (camera.unproject_position(middle + camera.global_basis.y * HEAD_SIZE / 2.0) * scale - centre).length()  # tune-ok
	var box := Rect2i(Rect2(centre - Vector2.ONE * half, Vector2.ONE * half * 2.0)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))  # tune-ok
	if not box.has_area():
		return -1.0
	var white := 0
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var color := image.get_pixel(x, y)
			if minf(color.r, minf(color.g, color.b)) >= WHITE:
				white += 1
	return snappedf(white / float(box.get_area()), 0.001)  # tune-ok


static func _enemy_of(scene: Node, action: BattleEvent) -> CombatantView:
	if action.target != null and action.target != action.source and scene.views.has(action.target.key):
		return scene.views[action.target.key]
	for key in scene.views:
		if not String(key).begins_with("party"):
			return scene.views[key]
	return scene.views[action.source.key]


static func _row(scene: Node, now: float, hero: CombatantView, enemy: CombatantView) -> Dictionary:
	var row := {"frame": now, "camera": _camera(scene._camera), "hero": _body(hero), "enemy": _body(enemy)}
	row["hero"]["holds"] = _holds(hero)
	for prop in scene._cues.prop_player._live:
		if prop.line >= 0 and prop.node.visible:
			row["thing"] = _numbers(prop.node.global_position)
			row["thing_m"] = snappedf(prop.size, 0.0001)  # tune-ok
			row["verb"] = String(prop.path.verbs[prop.line])
	return row


static func _camera(camera: Camera3D) -> Dictionary:
	var at := camera.global_transform
	return {"at": _numbers(at.origin), "right": _numbers(at.basis.x.normalized()), "up": _numbers(at.basis.y.normalized()),
			"back": _numbers(at.basis.z.normalized()), "fov": camera.fov}


static func _body(view: CombatantView) -> Dictionary:
	var out := {"feet": _numbers(view.global_position + view.path_offset()), "face": _numbers(face_way(view)),
			"hidden": view.is_cue_hidden() or not view.is_visible_in_tree(), "bones": {}, "all": []}
	var skeleton := view._skeleton
	if skeleton != null:
		for i in skeleton.get_bone_count():  # hair, hat and cloth too: how far the whole figure reaches
			out["all"].append(_numbers((skeleton.global_transform * skeleton.get_bone_global_pose(i)).origin))
		for bone in BONES:
			var index := skeleton.find_bone(bone)
			if index >= 0:
				out["bones"][bone] = _numbers((skeleton.global_transform * skeleton.get_bone_global_pose(index)).origin)
	return out


## The way the face looks (world), for every hero. CombatantView.head_forward() is no answer here: for a skin without a toon preset it
## gives the way the whole model stands, so a hero who turns his back still "looks" at the camera.
static func face_way(view: CombatantView) -> Vector3:
	var front := (view._model if view._model != null else view).global_transform.basis.orthonormalized().z
	var bone := view._skeleton.find_bone(&"Head") if view._skeleton != null else -1
	if bone < 0:
		return front
	var turn := view._head_look.world_turn() if view._head_look != null else Basis.IDENTITY  # the pose read here is without it
	return turn * head_way(view._skeleton, bone, front)


## Where the head bone looks now, whatever its own axes are: in the rest pose the face looks where the model does (`front`, world),
## and it turns with the bone from there.
static func head_way(skeleton: Skeleton3D, bone: int, front: Vector3) -> Vector3:
	var space := skeleton.global_transform.basis.orthonormalized()
	var turned := skeleton.get_bone_global_pose(bone).basis.orthonormalized() * skeleton.get_bone_global_rest(bone).basis.orthonormalized().inverse()
	return (space * turned * space.inverse() * front).normalized()


## Where the weapon in each hand is from grip to tip, or the hand or foot itself ("bare").
static func _holds(view: CombatantView) -> Dictionary:
	var out := {}
	for limb in LIMBS:
		var where: Array[StringName] = [limb]
		var hold := BladeHold.find(view, where)
		if hold != null:
			var pose := hold.now()
			out[limb] = {"grip": _numbers(pose * hold.grip), "tip": _numbers(pose * hold.tip), "bare": hold.bare}
	return out


## How the hero stands after the move: metres from his place, hidden or not, and whether his idle plays
## (his ready stance counts too: with a skin that names one he waits in it as soon as it is his turn again).
static func _end(view: CombatantView) -> Dictionary:
	var clip := String(view._anim.current_animation) if view._anim != null else ""
	var idles := [String(view._clips.get(&"idle", &"")), String(view._held_loop()),
			String(view.moment_clip(&"ready")), String(view.moment_clip(&"ready_loop"))]
	return {"off": snappedf(view.path_offset().length(), 0.001), "hidden": view.is_cue_hidden() or not view.is_visible_in_tree(),  # tune-ok
			"clip": clip, "idle": clip != "" and clip in idles}


## What the skinned meshes themselves show, which bones cannot: "eyes" and "mouth" the share of the nearer eye and of
## the mouth that no hat, hair or arm covers from here (left out for a body without eye bones or without a face mesh of its own), "tip" how many
## degrees the head nods down, "reach" the outermost points of the head with its hat and hair.
static func _head(view: CombatantView, from: Vector3) -> Dictionary:
	var out := {}
	var skeleton := view._skeleton
	var bone := skeleton.find_bone(&"Head") if skeleton != null else -1
	if bone < 0:
		return out
	var pose := skeleton.global_transform * skeleton.get_bone_global_pose(bone)
	var turn := (pose.basis * skeleton.get_bone_global_rest(bone).basis.inverse()).orthonormalized()
	out["tip"] = snappedf(-rad_to_deg(asin(clampf(turn.z.y, -1.0, 1.0))), 0.1)  # tune-ok
	var eyes: Array[Vector3] = []
	for side: String in ["l", "r"]:
		var best := -INF
		var at := Vector3.ZERO
		for i in skeleton.get_bone_count():
			var words := skeleton.get_bone_name(i).to_lower().replace("left", " l ").replace("right", " r ").replace("_", " ").split(" ", false)
			var ahead := skeleton.get_bone_global_rest(i).origin.z
			if side in words and "eye" in "".join(words) and not "brow" in "".join(words) and ahead > best:
				best = ahead
				at = (skeleton.global_transform * skeleton.get_bone_global_pose(i)).origin
		if best > -INF:
			eyes.append(at)
	var covers: Array[TriangleMesh] = []
	var faces := 0
	var hull: Array[Vector3] = []
	var far: Array[float] = []
	var ways: Array[Vector3] = []
	for x in 3:  # tune-ok
		for y in 3:  # tune-ok
			for z in 3:  # tune-ok
				ways.append(Vector3(x - 1, y - 1, z - 1))
				hull.append(pose.origin)
				far.append(ways[-1].dot(pose.origin))
	for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin == null or not mesh.is_visible_in_tree():
			continue
		var label := String(mesh.name).to_lower()
		if FACE_PARTS.any(func(word: String) -> bool: return word in label):
			faces += 1
			continue
		var now := mesh.bake_mesh_from_current_skeleton_pose()
		covers.append(now.generate_triangle_mesh())
		for surface in now.get_surface_count():
			for corner: Vector3 in now.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var point := skeleton.global_transform * corner
				if point.distance_squared_to(pose.origin) > HEAD_REACH * HEAD_REACH:
					continue
				for i in ways.size():
					if ways[i].dot(point) > far[i]:
						far[i] = ways[i].dot(point)
						hull[i] = point
	out["reach"] = hull.map(_numbers)
	if eyes.size() == 2 and faces > 0:  # tune-ok
		out["eyes"] = snappedf(_seen(_nearer(eyes, from), covers, skeleton, turn, from), 0.01)  # tune-ok
		out["mouth"] = snappedf(_seen((eyes[0] + eyes[1]) / 2.0 - turn.y * MOUTH_DROP, covers, skeleton, turn, from), 0.01)  # tune-ok
	return out


static func _nearer(eyes: Array[Vector3], from: Vector3) -> Vector3:
	return eyes[0] if from.distance_squared_to(eyes[0]) < from.distance_squared_to(eyes[1]) else eyes[1]


static func _seen(at: Vector3, covers: Array[TriangleMesh], skeleton: Skeleton3D, turn: Basis, from: Vector3) -> float:
	var to_local := skeleton.global_transform.affine_inverse()
	var seen := 0
	for spot in SPOTS:
		var point := to_local * (at + turn.x * spot.x + turn.y * spot.y)
		if covers.all(func(cover: TriangleMesh) -> bool: return cover.intersect_segment(to_local * from, point).is_empty()):
			seen += 1
	return seen / float(SPOTS.size())


static func _numbers(v: Vector3) -> Array:
	return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]  # tune-ok


## One picture: every still with its form frame (60 a second, 0 = the hit) and the beats running then.
static func _strip(tree: SceneTree, stills: Array[Dictionary], timeline: MoveTimeline, args: Dictionary) -> bool:
	var cols := maxi(1, int(args.get("watch-cols", "4")))
	var cell: Vector2i = stills[0]["image"].get_size()
	var step := cell + Vector2i(0, LABEL_HEIGHT)
	var page := SubViewport.new()
	page.size = Vector2i(step.x * cols, step.y * ceili(stills.size() / float(cols)))
	page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(page)
	for i in stills.size():
		var at := Vector2(step.x * (i % cols), step.y * (i / cols))
		var picture := TextureRect.new()
		picture.texture = ImageTexture.create_from_image(stills[i]["image"])
		picture.position = at + Vector2(0, LABEL_HEIGHT)
		page.add_child(picture)
		var label := Label.new()
		var frame := roundi((stills[i]["frame"] - timeline.contact_frame) * 60.0 / timeline.fps) + int(args.get("watch-zero", "0"))  # tune-ok
		label.text = "%d  %s" % [frame, _beats_at(args.get("watch-beats", ""), frame)]
		label.position = at + Vector2(8, 2)  # tune-ok
		label.add_theme_font_size_override("font_size", 22)  # tune-ok
		page.add_child(label)
	for i in 3:  # tune-ok
		await RenderingServer.frame_post_draw
	var error := page.get_texture().get_image().save_png(args["watch-strip"])
	page.queue_free()
	if error != OK:
		printerr("watch: could not save %s" % args["watch-strip"])
	return error == OK


static func _beats_at(beats: String, frame: int) -> String:
	var found := PackedStringArray()
	for beat in beats.split("|", false):
		var parts := beat.split(":")
		var from := int(parts[0])
		var to := int(parts[1])
		if frame >= from and frame < to or from == to and absi(frame - from) <= 1:
			found.append(parts[2])  # tune-ok
	return ", ".join(found)

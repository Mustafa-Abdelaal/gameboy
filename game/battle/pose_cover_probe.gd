class_name PoseCoverProbe
extends RefCounted
## The "effects cover the pose" check on a real battle (B24). Needs a renderer, so it runs through the invisible
## capture route (tools/check_pose_cover.sh), never in `--headless`. The battle must be a rehearsal
## (`--rehearse=<hero> --rehearse-move=<move>`). From the moment the move starts it takes samples; at each
## one the game is paused and three pictures of the same instant are taken: everything, the effects hidden,
## and the fighters alone in white on black. PoseCover does the counting and the verdict.
## `--cover-wash=1` adds a deliberately washed-out effect (tests/fixtures/pose_cover_wash.tres) to prove the check can fail.

## Visual layer (number 20) the fighters' meshes join for the mask picture; nothing else in the game uses it.
const MASK_LAYER := 1 << 19  # tune-ok
const WASH_LOOK := "res://tests/fixtures/pose_cover_wash.tres"
## Frames given to the renderer after a change, before a picture is taken.
## How far in front of the camera the washed-out test effect hangs (metres); it is big enough to fill the view from there.
const WASH_DISTANCE := 1.0  # tune-ok
const SETTLE_FRAMES := 2  # tune-ok


## Runs the check and returns the exit code: 0 passed, 1 failed or could not run.
static func run(tree: SceneTree, args: Dictionary) -> int:
	var cfg := Content.registry.find(&"PoseCoverConfig", &"pose_cover") as PoseCoverConfig
	if cfg == null:
		printerr("pose_cover: content/presentation/pose_cover.tres is missing")
		return 1
	if args.has("scene"):
		tree.change_scene_to_file(args["scene"])
	var wanted: String = args.get("scene", "")
	while tree.current_scene == null or (not wanted.is_empty() and tree.current_scene.scene_file_path != wanted):
		await tree.process_frame
	var scene := tree.current_scene
	if not args.has("rehearse") or not "_cues" in scene or not "views" in scene:
		printerr("pose_cover: needs a battle scene in rehearsal (--rehearse=<hero> --rehearse-move=<move>)")
		return 1
	# Wait for the move to start (its timeline is the cue player's action).
	var waited := 0
	while scene._cues.action() == null:
		await tree.process_frame
		waited += 1
		if waited > 600:  # tune-ok
			printerr("pose_cover: the move never started")
			return 1
	var wash_node: SceneFx = null
	if args.get("cover-wash", "0") == "1":
		wash_node = _add_wash(scene)
	var samples: Array = []
	var frame := 0
	var last_sample_frame := cfg.window_frames - (cfg.window_frames % cfg.step_frames)
	while frame <= last_sample_frame:
		if wash_node != null and is_instance_valid(wash_node):
			wash_node.global_position = _in_front_of(scene._camera)
		if frame % cfg.step_frames == 0:
			var s := await _sample(tree, scene, cfg, String(args.get("cover-dump", "")), frame)
			s["time"] = frame / float(cfg.fps)
			samples.append(s)
			print("pose_cover: t=%.2fs body=%d washed=%.1f%% effect_pixels=%d off_body=%d" % [
					s["time"], s["body_pixels"], s["share"] * 100.0, s["effect_pixels"], s["off_body_pixels"]])  # tune-ok
		await tree.process_frame
		frame += 1
	if wash_node != null and is_instance_valid(wash_node):
		wash_node.queue_free()
	var verdict := PoseCover.evaluate(samples, cfg.step_frames / float(cfg.fps), cfg)
	print("pose_cover: worst %.1f%% of the fighters washed out at %.2fs (limit %.0f%%); the effects changed up to %d pixels" % [
			verdict["worst_share"] * 100.0, verdict["worst_time"], cfg.max_washed_share * 100.0, verdict["max_effect_pixels"]])  # tune-ok
	for p in verdict["problems"]:
		print("pose_cover: PROBLEM %s" % p)
	print("pose_cover: RESULT %s" % ("PASSED" if verdict["ok"] else "FAILED"))
	return 0 if verdict["ok"] else 1


## Pauses the game, takes the three pictures of this instant, restores everything and resumes.
## With `dump_dir` set, the three pictures are also saved there as PNG (`<frame>_all.png`, `_base.png`, `_mask.png`).
static func _sample(tree: SceneTree, scene: Node, cfg: PoseCoverConfig, dump_dir := "", frame := 0) -> Dictionary:
	var clock: BattleClock = scene._clock
	clock.set_paused(true)
	var hud: CanvasLayer = scene.get_node("HUD")
	hud.visible = false  # the 2D interface is in none of the pictures
	for i in SETTLE_FRAMES:
		await tree.process_frame
	var all := await _grab(tree, cfg)
	var hidden := _hide_effects(scene)
	for i in SETTLE_FRAMES:
		await tree.process_frame
	var base := await _grab(tree, cfg)
	var undo_mask := _mask_on(scene)
	for i in SETTLE_FRAMES:
		await tree.process_frame
	var mask := await _grab(tree, cfg)
	undo_mask.call()
	for item in hidden:
		item["node"].visible = item["was"]
	hud.visible = true
	clock.set_paused(false)
	if not dump_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(dump_dir)
		all.save_png(dump_dir.path_join("%03d_all.png" % frame))
		base.save_png(dump_dir.path_join("%03d_base.png" % frame))
		mask.save_png(dump_dir.path_join("%03d_mask.png" % frame))
	return PoseCover.measure(all, base, mask, cfg)


static func _grab(tree: SceneTree, cfg: PoseCoverConfig) -> Image:
	await RenderingServer.frame_post_draw
	var img := tree.root.get_viewport().get_texture().get_image()
	var h := int(round(cfg.analysis_width * float(img.get_height()) / img.get_width()))
	img.resize(cfg.analysis_width, h, Image.INTERPOLATE_BILINEAR)
	img.convert(Image.FORMAT_RGB8)
	return img


## Hides every effect: the battle's effects player (3D nodes, lights and its screen layers) and each fighter's weapon
## trail. Returns what to put back: [{node, was}].
static func _hide_effects(scene: Node) -> Array:
	var out: Array = []
	var nodes: Array = [scene.fx]
	for c in scene.fx.get_children():
		if c is CanvasLayer:
			nodes.append(c)
	for key in scene.views:
		var trail := (scene.views[key] as Node).get_node_or_null("WeaponTrail")
		if trail != null:
			nodes.append(trail)
	for n in nodes:
		out.append({"node": n, "was": n.visible})
		n.visible = false
	return out


## Shows only the fighters, as flat white on black. Returns a Callable that puts everything back.
static func _mask_on(scene: Node) -> Callable:
	var camera: Camera3D = scene._camera
	var saved: Array = []
	for key in scene.views:
		# The model (with the weapon in its hand) is the fighter; a view without a model is a capsule. The blob
		# shadow and the turn ring are quads of the view, not the body.
		var view: Node = scene.views[key]._model if scene.views[key]._model != null else scene.views[key]
		for mesh in view.find_children("*", "MeshInstance3D", true, false):
			var m := mesh as MeshInstance3D
			if m is WeaponTrail or m.mesh is QuadMesh:
				continue
			saved.append({"mesh": m, "override": m.material_override, "overlay": m.material_overlay, "layers": m.layers})
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color.WHITE  # tune-ok
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	for item in saved:
		var m: MeshInstance3D = item["mesh"]
		m.material_override = white
		m.material_overlay = null
		m.layers = MASK_LAYER
	var black := Environment.new()
	black.background_mode = Environment.BG_COLOR
	black.background_color = Color.BLACK  # tune-ok
	var old_env := camera.environment
	var old_mask := camera.cull_mask
	camera.environment = black
	camera.cull_mask = MASK_LAYER
	return func() -> void:
		for item in saved:
			var m: MeshInstance3D = item["mesh"]
			if is_instance_valid(m):
				m.material_override = item["override"]
				m.material_overlay = item["overlay"]
				m.layers = item["layers"]
		camera.environment = old_env
		camera.cull_mask = old_mask


## The deliberately bad effect: a huge additive white glow right in front of the camera, under the effects player.
static func _add_wash(scene: Node) -> SceneFx:
	var node := SceneFx.new()
	node.look = load(WASH_LOOK) as SceneFxLook
	scene.fx.add_child(node)
	node.global_position = _in_front_of(scene._camera)
	return node


## A spot straight ahead of the camera (it moves during the move, so the wash is moved with it each frame).
static func _in_front_of(camera: Camera3D) -> Vector3:
	return camera.global_position - camera.global_transform.basis.z * WASH_DISTANCE

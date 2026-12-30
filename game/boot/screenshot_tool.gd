extends Node
## Autoload. Does nothing unless the game is started with user args after `--`:
##   --screenshot=<path.png> [--scene=<res://path.tscn>] [--frames=<n>] [--autoplay=<n>]
## Opens the scene (or keeps the main scene), waits n frames, saves the
## viewport as a PNG, and quits. With --autoplay the battle scene plays n
## actions by itself first (it reads the arg); the screenshot waits until
## they are done, then waits the frames. `--shot=<name>` cuts to that camera shot first (B20). Exit code 0 on success, 1 on failure.
## Used by tools/screenshot.sh for visual checks; needs a display (tools/screenshot.sh
## gives it an invisible one by default).
##
## Clip mode: `--clip=<sheet.png> --scene=... --autoplay=<n>` records frames of action n
## (from the moment it starts until it ends, or --maxframes) and saves one numbered contact
## sheet. Extra args: [--step=3] (keep every 3rd frame) [--cells=16] [--cols=4]
## [--fromstart=1 records from the scene start, no autoplay]
## [--maxframes=180] [--cellw=480] [--seed=1] [--skipdraw=0 draws every frame] [--fps=30] [--sync-hit=1] (rehearsal: frame 0 = the first hit landing). Run with `--fixed-fps 30` so frames are deterministic.
## Used by tools/capture_clip.sh.
##
## Movie mode: `--movie=<time scale> --scene=...` only opens the scene and slows game time to that scale (0.25 = a
## quarter speed), for Godot's own movie writer: `godot --write-movie out.avi --fixed-fps 30 --quit-after <frames> -- --movie=0.25 ...`
## (every frame is drawn, so 1 s of move at 0.25 is 120 video frames). Used by tools/move_video.sh. `--plain=1` and
## `--moments=<json>` (movie mode) add tools/capture/film_review.gd. `--seqdir=<dir>` (clip mode)
## also saves every kept frame as a full-size numbered PNG there (tools/move_frames.sh).
##
## `--enemy=<id>[,<id>]` (movie and clip mode, with `--rehearse=`): the practising hero faces these real enemies instead
## of the training dummy.
##
## Pose-cover mode: `--cover=1 --scene=... --rehearse=<hero> --rehearse-move=<move>` runs PoseCoverProbe (B24); see tools/check_pose_cover.sh.
##
## Watch mode: `--watch=<out.json> --scene=... --rehearse=<hero> --watch-move=<move>` runs MoveWatchProbe; see tools/anim/watch_move.py.
##
## Pipeline mode: `--pipelines=<frames> [--scene=...]` counts shader pipeline compiles (the
## engine's five PIPELINE_COMPILATIONS monitors) every frame for that many frames after the scene
## is in, and prints each frame where a count rose, with the effect nodes that appeared that frame
## (a SceneFx node marks a scene hit effect). Used by tools/pipeline_probe.sh (first-hit stall check, B08).
## With `--times=1` it prints every frame's real milliseconds too, and marks the impact frames (B25).

const DEFAULT_FRAMES := 10


func _ready() -> void:
	var args := _parse_user_args()
	if args.has("screenshot") or args.has("clip") or args.has("cover") or args.has("watch") or args.has("pipelines") or args.has("movie"):
		seed(int(args.get("seed", 1)))  # same random numbers every run (particles, pitch, tilt): same picture
		_set_up_battle(args)
	if args.has("movie"):
		_run_movie.call_deferred(args)
	elif args.has("cover"):
		_run_cover.call_deferred(args)
	elif args.has("watch"):
		_run_watch.call_deferred(args)
	elif args.has("pipelines"):
		_run_pipelines.call_deferred(args)
	elif args.has("clip"):
		_run_clip.call_deferred(args)
	elif args.has("screenshot"):
		_run.call_deferred(args)


## Which fight and which heroes, for every mode that opens the battle (stills, clips, films).
func _set_up_battle(args: Dictionary) -> void:
	if args.has("encounter"):  # `--encounter=<id>`: play that fixed encounter (e.g. five_enemies for HUD checks)
		RunSetup.fixed_encounter = StringName(args["encounter"])
	if args.has("squad"):  # `--squad=welt,archer,mydei,saber`: these heroes in the front row (HUD icon checks)
		var heroes: Array[CharacterData] = []
		var registry := ContentRegistry.new()
		registry.load_all()
		for hero_id in String(args["squad"]).split(","):
			var hero := registry.character(StringName(hero_id))
			if hero != null:
				heroes.append(hero)
		RunSetup.squad = heroes
		if args.has("picked"):  # `--picked=1`: a fixed fight (the golden battle) plays with this squad too
			RunSetup.picked_squad = true


## `--enemy=<id>[,<id>]`: puts the real enemies into the rehearsal encounter (in memory only). They keep their HP,
## shield layers and looks, and get the dummy's speed so the hero still moves first; rehearsal gives them no turn.
## Called after the autoloads are ready (Content comes after this one) and before the battle scene opens.
func _set_real_enemies(args: Dictionary) -> void:
	if not args.has("enemy"):
		return
	var rehearsal := Content.registry.encounter(&"rehearsal")
	var real: Array[EnemyData] = []
	for id in String(args["enemy"]).split(","):
		var found := Content.registry.enemy(StringName(id))
		if found == null:
			printerr("screenshot: no enemy '%s'" % id)
			get_tree().quit(1)
			return
		var copy := found.duplicate() as EnemyData
		copy.speed = rehearsal.enemies[0].speed
		real.append(copy)
	rehearsal.enemies = real


func _parse_user_args() -> Dictionary:
	var result := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			var parts := arg.substr(2).split("=", true, 1)
			result[parts[0]] = parts[1]
	return result


func _run(args: Dictionary) -> void:
	var out_path: String = args["screenshot"]
	var frames := int(args.get("frames", DEFAULT_FRAMES))
	var skip_draw: bool = args.get("skipdraw", "1") != "0"
	if skip_draw:
		_set_drawing(false)  # loading and the lead-in are not drawn, only the last frames are
	if args.get("outline", "1") == "0":  # `--outline=0`: toon characters without the ink outline, for before/after stills (B17)
		ToonLook.outline_allowed = false
	if args.has("scene"):
		var err := get_tree().change_scene_to_file(args["scene"])
		if err != OK:
			printerr("screenshot: could not open scene %s (error %d)" % [args["scene"], err])
			get_tree().quit(1)
			return
	# change_scene_to_file() swaps the scene in a frame or two later.
	var wanted: String = args.get("scene", "")
	while get_tree().current_scene == null or \
			(not wanted.is_empty() and get_tree().current_scene.scene_file_path != wanted):
		await get_tree().process_frame
	var scene := get_tree().current_scene
	if args.has("window"):  # `--window=1024x768`: this window size; CAPTURE_RES alone loses to the menu's own window fit
		var size := String(args["window"]).split("x")
		get_window().size = Vector2i(int(size[0]), int(size[1]))
	# Skip drawing the lead-in: the game still runs every frame, only the (slow, software) render is off.
	if args.has("autoplay") and scene != null and scene.has_method("is_autoplaying") \
			and scene.is_autoplaying():
		await scene.autoplay_finished
	for i in frames:
		if skip_draw and i == maxi(frames - 3, 0):
			_set_drawing(true)  # a few drawn frames before the grab so effects and temporal passes settle
		await get_tree().process_frame
	_set_drawing(true)
	if args.has("shot"):
		await _force_shot(scene, args)
	if args.has("closeup"):
		await _force_closeup(scene, args)
	if args.has("head_turn"):
		await _force_head_turn(scene, args)
	if args.has("flash"):
		await _force_flash(scene, args)
	if args.has("react"):
		await _force_react(scene, args)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		printerr("screenshot: viewport image is empty (headless mode cannot render)")
		get_tree().quit(1)
		return
	var save_err := image.save_png(out_path)
	if save_err != OK:
		printerr("screenshot: could not save %s (error %d)" % [out_path, save_err])
		get_tree().quit(1)
		return
	print("screenshot: saved %s" % out_path)
	get_tree().quit(0)


## Turns drawing of the main window on or off (the simulation keeps running either way).
func _set_drawing(on: bool) -> void:
	RenderingServer.viewport_set_update_mode(get_tree().root.get_viewport_rid(),
			RenderingServer.VIEWPORT_UPDATE_ALWAYS if on else RenderingServer.VIEWPORT_UPDATE_DISABLED)


## `--shot=<camera shot name>` (battle scenes): cuts the camera to that shot of the rig for the acting
## unit (as at the start of its turn) and waits 3 frames. Used for the idle framing stills (B20).
func _force_shot(scene: Node, args: Dictionary) -> void:
	if scene == null or not "_director" in scene or not "sim" in scene:
		printerr("screenshot: --shot needs a battle scene")
		return
	scene._director.show_actor(scene.sim.current_actor(), StringName(args["shot"]), false)
	for i in 3:
		await get_tree().process_frame


## `--flash=<light|heavy|crit|kill|ultimate>` (battle scenes): forces that tier's hit flash on the
## every fighter (or only keys starting `--flashwho=`), then waits `--after=<n>` frames (default 0, inside the hold) before the capture.
## `--brightness=<x>` tries another flash_brightness. Used for the hit-flash stills (B07).
func _force_flash(scene: Node, args: Dictionary) -> void:
	if scene == null or not "views" in scene:
		printerr("screenshot: --flash needs a battle scene")
		return
	var tier := FeedbackLibrary.tier_from_name(StringName(args["flash"]))
	if tier < 0:
		printerr("screenshot: unknown flash tier %s" % args["flash"])
		return
	var prefix: String = args.get("flashwho", "")
	if args.has("brightness") and scene.config.feedback != null:
		scene.config.feedback.flash_brightness = float(args["brightness"])  # trial value, not saved
	for key in scene.views:
		if String(key).begins_with(prefix):
			var view: CombatantView = scene.views[key]
			print("flash: %s overlay=%s material=%s visible=%s" % [key, view._overlay != null, view._material != null, view.is_visible_in_tree()])
			view.flash({}, tier)
	for i in int(args.get("after", 0)):
		await get_tree().process_frame


## `--closeup=<key prefix>` (battle scenes): puts the camera in front of the first fighter whose key
## starts with that prefix, looking at `--closeupheight=<m>` (default 1.45, about the head) from
## `--closeupdist=<m>` (default 2.2) away, along the camera's own line of sight, then waits 3 frames (B15).
func _force_closeup(scene: Node, args: Dictionary) -> void:
	if scene == null or not "views" in scene or not "_director" in scene:
		printerr("screenshot: --closeup needs a battle scene")
		return
	for key in scene.views:
		if String(key).begins_with(args["closeup"]):
			var view: CombatantView = scene.views[key]
			var target := view.global_position + Vector3.UP * float(args.get("closeupheight", 1.45))
			var from: Vector3 = scene._camera.global_position
			if args.has("closeupyaw"):  # swing the camera round the head, e.g. to look at the face from the front
				from = target + Basis(Vector3.UP, deg_to_rad(float(args["closeupyaw"]))) * (from - target)
			var pos := target + (from - target).normalized() * float(args.get("closeupdist", 2.2))
			scene._director.place_fixed(pos, target, scene.config.camera_fov)
			break
	for i in 3:
		await get_tree().process_frame


## `--head_turn=<degrees>` (battle scenes, with `--closeup`): turns the head bone of the closeup fighter by that yaw
## around the bone's own up axis (positive = towards the fighter's left), stops that fighter's clock so the pose is
## held, and refreshes the face shadow's head vectors. `--closeupyaw=<deg>` (read by --closeup) swings the camera
## round the fighter's head by that angle, 0 = the camera's own side. `--face_shadow_color=<html>` tries another shadow colour; `--old_face=1` puts the old body-shader face back; `--sun_yaw=<deg>` turns the sun round the vertical (45 = from the front right of a fighter facing +X). Used for the face shadow stills (B16).
func _force_head_turn(scene: Node, args: Dictionary) -> void:
	if scene == null or not "views" in scene:
		printerr("screenshot: --head_turn needs a battle scene")
		return
	for key in scene.views:
		if String(key).begins_with(args.get("closeup", "party")):
			var view: CombatantView = scene.views[key]
			view.auto_tick = false
			var skeleton := view._skeleton
			if skeleton == null or view._head_bone < 0:
				printerr("screenshot: --head_turn found no head bone")
				return
			var q := skeleton.get_bone_pose_rotation(view._head_bone)
			skeleton.set_bone_pose_rotation(view._head_bone, q * Quaternion(Vector3.UP, deg_to_rad(float(args["head_turn"]))))
			view._update_face_shadow()
			if args.has("old_face"):  # the B15 look for comparison: the body shader, no light map, on the face meshes
				for mesh in view._face_meshes:
					var surface := view._skin.toon_preset.surface_for(String(mesh.name))
					var old := ShaderMaterial.new()
					old.shader = ToonLook.SHADER
					old.set_shader_parameter("base_tex", surface.base)
					old.set_shader_parameter("ramp_warm", surface.ramp_warm)
					old.set_shader_parameter("ramp_cool", surface.ramp_cool)
					old.set_shader_parameter("has_light_map", false)
					old.set_shader_parameter("ramp_scale", view._skin.toon_preset.ramp_scale)
					old.set_shader_parameter("ramp_offset", view._skin.toon_preset.ramp_offset)
					mesh.set_surface_override_material(0, old)
			if args.has("face_shadow_color"):  # trial value to make the shadow easy to see, not saved
				for mesh in view._face_meshes:
					(mesh.get_surface_override_material(0) as ShaderMaterial).set_shader_parameter("shadow_color", Color(args["face_shadow_color"]))
			print("head_turn: %s forward=%s right=%s" % [key, view._face_meshes[0].get_instance_shader_parameter("head_forward"), view._face_meshes[0].get_instance_shader_parameter("head_right")])
			break
	if args.has("sun_yaw") and scene.has_node("Sun"):  # trial sun direction, not saved (the stage's own sun is behind Welt's right shoulder)
		var sun := scene.get_node("Sun") as DirectionalLight3D
		sun.rotation_degrees = Vector3(sun.rotation_degrees.x, float(args["sun_yaw"]), 0.0)
	for i in 3:
		await get_tree().process_frame


## `--react=<light|heavy|crit|kill|ultimate>` (battle scenes): starts that tier's hit on the first
## view whose key starts with `--reactwho=` (default `enemy`), hit by the first fighter of the other side: hit-stop,
## flash and the hit reaction (shake, squash, knockback). `--slow=<x>` first slows the battle clock
## to x (0.25 = quarter speed); `--after=<n>` frames pass before the capture (B12).
func _force_react(scene: Node, args: Dictionary) -> void:
	if scene == null or not "views" in scene or scene.config.feedback == null:
		printerr("screenshot: --react needs a battle scene")
		return
	var tier := FeedbackLibrary.tier_from_name(StringName(args["react"]))
	if tier < 0:
		printerr("screenshot: unknown react tier %s" % args["react"])
		return
	var who: String = args.get("reactwho", "enemy")
	var target: CombatantView = null
	var source: CombatantView = null
	for key in scene.views:
		var view: CombatantView = scene.views[key]
		if target == null and String(key).begins_with(who):
			target = view
		elif source == null and String(key).begins_with("enemy" if who.begins_with("party") else "party"):
			source = view
	if target == null or source == null:
		printerr("screenshot: --react found no target or no attacker")
		return
	print("react: target %s model=%s skeleton=%s" % [target.key, target._model != null, target._skeleton != null])
	if args.has("slow"):
		scene._clock.set_speed(float(args["slow"]))
	var lib: FeedbackLibrary = scene.config.feedback
	var seconds := lib.hitstop_seconds(tier)
	target.freeze_body(seconds)
	target.react(lib, tier, target.global_position - source.global_position, seconds)
	target.flash({}, tier)
	for i in int(args.get("after", 0)):
		await get_tree().process_frame


# --- Movie mode ----------------------------------------------------------------

func _run_movie(args: Dictionary) -> void:
	_set_real_enemies(args)
	if args.has("plain") or args.has("moments"):
		var review: Node = load("res://tools/capture/film_review.gd").new()
		review.args = args
		add_child(review)
	if args.has("scene"):
		get_tree().change_scene_to_file(args["scene"])
	Engine.time_scale = float(args["movie"])


# --- Pose-cover mode ---------------------------------------------------------

## `--cover=1 --scene=res://game/battle/battle.tscn --rehearse=<hero> --rehearse-move=<move> [--cover-wash=1]`:
## the "effects cover the pose" check (B24, PoseCoverProbe). Prints the samples and the verdict, exits 0 or 1.
## Used by tools/check_pose_cover.sh (run with `--fixed-fps 30`).
func _run_cover(args: Dictionary) -> void:
	var code: int = await PoseCoverProbe.run(get_tree(), args)
	get_tree().quit(code)


# --- Watch mode --------------------------------------------------------------

func _run_watch(args: Dictionary) -> void:
	var ultimate: bool = args.get("watch-move", "") == "ultimate"
	var code: int = await UltWatchProbe.run(get_tree(), args) if ultimate else await MoveWatchProbe.run(get_tree(), args)
	get_tree().quit(code)


# --- Pipeline mode -----------------------------------------------------------

const _PIPELINE_MONITORS := {
	"canvas": Performance.PIPELINE_COMPILATIONS_CANVAS,
	"mesh": Performance.PIPELINE_COMPILATIONS_MESH,
	"surface": Performance.PIPELINE_COMPILATIONS_SURFACE,
	"draw": Performance.PIPELINE_COMPILATIONS_DRAW,
	"specialization": Performance.PIPELINE_COMPILATIONS_SPECIALIZATION,
}

var _added_this_frame: PackedStringArray = []


func _pipeline_counts() -> Dictionary:
	var out := {}
	for k in _PIPELINE_MONITORS:
		out[k] = int(Performance.get_monitor(_PIPELINE_MONITORS[k]))
	return out


func _on_node_added(n: Node) -> void:
	if n is SceneFx:
		_added_this_frame.append("SceneFx:%s" % (n as SceneFx).look.id if (n as SceneFx).look != null else "SceneFx")
	elif n is Light3D or n is GPUParticles3D or n is CPUParticles3D:
		_added_this_frame.append(n.get_class())


func _run_pipelines(args: Dictionary) -> void:
	var frames := int(args["pipelines"])
	if args.has("scene"):
		get_tree().change_scene_to_file(args["scene"])
	var wanted: String = args.get("scene", "")
	var before := _pipeline_counts()
	print("pipelines: at start %s" % before)
	while get_tree().current_scene == null or \
			(not wanted.is_empty() and get_tree().current_scene.scene_file_path != wanted):
		await get_tree().process_frame
	get_tree().node_added.connect(_on_node_added)
	var last := _pipeline_counts()
	print("pipelines: scene in, loading total %s" % last)
	var play_total := 0
	for f in frames:
		_added_this_frame = []
		var t0 := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		if args.has("times"):
			var scene := get_tree().current_scene
			var mark := " impact" if "_impact" in scene and scene._impact.is_showing() else ""
			print("pipelines: frame %d took %.0f ms%s" % [f, (Time.get_ticks_usec() - t0) / 1000.0, mark])
		var now := _pipeline_counts()
		var rose := PackedStringArray()
		for k in now:
			if now[k] > last[k]:
				rose.append("%s+%d" % [k, now[k] - last[k]])
				play_total += now[k] - last[k]
		if not rose.is_empty() or _added_this_frame.has("SceneFx:welt_basic_hit"):
			print("pipelines: frame %d compiles [%s] added [%s]" % [f, ", ".join(rose), ", ".join(_added_this_frame)])
		elif not _added_this_frame.is_empty():
			print("pipelines: frame %d no compiles, added [%s]" % [f, ", ".join(_added_this_frame)])
		last = now
	print("pipelines: done, %d compiles in the %d frames after the scene was in; totals %s" % [play_total, frames, last])
	get_tree().quit(0)


# --- Clip mode ---------------------------------------------------------------

## 3x5 digit shapes for the frame numbers (one string of 15 cells per digit).
const _DIGITS := [
	"111101101101111", "010110010010111", "111001111100111", "111001111001111",
	"101101111001001", "111100111001111", "111100111101111", "111001001001001",
	"111101111101111", "111101111001111",
]


func _run_clip(args: Dictionary) -> void:
	var out_path: String = args["clip"]
	var step := maxi(1, int(args.get("step", 3)))
	var cells := maxi(1, int(args.get("cells", 16)))
	var cols := maxi(1, int(args.get("cols", 4)))
	var max_frames := int(args.get("maxframes", 180))
	var cell_w := int(args.get("cellw", 480))
	var fps := float(args.get("fps", 30))  # only for the time labels; match --fixed-fps
	_set_real_enemies(args)
	if args.has("scene"):
		get_tree().change_scene_to_file(args["scene"])
	var wanted: String = args.get("scene", "")
	while get_tree().current_scene == null or \
			(not wanted.is_empty() and get_tree().current_scene.scene_file_path != wanted):
		await get_tree().process_frame
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("is_last_autoplay_action_running"):
		printerr("clip: the scene is not a battle (needs --autoplay=<n>)")
		get_tree().quit(1)
		return
	# Rehearsal clip (B23): `--rehearse=<hero> --rehearse-move=basic --maxframes=N --from=F` records
	# game frames F to N from the scene start, with no autoplay to wait for.
	var rehearsal := args.has("rehearse") or args.has("fromstart")  # fromstart: no autoplay (the opening)
	var first := int(args.get("from", 0))
	# Wait for the last autoplayed action to start (the earlier ones run fast, unrecorded).
	_set_drawing(false)  # nothing is drawn until a frame is kept
	while not rehearsal and not scene.is_last_autoplay_action_running():
		if not scene.is_autoplaying():
			printerr("clip: autoplay ended before action %s started" % args.get("autoplay", "?"))
			get_tree().quit(1)
			return
		await get_tree().process_frame
	# `--sync-hit`: frame 0 is the moment the first hit lands (its damage number shows), so the strip is the same every run.
	while rehearsal and args.get("sync-hit", "0") != "0" and "_move_total" in scene and int(scene._move_total) <= 0:
		await get_tree().process_frame
	var shots: Array[Image] = []
	var frame := 0
	var track_dir := Vector3.ZERO  # --track: the fixed direction the camera looks from, set on the first frame
	while (rehearsal or scene.is_last_autoplay_action_running()) and frame < max_frames:
		if args.has("track"):
			track_dir = _track_fighter(scene, args, track_dir)
		# One turn of this loop is one game frame. Waiting only for the drawing on a kept frame would end in the
		# middle of it, and the next skipped frame would then be the rest of the same one: the clock ran double.
		await get_tree().process_frame
		if frame >= first and (frame - first) % step == 0:
			_set_drawing(true)
			await RenderingServer.frame_post_draw
			_set_drawing(false)
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			if args.has("seqdir"):
				DirAccess.make_dir_recursive_absolute(args["seqdir"])
				img.save_png("%s/frame_%04d.png" % [args["seqdir"], frame])
			var cell_h := int(round(cell_w * float(img.get_height()) / img.get_width()))
			img.resize(cell_w, cell_h, Image.INTERPOLATE_LANCZOS)
			shots.append(img)
		frame += 1
	_set_drawing(true)
	# Take `cells` evenly spaced shots if there are more.
	var picked: Array[int] = []
	if shots.size() <= cells:
		for i in shots.size():
			picked.append(i)
	else:
		for i in cells:
			picked.append(int(round(i * (shots.size() - 1) / float(cells - 1))))
	if picked.is_empty():
		printerr("clip: no frames captured")
		get_tree().quit(1)
		return
	var cw := shots[0].get_width()
	var ch := shots[0].get_height()
	var rows := int(ceil(picked.size() / float(cols)))
	var sheet := Image.create(cw * cols, ch * rows, false, Image.FORMAT_RGB8)
	sheet.fill(Color.BLACK)
	var labels := PackedStringArray()
	for k in picked.size():
		var x := (k % cols) * cw
		var y := (k / cols) * ch
		sheet.blit_rect(shots[picked[k]], Rect2i(0, 0, cw, ch), Vector2i(x, y))
		# Number k+1 in the corner; the game frame it shows is picked[k] * step.
		_draw_number(sheet, k + 1, Vector2i(x + 6, y + 6))
		sheet.fill_rect(Rect2i(x + cw - 1, y, 1, ch), Color(0, 0, 0))
		labels.append("%d=frame %d (%.2fs)" % [k + 1, first + picked[k] * step,
				(first + picked[k] * step) / fps])
	var save_err := sheet.save_png(out_path)
	if save_err != OK:
		printerr("clip: could not save %s (error %d)" % [out_path, save_err])
		get_tree().quit(1)
		return
	print("clip: saved %s (%d frames of %d recorded, action lasted %d game frames)" % [
			out_path, picked.size(), shots.size(), frame])
	print("clip: ", ", ".join(labels))
	get_tree().quit(0)


## `--track=<key prefix>` (clip mode): every frame the camera follows that fighter from a fixed side, so a close
## strip shows the cloth mid-move. `--trackdist=<m>` (default 3), `--trackheight=<m>` (default 1.0),
## `--trackyaw=<deg>` swings the viewpoint round the fighter (0 = the battle camera's side, 180 = from behind).
## Returns the viewing direction (pass it back in on the next frame).
func _track_fighter(scene: Node, args: Dictionary, dir: Vector3) -> Vector3:
	for key in scene.views:
		if String(key).begins_with(args["track"]):
			var view: CombatantView = scene.views[key]
			var target := view.global_position + Vector3.UP * float(args.get("trackheight", 1.0))
			if dir == Vector3.ZERO:
				var d: Vector3 = scene._camera.global_position - target
				d.y = 0.0
				dir = (Basis(Vector3.UP, deg_to_rad(float(args.get("trackyaw", 0)))) * d).normalized()
			scene._director.place_fixed(target + dir * float(args.get("trackdist", 3.0)), target, scene.config.camera_fov)
			break
	return dir


func _draw_number(img: Image, n: int, at: Vector2i) -> void:
	const SCALE := 5
	var text := str(n)
	var w := text.length() * 4 * SCALE + SCALE
	img.fill_rect(Rect2i(at.x - SCALE, at.y - SCALE, w + SCALE, 7 * SCALE + SCALE), Color(0, 0, 0, 1))
	for ci in text.length():
		var pattern: String = _DIGITS[int(text[ci])]
		for i in 15:
			if pattern[i] == "1":
				var px := at.x + ci * 4 * SCALE + (i % 3) * SCALE
				var py := at.y + (i / 3) * SCALE
				img.fill_rect(Rect2i(px, py, SCALE, SCALE), Color(1, 0.9, 0.2))

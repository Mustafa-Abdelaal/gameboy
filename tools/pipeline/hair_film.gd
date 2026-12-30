extends SceneTree
## Films a hero's head from the front and the side while real clips play, and measures how his hair or cloth chains swing.
## Run it once before a change to his bones or springs and once after; the second run makes the before/after sheet and
## says how far the body's own bones moved between the two (it should be nothing).
## Run: tools/heavy.sh tools/capture_clip_script.sh <repo>/tools/pipeline/hair_film.gd --id=kenshiro --out=/absolute/after \
##        [--before=/absolute/before] [--shots=idle:1.0,heavy:0.5] [--measure=idle,basic,light,heavy,ultimate,hit] [--away=0.95]
## To find good springs first, without pictures (tools/heavy.sh tools/godot.sh headless --script res://tools/pipeline/hair_film.gd -- ...):
## --shots= "--try=2:0.35;6:0.2" plays every clip once per "stiffness:drag" for all chains (add ":x,y,z:hz" for a swinging wind).
## A shot is <what>:<seconds>; <what> is idle, hit, or an attack named like the skin's clips (basic = <id>_basic).
## Words: "swing" = how far a chain's tip is from where stiff hair would put it; "flip" = a bone turning over 45 degrees in one step.

const VIEW_SCENE := "res://game/battle/combatant_view.tscn"  # loaded late: it needs the game's Content singleton
const CONFIG := "res://content/presentation/battle_presentation.tres"
const STAGE := "res://content/stages/dirt_duel.tres"
const CELL := Vector2i(300, 300)
const STEP := 1.0 / 60.0
const SETTLE_STEPS := 60  # idle before every clip
const MEASURE_STEPS := 240
const POSE_EVERY := 10
const FLIP_DEGREES := 45.0
const FOV := 24.0
const LIFT := 0.05  # the picture's middle, above the head bone
const BACKDROP := Color(0.42, 0.46, 0.55)
## Camera places as he sees them: x his left, z in front of him.
const DIRECTIONS := {"front": Vector3(0.25, 0.05, 1), "side": Vector3(1, 0.05, -0.1)}

var _args := {}
var _vp: SubViewport
var _cam: Camera3D
var _label: Label
var _view: Node3D  # a CombatantView; naming the class here would load it before Content exists
var _chain_bones := {}  # bone number -> name
var _chains: Array = []  # [root, end] bone numbers
var _try: Array = []  # stiffness, drag, wind, wind swings a second: instead of the hero's own
var _now := {}  # what skeleton_updated saw this step
var _poses := {}  # "<clip> <step>" -> the body bones' places and turns


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame  # the singletons are ready now
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			_args[p[0]] = p[1]
	var out := String(_args["out"])
	DirAccess.make_dir_recursive_absolute(out)
	_build_stage()
	var shots: Array = []
	for s in String(_args.get("shots", "idle:1.0,idle:2.5,heavy:0.5,heavy:0.9,heavy:1.3")).split(",", false):
		var p := s.split(":")
		shots.append([p[0], p[1].to_float()])
	for setting in String(_args.get("try", "own")).split(";", false):
		_try = [] if setting == "own" else Array(setting.split(":"))
		if not _try.is_empty():
			print("TRY ", setting)
		for clip in String(_args.get("measure", "idle,basic,light,heavy,ultimate,hit")).split(",", false):
			await _play(clip, shots, out)
	if shots.is_empty():
		quit()
		return
	_compare_poses(out)
	_make_sheet(shots, out)
	quit()


func _build_stage() -> void:
	_vp = SubViewport.new()
	_vp.size = CELL
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(_vp)
	var stage := load(STAGE) as StageData
	var world := Node3D.new()
	var we := WorldEnvironment.new()
	var light := DirectionalLight3D.new()
	_vp.add_child(world)
	_vp.add_child(we)
	_vp.add_child(light)
	StageBuilder.build(stage, world, we, light)
	var director := LightingDirector.new()
	_vp.add_child(director)
	director.bind(we, light, world)
	director.set_base(stage.lighting)
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = BACKDROP
	world.visible = false
	_cam = Camera3D.new()
	_cam.fov = FOV
	_vp.add_child(_cam)
	_cam.current = true
	_label = Label.new()
	_label.position = Vector2(8, 4)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	_vp.add_child(_label)


func _new_view() -> void:
	seed(7)
	_view = (load(VIEW_SCENE) as PackedScene).instantiate()
	_view.auto_tick = false
	_vp.add_child(_view)
	var unit := Combatant.from_character(load("res://content/characters/%s.tres" % _args["id"]) as CharacterData, 0)
	_view.setup(unit, load(CONFIG) as BattlePresentationConfig)
	var skel: Skeleton3D = _view._skeleton
	_chain_bones.clear()
	_chains.clear()
	var data: SkirtPhysicsData = _view._skin.skirt_physics
	if data != null:
		for c in data.chains:
			var bone := skel.find_bone(c["end"])
			var root_bone := skel.find_bone(c["root"])
			_chains.append([root_bone, bone])
			while bone >= 0:
				_chain_bones[bone] = skel.get_bone_name(bone)
				if bone == root_bone:
					break
				bone = skel.get_bone_parent(bone)
		if not _try.is_empty():
			for i in _view._cloth_sim.setting_count:
				_view._cloth_sim.set_stiffness(i, String(_try[0]).to_float())
				_view._cloth_sim.set_drag(i, String(_try[1]).to_float())
			if _try.size() > 3:
				var w := String(_try[2]).split_floats(",")
				data.wind = Vector3(w[0], w[1], w[2])
				data.wind_sway_hz = String(_try[3]).to_float()
	skel.skeleton_updated.connect(_see)


## What the skeleton looks like after the springs, which Godot only shows during this signal.
func _see() -> void:
	var skel: Skeleton3D = _view._skeleton
	var turns := {}
	for b in _chain_bones:
		turns[b] = skel.get_bone_pose_rotation(b)
	var tips := []
	var places := []  # the same tips as the head sees them
	for c in _chains:
		var stiff := skel.get_bone_global_pose(skel.get_bone_parent(c[0]))
		var b: int = c[1]
		var rest := Transform3D.IDENTITY
		while true:
			rest = skel.get_bone_rest(b) * rest
			if b == c[0]:
				break
			b = skel.get_bone_parent(b)
		places.append(stiff.affine_inverse() * skel.get_bone_global_pose(c[1]).origin)
		tips.append((stiff * rest).origin.distance_to(skel.get_bone_global_pose(c[1]).origin))
	var body := {}
	for b in skel.get_bone_count():
		if not _chain_bones.has(b):
			var t := skel.get_bone_global_pose(b)
			var q := t.basis.get_rotation_quaternion()
			body[skel.get_bone_name(b)] = [t.origin.x, t.origin.y, t.origin.z, q.x, q.y, q.z, q.w]
	_now = {"turns": turns, "tips": tips, "places": places, "body": body, "head": skel.global_transform * skel.get_bone_global_pose(skel.find_bone("Head")).origin}


func _play(clip: String, shots: Array, out: String) -> void:
	_new_view()
	for i in SETTLE_STEPS:
		_view.tick(STEP)
		await process_frame
	match clip:
		"idle":
			pass
		"hit":
			_view.play_hit()
		_:
			_view.play_attack(clip == "ultimate", StringName("%s_%s" % [_args["id"], clip]))
	var worst_turn := 0.0
	var worst_bone := ""
	var flips := 0
	var tip_max: Array = []
	var peak := [0.0, 0.0]
	var before: Dictionary = _now["turns"]
	var roam: Array = []  # the box each tip stays in
	for place in _now["places"]:
		roam.append(AABB(place, Vector3.ZERO))
	for step in range(1, MEASURE_STEPS + 1):
		_view.tick(STEP)
		await process_frame
		for b in _chain_bones:
			var turn := rad_to_deg((before[b] as Quaternion).angle_to(_now["turns"][b]))
			if turn > worst_turn:
				worst_turn = turn
				worst_bone = _chain_bones[b]
			if turn > FLIP_DEGREES:
				flips += 1
		before = _now["turns"]
		for i in roam.size():
			roam[i] = (roam[i] as AABB).expand(_now["places"][i])
		tip_max.append(_now["tips"].max() if not _chains.is_empty() else 0.0)
		if tip_max[-1] > peak[0]:
			peak = [tip_max[-1], step * STEP]
		if step % POSE_EVERY == 0:
			_poses["%s %d" % [clip, step]] = _now["body"]
		for s in shots:
			if s[0] == clip and roundi(s[1] / STEP) == step:
				await _shoot(s, out)
	if not _chains.is_empty():
		var travel := 0.0
		for box in roam:
			travel += (box as AABB).size.length() / roam.size()
		tip_max.sort()
		print("HAIR %-9s swing: usual %.1f cm, 1 step in 20 over %.1f cm, most %.1f cm at %.2f s | a tip travels %.1f cm | fastest bone %.0f degrees in a step (%s) | flips %d" % [
			clip, tip_max[tip_max.size() / 2] * 100.0, tip_max[tip_max.size() * 19 / 20] * 100.0, peak[0] * 100.0, peak[1], travel * 100.0, worst_turn, worst_bone, flips])
	_view.queue_free()
	await process_frame


func _shoot(shot: Array, out: String) -> void:
	for view in DIRECTIONS:
		var middle: Vector3 = _now["head"] + Vector3.UP * LIFT
		_cam.position = middle + (_view.model_frame().basis.orthonormalized() * (DIRECTIONS[view] as Vector3)).normalized() * float(_args.get("away", "0.95"))
		_cam.look_at(middle)
		_label.text = "%s  %s %.2f s" % ["AFTER" if _args.has("before") else "BEFORE", shot[0], shot[1]]
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		_vp.get_texture().get_image().save_png(out.path_join(_file(shot, view)))


func _file(shot: Array, view: String) -> String:
	return "%s_%.2f_%s.png" % [shot[0], shot[1], view]


func _compare_poses(out: String) -> void:
	FileAccess.open(out.path_join("poses.json"), FileAccess.WRITE).store_string(JSON.stringify(_poses, "", true, true))
	if not _args.has("before"):
		return
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(_args["before"]).path_join("poses.json")))
	var by_clip := {}
	var blinked := 0.0
	for key in _poses:
		var clip := String(key).get_slice(" ", 0)
		if not by_clip.has(clip):
			by_clip[clip] = [0.0, 0.0, "", 0]
		var worst: Array = by_clip[clip]
		for bone in old.get(key, {}):
			var a: Array = old[key][bone]
			if not _poses[key].has(bone):
				print("BODY the bone %s is gone" % bone)
				continue
			var b: Array = _poses[key][bone]
			var gap := Vector3(a[0], a[1], a[2]).distance_to(Vector3(b[0], b[1], b[2]))
			var turn := rad_to_deg(Quaternion(a[3], a[4], a[5], a[6]).normalized().angle_to(Quaternion(b[3], b[4], b[5], b[6]).normalized()))
			if String(bone).to_lower().contains("eyelid"):  # he blinks at random times, so these differ in every run
				blinked = maxf(blinked, turn)
				continue
			worst[3] += 1
			worst[1] = maxf(worst[1], turn)
			if gap > worst[0]:
				worst[0] = gap
				worst[2] = bone
	if blinked > 0.0:
		print("BODY eyelids left out: the blinks come at random times (up to %.0f degrees apart)" % blinked)
	for clip in by_clip:
		var w: Array = by_clip[clip]
		print("BODY %-9s %d bone poses compared: moved at most %.5f mm (%s), turned at most %.4f degrees" % [clip, w[3], w[0] * 1000.0, w[2], w[1]])


## Rows: front before, front after, side before, side after. Columns: the shots.
func _make_sheet(shots: Array, out: String) -> void:
	var folders: Array = [String(_args["before"]), out] if _args.has("before") else [out]
	var sheet := Image.create(CELL.x * shots.size(), CELL.y * DIRECTIONS.size() * folders.size(), false, Image.FORMAT_RGB8)
	var row := 0
	for view in DIRECTIONS:
		for folder in folders:
			for i in shots.size():
				var cell := Image.load_from_file(String(folder).path_join(_file(shots[i], view)))
				if cell == null:
					continue
				cell.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, CELL), Vector2i(i * CELL.x, row * CELL.y))
			row += 1
	sheet.save_png(out.path_join("sheet.png"))
	print("PICTURE ", out.path_join("sheet.png"))

extends Node3D
## The effects bench: plays ready-made effects (FxPreset) on one dummy in the golden battle's arena and saves
## what the camera sees. Run through tools/fx_bench.sh (invisible capture), never by hand on the desktop.
## Arguments after `--`: --bench=<preset,preset or all> --palette= --weight= --direction= --out=<folder> [--lamp-only]
## Per preset it writes out/<preset>/frames/*.png (every 2nd frame, the lamp off, for the score) and
## out/<preset>/sheet.png (12 moments with the lamp on). `basic` plays a whole light attack from these presets.
## --stage=<name in content/stages> = another arena.
## --battle = at the strength it has in a battle whose impact drawing or ultimate already used the one big flash.
## --size= overrides the size a preset is shown in (LARGE below, otherwise M); --wide shows any size from the
## far camera, with the whole body in the picture.

@export var stage: StageData
@export var battle: BattlePresentationConfig
## Metres between the camera and the target, and the camera's view angle: a hit shot of the battle.
@export var camera_distance := 6.5
@export var camera_fov := 37.5
## The same for the biggest effects (size XL), nearer to the battle's overview, and how far up the camera looks then.
@export var wide_distance := 14.0
@export var wide_look_up := 1.3
@export var attacker_at := Vector3(-2.7, 0.0, -2.0)
@export var target_at := Vector3(0.6, 0.0, -1.6)
## Frames between the start and the blow.
@export var contact_frame := 30
@export var step := 2
## Where the camera looks: 0 = the target, 1 = the attacker.
@export var look_share := 0.4
## A plain body, so that no effect hides in the dummy's own colours.
@export var dummy_color := Color(0.30, 0.32, 0.38)
@export var sheet_size := Vector2i(4, 3)

const SETTLE_FRAMES := 6
const STILL_VISIBLE := 0.04  # share of the strongest picture
const BASIC := [["glint", "S", "contact-24"], ["bolt_small", "M", "contact"], ["hit_burst", "M", "contact"], ["dust_puff", "S", "contact"], ["embers", "M", "contact+4"]]
const ALL := ["glint", "bolt_small", "hit_burst", "embers", "dust_puff", "blast", "shock_floor", "ground_slam", "charge_gather", "magic_circle", "pillar", "aftermath_smoke", "mega_blast", "soot_cloud",
	"debris_rocks", "ground_crack", "ground_press", "lump_burst", "spark_shower", "glitter", "ember_drift", "mote_gather", "drops", "air_streaks", "lens_cinders", "afterglow", "paper_dust", "body_trail", "splinters", "stamp_rim", "drips", "lens_lumps", "basic"]
## The size the larger presets are used in; their sheets show the whole picture, not only the target.
const LARGE := {"blast": "XL", "mega_blast": "XXL", "soot_cloud": "M", "ground_slam": "XL", "aftermath_smoke": "XL", "shock_floor": "L", "charge_gather": "L", "pillar": "M", "debris_rocks": "L", "ground_crack": "L", "ground_press": "M", "lump_burst": "L"}

var _camera: Camera3D
var _actor: Node3D
var _target: Node3D
var _picks: FxPicks
var _body: StandardMaterial3D
var _args := {}
var _cost := ""
var _most_bits := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=")
		_args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	_picks = load(FxPicks.PATH)
	if _args.has("stage"):
		stage = load("res://content/stages/%s.tres" % _args["stage"])
	FlashLimiter.keep_room(_args.has("battle"))  # the same refusal the battle gives
	_build()
	_run()


func _build() -> void:
	var root := Node3D.new()
	add_child(root)
	var env := WorldEnvironment.new()
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	StageBuilder.build(stage, root, env, sun)
	for p in root.find_children("*", "GPUParticles3D", true, false) + root.find_children("*", "CPUParticles3D", true, false):
		p.visible = false  # drifting stage dust would count as effect
	var light := LightingDirector.new()
	add_child(light)
	light.bind(env, sun, root)
	light.set_base(stage.lighting)
	_body = StandardMaterial3D.new()
	_body.albedo_color = dummy_color
	_body.roughness = 0.6
	_target = _dummy(target_at, attacker_at)
	_actor = _dummy(attacker_at, target_at)
	_camera = Camera3D.new()
	_camera.fov = camera_fov
	add_child(_camera)
	_camera.make_current()
	_aim("M")


func _size_of(preset_name: String) -> String:
	return _args.get("size", LARGE.get(preset_name, "M"))


func _aim(size: String) -> void:
	var wide := size in ["XL", "XXL"] or _args.has("wide")
	var chest := target_at + Vector3.UP * _picks.reference_height * _picks.chest_share
	var back := (battle.camera_position - battle.camera_look_at).normalized()
	var middle := chest + (attacker_at - target_at) * look_share + Vector3.UP * (wide_look_up if wide else 0.0)
	_camera.position = middle + back * (wide_distance * (1.8 if size == "XXL" else 1.0) if wide else camera_distance)  # tune-ok
	_camera.look_at(middle)


func _run() -> void:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var out: String = _args.get("out", "user://fx_bench")
	DirAccess.make_dir_recursive_absolute(out)
	var names: PackedStringArray = _args.get("bench", "all").split(",")
	if names[0] == "all":
		names = PackedStringArray(ALL)
	for preset_name in names:
		var folder := out.path_join(preset_name)
		DirAccess.make_dir_recursive_absolute(folder.path_join("frames"))
		_aim(_size_of(preset_name))
		await _grab()
		(await _grab()).save_png(folder.path_join("plate.png"))
		await _save_mask(folder.path_join("mask.png"))
		if preset_name != "basic" and not _args.has("lamp-only"):
			var shots := await _play(preset_name, false)
			for i in shots.size():
				shots[i].save_png(folder.path_join("frames/%03d.png" % (i * step)))
		_sheet(await _play(preset_name, true), preset_name).save_png(folder.path_join("sheet.png"))
		print("fx_bench: %s done, %s" % [preset_name, _cost])
	print("fx_bench: RESULT ok")
	get_tree().quit()


## One play from start to gone: a picture every `step` frames.
func _play(preset_name: String, with_lamp: bool) -> Array[Image]:
	var schedule := FxSchedule.new()
	for item in BASIC if preset_name == "basic" else [[preset_name, _size_of(preset_name), "contact"]]:
		var e := FxScheduleEntry.new()
		e.preset = item[0]
		e.size = item[1]
		e.at = item[2]
		e.palette = _args.get("palette", "light")
		e.weight = _args.get("weight", "light")
		e.direction = _args.get("direction", "auto")
		schedule.entries.append(e)
	var player := FxSchedulePlayer.new()
	player.repeatable = true
	add_child(player)
	var only := load(FxPreset.path_for(preset_name)) as FxPreset if preset_name != "basic" else null
	var contact := (contact_frame if only == null else only.lead_frames) / _picks.fps
	player.play(schedule, _actor, _target, [_target] as Array[Node3D], _camera, [] as Array[Node], contact)
	var shots: Array[Image] = []
	var frame := 0
	_cost = ""
	_most_bits = 0
	while player.is_playing():
		if not with_lamp:
			for lamp in player.find_children("*", "OmniLight3D", true, false):
				(lamp as OmniLight3D).light_cull_mask = 0
		_count(player)
		if frame % step == 0:
			shots.append(await _grab())
		await get_tree().process_frame
		frame += 1
	shots.append(await _grab())
	player.queue_free()
	await get_tree().process_frame
	return shots


## The most that is on screen in one frame: drawn layers, lamps and bits. (The invisible capture has no real
## graphics card, so there is no honest time to print.)
func _count(player: FxSchedulePlayer) -> void:
	var draws := 0
	var lamps := 0
	var bits := 0
	for node in player.find_children("*", "Node3D", true, false):
		if not (node as Node3D).visible:
			continue
		if node is CPUParticles3D:
			bits += (node as CPUParticles3D).amount
			draws += 1
		elif node is MultiMeshInstance3D:
			bits += (node as MultiMeshInstance3D).multimesh.instance_count
			draws += 1
		elif node is MeshInstance3D:
			draws += 1
		elif node is OmniLight3D:
			lamps += 1
	if bits + draws > _most_bits:
		_most_bits = bits + draws
		_cost = "at most %d draws, %d bits, %d lamps" % [draws, bits, lamps]


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


func _dummy(at: Vector3, looks_at: Vector3) -> Node3D:
	var dummy: Node3D = (load("res://assets/characters/saber/saber_model.tscn") as PackedScene).instantiate()
	add_child(dummy)
	dummy.position = at
	dummy.rotation.y = atan2(looks_at.x - at.x, looks_at.z - at.z)
	_dress(dummy, _body)
	return dummy


func _dress(dummy: Node3D, material: Material, layers := 1) -> void:
	for mesh in dummy.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material
		mesh.layers = layers


## White where the target's body is.
func _save_mask(path: String) -> void:
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var black := Environment.new()
	black.background_mode = Environment.BG_COLOR
	_dress(_target, white, 1 << 19)
	_camera.cull_mask = 1 << 19
	_camera.environment = black
	(await _grab()).save_png(path)
	(await _grab()).save_png(path)
	_dress(_target, _body)
	_camera.cull_mask = 0xFFFFF
	_camera.environment = null
	await _grab()


func _hand() -> Vector3:
	var skeleton: Skeleton3D = _actor.find_children("*", "Skeleton3D", true, false)[0]
	for bone in _picks.hand_bones:
		var index := skeleton.find_bone(bone)
		if index >= 0:
			return skeleton.global_transform * skeleton.get_bone_global_pose(index).origin
	push_error("fx_bench: the practice body has none of the hand bones %s" % str(_picks.hand_bones))
	return _actor.global_position


## 12 pictures on one sheet, close together early (that is where a hit lives), left to right, top to bottom.
func _sheet(shots: Array[Image], preset_name: String) -> Image:
	var full := shots[0].get_size()
	var to_picture := Vector2(full) / get_viewport().get_visible_rect().size
	var travels := preset_name in ["bolt_small", "basic"]
	var cell := full if travels or preset_name in LARGE else full / 2
	var centre := Vector2i(_camera.unproject_position(target_at + Vector3.UP * (0.3 if preset_name == "dust_puff" else 1.05)) * to_picture)
	if preset_name == "glint":
		centre = Vector2i(_camera.unproject_position(_hand()) * to_picture)
	var from := (centre - cell / 2).clamp(Vector2i.ZERO, full - cell)
	var sheet := Image.create(sheet_size.x * full.x / 2, sheet_size.y * full.y / 2, false, Image.FORMAT_RGB8)
	var count := sheet_size.x * sheet_size.y
	# Only the effect's own life: from the first picture that shows it to the last with more than crumbs.
	var seen := PackedFloat32Array()
	for shot in shots:
		seen.append(shot.compute_image_metrics(shots[-1], true)["mean_squared"])
	var most := 0.0
	for s in seen:
		most = maxf(most, s)
	var first := 0
	while first < shots.size() - count and seen[first] < most * STILL_VISIBLE:
		first += 1
	var last := shots.size() - 1
	while last > first + count - 1 and seen[last] < most * STILL_VISIBLE:
		last -= 1
	for i in count:
		var pick := first + maxi(roundi((last - first) * pow(i / float(count - 1), 1.0 if travels else 1.5)), i)
		var part := shots[clampi(pick, 0, shots.size() - 1)].get_region(Rect2i(from, cell))
		part.resize(full.x / 2, full.y / 2, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(i % sheet_size.x * part.get_width(), i / sheet_size.x * part.get_height()))
	return sheet

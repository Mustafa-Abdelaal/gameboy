extends Node3D
## Stills of the Susanoo behind Madara in the golden battle's arena and light. For checking the look, not used by the game:
##   tools/screenshot.sh <any.png> res://assets/props/madara_susanoo/susanoo_stills.tscn 100000 --stills=<folder> [--only=a,b] [--stage=dirt_duel]

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const PROP := "res://content/presentation/props/madara_susanoo.tscn"
## It also prints what the giant costs to draw, seen from "front_wide".
## name: clip, place in the clip, camera (right, up, forward of Madara), looks at (same), field of view.
## An empty camera is one of the battle's own: the opening view, or the named shot of its camera rig.
const SHOTS := {
	"battle": ["hover", 0.2, null, null, 0.0],
	"battle_idle": ["hover", 0.2, null, "res://content/presentation/camera/idle_shoulder_a.tres", 0.0],
	"behind": ["hover", 0.2, Vector3(9.5, 2.2, -13.5), Vector3(0.6, 5.6, -2.0), 58.0],
	"behind_sign": ["sign", 0.2, Vector3(1.5, 6.0, -20.0), Vector3(0.0, 6.8, -4.6), 48.0],
	"ribs": ["sign", 0.2, Vector3(0.0, 4.6, -17.0), Vector3(0.0, 7.2, -4.6), 60.0],
	"front_low": ["hover", 0.2, Vector3(2.6, 0.7, 11.0), Vector3(0.0, 5.7, -3.0), 68.0],
	"front_wide": ["hover", 0.2, Vector3(9.0, 1.8, 17.0), Vector3(0.0, 6.0, -4.0), 50.0],
	"front_sign": ["sign", 0.2, Vector3(1.0, 1.0, 14.0), Vector3(0.0, 6.0, -4.0), 60.0],
	"head": ["hover", 0.2, Vector3(5.0, 6.6, 7.0), Vector3(0.2, 7.9, -4.6), 40.0],
	"raised": ["raise", 0.2, Vector3(3.0, 1.2, 18.0), Vector3(0.0, 8.4, -4.0), 62.0],
	"held_low": ["four_blades", 0.8, Vector3(2.0, 0.7, 14.0), Vector3(0.0, 5.6, -4.0), 66.0],
	"blow1_up": ["four_blades", 1.13, Vector3(17.0, 2.4, 6.0), Vector3(0.0, 4.6, 3.0), 62.0],
	"blow1_fall": ["four_blades", 1.18, Vector3(17.0, 2.4, 6.0), Vector3(0.0, 4.6, 3.0), 62.0],
	"blow1": ["four_blades", 1.2, Vector3(17.0, 2.4, 6.0), Vector3(0.0, 4.6, 3.0), 62.0],
	"blow2": ["four_blades", 1.667, Vector3(-17.0, 2.4, 6.0), Vector3(0.0, 4.6, 3.0), 62.0],
	"cross": ["four_blades", 2.1, Vector3(-0.3, 3.4, 7.0), Vector3(-0.3, 6.0, 0.0), 56.0],
	"blow3_fall": ["four_blades", 2.41, Vector3(15.0, 3.0, 17.0), Vector3(0.0, 4.4, 2.0), 62.0],
	"blow3": ["four_blades", 2.434, Vector3(15.0, 3.0, 17.0), Vector3(0.0, 4.4, 2.0), 62.0],
	"after": ["four_blades", 2.9, Vector3(15.0, 3.0, 17.0), Vector3(0.0, 4.4, 2.0), 62.0],
	"grow_a": ["appear", 0.2, Vector3(9.0, 1.8, 17.0), Vector3(0.0, 6.0, -4.0), 50.0],
	"grow_b": ["appear", 0.45, Vector3(9.0, 1.8, 17.0), Vector3(0.0, 6.0, -4.0), 50.0],
	"grow_c": ["appear", 0.7, Vector3(9.0, 1.8, 17.0), Vector3(0.0, 6.0, -4.0), 50.0],
	"grow_d": ["appear", 0.87, Vector3(9.0, 1.8, 17.0), Vector3(0.0, 6.0, -4.0), 50.0],
	"burn_a": ["fade", 0.3, Vector3(9.0, 1.8, 17.0), Vector3(0.0, 6.0, -4.0), 50.0],
	"burn_b": ["fade", 0.65, Vector3(9.0, 1.8, 17.0), Vector3(0.0, 6.0, -4.0), 50.0],
}

## How many pictures the time is measured over; the first quarter is thrown away.
const TIMED_PICTURES := 120

@export var stage: StageData
@export var battle: BattlePresentationConfig

var _args := {}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	if _args.has("stage"):
		stage = load("res://content/stages/%s.tres" % _args["stage"])
	var root := Node3D.new()
	add_child(root)
	var env := WorldEnvironment.new()
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	StageBuilder.build(stage, root, env, sun)
	var light := LightingDirector.new()
	add_child(light)
	light.bind(env, sun, root)
	light.set_base(stage.lighting)
	_run()


func _run() -> void:
	var hero: CombatantView = VIEW_SCENE.instantiate()
	add_child(hero)
	hero.setup(Combatant.from_character(load("res://content/characters/madara.tres"), 0), battle)
	hero.place(battle.party_center, battle.enemy_center)
	var home := battle.party_center
	var ahead := (battle.enemy_center - home) * Vector3(1, 0, 1)
	ahead = ahead.normalized()
	var frame := Basis(ahead.cross(Vector3.UP), Vector3.UP, ahead)
	var prop := (load(PROP) as PackedScene).instantiate() as Node3D
	add_child(prop)
	prop.global_transform = Transform3D(Basis(Vector3.UP.cross(ahead), Vector3.UP, ahead).scaled(Vector3.ONE * 5.0),
			home - ahead * 0.7 + Vector3.UP * 1.2)
	var camera := Camera3D.new()
	add_child(camera)
	camera.far = 400.0
	camera.make_current()
	var player := prop.get_node("AnimationPlayer") as AnimationPlayer
	var only: PackedStringArray = String(_args.get("only", "")).split(",", false)
	for i in 30:
		await get_tree().process_frame
	for shot: String in SHOTS:
		if not only.is_empty() and not shot in only:
			continue
		var look: Array = SHOTS[shot]
		player.play(look[0])
		player.seek(look[1], true)
		player.pause()
		if look[3] is String:
			var pose := CameraDirector.pose_for(load(look[3]), CameraDirector.Context.make(home, battle.enemy_center))
			camera.global_position = pose.position
			camera.look_at(pose.look)
			camera.fov = pose.fov
		elif look[2] == null:
			camera.global_position = battle.camera_position
			camera.look_at(battle.camera_look_at)
			camera.fov = battle.camera_fov
		else:
			camera.fov = look[4]
			camera.global_position = home + frame * (look[2] as Vector3)
			camera.look_at(home + frame * (look[3] as Vector3))
		_draw(true)
		for i in 3:
			await RenderingServer.frame_post_draw
		var path := "%s/%s.png" % [_args.get("stills", "."), shot]
		get_viewport().get_texture().get_image().save_png(path)
		print("susanoo_stills: saved ", path)
		if shot == "front_wide":
			var whole := _cost()
			var time_whole := await _time()
			prop.visible = false
			for i in 3:
				await RenderingServer.frame_post_draw
			var without := _cost()
			var time_without := await _time()
			prop.visible = true
			print("susanoo_stills: the giant costs %d draw calls, %d triangles" % [whole.x - without.x, whole.y - without.y])
			print("susanoo_stills: a picture takes %.2f ms with the giant, %.2f ms without: %.2f ms more" % [time_whole, time_without, time_whole - time_without])
		_draw(false)
	print("susanoo_stills: RESULT ok")
	get_tree().quit()


func _draw(on: bool) -> void:
	RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(),
			RenderingServer.VIEWPORT_UPDATE_ALWAYS if on else RenderingServer.VIEWPORT_UPDATE_DISABLED)


## The graphics card's time for one picture, in milliseconds: the middle one of many, so one slow picture doesn't count.
func _time() -> float:
	var screen := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(screen, true)
	var times: Array[float] = []
	for i in TIMED_PICTURES:
		await RenderingServer.frame_post_draw
		if i >= TIMED_PICTURES / 4:
			times.append(RenderingServer.viewport_get_measured_render_time_gpu(screen))
	RenderingServer.viewport_set_measure_render_time(screen, false)
	times.sort()
	return times[times.size() / 2]


func _cost() -> Vector2i:
	var screen := get_viewport().get_viewport_rid()
	return Vector2i(
			RenderingServer.viewport_get_render_info(screen, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RenderingServer.viewport_get_render_info(screen, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))

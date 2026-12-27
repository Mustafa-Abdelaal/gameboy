extends SceneTree
## Standing stills of Mash's four looks, to check which arm holds the shield: front, her right side, her left side.
## tools/heavy.sh tools/capture_clip_script.sh pipeline/mash/shield_stills.gd --out=/abs/folder
## Writes <look>_<view>.png per look and view.

const LOOKS: Array[String] = ["mash_default", "mash_full_armour", "mash_gauntlets", "mash_ringmaster"]
# the camera looks along -Z, so the point she faces says which side of her it sees
const VIEWS := {"front": Vector3(0, 0, 10), "right": Vector3(10, 0, 0), "left": Vector3(-10, 0, 0)}


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.44, 0.5)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.5
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	world.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.6
	camera.position = Vector3(0, 1.05, 8)
	world.add_child(camera)
	camera.make_current()
	var config: Resource = load("res://content/presentation/battle_presentation.tres")
	var combatant: GDScript = load("res://game/combat/combatant.gd")
	# the first picture of a run comes out empty, so a few frames go by first
	for i in 60:
		await process_frame
	for look in LOOKS:
		for view_name: String in VIEWS:
			var fighter: RefCounted = combatant.from_character(load("res://content/characters/mash.tres"), 0)
			fighter.skin = load("res://content/skins/%s.tres" % look)
			var view: Node3D = load("res://game/battle/combatant_view.tscn").instantiate()
			world.add_child(view)
			view.setup(fighter, config)
			view.place(Vector3.ZERO, VIEWS[view_name])
			for i in 60:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, look, view_name])
			view.queue_free()
			await process_frame
	quit()

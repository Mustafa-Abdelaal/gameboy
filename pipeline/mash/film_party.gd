extends SceneTree
## Mash's ultimate in a real battle with four heroes, as numbered pictures (every third of 30 a second). Start it like this:
##   tools/heavy.sh tools/capture_clip_script.sh pipeline/mash/film_party.gd --out=/abs/empty/folder [--squad=mash,saber,archer,mydei] [--frames=390]

const SKIP := 3  # tune-ok: pictures left out between two saved ones

var _args := {}


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.substr(arg.find("=") + 1)
	_run.call_deferred()


func _run() -> void:
	var out: String = _args.get("out", "user://")
	DirAccess.make_dir_recursive_absolute(out)
	var setup: GDScript = load("res://game/run/run_setup.gd")
	setup.set("fixed_encounter", &"golden")
	var squad: Array[CharacterData] = []
	for hero: String in String(_args.get("squad", "mash,saber,archer,mydei")).split(","):
		squad.append(load("res://content/characters/%s.tres" % hero) as CharacterData)
	setup.set("squad", squad)
	setup.set("picked_squad", true)
	var battle: Node = (load("res://game/battle/battle.tscn") as PackedScene).instantiate()
	root.add_child(battle)
	current_scene = battle
	RenderingServer.render_loop_enabled = false
	for i in 150:
		await process_frame
	var sim: Object = battle.get("sim")
	var mash: Object
	for unit: Object in sim.get("party"):
		if String(unit.get("key")).begins_with("mash") or String(unit.get("data").get("id")) == "mash":
			mash = unit
	mash.set("energy", mash.get("max_energy"))
	print("film_party: queued ", sim.call("queue_ultimate", mash, null))
	battle.call("_enter_ult_focus", mash, false)
	battle.call("_play", sim.call("resolve_all"))
	var frames := int(_args.get("frames", "390"))
	for frame in frames:
		await process_frame
		_print_feet(battle, mash, frame)
		if frame % SKIP == 0:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("p_%04d.png" % (frame / SKIP)))
			RenderingServer.render_loop_enabled = false
	print("film_party: done")
	quit()


## One line a picture: where both feet and the toes are, in metres, for the check that they stand still on the floor.
func _print_feet(battle: Node, mash: Object, frame: int) -> void:
	var view: Node3D = battle.get("views")[mash.get("key")]
	var bones := view.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var line := "feet %d" % frame
	for bone: String in ["LeftFoot", "RightFoot", "LeftToes", "RightToes"]:
		var at := view.global_transform.affine_inverse() * (bones.global_transform * bones.get_bone_global_pose(bones.find_bone(bone)).origin)
		line += " %.4f %.4f %.4f" % [at.x, at.y, at.z]
	print(line, " scale ", bones.motion_scale)

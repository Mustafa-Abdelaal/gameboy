extends SceneTree
## Mash's heavy on her own turn in a real battle, as numbered pictures (every second of 30 a second). Start it like this:
##   tools/heavy.sh tools/capture_clip_script.sh pipeline/mash/heavy/film_party.gd --out=/abs/empty/folder [--squad=mash,saber,archer,mydei] [--frames=120] [--every=1] [--shielded]
## --shielded: everyone already wears the shield of her ultimate, to see that two marks do not pile up.

var _skip := 2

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
	var sim: BattleSim = battle.get("sim")
	var mash: Combatant
	for unit in sim.party:
		if unit.data.id == &"mash":
			mash = unit
	sim.set("_current", mash)  # it is her turn now, whoever was faster
	if _args.has("shielded"):
		for unit in sim.party:
			battle.get("fx").call("status_applied", battle.get("views")[unit.key], unit.key, load("res://content/statuses/mash_shield.tres"))
	var events := sim.perform(load("res://content/moves/mash_heavy.tres") as MoveData)
	print("film_party: events ", events.size())
	battle.call("_play", events)
	_skip = int(_args.get("every", "2"))
	for frame in int(_args.get("frames", "120")):
		await process_frame
		_print_feet(battle, mash, frame)
		if frame % _skip == 0:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("p_%04d.png" % (frame / _skip)))
			RenderingServer.render_loop_enabled = false
	print("film_party: done")
	quit()


## One line a picture: where both feet and the toes are, in metres, for the check that they stand still on the floor.
func _print_feet(battle: Node, mash: Combatant, frame: int) -> void:
	var view: Node3D = battle.get("views")[mash.key]
	var bones := view.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var line := "feet %d" % frame
	for bone: String in ["LeftFoot", "RightFoot", "LeftToes", "RightToes"]:
		var at := view.global_transform.affine_inverse() * (bones.global_transform * bones.get_bone_global_pose(bones.find_bone(bone)).origin)
		line += " %.4f %.4f %.4f" % [at.x, at.y, at.z]
	print(line)

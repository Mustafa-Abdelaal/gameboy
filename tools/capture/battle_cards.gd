extends SceneTree
## Makes the stills for the two "Which battle?" cards: the golden battle's arena with its boss, and the same
## arena with three small enemies for endless waves. Saves full frames with the HUD off; tools/capture/
## battle_cards_crop.py cuts the two card pictures out of them.
##   tools/heavy.sh tools/capture_clip_script.sh tools/capture/battle_cards.gd --out=/abs/folder

const AT := [150, 240]  # frames after the battle opens at which a still is saved


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var store := load("res://game/run/save_store.gd")
	store.path_override = "user://battle_cards_tmp.cfg"
	DirAccess.remove_absolute(store.path_override)
	var golden: EncounterData = load("res://content/encounters/golden.tres")
	var waves := golden.waves.duplicate()
	var small: Resource = waves[0].duplicate()
	var three := []
	three.assign(waves[0].enemies)
	three.append(waves[0].enemies[0])
	small.enemies.assign(three)
	for pair: Array in [["golden", waves[-1]], ["endless", small]]:
		golden.waves.assign([pair[1]])
		load("res://game/run/run_setup.gd").fixed_encounter = &"golden"
		change_scene_to_file("res://game/battle/battle.tscn")
		await scene_changed
		for frame in range(1, int(AT[-1]) + 1):
			await process_frame
			if AT.has(frame):
				current_scene.hide_hud()
				for layer in current_scene.find_children("*", "CanvasLayer", true, false):
					(layer as CanvasLayer).visible = false
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s_%d.png" % [out, pair[0], frame])
	quit()

extends SceneTree
## One still of the run's team screen with the longest hero names side by side in the front row (name tag check):
##   tools/heavy.sh tools/capture_clip_script.sh tools/capture/hub_name_tags_still.gd --out=/abs/folder --name=hub_name_tags_after
## --old=1 draws the tags without the fit to the tile (full size letters, as wide as the name) for the "before" picture.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	var shot := "hub_name_tags"
	var old := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
		elif arg.begins_with("--name="):
			shot = arg.substr(7)
		elif arg.begins_with("--old"):
			old = true
	load("res://game/run/save_store.gd").set("path_override", "user://hub_name_tags_tmp.cfg")
	var session: GDScript = load("res://game/run_ui/run_session.gd")
	await process_frame
	session.call("start_demo", 15, false, 10)
	var state: Object = session.get("state")
	state.call("leave_item_shop")
	var names: Array = state.get("config").get("roster").duplicate()  # only run heroes: the side panel needs run stats
	names.sort_custom(func(a: Resource, b: Resource) -> bool: return a.display_name.length() > b.display_name.length())
	var hero_script: GDScript = load("res://game/run/owned_hero.gd")
	var board: Object = state.get("team").board
	for i in board.slots.size():
		board.slots[i] = hero_script.call("make", names[i]) if i < board.front_size + 2 else null
	change_scene_to_file("res://game/run_ui/team_hub.tscn")
	await scene_changed
	for i in 90:
		await process_frame
	if old:
		var view: Object = current_scene.get("_board")
		for tag: Control in view.get("_tags"):
			if tag.has_meta("title"):
				var title: Label = tag.get_meta("title")
				tag.remove_meta("title")
				title.add_theme_font_size_override("font_size", view.get("_cfg").tag_font_size)
				title.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
				title.custom_minimum_size.x = 0.0
		view.call("_layout_overlay")
		for i in 5:
			await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(shot + ".png"))
	DirAccess.remove_absolute("user://hub_name_tags_tmp.cfg")
	quit()

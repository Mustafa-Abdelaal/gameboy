extends SceneTree
## Renders a head-and-shoulders picture of every character's default skin into
## assets/icons/<character_id>.png (256x256, transparent background). Needs a display
## (headless cannot render). Run through tools/make_icons.sh.
## Characters whose skin or model is missing are skipped with a note, never an error.

const CHARACTER_DIR := "res://content/characters/"
const OUT_DIR := "res://assets/icons/"
const SIDE := 256
const FRAMES := 6


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var only := PackedStringArray(OS.get_cmdline_user_args())
	var made := 0
	for file in DirAccess.get_files_at(CHARACTER_DIR):
		if not file.ends_with(".tres"):
			continue
		var hero := load(CHARACTER_DIR + file) as CharacterData
		if hero == null or (not only.is_empty() and not only.has(str(hero.id))):
			continue
		if await _render(hero):
			made += 1
	print("make_icons: %d icon(s) written to %s" % [made, OUT_DIR])
	quit(0)


func _render(hero: CharacterData) -> bool:
	var skin := hero.default_skin.worn() if hero.default_skin != null else null
	if skin == null or skin.model_scene == null:
		print("make_icons: %s has no model, skipped (the game draws a letter square)" % hero.id)
		return false
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIDE, SIDE)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage := PreviewStage.new()
	viewport.add_child(stage)
	if not stage.setup(skin, true, false):
		print("make_icons: %s model did not load, skipped" % hero.id)
		viewport.queue_free()
		return false
	for i in FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	if image == null or image.is_empty():
		printerr("make_icons: empty image for %s (no display?)" % hero.id)
		return false
	image.save_png(ProjectSettings.globalize_path("%s%s.png" % [OUT_DIR, hero.id]))
	print("make_icons: %s" % hero.id)
	return true

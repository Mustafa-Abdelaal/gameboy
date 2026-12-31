extends SceneTree
## Renders a head-and-shoulders picture of every character's default skin into
## assets/icons/<character_id>.png (256x256, transparent background). Needs a display
## (headless cannot render). Run through tools/make_icons.sh.
## Characters whose skin or model is missing are skipped with a note, never an error.
## `--looks` instead renders assets/icons/skins/<skin_id>.png for every look of the heroes with more
## than one (set it as that skin's `portrait`); ids after it narrow it to those heroes.
## `--enemies <ids>` renders assets/icons/enemies/<enemy_id>.png instead: the face in the turn order
## (set it as the `portrait` of that enemy's skin).
## Every picture shows the look's idle (standing) pose. A look without an idle clip gets no picture,
## because its model would stand with the arms straight out.
## `--banner <ids>` renders each hero's full figure into assets/ui/<id>_banner.png (768x1024), the
## team banner's picture for a hero without an ultimate splash. `--out=<folder>` writes them there instead.
## `--view=<share>` and `--center=<share>` (of the head's height) crop tighter than PreviewStage does.
## `--headroom=<share>` (of the picture) moves a banner's frame up, for a head that leaves the picture.

const CHARACTER_DIR := "res://content/characters/"
const ENEMY_DIR := "res://content/enemies/"
const OUT_DIR := "res://assets/icons/"
const SIDE := 256
const FRAMES := 6
const BANNER_SIZE := Vector2i(768, 1024)
const BANNER_PATH := "res://assets/ui/%s_banner.png"

var _view := PreviewStage.HEAD_VIEW_SHARE
var _center := PreviewStage.HEAD_CENTER_SHARE
var _banner := false
var _headroom := 0.0
var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var only := PackedStringArray(OS.get_cmdline_user_args())
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--view="):
			_view = arg.get_slice("=", 1).to_float()
			only.remove_at(only.find(arg))
		elif arg.begins_with("--center="):
			_center = arg.get_slice("=", 1).to_float()
			only.remove_at(only.find(arg))
		elif arg.begins_with("--headroom="):
			_headroom = arg.get_slice("=", 1).to_float()
			only.remove_at(only.find(arg))
	var looks := only.has("--looks")
	if looks:
		only.remove_at(only.find("--looks"))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR + "skins/"))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.substr(arg.find("=") + 1)
			only.remove_at(only.find(arg))
	_banner = only.has("--banner")
	if _banner:
		only.remove_at(only.find("--banner"))
	var made := 0
	if only.has("--enemies"):
		only.remove_at(only.find("--enemies"))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR + "enemies/"))
		for id in only:
			if id.begins_with("--"):  # the capture route adds its own
				continue
			var enemy := load(ENEMY_DIR + id + ".tres") as EnemyData
			if enemy != null and await _render(enemy.skin, "enemies/%s" % id):
				made += 1
		print("make_icons: %d enemy icon(s)" % made)
		quit(0)
		return
	for file in DirAccess.get_files_at(CHARACTER_DIR):
		if not file.ends_with(".tres"):
			continue
		var hero := load(CHARACTER_DIR + file) as CharacterData
		if hero == null or (not only.is_empty() and not only.has(str(hero.id))):
			continue
		if not looks:
			if await _render(hero.default_skin, str(hero.id)):
				made += 1
		elif hero.skins.size() > 1:
			for skin in hero.skins:
				if skin == hero.default_skin and skin.portrait != null \
						and not skin.portrait.resource_path.begins_with(OUT_DIR + "skins/"):
					continue  # it has a picture already
				if await _render(skin, "skins/%s" % skin.id):
					made += 1
	print("make_icons: %d icon(s) written to %s" % [made, OUT_DIR])
	quit(0)


func _render(written: SkinData, id: String) -> bool:
	var skin := written.worn() if written != null else null
	if skin == null or skin.model_scene == null:
		print("make_icons: %s has no model, skipped (the game draws a letter square)" % id)
		return false
	var viewport := SubViewport.new()
	viewport.size = BANNER_SIZE if _banner else Vector2i(SIDE, SIDE)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage := PreviewStage.new()
	viewport.add_child(stage)
	stage.head_view_share = _view
	stage.head_center_share = _center
	if not stage.setup(skin, not _banner, false):
		print("make_icons: %s model did not load, skipped" % id)
		viewport.queue_free()
		return false
	if not stage.has_pose:
		printerr("make_icons: %s has no idle clip, skipped (it would show the arms straight out)" % id)
		viewport.queue_free()
		return false
	if _banner and _headroom > 0.0:
		stage.look_closer(1.0, _headroom)
	for i in FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	if image == null or image.is_empty():
		printerr("make_icons: empty image for %s (no display?)" % id)
		return false
	var path := BANNER_PATH % id if _banner else "%s%s.png" % [OUT_DIR, id]
	if not _out.is_empty():
		path = _out.path_join(path.get_file())
	image.save_png(ProjectSettings.globalize_path(path))
	print("make_icons: %s" % id)
	return true

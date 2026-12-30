extends SceneTree
## Stills of the menu place alone: each camera spot with three heroes, the line of four, and a hero arriving.
##   tools/heavy.sh tools/capture_clip_script.sh tools/capture/menu_place_stills.gd --out=/abs/folder


class Holder extends Node:
	pass


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var registry: ContentRegistry = root.get_node("Content").registry
	var holder := Holder.new()
	root.add_child(holder)
	var place := MenuPlace.get_place(self)
	place.claim(holder, &"menu", 1)
	await _wait(10)
	for id: StringName in [&"archer", &"mash", &"jotaro"]:
		_put(place, registry, 1, id)
		for spot: StringName in [&"menu", &"pick", &"page"]:
			place.go_to(spot, 1, 0.0)
			await _wait(30)
			_save(out, "%s_%s" % [id, spot])
	_put(place, registry, 1, &"welt")
	for frame: int in [3, 8, 14, 30]:
		await _wait(frame - _done)
		_save(out, "arrive_%02d" % frame)
		_done = frame
	for pair: Array in [[0, &"archer"], [1, &"mash"], [2, &"jotaro"], [3, &"saber"]]:
		_put(place, registry, pair[0], pair[1])
	place.go_to(&"line_up", 1, 0.0)
	await _wait(40)
	_save(out, "line_up")
	quit()


var _done := 0


func _put(place: MenuPlace, registry: ContentRegistry, at: int, id: StringName) -> void:
	var skin := registry.character(id).skins[0].worn()
	place.put(at, PreviewStage.prepare(skin), skin, "%s/x" % id)


func _wait(frames: int) -> void:
	for i in frames:
		await create_timer(1.0 / 30.0).timeout  # tune-ok
		await RenderingServer.frame_post_draw


func _save(out: String, shot: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [out, shot])

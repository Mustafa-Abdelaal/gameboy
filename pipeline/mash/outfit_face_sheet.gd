extends SceneTree
## Puts the face strips of outfit_face_sheet.sh together with labels and the Fate/Grand Order faces of the same mood.
## Args after "--": --dir=<folder with default.png, gauntlets.png, ...> --out=<folder> --clips=<the strips' columns>

const CELL := Vector2i(300, 360)   # face_sheet.gd's cell
const COLUMNS := 8
const LABEL_WIDTH := 190
const HEADER := 34
const GAP := 14
const REFERENCE := "res://pipeline/mash/references/armour/outfit1_shield_and_faces.png"
## Where the game art has a face of the same mood: [left, top, width, height] in REFERENCE. No entry: no such face.
const GAME_FACES := {
	"neutral": [446, 152, 256, 238], "open": [256, 1536, 256, 238], "half_smile": [768, 785, 256, 238],
	"smile": [0, 1536, 256, 238], "eyes_shut_happy": [768, 1024, 256, 238], "shout": [0, 1024, 256, 238],
	"surprised": [256, 1024, 256, 238], "shy": [512, 785, 256, 238], "hurt": [0, 1280, 256, 238],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var p := a.substr(2).split("=", true, 1)
		args[p[0]] = p[1]
	var clips: PackedStringArray = String(args["clips"]).split(",")
	var default_strip := Image.load_from_file("%s/default.png" % args["dir"])
	var reference := Image.load_from_file(ProjectSettings.globalize_path(REFERENCE))
	for look in ["gauntlets", "full_armour", "ringmaster"]:
		var strip := Image.load_from_file("%s/%s.png" % [args["dir"], look])
		var rows := [["%s\nfront" % look, strip, 0], ["%s\nthree quarters" % look, strip, 1],
				["default outfit\nfront", default_strip, 0], ["Fate/Grand Order\nart", null, 0]]
		var blocks := ceili(clips.size() / float(COLUMNS))
		var block_height := HEADER + CELL.y * rows.size() + GAP
		var vp := SubViewport.new()
		vp.size = Vector2i(LABEL_WIDTH + CELL.x * COLUMNS, block_height * blocks)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var back := ColorRect.new()
		back.size = vp.size
		back.color = Color(0.07, 0.07, 0.09)
		vp.add_child(back)
		for c in clips.size():
			var x := LABEL_WIDTH + CELL.x * (c % COLUMNS)
			var top := block_height * floori(c / float(COLUMNS))
			var clip := clips[c].get_slice("@", 0)
			_label(vp, clip, Vector2(x + 8, top + 4))
			for r in rows.size():
				var at := Vector2(x, top + HEADER + CELL.y * r)
				if rows[r][1] != null:
					var region := Rect2i(c * CELL.x, rows[r][2] * CELL.y, CELL.x, CELL.y)
					_picture(vp, (rows[r][1] as Image).get_region(region), at, Vector2(CELL))
				elif GAME_FACES.has(clip):
					var f: Array = GAME_FACES[clip]
					var art := reference.get_region(Rect2i(f[0], f[1], f[2], f[3]))
					_picture(vp, art, at, Vector2(CELL.x, CELL.x * art.get_height() / float(art.get_width())))
				else:
					_label(vp, "(no such face)", at + Vector2(60, 150))
		for b in blocks:
			for r in rows.size():
				_label(vp, rows[r][0], Vector2(10, block_height * b + HEADER + CELL.y * r + 150))
		for i in 3:
			await RenderingServer.frame_post_draw
		var out := "%s/mash_faces_%s.png" % [args["out"], look]
		print("outfit_face_sheet ", out, " err=", vp.get_texture().get_image().save_png(out))
		vp.queue_free()
	quit()


func _picture(to: Node, image: Image, at: Vector2, size: Vector2) -> void:
	var t := TextureRect.new()
	t.texture = ImageTexture.create_from_image(image)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = at
	t.size = size
	to.add_child(t)


func _label(to: Node, text: String, at: Vector2) -> void:
	var l := Label.new()
	l.text = text
	l.position = at
	l.add_theme_font_size_override("font_size", 20)
	to.add_child(l)

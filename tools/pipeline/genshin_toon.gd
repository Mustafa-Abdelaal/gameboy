extends SceneTree
## Turns a Genshin model's light map and shadow ramp pictures into the layout the toon shader
## (game/battle/toon_body.gdshader) reads, so the model's own materials can use that shader.
## Per part: the four channel files become one RGBA light map, and the 256x20 ramp (5 warm rows,
## then 5 cool rows) becomes two 8-row ramps, one row per material ID. The skin row is warmed by
## "skin_tint", and "part_tint" darkens a part that the battle lights wash out. Settings: pipeline/<id>/manifest.json "genshin_toon".
##   tools/godot.sh headless --script res://tools/pipeline/genshin_toon.gd -- --id=alice

const ROW_OF_ID := [4, 4, 3, 2, 2, 1, 1, 0]  # material ID floor(8 x alpha) -> row of the Genshin ramp
const COOL_OFFSET := 5
const CHANNELS := ["r", "g", "b", "a"]


func _initialize() -> void:
	var id := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--id="):
			id = a.substr(5)
	var man: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://pipeline/%s/manifest.json" % id))
	if man == null or not man.has("genshin_toon"):
		_fail("pipeline/%s/manifest.json has no genshin_toon" % id)
		return
	var cfg: Dictionary = man["genshin_toon"]
	var src := ProjectSettings.globalize_path("res://" + String(man["source"]).get_base_dir()) + "/" + String(cfg["prefix"])
	var out := ProjectSettings.globalize_path("res://assets/characters/%s/%s_" % [id, id])
	var t: Array = cfg["skin_tint"]
	var tint := Color(t[0], t[1], t[2])
	for part: String in cfg["parts"]:
		var planes: Array[PackedByteArray] = []
		var size := Vector2i.ZERO
		for c in CHANNELS:
			var plane := Image.load_from_file("%s%s_Lightmap_%s.png" % [src, part, c])
			if plane == null:
				_fail("no %s light map channel %s" % [part, c])
				return
			plane.convert(Image.FORMAT_L8)
			size = plane.get_size()
			planes.append(plane.get_data())
		var bytes := PackedByteArray()
		bytes.resize(size.x * size.y * 4)
		for i in size.x * size.y:
			for c in 4:
				bytes[i * 4 + c] = planes[c][i]
		_save(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, bytes), out + part.to_lower() + "_lightmap.png")
		var ramp := Image.load_from_file("%s%s_Shadow_Ramp.png" % [src, part])
		if ramp == null:
			_fail("no %s shadow ramp" % part)
			return
		var rows_per := ramp.get_height() / (COOL_OFFSET * 2)
		var part_tint := _part_tint(cfg, part)
		for set_name in ["warm", "cool"]:
			var offset := 0 if set_name == "warm" else COOL_OFFSET
			# Hair is one material: the shader reads a one-row ramp.
			var rows: Array = [0] if part == "Hair" else ROW_OF_ID.duplicate()
			var img := Image.create(ramp.get_width(), rows.size(), false, Image.FORMAT_RGB8)
			for y in rows.size():
				var id_now: int = rows.size() - 1 - y  # the shader reads ID 0 from the bottom row
				var row: int = rows[id_now]
				for x in ramp.get_width():
					var col := ramp.get_pixel(x, (row + offset) * rows_per)
					if part != "Hair" and row == int(cfg["skin_row"]):
						col *= tint
					col *= part_tint
					img.set_pixel(x, y, col)
			_save(img, "%s%s_ramp_%s.png" % [out, part.to_lower(), set_name])
	# The face has no light map here: one flat warm tone, the same as the lit skin.
	var face := Image.create(8, 1, false, Image.FORMAT_RGB8)
	face.fill(tint * _part_tint(cfg, "Body"))
	_save(face, out + "face_ramp.png")
	quit()


func _part_tint(cfg: Dictionary, part: String) -> Color:
	var t: Array = cfg.get("part_tint", {}).get(part, [1.0, 1.0, 1.0])
	return Color(t[0], t[1], t[2])


func _save(img: Image, path: String) -> void:
	img.save_png(path)
	# Data pictures: exact values, no video-memory compression, no edge "fix" (alpha is an ID).
	if not FileAccess.file_exists(path + ".import"):
		var f := FileAccess.open(path + ".import", FileAccess.WRITE)
		f.store_string("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=false\nprocess/fix_alpha_border=false\ndetect_3d/compress_to=0\n")
	print("wrote " + path)


func _fail(msg: String) -> void:
	printerr("genshin_toon: " + msg)
	quit(1)

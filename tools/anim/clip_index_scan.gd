extends SceneTree
## Lists every clip of the model scenes and libraries named in a JSON file, for tools/anim/clip_index.py. Headless.
##   --spec=<abs json> {"models":[{"key","scene"}], "extra":[{"key","path"}]}   --out=<abs json>


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.split("=", true, 1)[1]
	return ""


func _run() -> void:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_arg("spec")))
	var rows := []
	for m: Dictionary in spec["models"]:
		_scan(String(m["key"]), String(m["scene"]), rows)
	for m: Dictionary in spec["extra"]:
		_scan(String(m["key"]), String(m["path"]), rows)
	FileAccess.open(_arg("out"), FileAccess.WRITE).store_string(JSON.stringify(rows))
	print("CLIPSCAN %d clips" % rows.size())
	quit()


func _scan(key: String, path: String, rows: Array) -> void:
	var res: Resource = load(path)
	if res is AnimationLibrary:
		_library(key, path, path, res, "", [], rows)
		return
	if not (res is PackedScene):
		printerr("CLIPSCAN cannot load " + path)
		return
	var model := (res as PackedScene).instantiate()
	var bones := []
	for s: Skeleton3D in model.find_children("*", "Skeleton3D", true, false):
		if s.get_bone_count() > bones.size():
			bones = []
			for i in s.get_bone_count():
				bones.append(s.get_bone_name(i))
	for p: AnimationPlayer in model.find_children("*", "AnimationPlayer", true, false):
		for ln in p.get_animation_library_list():
			var lib := p.get_animation_library(ln)
			var file := lib.resource_path if lib.resource_path and not "::" in lib.resource_path else path
			_library(key, path, file, lib, String(ln), bones, rows)
	model.free()


func _library(key: String, scene: String, file: String, lib: AnimationLibrary, lib_name: String, bones: Array, rows: Array) -> void:
	for n in lib.get_animation_list():
		if String(n) == "RESET":
			continue
		var full := String(n) if lib_name.is_empty() else lib_name + "/" + String(n)
		rows.append({"key": key, "scene": scene, "file": file, "library": lib_name, "name": String(n), "anim": full,
				"length": snappedf(lib.get_animation(n).length, 0.01), "bones": bones})

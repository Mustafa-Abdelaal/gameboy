extends SceneTree
## Content validation: checks the gameplay data under res://content.
## STUB for now: it only checks that every .tres file loads.
## TODO (combat milestone): add typed checks per resource class, for example
## stats are positive, costs are within caps, every skill a character lists exists.
## Exits 1 on any failure. Run through tools/verify.sh, or:
##   tools/godot.sh headless --script res://tools/validate_content.gd

const CONTENT_ROOT := "res://content"


func _initialize() -> void:
	var files: Array[String] = []
	_collect(CONTENT_ROOT, files)
	var failures := 0
	for path in files:
		if ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) == null:
			printerr("validate_content: FAILED to load %s" % path)
			failures += 1
	print("validate_content: %d files checked, %d failed" % [files.size(), failures])
	quit(1 if failures > 0 else 0)


func _collect(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_collect(dir_path.path_join(sub), out)
	for file in dir.get_files():
		if file.get_extension() == "tres":
			out.append(dir_path.path_join(file))

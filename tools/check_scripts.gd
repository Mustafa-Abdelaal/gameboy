extends SceneTree
## Loads every .gd script and .tscn scene in the project (except addons/)
## so parse errors and broken references show up. Also compiles every shader (.gdshader) in the game, assets
## and content folders, since most are only loaded mid-battle. Exits 1 on any failure.
## Run through tools/verify.sh, or:
##   tools/godot.sh headless --script res://tools/check_scripts.gd

const ROOTS := ["res://game", "res://tests", "res://tools", "res://content"]
const EXTENSIONS := ["gd", "tscn"]
const SHADER_ROOTS := ["res://game", "res://assets", "res://content"]
const ShaderCheck := preload("res://tools/shader_check.gd")


func _initialize() -> void:
	var files: Array[String] = []
	for root in ROOTS:
		_collect(root, files)
	# Never reload this running script: Godot 4.8 hangs or crashes on that.
	files.erase(get_script().resource_path)
	var failures := 0
	for path in files:
		var res := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if res == null:
			printerr("check_scripts: FAILED to load %s" % path)
			failures += 1
		elif res is GDScript and not (res as GDScript).can_instantiate():
			printerr("check_scripts: script cannot be instantiated: %s" % path)
			failures += 1
	var shaders: Array[String] = []
	for root in SHADER_ROOTS:
		_collect(root, shaders, ["gdshader"])
	for path in shaders:
		var shader := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as Shader
		if shader == null or not ShaderCheck.compiles(shader):
			printerr("check_scripts: shader does not compile: %s" % path)
			failures += 1
	print("check_scripts: %d files and %d shaders checked, %d failed" % [files.size(), shaders.size(), failures])
	quit(1 if failures > 0 else 0)


func _collect(dir_path: String, out: Array[String], extensions: Array = EXTENSIONS) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_collect(dir_path.path_join(sub), out, extensions)
	for file in dir.get_files():
		if file.get_extension() in extensions:
			out.append(dir_path.path_join(file))

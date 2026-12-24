extends "res://tools/anim/import_clip.gd"
## Imports MANY clips of one source file into a character's library in ONE Godot run.
## It reuses every function of tools/anim/import_clip.gd (read file, bone naming, retarget, clearance,
## save, clips.json record); the only difference is that the source file is read once and the
## one-clip steps are repeated. Use tools/anim/port_pack.sh (it writes the spec and reads the report).
##
##   --spec=res://x.json   {"character":"alice","file":"res://..glb","bonemap":"res://..json" or "",
##                          "library":"imported","source_label":"...",
##                          "clips":[{"anim":"Ani_Hit","name":"Hit","loop":true,"no_root_motion":true,
##                                    "in_place":false,"trim":"0.5,2.0","turn_y":180}, ...]}
##   --report=res://y.json   written at the end: {"results":[{"name","anim","ok","error","length","loop"}...]}
##   a spec may also hold "fit_body" and "source_profile" (import_clip.gd's --fit-body and --source-profile), and
##   {"jobs": [spec, spec, ...]} does clips from several files in the same Godot run.
## Exit code 0 when every clip imported, 1 when at least one failed.

var _cur_args := {}
var _cached_src: Node3D = null


func _initialize() -> void:
	_batch.call_deferred()


## import_clip.gd's _run() reads its settings through _args(): hand it the settings of the current clip.
func _args() -> Dictionary:
	return _cur_args


## The source file is read once; every clip gets a copy of the scene.
func _load_foreign(file: String) -> Dictionary:
	if _cached_src == null:
		var loaded := super._load_foreign(file)
		if loaded.has("error"):
			return loaded
		_cached_src = loaded["root"]
	return {"root": _cached_src.duplicate()}


func _read_json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _batch() -> void:
	var cmd := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			cmd[p[0]] = p[1]
	var spec: Variant = _read_json(String(cmd.get("spec", "")))
	if not (spec is Dictionary):
		printerr("import_clips_batch: cannot read --spec")
		quit(2)
		return
	var results := []
	for job in spec.get("jobs", [spec]):
		results.append_array(_one_file(job))
		if _cached_src != null:
			_cached_src.free()
			_cached_src = null
	_finish(spec["jobs"][0] if spec.has("jobs") else spec, results, cmd)


## Every clip of one source file -> [{"name", "anim", "ok", "loop", "code"}]
func _one_file(spec: Dictionary) -> Array:
	var base_children := root.get_children()
	var results := []
	for c in spec["clips"]:
		_cur_args = {"character": spec["character"], "file": spec["file"], "name": c["name"],
			"anim": c["anim"], "library": spec.get("library", "imported"),
			"source-label": spec.get("source_label", spec["file"])}
		if String(spec.get("bonemap", "")) != "":
			_cur_args["bonemap"] = spec["bonemap"]
		for pair in [["loop", "loop"], ["no_root_motion", "no-root-motion"], ["in_place", "in-place"]]:
			if c.get(pair[0], false):
				_cur_args[pair[1]] = "1"
		if String(c.get("trim", "")) != "":
			_cur_args["trim"] = String(c["trim"])
		if c.has("turn_y"):
			_cur_args["source-turn-y"] = str(c["turn_y"])
		if spec.get("fingers", false):
			_cur_args["fingers"] = "1"
		if spec.get("fit_body", false):
			_cur_args["fit-body"] = "1"
		if String(spec.get("source_profile", "")) != "":
			_cur_args["source-profile"] = spec["source_profile"]
		if spec.has("fps"):
			_cur_args["fps"] = str(spec["fps"])
		if spec.has("exclude_bones"):
			_cur_args["exclude-bones"] = ",".join(PackedStringArray(spec["exclude_bones"]))
		if spec.get("no_clearance", false):
			_cur_args["no-clearance"] = "1"
		if String(spec.get("out_lib", "")) != "":    # a trial (move.sh show): the hero's own files stay as they are
			_cur_args["out-lib"] = spec["out_lib"]
			_cur_args["no-record"] = "1"
		print("--- clip ", c["name"], " (", c["anim"], ")")
		var code := _run()
		# forget this clip's scenes so the next one starts clean
		for n in root.get_children():
			if not base_children.has(n):
				if n == _cached_src:
					continue
				root.remove_child(n)
				n.free()
		results.append({"name": c["name"], "anim": c["anim"], "ok": code == 0, "loop": bool(c.get("loop", false)), "code": code})
	return results


## Lengths from the saved library, the report and the exit code.
func _finish(spec: Dictionary, results: Array, cmd: Dictionary) -> void:
	var failed := results.filter(func(r: Dictionary) -> bool: return not r["ok"]).size()
	var lib_path := ""
	var cid := String(spec["character"])
	var model_path := _find_model(cid)
	LIB_NAME = String(spec.get("library", "imported"))
	lib_path = _lib_path(model_path, cid)
	if ResourceLoader.exists(lib_path):
		var lib := ResourceLoader.load(lib_path, "AnimationLibrary", ResourceLoader.CACHE_MODE_IGNORE) as AnimationLibrary
		if lib != null:
			for r in results:
				if lib.has_animation(r["name"]):
					r["length"] = snappedf(lib.get_animation(r["name"]).length, 0.01)
	if cmd.has("report"):
		var f := FileAccess.open(String(cmd["report"]), FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify({"results": results, "library_path": lib_path}, " "))
	print("BATCH DONE: %d of %d clips imported" % [results.size() - failed, results.size()])
	quit(1 if failed > 0 else 0)

extends SceneTree
## Fingerprints of built clips (tools/anim/clip_print.gd), to prove a tool change left other moves alone.
##
##   --write=res://tests/unit/animation/motion_unchanged.json   rebuild every case listed in that file and store its
##                                                               fingerprint. Only run this when a change to those
##                                                               moves is meant: the stored ones are the "before".
##   --lib=<library.res> [--clip=<name>] [--json=<out.json>]     print one line a clip (a short hash of its
##                                                               fingerprint), and save the fingerprints as JSON
##   --was=<a.json> --now=<b.json>                               compare two files saved with --json

const ClipPrint := preload("res://tools/anim/clip_print.gd")
const TOLERANCE := 0.002


func _args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		var s := String(a).trim_prefix("--")
		var cut := s.find("=")
		out[s.left(cut) if cut > 0 else s] = s.substr(cut + 1) if cut > 0 else ""
	return out


func _initialize() -> void:
	var args := _args()
	if args.has("write"):
		var path := String(args["write"])
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		data["prints"] = ClipPrint.build_all(data["cases"])
		for label in data["prints"]:
			if data["prints"][label].has("error"):
				printerr("clip_prints: %s: %s" % [label, data["prints"][label]["error"]])
				quit(1)
				return
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify(data, " ") + "\n")
		print("clip_prints: wrote %d fingerprints to %s" % [data["prints"].size(), path])
		quit(0)
	elif args.has("lib"):
		var lib := load(String(args["lib"])) as AnimationLibrary
		if lib == null:
			printerr("clip_prints: cannot load ", args["lib"])
			quit(1)
			return
		var all := {}
		for nm in lib.get_animation_list():
			if args.has("clip") and String(nm) != String(args["clip"]):
				continue
			all[String(nm)] = ClipPrint.of(lib.get_animation(nm))
			print("%s %s" % [nm, JSON.stringify(all[String(nm)]).md5_text().left(12)])
		if args.has("json"):
			FileAccess.open(String(args["json"]), FileAccess.WRITE).store_string(JSON.stringify(all))
		quit(0)
	elif args.has("was") and args.has("now"):
		var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(args["was"])))
		var now: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(args["now"])))
		var bad := 0
		for nm in was:
			var lines := ClipPrint.differ(was[nm], now.get(nm, {}), TOLERANCE)
			bad += lines.size()
			print("%s: %s" % [nm, "the same" if lines.is_empty() else "CHANGED\n  " + "\n  ".join(lines.slice(0, 8))])
		quit(0 if bad == 0 else 1)
	else:
		printerr("usage: --write=<cases.json> | --lib=<library.res> [--clip=<name>] [--json=<out.json>] | --was=<a.json> --now=<b.json>")
		quit(2)

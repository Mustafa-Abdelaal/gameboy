extends SceneTree
## Facts for tools/anim/ready_check.py, printed as one line "RC_JSON {...}". Headless.
##   --script res://tools/anim/ready_check.gd -- --id=<character id>
## Reports: whether the model scene loads, its AnimationPlayer libraries (name -> file path, clips), the skin
## (every `anim_*` field and `move_anims`), and the skin's display name.
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var cid := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--id="):
			cid = a.substr(5)
	var out := {"id": cid, "model_path": "", "model_loads": false, "players": 0, "libs": {}, "skin_path": "", "skin_exists": false,
		"skin_loads": false, "slots": {}, "move_anims": {}, "display_name": ""}
	for p in ["res://assets/characters/%s/%s_model.tscn" % [cid, cid], "res://assets/characters/%s_model.tscn" % cid]:
		if ResourceLoader.exists(p):
			out["model_path"] = p
			break
	if out["model_path"] != "":
		var packed := load(out["model_path"]) as PackedScene
		if packed != null:
			var node := packed.instantiate()
			if node != null:
				out["model_loads"] = true
				root.add_child(node)
				var players := node.find_children("*", "AnimationPlayer", true, false)
				out["players"] = players.size()
				for ap in players:
					for ln in ap.get_animation_library_list():
						var lib: AnimationLibrary = ap.get_animation_library(ln)
						var clips := []
						for c in lib.get_animation_list():
							clips.append({"name": String(c), "length": snappedf(lib.get_animation(c).length, 0.01)})
						out["libs"][String(ln)] = {"path": lib.resource_path, "clips": clips}
	var skin_path := "res://content/skins/%s_default.tres" % cid
	out["skin_path"] = skin_path
	out["skin_exists"] = ResourceLoader.exists(skin_path)
	if out["skin_exists"]:
		var skin: Resource = load(skin_path)
		if skin is SkinData:
			skin = (skin as SkinData).worn()
		if skin != null:
			out["skin_loads"] = true
			out["display_name"] = String(skin.get("display_name"))
			for pr in skin.get_property_list():
				var n := String(pr["name"])
				if n.begins_with("anim_"):
					out["slots"][n] = String(skin.get(n))
			var ma: Variant = skin.get("move_anims")
			if ma is Dictionary:
				for k in ma:
					var v: Array = []
					if ma[k] is Array:
						for e in ma[k]:
							v.append(String(e))
					else:
						v.append(String(ma[k]))
					out["move_anims"][String(k)] = v
	print("RC_JSON ", JSON.stringify(out))
	quit(0)

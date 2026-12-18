extends SceneTree
## The data half of tools/anim/apply_move_set.sh (docs/pipeline/shared-moves.md): reads the shared move catalog and
## sets, works out what a spec would do for a character, and patches the skin file's lines. It imports nothing
## (the .sh does that, with tools/anim/import_clip.sh). Run it through the .sh. Modes, after "--":
##   --list [--moment=<id>] [--weapon=<kind>] [--body=<type>]      one JSON line per catalog move ("MOVE {...}")
##   --sets                                                         one line per set ("SET {...}")
##   --plan --target=<character id> --spec=<spec> [--skin=<path>]   "HEAD {...}" then one "PLAN {...}" per moment
##   --patch --skin=<path> --target=<id> --pairs=<moment>=<clip>,...  patches the skin file (the lines of the moments only)
## Paths are relative to the project folder. Exit codes: 0 ok, 1 a problem (the message starts "apply_move_set:").

const Swap := preload("res://tools/viewer/workshop_swap.gd")
const CATALOG := "res://content/shared_moves/catalog.tres"
const SETS := "res://content/shared_moves/sets.tres"
const LOOK := "res://content/presentation/workshop_look.tres"
const PROFILES := "res://content/body_profiles/"
const SKINS := "res://content/skins/"
const LIBRARY := "imported"
const MAIN_MOVES := ["basic", "light", "heavy", "ultimate"]

var _args := {}


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	quit(_run())


func _fail(msg: String) -> int:
	printerr("apply_move_set: ", msg)
	print("apply_move_set: ", msg)
	return 1


func _run() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var p := a.substr(2).split("=", true, 1)
			_args[p[0]] = p[1] if p.size() > 1 else "1"
	var catalog := load(CATALOG) as SharedMoveCatalog
	var sets := load(SETS) as SharedMoveSets
	if catalog == null or sets == null:
		return _fail("cannot load %s and %s" % [CATALOG, SETS])
	if _args.has("list"):
		return _list(catalog)
	if _args.has("sets"):
		for s in sets.sets:
			print("SET ", JSON.stringify({"id": s.id, "name": s.display_name, "description": s.description, "entries": s.entries.size()}))
		return 0
	if _args.has("plan"):
		return _plan(catalog, sets)
	if _args.has("patch"):
		return _patch()
	return _fail("say what to do: --list, --sets, --plan or --patch")


func _list(catalog: SharedMoveCatalog) -> int:
	var found := catalog.filter(StringName(_args.get("moment", "")), StringName(_args.get("weapon", "")), StringName(_args.get("body", "")))
	for m in found:
		print("MOVE ", JSON.stringify({"id": m.id, "name": m.display_name, "moment": m.moment, "weapon": m.weapon,
			"source": m.source, "source_body": m.source_body, "body_types": Array(m.body_types), "loop": m.loop}))
	return 0


func _body_type_of(character: String) -> String:
	var path := "%s%s.tres" % [PROFILES, character]
	if not ResourceLoader.exists(path):
		return ""
	var p := load(path) as BodyProfile
	return String(p.body_type) if p != null else ""


func _res_path(p: String) -> String:
	return p if p.begins_with("res://") else "res://" + p.trim_prefix("./")


## The move ids the skin text already has for the four main moves (`welt_basic` ...), else `<target>_<moment>`.
func _own_moves(text: String, target: String) -> Dictionary:
	var out := {}
	var keys := RegEx.create_from_string('(?m)^&"([a-z0-9_]+)": \\[').search_all(text)
	for moment: String in MAIN_MOVES:
		for k in keys:
			var key: String = k.get_string(1)
			if key.ends_with("_" + moment) and not out.has(moment):
				out[moment] = key
		if not out.has(moment):
			out[moment] = "%s_%s" % [target, moment]
	return out


func _plan(catalog: SharedMoveCatalog, sets: SharedMoveSets) -> int:
	var target := String(_args.get("target", ""))
	if target == "":
		return _fail("--target=<character id> is needed")
	var skin_path := _res_path(String(_args.get("skin", "%s%s_default.tres" % [SKINS, target])))
	if not FileAccess.file_exists(skin_path):
		return _fail("no skin file %s (pass --skin=<path> for another one)" % skin_path)
	var look := load(LOOK) as WorkshopLook
	var table := sets.resolve(String(_args.get("spec", "")), catalog)
	if table.has("error"):
		return _fail(String(table["error"]))
	if table.is_empty():
		return _fail("the spec is empty")
	var text := FileAccess.get_file_as_string(skin_path)
	var own := _own_moves(text, target)
	var body := _body_type_of(target)
	var weapons := {}
	var rows: Array[Dictionary] = []
	for moment in catalog.moments:  # in the catalog's moment order
		if not table.has(moment):
			continue
		var m := catalog.find(table[moment])
		if m.weapon != &"none":
			weapons[String(m.weapon)] = true
		var tgt := Swap.target_for(look, moment, {}, own)
		var row := {"moment": moment, "move": m.id, "name": m.display_name, "source": m.source, "source_body": m.source_body,
			"weapon": m.weapon, "clip": m.clip_name(), "ref": "%s/%s" % [LIBRARY, m.clip_name()], "loop": m.loop,
			"no_root_motion": m.no_root_motion, "in_place": m.in_place, "stock": m.is_stock(),
			"body_ok": body == "" or m.suits_body(StringName(body))}
		if tgt.has("error"):
			row["error"] = tgt["error"]
		else:
			row["target"] = tgt
			row["current"] = Swap.current_clip(text, tgt)
			row["new_entry"] = row["current"] == "" and not _has_table_entry(text, tgt)
		if m.is_stock():
			for e in (JSON.parse_string(FileAccess.get_file_as_string(catalog.stock_catalog_path)) as Dictionary).get("clips", []):
				if e.get("id", "") == m.source_clip():
					row["stock_file"] = "assets/animations/stock/" + String(e.get("file", ""))
		rows.append(row)
	print("HEAD ", JSON.stringify({"target": target, "body_type": body, "skin": skin_path, "weapons": weapons.keys(),
		"spec": String(_args.get("spec", "")), "count": rows.size()}))
	for r in rows:
		print("PLAN ", JSON.stringify(r))
	return 0


func _has_table_entry(text: String, tgt: Dictionary) -> bool:
	return Swap.current_clip(text, tgt) != ""


## Writes the skin file: one line per pair, through the same text patcher the workshop uses.
func _patch() -> int:
	var target := String(_args.get("target", ""))
	var skin_path := _res_path(String(_args.get("skin", "")))
	if target == "" or skin_path == "res://" or not FileAccess.file_exists(skin_path):
		return _fail("--patch needs --target and an existing --skin")
	var look := load(LOOK) as WorkshopLook
	var text := FileAccess.get_file_as_string(skin_path)
	var own := _own_moves(text, target)
	var n := 0
	for pair in String(_args.get("pairs", "")).split(",", false):
		var kv := pair.split("=", true, 1)
		var tgt := Swap.target_for(look, StringName(kv[0]), {}, own)
		if tgt.has("error"):
			print("apply_move_set: skipped %s: %s" % [kv[0], tgt["error"]])
			continue
		var patched := Swap.patch_text(text, tgt, kv[1])
		if bool(patched["changed"]):
			text = String(patched["text"])
			n += 1
	var f := FileAccess.open(skin_path, FileAccess.WRITE)
	if f == null:
		return _fail("cannot write %s (error %d)" % [skin_path, FileAccess.get_open_error()])
	f.store_string(text)
	f.close()
	print("PATCHED ", n, " ", skin_path)
	return 0

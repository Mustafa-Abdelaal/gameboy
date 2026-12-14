extends SceneTree
## Brief 20 lab: CSV round trip for hero stats and move damage multipliers (scratch only).
##   --mode=export --out=<abs path.csv>     writes one row per hero (stats) and per damaging move
##   --mode=import --in=<abs path.csv> --via=saver|text   writes the values back to the .tres files
## "saver" uses ResourceSaver.save on the loaded resource; "text" rewrites only the matching
## "key = value" line in the .tres text, so the rest of the file stays byte for byte the same.

var args := {}


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var s: String = a.trim_prefix("--")
		var parts := s.split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else "true"
	match String(args.get("mode", "export")):
		"export":
			_export(String(args["out"]))
		"import":
			_import(String(args["in"]), String(args.get("via", "text")))
	quit(0)


func _export(path: String) -> void:
	var reg := ContentRegistry.new()
	reg.load_all()
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_csv_line(PackedStringArray(["file", "field", "value", "note"]))
	var chars := reg.all_of(&"CharacterData")
	chars.sort_custom(func(a, b): return String(a.id) < String(b.id))
	for res in chars:
		var c := res as CharacterData
		for field in ["max_hp", "attack", "defense", "speed", "max_energy"]:
			f.store_csv_line(PackedStringArray([c.resource_path, field, str(c.get(field)), String(c.id)]))
		for m in c.all_moves():
			var i := 0
			for e in m.effects:
				if e is DamageEffect:
					# sub-resource damage effects are addressed by their index in the move's effects list
					f.store_csv_line(PackedStringArray([m.resource_path, "effects[%d].multiplier" % i, str(e.multiplier), String(m.id)]))
				i += 1
			f.store_csv_line(PackedStringArray([m.resource_path, "skill_point_change", str(m.skill_point_change), String(m.id)]))
			f.store_csv_line(PackedStringArray([m.resource_path, "energy_gain", str(m.energy_gain), String(m.id)]))
	f.close()
	print("exported to ", path)


func _import(path: String, via: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	f.get_csv_line()  # header
	var changes := {}  # file -> [[field, value]]
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() < 3:
			continue
		if not changes.has(row[0]):
			changes[row[0]] = []
		changes[row[0]].append([row[1], row[2]])
	var touched := 0
	for file in changes:
		if via == "saver":
			var res := ResourceLoader.load(file, "", ResourceLoader.CACHE_MODE_IGNORE)
			for ch in changes[file]:
				_set_field(res, ch[0], ch[1])
			ResourceSaver.save(res, file)
			touched += 1
		else:
			if _patch_text(file, changes[file]):
				touched += 1
	print("import via %s: %d files written" % [via, touched])


func _set_field(res: Resource, field: String, value: String) -> void:
	if field.begins_with("effects["):
		var idx := int(field.substr(8, field.find("]") - 8))
		var eff: Resource = res.effects[idx]
		eff.set(field.get_slice(".", 1), float(value))
	else:
		var old = res.get(field)
		res.set(field, int(value) if typeof(old) == TYPE_INT else float(value))


## Rewrites "field = value" lines. For effects[i].* it finds the i-th sub_resource of the move's
## effects list by its id in the "effects = Array[...]([SubResource("..."), ...])" line.
func _patch_text(file: String, edits: Array) -> bool:
	var abs_path := ProjectSettings.globalize_path(file)
	var text := FileAccess.get_file_as_string(abs_path)
	var lines := text.split("\n")
	var changed := false
	var sub_ids := []
	var rx := RegEx.create_from_string('SubResource\\("([^"]+)"\\)')
	for l in lines:
		if l.begins_with("effects = "):
			for m in rx.search_all(l):
				sub_ids.append(m.get_string(1))
	for e in edits:
		var field: String = e[0]
		var value: String = e[1]
		var section := "[resource]"
		var key := field
		if field.begins_with("effects["):
			var idx := int(field.substr(8, field.find("]") - 8))
			section = '[sub_resource type="Resource" id="%s"]' % sub_ids[idx]
			key = field.get_slice(".", 1)
		var in_section := false
		var found := false
		for i in lines.size():
			if lines[i].begins_with("["):
				in_section = lines[i] == section
				continue
			if in_section and lines[i].begins_with(key + " = "):
				found = true
				var old_value := lines[i].substr(key.length() + 3)
				if not _same_number(old_value, value):
					lines[i] = "%s = %s" % [key, value]
					changed = true
		if not found and not _same_number("0", value):
			push_warning("%s: %s not in the file (default value); text mode does not add lines" % [file, field])
	if changed:
		var out := FileAccess.open(abs_path, FileAccess.WRITE)
		out.store_string("\n".join(lines))
		out.close()
	return changed


func _same_number(a: String, b: String) -> bool:
	return is_equal_approx(float(a), float(b))

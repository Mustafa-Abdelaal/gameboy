extends RefCounted
## The workshop's reading of pipeline/board.json (written by `tools/pipeline.sh board`): which skins there
## are and, for one skin, a row per battle moment with its clip and mark. Pure functions, no nodes, so the
## tests can feed them a small dictionary. Which moments there are, in which order, comes from a WorkshopLook.
## The board file knows ten moments; entrance, stagger loop, stagger recover, revive and victory are read
## from the skin's own `moments` table, assist and signature from the board's `other_moves`.


## The skin records of the board file as a list of Dictionaries, or an empty list with `error` set.
## Returns {"skins": Array, "error": String}.
static func load_board(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"skins": [], "error": "No board file at %s. Run tools/pipeline.sh board." % path}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not (parsed as Dictionary).get("skins") is Array:
		return {"skins": [], "error": "%s is not a board file." % path}
	return {"skins": (parsed as Dictionary)["skins"], "error": ""}


## The rows for one skin record, in the look's order. Each row is
## {id, label, clip, status, same_as (a label or ""), from, note, via}. `skin` may be null (then the moments
## that come from the skin's table are missing). Optional moments without a clip are left out.
static func rows_for(rec: Dictionary, look: WorkshopLook, skin: SkinData) -> Array[Dictionary]:
	var count := look.slot_count()
	var rows: Array[Dictionary] = []
	rows.resize(count)
	var first_user := {}  # clip -> label of the first row that plays it
	var moments: Dictionary = rec.get("moments", {})
	# pass 1: moments the board file has
	for i in count:
		if look.source_kind(i) != "board":
			continue
		var e: Dictionary = moments.get(look.source_name(i), {})
		var row := _row(look, i, String(e.get("clip", "")), StringName(e.get("status", "missing")))
		row["from"] = String(e.get("from", ""))
		row["note"] = String(e.get("note", ""))
		row["via"] = String(e.get("via", ""))
		if row["status"] == &"same":
			row["same_as"] = _label_of_board_key(look, String(e.get("same_as", "")))
		elif String(row["clip"]) != "" and not first_user.has(row["clip"]):
			first_user[row["clip"]] = row["label"]
		rows[i] = row
	# pass 2: moments from the skin's table and the extra moves
	for i in count:
		if look.source_kind(i) == "board":
			continue
		var clip := ""
		if look.source_kind(i) == "skin":
			clip = String(skin.moment_clip(StringName(look.source_name(i)))) if skin != null else ""
		else:
			clip = _extra_move_clip(rec, look.source_name(i))
		var row := _row(look, i, clip, &"missing")
		if clip != "":
			if first_user.has(clip):
				row["status"] = &"same"
				row["same_as"] = first_user[clip]
			else:
				row["status"] = &"borrowed" if clip.begins_with("stock/") else &"own"
				first_user[clip] = row["label"]
		elif look.source_kind(i) == "skin":
			row["note"] = "not set in the skin's moments table"
		rows[i] = row
	var out: Array[Dictionary] = []
	for i in count:
		if look.is_optional(i) and String(rows[i]["clip"]) == "":
			continue
		out.append(rows[i])
	return out


## How complete a skin is: {filled, total, summary} where summary is one of WorkshopLook.SUMMARIES.
## A moment counts as filled when it has a clip, whatever its mark.
static func summarize(rows: Array[Dictionary]) -> Dictionary:
	var filled := 0
	var all_own := true
	for r in rows:
		if r["status"] != &"missing":
			filled += 1
		if r["status"] != &"own":
			all_own = false
	var summary := &"all_own"
	if filled < rows.size():
		summary = &"some_missing"
	elif not all_own:
		summary = &"some_shared"
	return {"filled": filled, "total": rows.size(), "summary": summary}


## The board record whose skin id is `wanted`, else the one whose id is `wanted` + "_default", else {}.
static func find_skin(skins: Array, wanted: String) -> Dictionary:
	for s in skins:
		if String(s.get("id", "")) == wanted:
			return s
	for s in skins:
		if String(s.get("id", "")) == wanted + "_default":
			return s
	return {}


static func _row(look: WorkshopLook, index: int, clip: String, status: StringName) -> Dictionary:
	if clip == "":
		status = &"missing"
	return {"id": look.moment_ids[index], "label": look.moment_labels[index], "clip": clip, "status": status,
			"same_as": "", "from": "", "note": "", "via": ""}


static func _label_of_board_key(look: WorkshopLook, key: String) -> String:
	for i in look.slot_count():
		if look.source_kind(i) == "board" and look.source_name(i) == key:
			return look.moment_labels[i]
	return key


## The first clip of the extra move whose id ends in _<suffix> (welt_assist), or "".
static func _extra_move_clip(rec: Dictionary, suffix: String) -> String:
	var others: Dictionary = rec.get("other_moves", {})
	for move_id in others:
		if String(move_id).ends_with("_" + suffix):
			var clips = others[move_id]
			if clips is Array and not (clips as Array).is_empty():
				return String(clips[0])
	return ""

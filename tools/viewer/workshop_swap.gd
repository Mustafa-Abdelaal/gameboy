extends RefCounted
## The workshop's clip swap, as pure functions (no nodes, no files) so the tests can run them on a small text:
## which line of a skin file a battle moment's clip lives in, and how to change that one line.
##
## A moment's clip is stored in one of three places of the skin (content/skins/<id>.tres):
##   field   a plain property, e.g. `anim_idle = &"imported/Ani_StandBy"`
##   moments an entry of the `moments = { ... }` table, e.g. `&"heavy_hit": &"imported/Ani_Hit_H"`
##   move    the first clip of a move in `move_anims = { ... }`, e.g. `&"mydei_heavy": [&"imported/Ani_Skill02"]`
## The patch touches only that line (or adds one line when the skin had no entry yet). It is a text patch on
## purpose: saving the whole resource again would rewrite the ids and order of the whole file.

## Board moments that live in a plain property or in the moments table. Everything else is a move.
const BOARD_FIELDS := {"idle": "anim_idle", "hit": "anim_hit", "death": "anim_defeat"}
const BOARD_TABLE := {"hit_heavy": "heavy_hit", "stun": "stagger_start", "ready": "ready"}
const MAIN_MOVES: Array[String] = ["basic", "light", "heavy", "ultimate"]


## Where `moment_id`'s clip is stored: {"kind": "field"|"moments"|"move", "key": String}, or
## {"error": sentence} when the workshop cannot change it. `rec` is the character's board record;
## `own_moves` maps basic/light/heavy/ultimate to the move ids in the character's data.
static func target_for(look: WorkshopLook, moment_id: StringName, rec: Dictionary, own_moves: Dictionary) -> Dictionary:
	var i := look.moment_ids.find(moment_id)
	if i < 0:
		return {"error": "unknown moment %s" % moment_id}
	var what := look.source_name(i)
	match look.source_kind(i):
		"skin":
			return {"kind": "moments", "key": what}
		"move":
			for move_id in rec.get("other_moves", {}):
				if String(move_id).ends_with("_" + what):
					return {"kind": "move", "key": String(move_id)}
			return {"error": "the character has no %s move" % what}
		"board":
			if BOARD_FIELDS.has(what):
				return {"kind": "field", "key": BOARD_FIELDS[what]}
			if BOARD_TABLE.has(what):
				return {"kind": "moments", "key": BOARD_TABLE[what]}
			if MAIN_MOVES.has(what):
				var via := String((rec.get("moments", {}) as Dictionary).get(what, {}).get("via", ""))
				if via.begins_with("move "):
					return {"kind": "move", "key": via.substr(5)}
				if own_moves.has(what):
					return {"kind": "move", "key": String(own_moves[what])}
				return {"error": "the character's data has no %s move" % what}
	return {"error": "no place in the skin for %s" % moment_id}


## The clip the skin file names for `target`, or "" when it has no entry.
static func current_clip(text: String, target: Dictionary) -> String:
	var lines := text.split("\n")
	match String(target["kind"]):
		"field":
			var i := _field_line(lines, String(target["key"]))
			return _first_name(lines[i].substr(lines[i].find(" = ") + 3)) if i >= 0 else ""
		"moments", "move":
			var block := _block(lines, _table_name(target))
			if block.is_empty():
				return ""
			var e := _entry_line(lines, block, String(target["key"]))
			if e < 0:
				return ""
			return _first_name(lines[e].substr(lines[e].find(":") + 1))
	return ""


## `text` with the clip of `target` set to `clip`. Returns {"text": String, "changed": bool}; `changed` is false
## when the skin already had that clip there.
static func patch_text(text: String, target: Dictionary, clip: String) -> Dictionary:
	var lines := Array(text.split("\n"))
	var key := String(target["key"])
	var name := '&"%s"' % clip
	match String(target["kind"]):
		"field":
			var i := _field_line(lines, key)
			if i >= 0:
				lines[i] = "%s = %s" % [key, name]
			else:
				lines.insert(_field_insert_at(lines), "%s = %s" % [key, name])
		"moments", "move":
			var table := _table_name(target)
			var block := _block(lines, table)
			var is_move := String(target["kind"]) == "move"
			if block.is_empty():
				var at := _end_of_resource(lines)
				var entry := _new_entry(key, name, is_move)
				var fresh := [table + " = {", entry, "}"]
				var one := _single_line_table(lines, table)
				if one >= 0:
					lines[one] = fresh[0]
					lines.insert(one + 1, fresh[1])
					lines.insert(one + 2, fresh[2])
				else:
					for j in fresh.size():
						lines.insert(at + j, fresh[j])
			else:
				var e := _entry_line(lines, block, key)
				if e >= 0:
					lines[e] = _replace_entry(lines[e], name, is_move)
				else:
					var last := int(block[1]) - 1
					if not String(lines[last]).ends_with(",") and not String(lines[last]).ends_with("{"):
						lines[last] = String(lines[last]) + ","
					lines.insert(int(block[1]), _new_entry(key, name, is_move))
	var out := "\n".join(PackedStringArray(lines))
	return {"text": out, "changed": out != text}


## How many lines of `after` are new or changed compared with `before` (lines that only moved do not count).
static func changed_lines(before: String, after: String) -> int:
	var seen := {}
	for l in before.split("\n"):
		seen[l] = int(seen.get(l, 0)) + 1
	var n := 0
	for l in after.split("\n"):
		if int(seen.get(l, 0)) > 0:
			seen[l] = int(seen[l]) - 1
		else:
			n += 1
	return n


# --- the clip choices ---------------------------------------------------------------------------

## The clips a moment can take, as a list of groups: [{"group": "own"|"stock"|"other", "clip": String,
## "owner": String, "available": bool}]. `model_clips` are the clip names on the character's own model
## (`library/clip`); `others` maps another character's id to its clip names. Own clips come first (sorted),
## then the stock library, then other characters' clips the model does not have.
static func clip_choices(model_clips: Array, others: Dictionary) -> Array[Dictionary]:
	var own: Array[String] = []
	var stock: Array[String] = []
	for c in model_clips:
		var name := String(c)
		if name == "" or name.begins_with("RESET") or name.ends_with("/RESET"):
			continue
		(stock if name.begins_with("stock/") else own).append(name)
	own.sort()
	stock.sort()
	var out: Array[Dictionary] = []
	for c in own:
		out.append({"group": "own", "clip": c, "owner": "", "available": true})
	for c in stock:
		out.append({"group": "stock", "clip": c, "owner": "", "available": true})
	var seen := {}
	var owners := others.keys()
	owners.sort()
	for who in owners:
		var names: Array = (others[who] as Array).duplicate()
		names.sort()
		for c in names:
			var name := String(c)
			if model_clips.has(name) or seen.has(name):
				continue
			seen[name] = true
			out.append({"group": "other", "clip": name, "owner": String(who), "available": false})
	return out


## The clip names (`library/clip`) listed in a character's pipeline/<id>/clips.json, parsed.
static func clip_names_from_json(parsed: Dictionary) -> Array:
	var out := []
	var clips = parsed.get("clips", {})
	if not clips is Dictionary:
		return out
	for key in clips:
		var entry = clips[key]
		var library := String(entry.get("library", "imported")) if entry is Dictionary else "imported"
		out.append("%s/%s" % [library, key])
	return out


# --- text helpers ------------------------------------------------------------------------------

static func _table_name(target: Dictionary) -> String:
	return "moments" if String(target["kind"]) == "moments" else "move_anims"


static func _new_entry(key: String, name: String, is_move: bool) -> String:
	return '&"%s": [%s]' % [key, name] if is_move else '&"%s": %s' % [key, name]


static func _replace_entry(line: String, name: String, is_move: bool) -> String:
	var comma := "," if line.strip_edges(false, true).ends_with(",") else ""
	var colon := line.find(":")
	var head := line.substr(0, colon + 1)
	var value := line.substr(colon + 1).strip_edges()
	if not is_move:
		return "%s %s%s" % [head, name, comma]
	# keep the later clips of the move (one per hit), change the first
	var rest := ""
	var re := RegEx.create_from_string('^\\[\\s*(?:&?"[^"]*")?(.*)\\]\\s*,?$')
	var m := re.search(value)
	if m != null:
		rest = m.get_string(1)
	return "%s [%s%s]%s" % [head, name, rest, comma]


## The first quoted name in a value like `&"imported/X"` or `[&"imported/X", &"b"]`.
static func _first_name(value: String) -> String:
	var m := RegEx.create_from_string('"([^"]*)"').search(value)
	return m.get_string(1) if m != null else ""


static func _field_line(lines: Array, key: String) -> int:
	for i in lines.size():
		if String(lines[i]).begins_with(key + " = "):
			return i
	return -1


## Where a new plain property goes: after the last anim_* property, else after the resource's `id` line.
static func _field_insert_at(lines: Array) -> int:
	var at := -1
	var in_resource := false
	for i in lines.size():
		var l := String(lines[i])
		if l.begins_with("[resource]"):
			in_resource = true
			at = i
		elif in_resource and (l.begins_with("anim_") or l.begins_with("id = ")):
			at = i
	return at + 1 if at >= 0 else _end_of_resource(lines)


## The line index after the last non-empty line (a new property or table goes there).
static func _end_of_resource(lines: Array) -> int:
	var n := lines.size()
	while n > 0 and String(lines[n - 1]).strip_edges() == "":
		n -= 1
	return n


static func _single_line_table(lines: Array, table: String) -> int:
	for i in lines.size():
		var l := String(lines[i]).strip_edges()
		if l == table + " = {}":
			return i
	return -1


## [first line index, closing line index] of the `table = {` block, or [] (also for the one-line `table = {}`).
static func _block(lines: Array, table: String) -> Array:
	for i in lines.size():
		if String(lines[i]) == table + " = {":
			for j in range(i + 1, lines.size()):
				if String(lines[j]) == "}":
					return [i, j]
			return []
	return []


static func _entry_line(lines: Array, block: Array, key: String) -> int:
	for i in range(int(block[0]) + 1, int(block[1])):
		var l := String(lines[i])
		if l.begins_with('&"%s":' % key) or l.begins_with('"%s":' % key):
			return i
	return -1

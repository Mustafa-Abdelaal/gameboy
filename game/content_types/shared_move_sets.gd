class_name SharedMoveSets
extends Resource
## The named sets of shared moves. File: content/shared_moves/sets.tres (id `shared_move_sets`).
## A "spec" is what `tools/anim/apply_move_set.sh` takes after the character: set names and `moment=move`
## pieces separated by commas, e.g. `sword_basic` or `sword_basic,heavy=welt_heavy` or `idle=welt_idle,basic=saber_basic`.
## Pieces are applied left to right; a later piece wins over an earlier one for the same moment.

@export var id: StringName
@export var sets: Array[SharedMoveSet] = []


func find(set_id: StringName) -> SharedMoveSet:
	for s in sets:
		if s != null and s.id == set_id:
			return s
	return null


## The moment -> move id table a spec stands for, or {"error": sentence} when a piece is not understood.
func resolve(spec: String, catalog: SharedMoveCatalog) -> Dictionary:
	var out := {}
	for raw in spec.split(",", false):
		var piece := raw.strip_edges()
		if piece == "":
			continue
		if piece.contains("="):
			var parts := piece.split("=", true, 1)
			var moment := StringName(parts[0].strip_edges())
			var move_id := StringName(parts[1].strip_edges())
			if not catalog.moments.has(moment):
				return {"error": "unknown moment \"%s\" in \"%s\"" % [moment, piece]}
			var mv := catalog.find(move_id)
			if mv == null:
				return {"error": "no shared move \"%s\" (list them with tools/anim/apply_move_set.sh --list)" % move_id}
			if mv.moment != moment:
				return {"error": "\"%s\" fills the moment %s, not %s" % [move_id, mv.moment, moment]}
			out[moment] = move_id
		else:
			var s := find(StringName(piece))
			if s == null:
				var names: PackedStringArray = []
				for x in sets:
					names.append(String(x.id))
				return {"error": "no set called \"%s\". Sets: %s" % [piece, ", ".join(names)]}
			for m in s.entries:
				out[m] = s.entries[m]
	return out


func validate(catalog: SharedMoveCatalog) -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	if sets.is_empty():
		out.append("shared move sets %s: no sets" % id)
	for s in sets:
		if s == null:
			out.append("shared move sets %s: an empty set slot" % id)
			continue
		if s.id == &"":
			out.append("shared move sets %s: a set has no id" % id)
		if seen.has(s.id):
			out.append("shared move sets %s: the set %s appears twice" % [id, s.id])
		seen[s.id] = true
		if s.entries.is_empty():
			out.append("shared move set %s: no entries" % s.id)
		for m in s.entries:
			if catalog == null:
				break
			var mv := catalog.find(s.entries[m])
			if not catalog.moments.has(m):
				out.append("shared move set %s: unknown moment %s" % [s.id, m])
			elif mv == null:
				out.append("shared move set %s: moment %s names the move \"%s\", which the catalog does not have" % [s.id, m, s.entries[m]])
			elif mv.moment != m:
				out.append("shared move set %s: moment %s names \"%s\", which fills the moment %s" % [s.id, m, mv.id, mv.moment])
	return out

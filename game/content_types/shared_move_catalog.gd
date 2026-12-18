class_name SharedMoveCatalog
extends Resource
## The catalog of shared moves. File: content/shared_moves/catalog.tres (id `shared_moves`).
## One entry per move (SharedMove). Pipeline data for the shared move library
## (docs/pipeline/shared-moves.md), never rules. The named groups of moves are in sets.tres (SharedMoveSets).

@export var id: StringName
## The skin moment slots a move may fill. Must be the workshop's moment ids (content/presentation/workshop_look.tres),
## minus the character-specific ones.
@export var moments: Array[StringName] = []
## The weapon kinds a move may be made for. `none` = no weapon pose, fits any hands.
@export var weapons: Array[StringName] = []
## Where the clips of a character are: the character id fills both %s (its `imported` library).
@export var library_path_format: String
## The stock clip list a `stock/<id>` source is looked up in (JSON, key "clips", each with "id").
@export var stock_catalog_path: String
@export var moves: Array[SharedMove] = []


func find(move_id: StringName) -> SharedMove:
	for m in moves:
		if m != null and m.id == move_id:
			return m
	return null


## Moves matching every filter that is not empty (&"" = any). A weapon filter also lets the `none` moves
## through when include_no_weapon is true (a hit or a stagger fits any hands). Sorted by moment, then id.
func filter(moment: StringName = &"", weapon: StringName = &"", body_type: StringName = &"", include_no_weapon := true) -> Array[SharedMove]:
	var out: Array[SharedMove] = []
	for m in moves:
		if m == null:
			continue
		if moment != &"" and m.moment != moment:
			continue
		if weapon != &"" and m.weapon != weapon and not (include_no_weapon and m.weapon == &"none"):
			continue
		if body_type != &"" and not m.suits_body(body_type):
			continue
		out.append(m)
	out.sort_custom(func(a: SharedMove, b: SharedMove) -> bool:
		var ia := moments.find(a.moment)
		var ib := moments.find(b.moment)
		return String(a.id) < String(b.id) if ia == ib else ia < ib)
	return out


## Checks the catalog. `types`: the body type list; `profiles`: every BodyProfile (for the source body type).
func validate(types: BodyTypes, profiles: Array[Resource]) -> Array[String]:
	var out: Array[String] = []
	if moments.is_empty():
		out.append("shared moves %s: no moments listed" % id)
	if weapons.is_empty():
		out.append("shared moves %s: no weapon kinds listed" % id)
	if moves.is_empty():
		out.append("shared moves %s: no moves" % id)
	var body_of := {}
	for p in profiles:
		body_of[(p as BodyProfile).id] = (p as BodyProfile).body_type
	var stock_ids := _stock_ids()
	var libs := {}
	var seen := {}
	var sources := {}
	for m in moves:
		if m == null:
			out.append("shared moves %s: an empty move slot" % id)
			continue
		var tag := "shared move %s" % m.id
		if m.id == &"":
			out.append("shared moves %s: a move has no id" % id)
			continue
		if seen.has(m.id):
			out.append("%s: the id appears twice" % tag)
		seen[m.id] = true
		if m.display_name.strip_edges() == "":
			out.append("%s: no display name" % tag)
		if not moments.has(m.moment):
			out.append("%s: unknown moment \"%s\"" % [tag, m.moment])
		if not weapons.has(m.weapon):
			out.append("%s: unknown weapon kind \"%s\"" % [tag, m.weapon])
		if m.body_types.is_empty():
			out.append("%s: lists no body type" % tag)
		for t in m.body_types:
			if types == null or not types.has_type(StringName(t)):
				out.append("%s: names the body type \"%s\", which body_types.tres does not have" % [tag, t])
		if types == null or not types.has_type(m.source_body):
			out.append("%s: source_body \"%s\" is not a body type" % [tag, m.source_body])
		elif not m.body_types.has(String(m.source_body)):
			out.append("%s: body_types must include its own source body type (%s)" % [tag, m.source_body])
		if m.source.count("/") != 1 or m.source_character() == "" or m.source_clip() == "":
			out.append("%s: source \"%s\" must be <character>/<clip> or stock/<clip id>" % [tag, m.source])
			continue
		var key := "%s|%s" % [m.source, m.moment]
		if sources.has(key):
			out.append("%s: the same clip %s is already the move %s for the same moment" % [tag, m.source, sources[key]])
		sources[key] = m.id
		if m.is_stock():
			if not stock_ids.has(m.source_clip()):
				out.append("%s: %s is not in %s" % [tag, m.source_clip(), stock_catalog_path])
			continue
		var who := StringName(m.source_character())
		if not body_of.has(who):
			out.append("%s: %s has no body profile (content/body_profiles/%s.tres)" % [tag, who, who])
		elif body_of[who] != m.source_body:
			out.append("%s: source_body is %s but the body profile of %s says %s" % [tag, m.source_body, who, body_of[who]])
		if not libs.has(who):
			var path := library_path_format % [who, who]
			libs[who] = load(path) as AnimationLibrary if ResourceLoader.exists(path) else null
		var lib: AnimationLibrary = libs[who]
		if lib == null:
			out.append("%s: no clip library for %s (%s)" % [tag, who, library_path_format % [who, who]])
		elif not lib.has_animation(m.source_clip()):
			out.append("%s: %s has no clip called %s" % [tag, who, m.source_clip()])
	return out


func _stock_ids() -> PackedStringArray:
	var out := PackedStringArray()
	if stock_catalog_path == "" or not FileAccess.file_exists(stock_catalog_path):
		return out
	var json = JSON.parse_string(FileAccess.get_file_as_string(stock_catalog_path))
	if json is Dictionary:
		for e in json.get("clips", []):
			out.append(String(e.get("id", "")))
	return out

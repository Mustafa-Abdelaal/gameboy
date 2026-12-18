extends RefCounted
## The workshop's notes file: pipeline/<character>/review.json. A JSON list; each entry is one verdict the owner gave
## on one battle moment: {moment, clip, verdict (good|wrong), note, time, status (open|done), skin}.
## "good" entries are written with status done. "wrong" entries start open and stay open until someone fixes the
## clip and marks them done (`tools/pipeline.sh notes` lists the open ones). Pure functions on lists and text, so the
## tests need no scene. A moment counts as good for a clip while the LAST entry about that moment and clip is a good one.

const GOOD := "good"
const WRONG := "wrong"
const OPEN := "open"
const DONE := "done"


## The entries of the file at `path`; an empty list when it is missing or not a list.
static func load_entries(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return (parsed as Array).duplicate(true) if parsed is Array else []


## Writes `entries` to `path` (creating the folder). Returns OK or the error.
static func save_entries(path: String, entries: Array) -> Error:
	var dir := path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		var made := DirAccess.make_dir_recursive_absolute(dir)
		if made != OK:
			return made
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(entries, "\t") + "\n")
	return OK


static func make_entry(moment: StringName, clip: String, verdict: String, note: String, skin: String, time: String) -> Dictionary:
	return {"moment": String(moment), "clip": clip, "verdict": verdict, "note": note, "time": time,
			"status": DONE if verdict == GOOD else OPEN, "skin": skin}


## "2026-12-18 14:03:09" (local time).
static func now_text() -> String:
	return Time.get_datetime_string_from_system(false, true)


## The verdict of the last entry about this moment and clip: "good", "wrong" or "" when there is none.
static func latest_verdict(entries: Array, moment: StringName, clip: String) -> String:
	for i in range(entries.size() - 1, -1, -1):
		var e = entries[i]
		if e is Dictionary and String(e.get("moment", "")) == String(moment) and String(e.get("clip", "")) == clip:
			return String(e.get("verdict", ""))
	return ""


## True when the owner marked this clip good for this moment (and has not complained about it since).
static func is_good(entries: Array, moment: StringName, clip: String) -> bool:
	return latest_verdict(entries, moment, clip) == GOOD


## A new list with a good verdict added. Marking the same moment and clip good twice does not add a second entry.
static func with_good(entries: Array, moment: StringName, clip: String, skin: String, time: String) -> Array:
	if is_good(entries, moment, clip):
		return entries.duplicate(true)
	var out := entries.duplicate(true)
	out.append(make_entry(moment, clip, GOOD, "", skin, time))
	return out


## A new list with an open "something is wrong" note added.
static func with_wrong(entries: Array, moment: StringName, clip: String, note: String, skin: String, time: String) -> Array:
	var out := entries.duplicate(true)
	out.append(make_entry(moment, clip, WRONG, note.strip_edges(), skin, time))
	return out


## The open "wrong" entries, in file order.
static func open_wrong(entries: Array) -> Array:
	var out := []
	for e in entries:
		if e is Dictionary and String(e.get("verdict", "")) == WRONG and String(e.get("status", OPEN)) == OPEN:
			out.append(e)
	return out


## The moments of `entries` that are good for the clip `clip_of` gives them: a Dictionary moment id -> true.
## `clip_of` is a Callable taking a moment id and returning the clip it plays now.
static func good_moments(entries: Array, moment_ids: Array, clip_of: Callable) -> Dictionary:
	var out := {}
	for m in moment_ids:
		if is_good(entries, StringName(m), String(clip_of.call(m))):
			out[StringName(m)] = true
	return out

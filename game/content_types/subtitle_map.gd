class_name SubtitleMap
extends Resource
## The subtitles of every voice line. A hero's lines are in content/audio/subtitles/<hero>.tres, others in
## content/audio/subtitles.tres; the game joins them (ContentRegistry.subtitles()).

const SHARED_PATH := "res://content/audio/subtitles.tres"
## One file per hero, named after the hero's id.
const HERO_DIR := "res://content/audio/subtitles"

@export var id: StringName
@export var entries: Array[SubtitleEntry] = []


## The shared file and every hero file as one list.
static func load_all() -> SubtitleMap:
	return ContentRegistry.joined_files(SHARED_PATH, HERO_DIR, &"entries") as SubtitleMap


func entry(key: StringName) -> SubtitleEntry:
	for e in entries:
		if e != null and e.key == key:
			return e
	return null


## The words of `path` played under `key`; empty when unknown or wordless.
func line(key: StringName, path: String) -> String:
	var e := entry(key)
	return String(e.lines.get(path.get_file().get_basename(), "")) if e != null else ""

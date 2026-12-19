class_name SubtitleMap
extends Resource
## The subtitles of every voice line. One file: content/audio/subtitles.tres.

@export var id: StringName
@export var entries: Array[SubtitleEntry] = []


func entry(key: StringName) -> SubtitleEntry:
	for e in entries:
		if e != null and e.key == key:
			return e
	return null


## The words of `path` played under `key`; empty when unknown or wordless.
func line(key: StringName, path: String) -> String:
	var e := entry(key)
	return String(e.lines.get(path.get_file().get_basename(), "")) if e != null else ""

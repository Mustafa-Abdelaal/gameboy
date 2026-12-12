class_name AnimationMapStore
extends RefCounted
## Where animation maps are read from and written to (spec 06, "Where the map lives").
## Reading: the player's overlay (user://animation_overlay/<id>.tres) wins over the
## shipped map (res://content/animation_map/<id>.tres). Writing: in developer mode into
## the shipped folder (the work becomes part of the project), otherwise into the overlay.
## Developer mode is the key `developer_mode` in the settings of the save file.

const SHIPPED_DIR := "res://content/animation_map"
const OVERLAY_DIR := "user://animation_overlay"

## Tests point these at a temp folder so they never touch real content or the player's save.
static var shipped_dir_override := ""
static var overlay_dir_override := ""


static func shipped_dir() -> String:
	return shipped_dir_override if not shipped_dir_override.is_empty() else SHIPPED_DIR


static func overlay_dir() -> String:
	return overlay_dir_override if not overlay_dir_override.is_empty() else OVERLAY_DIR


static func shipped_path(character_id: StringName) -> String:
	return shipped_dir().path_join("%s.tres" % character_id)


static func overlay_path(character_id: StringName) -> String:
	return overlay_dir().path_join("%s.tres" % character_id)


## The overlay map if there is one, else the shipped map, else null.
static func load_map(character_id: StringName) -> AnimationMap:
	for path in [overlay_path(character_id), shipped_path(character_id)]:
		if ResourceLoader.exists(path):
			var map := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as AnimationMap
			if map != null:
				return map
	return null


## Writes `map`; returns the path written to, or "" when saving failed.
static func save_map(map: AnimationMap, dev_mode: bool) -> String:
	var path := shipped_path(map.character_id) if dev_mode else overlay_path(map.character_id)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if ResourceSaver.save(map, path) != OK:
		return ""
	return path


## Developer mode: the saved setting, else on when running from the project (the editor build
## of Godot, which an exported game is not).
static func developer_mode() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SaveStore.SAVE_PATH if SaveStore.path_override.is_empty() else SaveStore.path_override) == OK \
			and cfg.has_section_key("settings", "developer_mode"):
		return bool(cfg.get_value("settings", "developer_mode"))
	return OS.has_feature("editor")


static func set_developer_mode(on: bool) -> void:
	var path := SaveStore.SAVE_PATH if SaveStore.path_override.is_empty() else SaveStore.path_override
	var cfg := ConfigFile.new()
	cfg.load(path)  # a missing file just means an empty one
	cfg.set_value("settings", "developer_mode", on)
	cfg.save(path)

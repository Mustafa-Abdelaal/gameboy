class_name SaveStore
extends RefCounted
## The one save file (ConfigFile text at user://save.cfg): settings, last squad,
## endless best result. A missing or damaged file means defaults, never an error.
## Writes keep the other parts of the file.

const SAVE_PATH := "user://save.cfg"

## Tests set this to a temp path so they never touch the owner's save.
static var path_override := ""

static var _flashes := {}  # save path -> bool, so a hit never reads the file


static func _path() -> String:
	return path_override if not path_override.is_empty() else SAVE_PATH


static func _open() -> ConfigFile:
	var cfg := ConfigFile.new()
	if cfg.load(_path()) != OK:
		return ConfigFile.new()
	return cfg


## Keys: fullscreen (bool), window_width, window_height (int, 0 = not saved).
static func load_settings() -> Dictionary:
	var cfg := _open()
	return {
		"fullscreen": bool(cfg.get_value("settings", "fullscreen", false)),
		"window_width": int(cfg.get_value("settings", "window_width", 0)),
		"window_height": int(cfg.get_value("settings", "window_height", 0)),
	}


static func save_settings(fullscreen: bool, size: Vector2i) -> void:
	var cfg := _open()
	cfg.set_value("settings", "fullscreen", fullscreen)
	cfg.set_value("settings", "window_width", size.x)
	cfg.set_value("settings", "window_height", size.y)
	cfg.save(_path())


## The player's switch for flashes (the white hit flash, full-screen flashes and impact frames).
## On unless switched off.
static func flashes_on() -> bool:
	if not _flashes.has(_path()):
		_flashes[_path()] = bool(_open().get_value("settings", "flashes", true))
	return _flashes[_path()]


static func save_flashes(on: bool) -> void:
	_flashes[_path()] = on
	var cfg := _open()
	cfg.set_value("settings", "flashes", on)
	cfg.save(_path())


## The player's switch for the sharper 3D picture (WindowFit.apply_sharp). On unless switched off.
static func sharp_picture_on() -> bool:
	return bool(_open().get_value("settings", "sharp_picture", true))


static func save_sharp_picture(on: bool) -> void:
	var cfg := _open()
	cfg.set_value("settings", "sharp_picture", on)
	cfg.save(_path())


## The player's switch for battle subtitles. On unless switched off.
static func subtitles_on() -> bool:
	return bool(_open().get_value("settings", "subtitles", true))


static func save_subtitles(on: bool) -> void:
	var cfg := _open()
	cfg.set_value("settings", "subtitles", on)
	cfg.save(_path())


## Which battle the player chose last; the golden battle until they pick the other.
static func golden_chosen() -> bool:
	return bool(_open().get_value("settings", "golden_battle", true))


static func save_golden_chosen(golden: bool) -> void:
	var cfg := _open()
	cfg.set_value("settings", "golden_battle", golden)
	cfg.save(_path())


## The look (skin id) the player chose for a hero, empty when never chosen (HeroLooks reads it).
static func load_look(hero_id: StringName) -> StringName:
	return StringName(str(_open().get_value("looks", str(hero_id), "")))


static func save_look(hero_id: StringName, skin_id: StringName) -> void:
	var cfg := _open()
	cfg.set_value("looks", str(hero_id), str(skin_id))
	cfg.save(_path())


## Volumes (0..1) the player saved: keys master, music, sfx. A key is missing when never saved.
static func load_audio() -> Dictionary:
	var cfg := _open()
	var out := {}
	for k in ["master", "music", "sfx"]:
		if cfg.has_section_key("audio", k):
			out[k] = clampf(float(cfg.get_value("audio", k, 1.0)), 0.0, 1.0)
	return out


static func save_audio(master: float, music: float, sfx: float) -> void:
	var cfg := _open()
	cfg.set_value("audio", "master", master)
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "sfx", sfx)
	cfg.save(_path())


## False on a first start, before any squad was saved (an emptied squad still counts as saved).
static func has_squad() -> bool:
	return _open().has_section_key("squad", "ids")


static func load_squad() -> PackedStringArray:
	var value: Variant = _open().get_value("squad", "ids", PackedStringArray())
	var ids := PackedStringArray()
	if value is Array or value is PackedStringArray:
		for id in value:
			ids.append(str(id))
	return ids


## The back row of the last squad. Old save files have none: that is an empty list.
static func load_back_row() -> PackedStringArray:
	var value: Variant = _open().get_value("squad", "back_ids", PackedStringArray())
	var ids := PackedStringArray()
	if value is Array or value is PackedStringArray:
		for id in value:
			ids.append(str(id))
	return ids


## The support zone of the last squad. Old save files have none: that is an empty list.
static func load_support() -> PackedStringArray:
	var value: Variant = _open().get_value("squad", "support_ids", PackedStringArray())
	var ids := PackedStringArray()
	if value is Array or value is PackedStringArray:
		for id in value:
			ids.append(str(id))
	return ids


static func save_squad(ids: PackedStringArray, back_ids := PackedStringArray(), support_ids := PackedStringArray()) -> void:
	var cfg := _open()
	cfg.set_value("squad", "ids", ids)
	cfg.set_value("squad", "back_ids", back_ids)
	cfg.set_value("squad", "support_ids", support_ids)
	cfg.save(_path())


## Best result so far: {"has_best": bool, "waves_cleared": int, "enemies_defeated": int}.
static func load_best() -> Dictionary:
	var cfg := _open()
	return {
		"has_best": cfg.has_section_key("endless_best", "waves_cleared"),
		"waves_cleared": int(cfg.get_value("endless_best", "waves_cleared", 0)),
		"enemies_defeated": int(cfg.get_value("endless_best", "enemies_defeated", 0)),
	}


static func save_best(waves: int, enemies: int) -> void:
	var cfg := _open()
	cfg.set_value("endless_best", "waves_cleared", waves)
	cfg.set_value("endless_best", "enemies_defeated", enemies)
	cfg.save(_path())


## More waves cleared wins; on a tie, more enemies defeated wins.
## No saved best (best_waves < 0) is beaten by any result.
static func is_better(waves: int, enemies: int, best_waves: int, best_enemies: int) -> bool:
	if best_waves < 0:
		return true
	if waves != best_waves:
		return waves > best_waves
	return enemies > best_enemies


## Saves the result if it beats the best. Returns true for "new best".
static func record(waves: int, enemies: int) -> bool:
	var best := load_best()
	var better := is_better(waves, enemies, -1 if not best["has_best"] else best["waves_cleared"], best["enemies_defeated"])
	if better:
		save_best(waves, enemies)
	return better


# --- the saved node-map run (a second file next to save.cfg, JSON) ------------------------

const RUN_SAVE_PATH := "user://run_save.json"


static func _run_path() -> String:
	return RUN_SAVE_PATH if path_override.is_empty() else path_override.get_basename() + "_run.json"


static func has_run() -> bool:
	return FileAccess.file_exists(_run_path())


static func save_run(data: Dictionary) -> void:
	var f := FileAccess.open(_run_path(), FileAccess.WRITE)
	if f == null:
		push_warning("Could not write the run save")
		return
	f.store_string(JSON.stringify(data))


## The saved run data, or an empty dictionary when missing or damaged.
static func load_run() -> Dictionary:
	if not has_run():
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_run_path()))
	return parsed if parsed is Dictionary else {}


static func delete_run() -> void:
	if has_run():
		DirAccess.remove_absolute(_run_path())


# --- the permanent profile (account progression; a third file, JSON) ----------------------

const PROFILE_PATH := "user://profile.json"


static func _profile_path() -> String:
	return PROFILE_PATH if path_override.is_empty() else path_override.get_basename() + "_profile.json"


static func has_profile() -> bool:
	return FileAccess.file_exists(_profile_path())


static func save_profile(data: Dictionary) -> void:
	var f := FileAccess.open(_profile_path(), FileAccess.WRITE)
	if f == null:
		push_warning("Could not write the profile save")
		return
	f.store_string(JSON.stringify(data))


## The saved profile data, or an empty dictionary when missing or damaged.
static func load_profile() -> Dictionary:
	if not has_profile():
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_profile_path()))
	return parsed if parsed is Dictionary else {}


static func delete_profile() -> void:
	if has_profile():
		DirAccess.remove_absolute(_profile_path())

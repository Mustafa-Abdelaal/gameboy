class_name ContentRegistry
extends RefCounted
## Loads every resource file under res://content (all subfolders) and indexes
## it by type (the script's class_name, e.g. "CharacterData") and by id.
##
## Uses ResourceLoader.list_directory, which also works in exported builds
## (DirAccess does not see the remapped files there).
##
##   var registry := ContentRegistry.new()
##   registry.load_all()
##   var hero := registry.character(&"ashbrand")
##
## The game shares one registry through the `Content` autoload.
##
## load_when_asked() instead of load_all() gives the same answers but loads each file at the first lookup that needs it.

const DEFAULT_ROOT := "res://content"
const RESOURCE_EXTENSIONS := ["tres", "res"]
## The files reload() reads again wherever they are.
const RELOADED_EXTENSIONS := ["tres", "tscn", "gdshader"]
const DEFAULT_BALANCE_ID := &"balance"
const DEFAULT_SANDBOX_ID := &"sandbox"
const DEFAULT_ENDLESS_ID := &"endless"
const DEFAULT_PRESENTATION_ID := &"battle"
const DEFAULT_HUB_PRESENTATION_ID := &"hub"

var root: String
## Paths that failed to load during the last load_all().
var failed_paths: PackedStringArray = []

var _by_type: Dictionary = {}  # type name -> { id -> Resource, or the path of a file still to be loaded (load_when_asked) }
var _all: Array[Resource] = []
var _maps := {}  # character id -> AnimationMap or null
var _joined := {}  # type name -> the list joined from the shared file and the hero files

## Windowless runs only: what the last load_all() of the game's content read, kept until the program ends. `Content` does not
## hold it from the start there, so a test file that makes a new registry for every test would read it all from disk each time.
static var _kept: Array[Resource] = []

var _noted_only := false  # load_when_asked() was used, and nothing has needed every file since


func _init(content_root: String = DEFAULT_ROOT) -> void:
	root = content_root


## Loads everything, using Godot's resource cache.
func load_all(cache_mode: ResourceLoader.CacheMode = ResourceLoader.CACHE_MODE_REUSE) -> void:
	_clear()
	for path in list_files(root):
		var res := ResourceLoader.load(path, "", cache_mode)
		if res == null:
			failed_paths.append(path)
			continue
		_all.append(res)
		var id := id_of(res)
		if id.is_empty():
			continue
		var type := type_name_of(res)
		if not _by_type.has(type):
			_by_type[type] = {}
		_by_type[type][id] = res
	if root == DEFAULT_ROOT and cache_mode == ResourceLoader.CACHE_MODE_REUSE and DisplayServer.get_name() == "headless":
		_kept = _all.duplicate()


func _clear() -> void:
	_by_type.clear()
	_all.clear()
	_maps.clear()
	_joined.clear()
	failed_paths.clear()
	_noted_only = false


## For windowless runs, which are short of memory (see content.gd). Reads only the type and id written in each file, which takes
## next to nothing, and leaves the loading (with every model and picture the file points to) to the first lookup.
func load_when_asked() -> void:
	_clear()
	var type_words := RegEx.create_from_string(' script_class="(\\w+)"| type="(\\w+)"')
	var id_line := RegEx.create_from_string('(?m)^id = &?"([^"]+)"')
	for path in list_files(root):
		var text := FileAccess.get_file_as_string(path)
		var types := type_words.search_all(text.get_slice("\n", 0))
		if types.is_empty():  # not a text file (an exported game has none): its type and id can't be read this way
			load_all()
			return
		var found := id_line.search(text, maxi(text.rfind("\n[resource]"), 0))
		if found == null:
			continue
		var type := StringName(types[-1].get_string(1) + types[-1].get_string(2))  # the script's name comes after the built-in one
		if not _by_type.has(type):
			_by_type[type] = {}
		_by_type[type][StringName(found.get_string(1))] = path
	_noted_only = true


## Loads the file noted for `id` in `ids` (one type's part of `_by_type`).
func _load_noted(ids: Dictionary, id: StringName) -> void:
	var path: String = ids[id]
	ids[id] = null  # first: a file that is being loaded may ask for itself
	var res := ResourceLoader.load(path)
	if res == null:
		failed_paths.append(path)
		ids.erase(id)
		return
	if id_of(res) != id:  # the file has an id line but its type has no `id` field (some camera moves), so load_all() lists no id either
		ids.erase(id)
		return
	ids[id] = res


## Loads everything again from disk, so edits made while the game runs show up.
## The returned resources are new objects: fetch them from the registry again
## afterwards. Only text files (content, scenes, resources, shaders) are read
## again. Models, textures and sounds stay as loaded: reading them all a second
## time took about 5 GB more memory.
func reload() -> void:
	var circles := SkinData.file_circles(skin_files())
	if not circles.is_empty():  # loading again would follow the circle for ever
		for problem in circles:
			push_error("reload stopped, the old content stays: %s" % problem)
		return
	var seen := {}
	for res in all_resources():
		_forget(res, seen)
	load_all()


## Takes `value`, and every text resource it points to, out of Godot's cache, so
## the next load reads the file. Objects already held keep their old values.
func _forget(value: Variant, seen: Dictionary) -> void:
	if value is Array:
		for item: Variant in value:
			_forget(item, seen)
	elif value is Dictionary:
		for key: Variant in value:
			_forget(key, seen)
			_forget(value[key], seen)
	elif value is Resource:
		var res := value as Resource
		var file := res.resource_path.get_slice("::", 0)
		if seen.has(res) or not (file.begins_with(root + "/") or file.get_extension() in RELOADED_EXTENSIONS):
			return
		seen[res] = true
		for property in res.get_property_list():
			if property.usage & PROPERTY_USAGE_STORAGE:
				_forget(res.get(property.name), seen)
		res.resource_path = ""


## The files in the content folder's `skins/`.
func skin_files() -> Array:
	return Array(list_files(root)).filter(func(path: String) -> bool: return path.get_base_dir().get_file() == "skins")


## The resource of `type` with `id`, or null.
func find(type: StringName, id: StringName) -> Resource:
	var ids: Dictionary = _by_type.get(type, {})
	if ids.get(id) is String:
		_load_noted(ids, id)
	return ids.get(id)


## Every indexed resource of `type`.
func all_of(type: StringName) -> Array[Resource]:
	var result: Array[Resource] = []
	_load_type(type)
	result.assign(_by_type.get(type, {}).values())
	return result


func ids_of(type: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	_load_type(type)  # a file that does not load has no id here
	result.assign(_by_type.get(type, {}).keys())
	return result


## After load_when_asked(): loads the files of `type` that nothing asked for yet.
func _load_type(type: StringName) -> void:
	if _noted_only:
		for id: StringName in _by_type.get(type, {}).keys():
			find(type, id)


## Every resource that loaded, including ones without an id (for the validator).
func all_resources() -> Array[Resource]:
	if _noted_only:
		var _held := _by_type.duplicate()  # keeps what is loaded alive, so load_all() finds the same objects again
		load_all()
	return _all.duplicate()


func character(id: StringName) -> CharacterData:
	return find(&"CharacterData", id) as CharacterData


func move(id: StringName) -> MoveData:
	return find(&"MoveData", id) as MoveData


func move_template(id: StringName) -> MoveTemplate:
	return find(&"MoveTemplate", id) as MoveTemplate


func weapon(id: StringName) -> WeaponData:
	return find(&"WeaponData", id) as WeaponData


## How far the model scene at `model_scene_path` is lowered so its soles touch the floor (BodyProfile.floor_offset,
## model scene metres); 0 for a model with no body profile.
func floor_offset(model_scene_path: String) -> float:
	for res in all_of(&"BodyProfile"):
		if (res as BodyProfile).model_scene == model_scene_path:
			return (res as BodyProfile).floor_offset
	return 0.0


func skin(id: StringName) -> SkinData:
	return find(&"SkinData", id) as SkinData


func enemy(id: StringName) -> EnemyData:
	return find(&"EnemyData", id) as EnemyData


func encounter(id: StringName) -> EncounterData:
	return find(&"EncounterData", id) as EncounterData


func balance(id: StringName = DEFAULT_BALANCE_ID) -> BalanceConfig:
	return find(&"BalanceConfig", id) as BalanceConfig


func sandbox(id: StringName = DEFAULT_SANDBOX_ID) -> SandboxConfig:
	return find(&"SandboxConfig", id) as SandboxConfig


func endless(id: StringName = DEFAULT_ENDLESS_ID) -> EndlessConfig:
	return find(&"EndlessConfig", id) as EndlessConfig


func run_config(id: StringName = &"run") -> RunConfig:
	return find(&"RunConfig", id) as RunConfig


func meta(id: StringName = &"meta") -> MetaConfig:
	return find(&"MetaConfig", id) as MetaConfig


func stage(id: StringName) -> StageData:
	return find(&"StageData", id) as StageData


func options(id: StringName = &"options") -> OptionsConfig:
	return find(&"OptionsConfig", id) as OptionsConfig


## The sounds, subtitles and faces are one shared file plus one file per hero; these give the whole list.
func subtitles(id: StringName = &"subtitles") -> SubtitleMap:
	return _list(&"SubtitleMap", id, &"subtitles", &"entries") as SubtitleMap


func voice_rules(id: StringName = &"voice_rules") -> VoiceRules:
	return find(&"VoiceRules", id) as VoiceRules


func audio(id: StringName = &"audio") -> AudioMap:
	return _list(&"AudioMap", id, &"audio", &"sounds") as AudioMap


func upgrades() -> Array[SquadUpgradeData]:
	var result: Array[SquadUpgradeData] = []
	for res in all_of(&"SquadUpgradeData"):
		result.append(res as SquadUpgradeData)
	return result


func presentation(id: StringName = DEFAULT_PRESENTATION_ID) -> BattlePresentationConfig:
	return find(&"BattlePresentationConfig", id) as BattlePresentationConfig


func hub_presentation(id: StringName = DEFAULT_HUB_PRESENTATION_ID) -> HubPresentationConfig:
	return find(&"HubPresentationConfig", id) as HubPresentationConfig


## The character's animation map: the player's overlay first, then the shipped file, else null.
## Held in a cache that load_all() clears, so F9 reload re-reads it.
func animation_map(character_id: StringName) -> AnimationMap:
	if not _maps.has(character_id):
		_maps[character_id] = AnimationMapStore.load_map(character_id)
	return _maps[character_id]


## The hand-written pair list (content/animation_map/interactions.tres), or null.
func animation_interactions(id: StringName = &"interactions") -> AnimationInteractions:
	return find(&"AnimationInteractions", id) as AnimationInteractions


func hit_tier_bands(id: StringName = &"hit_tiers") -> HitTierBands:
	return find(&"HitTierBands", id) as HitTierBands


## The hit marks (seconds) of `clip` for a character: its own file first, then `_stock`.
## Empty when the clip has none (the battle then keeps its own timing).
func clip_marks(character_id: StringName, clip: StringName) -> PackedFloat32Array:
	for key in [character_id, &"_stock"]:
		var file := find(&"ClipMarks", key) as ClipMarks
		if file != null and not file.marks_of(clip).is_empty():
			return file.marks_of(clip)
	return PackedFloat32Array()


## Seconds between hits without a mark of their own, from the same files as `clip_marks`.
func clip_marks_gap(character_id: StringName, clip: StringName) -> float:
	for key in [character_id, &"_stock"]:
		var file := find(&"ClipMarks", key) as ClipMarks
		if file != null and not file.marks_of(clip).is_empty():
			return file.extra_hit_gap
	return 0.0


## The default timelines per archetype (content/presentation/timelines/defaults.tres), or null.
func timeline_set(id: StringName = &"defaults") -> TimelineSet:
	return find(&"TimelineSet", id) as TimelineSet


## The move timeline for `move` played by a unit with `skin`: the skin's own for that move id,
## else (for an enemy, its delivery's; then) the default for the move's archetype or kind, else null (the old attack path then runs).
func timeline_for(skin: SkinData, move: MoveData, enemy := false, repeat := false) -> MoveTimeline:
	if move == null:
		return null
	if skin != null:
		var own := skin.timeline_for(move.id, repeat)
		if own != null:
			return own
	var defaults := timeline_set()
	if defaults == null:
		return null
	return defaults.for_enemy_move(move) if enemy else defaults.for_move(move)


func weapon_looks(id: StringName = &"weapon_looks") -> WeaponLookConfig:
	return find(&"WeaponLookConfig", id) as WeaponLookConfig


## `id` = the shared file's: all files of that type joined. Any other id: that one file.
func _list(type: StringName, id: StringName, shared_id: StringName, field: StringName) -> Resource:
	if id != shared_id:
		return find(type, id)
	if not _joined.has(type):
		_joined[type] = joined(all_of(type), shared_id, field)
	return _joined[type]


## Joins list files into one. The array `field` is the shared file's (id `shared_id`) followed by every other
## file's; every other value is the shared file's. One file alone is returned as it is, none gives null.
static func joined(parts: Array, shared_id: StringName, field: StringName) -> Resource:
	if parts.size() < 2:
		return parts[0] if parts.size() == 1 else null
	var shared: Resource = parts[0]
	for part: Resource in parts:
		if id_of(part) == shared_id:
			shared = part
	var rows: Array = (shared.get(field) as Array).duplicate()
	for part: Resource in parts:
		if part != shared:
			rows.append_array(part.get(field))
	var out: Resource = shared.duplicate()
	out.set(field, rows)
	return out


## joined() for code that reads the files itself: `shared_path` and every resource file in `hero_dir`.
static func joined_files(shared_path: String, hero_dir: String, field: StringName) -> Resource:
	var parts: Array = []
	for path: String in [shared_path] + Array(list_files(hero_dir)):
		var res := load(path) as Resource
		if res != null:
			parts.append(res)
	return joined(parts, id_of(parts[0]), field) if not parts.is_empty() else null


## The class_name of the resource's script, or the built-in class name.
static func type_name_of(res: Resource) -> StringName:
	var script := res.get_script() as Script
	if script != null and not script.get_global_name().is_empty():
		return script.get_global_name()
	return StringName(res.get_class())


## The resource's `id` field, or "" when it has none.
static func id_of(res: Resource) -> StringName:
	var value = res.get("id")
	return StringName(value) if value is StringName or value is String else &""


## Every resource file under `dir_path`, sorted, through ResourceLoader so it
## also works in exported builds.
static func list_files(dir_path: String) -> PackedStringArray:
	var out := PackedStringArray()
	_collect(dir_path, out)
	out.sort()
	return out


static func _collect(dir_path: String, out: PackedStringArray) -> void:
	for entry in ResourceLoader.list_directory(dir_path):
		if entry.ends_with("/"):
			_collect(dir_path.path_join(entry.trim_suffix("/")), out)
		elif entry.get_extension() in RESOURCE_EXTENSIONS:
			out.append(dir_path.path_join(entry))

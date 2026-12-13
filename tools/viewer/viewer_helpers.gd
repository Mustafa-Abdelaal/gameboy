extends RefCounted
## Small pure helpers for the character viewer (no nodes, easy to test).

## The bone names Godot's humanoid profile uses (a subset big enough to recognise the style).
const GODOT_HUMANOID_NAMES: PackedStringArray = [
	"Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
	"LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand",
	"RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftToes",
	"RightUpperLeg", "RightLowerLeg", "RightFoot", "RightToes",
]
const MIXAMO_PREFIX := "mixamorig"
## How many humanoid names must match before we call a skeleton "godot-humanoid".
const MIN_HUMANOID_MATCHES := 8
const FPS := 30.0


## Returns "mixamo", "godot-humanoid", "other" or "none" (no bones).
static func guess_bone_style(names: PackedStringArray) -> String:
	if names.is_empty():
		return "none"
	var mixamo := 0
	var humanoid := 0
	for n in names:
		if n.to_lower().begins_with(MIXAMO_PREFIX):
			mixamo += 1
		if GODOT_HUMANOID_NAMES.has(n):
			humanoid += 1
	if mixamo * 2 >= names.size():
		return "mixamo"
	if humanoid >= MIN_HUMANOID_MATCHES:
		return "godot-humanoid"
	return "other"


## "mixamorig:Hips" or "mixamorig_Hips" -> "Hips". Other names are returned unchanged.
static func strip_mixamo_prefix(bone_name: String) -> String:
	if bone_name.to_lower().begins_with(MIXAMO_PREFIX):
		var rest := bone_name.substr(MIXAMO_PREFIX.length())
		if rest.begins_with(":") or rest.begins_with("_"):
			rest = rest.substr(1)
		return rest
	return bone_name


static func frame_of(time: float) -> int:
	return int(round(time * FPS))


static func format_time(seconds: float) -> String:
	return "%.2f s" % seconds


## True when a skin's model scene belongs to character `character_id`
## (it sits in res://assets/characters/<id>/, which includes the skins/ subfolders).
static func skin_belongs(character_id: String, model_scene_path: String) -> bool:
	return model_scene_path.begins_with("res://assets/characters/%s/" % character_id)


## "gintoki_super" of character "gintoki" -> "super". An id without the prefix is returned unchanged.
static func skin_short_name(character_id: String, skin_id: String) -> String:
	var prefix := character_id + "_"
	return skin_id.substr(prefix.length()) if skin_id.begins_with(prefix) else skin_id


## Bones the base skeleton has and the skin lacks (empty = the base animations fit the skin).
static func missing_bones(base_bones: PackedStringArray, skin_bones: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for b in base_bones:
		if not skin_bones.has(b):
			out.append(b)
	return out


## The index of the entry (a dictionary with a "name" key) called `want`, or -1.
static func find_skin_index(entries: Array, want: String) -> int:
	for i in entries.size():
		if String(entries[i].get("name", "")) == want:
			return i
	return -1

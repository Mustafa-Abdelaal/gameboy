extends RefCounted
## Prop tracks for a character whose built-in weapons are props (pipeline/<id>/weapons.json, built
## by tools/anim/weapons.sh). Every clip of such a character keys every prop at time 0, so switching
## clips never leaves a sword floating. Characters without a weapons file are left alone.

const CHARACTER_DIR := "res://assets/characters/"
const CONFIG := "res://pipeline/%s/weapons.json"
const NODE_PREFIX := "WeaponAt_"


## The weapons file of the character that owns this path (model scene or library), or {}.
static func config_for(path: String) -> Dictionary:
	var parts := path.trim_prefix(CHARACTER_DIR).split("/")
	if not path.begins_with(CHARACTER_DIR) or parts.size() < 2 or not FileAccess.file_exists(CONFIG % parts[0]):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG % parts[0]))
	if not data is Dictionary:
		printerr("weapon_tracks: cannot parse ", CONFIG % parts[0])
		return {}
	return data


## An imported clip's sword states, from pipeline/<id>/clip_weapons.json: {clip name: "weapons" block}, or {}.
static func clip_spec(model_path: String, clip_name: String) -> Dictionary:
	var cid := model_path.trim_prefix(CHARACTER_DIR).get_slice("/", 0)
	var file := "res://pipeline/%s/clip_weapons.json" % cid
	if not model_path.begins_with(CHARACTER_DIR) or not FileAccess.file_exists(file):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not data is Dictionary:
		printerr("weapon_tracks: cannot parse ", file)
		return {}
	return (data as Dictionary).get(clip_name, {})


## Adds the prop tracks a clip does not have yet. spec is a recipe's "weapons" block:
## {weapon: [[time, place, slide metres (optional)], ...]}; a weapon not named stays at the default place.
## Places: the file's "places", or "none". Returns "" or what is wrong with spec.
static func add(anim: Animation, path: String, spec: Dictionary = {}, mirror: bool = false) -> String:
	var cfg := config_for(path)
	if cfg.is_empty():
		return "" if spec.is_empty() else "the recipe has 'weapons' but this character has no weapons.json"
	var places: Dictionary = cfg["places"]
	for w in spec:
		if not cfg["weapons"].has(w):
			return "unknown weapon '%s' (have: %s)" % [w, ", ".join(cfg["weapons"].keys())]
		var last := -1.0
		for k in spec[w]:
			if not (k is Array) or k.size() < 2 or not (places.has(k[1]) or k[1] == "none") \
					or float(k[0]) <= last or float(k[0]) > anim.length + 0.0001:
				return "weapon '%s': each key is [time, place, slide?], times rising within the clip, place one of %s or none" % [w, ", ".join(places.keys())]
			last = float(k[0])
	var skel := ""
	for i in anim.get_track_count():
		var p := anim.track_get_path(i)
		if p.get_subname_count() == 1 and anim.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			skel = String(p.get_concatenated_names())
			break
	if skel == "":
		return "no bone track to find the skeleton from"
	for w in cfg["weapons"]:
		var keys: Array = (spec.get(w, []) as Array).duplicate(true)
		if keys.is_empty() or float(keys[0][0]) > 0.0:
			keys.push_front([0.0, cfg["default"]])
		if mirror:
			for k in keys:
				k[1] = String(k[1]).replace("right_", "~").replace("left_", "right_").replace("~", "left_")
		for part in cfg["weapons"][w]["parts"]:
			for place in places:
				if part.get("stays_at", "") != "":
					continue
				var node := "%s/%s%s/%s/%s" % [skel, NODE_PREFIX, place, w, part["name"]]
				_add_visible(anim, NodePath(node + ":visible"), keys, place)
				if part.get("slides", false) and place == cfg["default"]:
					_add_slide(anim, NodePath(node), keys)
	return ""


static func _add_visible(anim: Animation, path: NodePath, keys: Array, place: String) -> void:
	if anim.find_track(path, Animation.TYPE_VALUE) >= 0:
		return
	var t := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(t, path)
	anim.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE)
	anim.track_set_interpolation_type(t, Animation.INTERPOLATION_NEAREST)
	for k in keys:
		anim.track_insert_key(t, float(k[0]), k[1] == place)


## The part slides back along its own length (its node's -Y).
static func _add_slide(anim: Animation, path: NodePath, keys: Array) -> void:
	if anim.find_track(path, Animation.TYPE_POSITION_3D) >= 0:
		return
	var t := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(t, path)
	anim.track_set_interpolation_loop_wrap(t, anim.loop_mode == Animation.LOOP_LINEAR)
	for k in keys:
		var slide := float(k[2]) if (k as Array).size() > 2 else 0.0
		anim.position_track_insert_key(t, float(k[0]), Vector3(0, -slide, 0))

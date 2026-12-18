extends RefCounted
## Which parts of a character do not count as body for the hands-in-body check: the names listed for
## it in content/clip_marks/fit_limits.tres (body_exempt) plus, when body_exempt_cloth is on, the
## root bones of its cloth chains (content/presentation/<id>_cloth.tres). Used by import_clip.gd
## (--fit-body), motion_meter.gd and p16_meter.gd, so the import and the meters see the same body.
## docs/pipeline/fit-body.md, "Loose cloth".

const FIT_LIMITS := "res://content/clip_marks/fit_limits.tres"
const PROFILES_DIR := "res://content/body_profiles/"
const CLOTH := "res://content/presentation/%s_cloth.tres"


## Name patterns for character cid (empty when nothing is exempt or the data cannot be read).
static func patterns(cid: String, lim: Resource = null) -> PackedStringArray:
	var out := PackedStringArray()
	if lim == null:
		lim = ResourceLoader.load(FIT_LIMITS, "", ResourceLoader.CACHE_MODE_IGNORE)
	if lim == null or cid == "":
		return out
	var table: Dictionary = lim.get("body_exempt")
	if table.has(StringName(cid)):
		out.append_array(table[StringName(cid)])
	if bool(lim.get("body_exempt_cloth")) and ResourceLoader.exists(CLOTH % cid):
		var cloth := ResourceLoader.load(CLOTH % cid)
		var chains = cloth.get("chains") if cloth != null else null
		if chains is Array:
			for c in chains:
				if c is Dictionary and c.has("root"):
					out.append(String(c["root"]))
	return out


## The character id whose body profile uses this model scene; else the file name without "_model".
static func id_for_model(model_path: String) -> String:
	var dir := DirAccess.open(PROFILES_DIR)
	if dir != null:
		for f in dir.get_files():
			if not f.ends_with(".tres"):
				continue
			var p := ResourceLoader.load(PROFILES_DIR + f)
			if p != null and str(p.get("model_scene")) == model_path and p.get("id") != null:
				return str(p.get("id"))
	return model_path.get_file().get_basename().trim_suffix("_model")

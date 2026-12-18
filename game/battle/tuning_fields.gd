class_name TuningFields
extends RefCounted
## What the rehearsal tuning panel (spec 07 job 5) does with resources, apart from any scene:
## find the numeric fields of a resource, write edited resources back to their .tres files, and
## remember edits (History) for undo and for the unsaved mark.

## A field name "colors:<name>" means that entry of a palette's `colors`.
const PALETTE_PREFIX := "colors:"


static func read(res: Resource, field: String) -> Variant:
	if field.begins_with(PALETTE_PREFIX):
		return (res as SceneFxPalette).colors[StringName(field.trim_prefix(PALETTE_PREFIX))]
	return res.get(field)


static func write(res: Resource, field: String, value: Variant) -> void:
	if field.begins_with(PALETTE_PREFIX):
		(res as SceneFxPalette).colors[StringName(field.trim_prefix(PALETTE_PREFIX))] = value
	else:
		res.set(field, value)


## The edits made in the panel, newest last, and the value each edited field has on disk.
## Edits of one field made before `end_step` count as one undo step (a whole slider drag).
class History extends RefCounted:
	var _steps: Array[Dictionary] = []  # root, res, field, old, new
	var _saved := {}  # [res, field] -> {root, value}
	var _open := false

	## Call after `res.field` changed from `old` to `new`. `root` is the file the edit belongs to.
	func record(root: Resource, res: Resource, field: String, old: Variant, new: Variant) -> void:
		if _same(old, new):
			return
		var key := [res, field]
		if not _saved.has(key):
			_saved[key] = {"root": root, "value": old}
		if _open and _steps.back()["res"] == res and _steps.back()["field"] == field:
			_steps.back()["new"] = new
		else:
			end_step()
			_steps.append({"root": root, "res": res, "field": field, "old": old, "new": new})
			_open = true

	## Closes the step being built. A step that ended where it began is forgotten.
	func end_step() -> void:
		if _open and _same(_steps.back()["old"], _steps.back()["new"]):
			_steps.pop_back()
		_open = false

	func can_undo() -> bool:
		return not _steps.is_empty()

	## Puts the newest step's old value back and returns the step ({} when there is none).
	func undo() -> Dictionary:
		end_step()
		if _steps.is_empty():
			return {}
		var step: Dictionary = _steps.pop_back()
		TuningFields.write(step["res"], step["field"], step["old"])
		return step

	## Root resource -> true for every file whose values differ from what is on disk.
	func dirty_roots() -> Dictionary:
		var out := {}
		for key: Array in _saved:
			if not _same(TuningFields.read(key[0], key[1]), _saved[key]["value"]):
				out[_saved[key]["root"]] = true
		return out

	## The current values are now the ones on disk. Undo still works afterwards.
	func mark_saved() -> void:
		end_step()
		for key: Array in _saved:
			_saved[key]["value"] = TuningFields.read(key[0], key[1])

	func clear() -> void:
		_steps.clear()
		_saved.clear()
		_open = false

	static func _same(a: Variant, b: Variant) -> bool:
		if a is float and b is float:
			return is_equal_approx(a, b)
		return a == b


## The numbers of `res` a slider can edit: its exported int and float fields (enums and names are
## left out), in declaration order. Each entry: name, is_int, min, max, step. `ranges` may be null.
static func numeric_fields(res: Resource, ranges: TuningRanges = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for prop in res.get_property_list():
		if not (prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) or not (prop["usage"] & PROPERTY_USAGE_EDITOR):
			continue
		var type: int = prop["type"]
		if type != TYPE_INT and type != TYPE_FLOAT:
			continue
		if prop["hint"] == PROPERTY_HINT_ENUM:
			continue
		var field: String = prop["name"]
		if ranges != null and ranges.hidden.has(field):
			continue
		var is_int := type == TYPE_INT
		var r := Vector3(0.0, 1.0, 0.01)  # tune-ok
		if prop["hint"] == PROPERTY_HINT_RANGE:
			var parts := String(prop["hint_string"]).split(",")
			if parts.size() >= 2:  # tune-ok
				r = Vector3(float(parts[0]), float(parts[1]), float(parts[2]) if parts.size() > 2 else (1.0 if is_int else 0.01))  # tune-ok
		elif ranges != null:
			r = ranges.range_for(field, is_int)
		var value := float(res.get(field))
		out.append({"name": field, "is_int": is_int, "min": minf(r.x, value), "max": maxf(r.y, value), "step": r.z})
	return out


## Writes `res` to `path` as a text resource. Returns "" on success, else a sentence.
static func save_to(res: Resource, path: String) -> String:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := ResourceSaver.save(res, path)
	if err != OK:
		return "could not write %s (error %d)" % [path, err]
	return ""


## Reads `res`'s file again from disk and copies every field into `res` itself, so whoever holds
## this object sees the saved values. (Loading with CACHE_MODE_REPLACE would update the cached
## object, which is a different one after a content hot reload.) Returns false if it won't load.
static func reload_into(res: Resource) -> bool:
	var fresh := ResourceLoader.load(res.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if fresh == null:
		return false
	for prop in res.get_property_list():
		if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			res.set(prop["name"], fresh.get(prop["name"]))
	return true


## Writes each resource to its own file under content/, only in developer mode, and only if a
## copy of it passes the content validator first (a failing one is skipped, with its problems in
## the result). Then loads every
## written file fresh from disk and runs the content validator on it. Returns the error lines
## (empty = all fine). `written` collects the paths that were written.
static func save_all(resources: Array, dev_mode: bool, written: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var errors := PackedStringArray()
	if not dev_mode:
		errors.append("saving needs developer mode")
		return errors
	# Check first: a copy of each resource goes through the validator, and a file that fails is not written.
	var fresh: Array = []
	var valid: Array = []
	for res in resources:
		var path: String = res.resource_path
		if path.is_empty() or "::" in path:
			errors.append("a resource has no file of its own")
			continue
		var problems := ContentValidator.validate([res.duplicate(true)])
		if not problems.is_empty():
			for problem in problems:
				errors.append("%s not written: %s" % [path, problem])
			continue
		valid.append(res)
	for res in valid:
		var path: String = res.resource_path
		var problem := save_to(res, path)
		if not problem.is_empty():
			errors.append(problem)
			continue
		written.append(path)
		var again := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if again == null:
			errors.append("%s does not load again after saving" % path)
		else:
			fresh.append(again)
	for problem in ContentValidator.validate(fresh):
		errors.append(problem)
	return errors

class_name BodyTypes
extends Resource
## The list of body types (docs/pipeline/body-profiles.md). File: content/body_profiles/body_types.tres
## (id `body_types`). A body gets the first type in `rules` whose ranges it falls in, so put the narrow
## types first and keep the last one open (every range 0 to 0) as the catch-all.

@export var id: StringName
@export var rules: Array[BodyTypeRule] = []


## The id of the first rule the profile matches, or &"" when none does.
func classify(p: BodyProfile) -> StringName:
	for r in rules:
		if r != null and r.matches(p):
			return r.id
	return &""


func has_type(type_id: StringName) -> bool:
	for r in rules:
		if r != null and r.id == type_id:
			return true
	return false


## Every check of the body data together (tools/validate_content.gd calls it): the type list, each
## profile (lengths above 0, its body_type still what the thresholds give), and the clip marks.
static func check_all(types_list: Array[Resource], profiles: Array[Resource], suits_list: Array[Resource]) -> Array[String]:
	var out: Array[String] = []
	if types_list.is_empty() and (not profiles.is_empty() or not suits_list.is_empty()):
		out.append("body profiles exist but content/body_profiles/body_types.tres is missing")
	var types: BodyTypes = types_list[0] as BodyTypes if not types_list.is_empty() else null
	for t in types_list:
		out.append_array((t as BodyTypes).validate())
	var ids: Array[StringName] = []
	for res in profiles:
		var p := res as BodyProfile
		ids.append(p.id)
		out.append_array(p.validate())
		if types != null and p.body_type != &"":
			var want := types.classify(p)
			if want != p.body_type:
				out.append("body profile %s: body_type is %s but body_types.tres now gives %s; run tools/anim/measure_bodies.sh %s" % [p.id, p.body_type, want, p.id])
	for res in suits_list:
		out.append_array((res as ClipSuits).validate(types, ids))
	return out


func validate() -> Array[String]:
	var out: Array[String] = []
	if rules.is_empty():
		out.append("body types %s: no rules" % id)
	var seen := {}
	for r in rules:
		if r == null:
			out.append("body types %s: an empty rule slot" % id)
			continue
		out.append_array(r.validate())
		if seen.has(r.id):
			out.append("body types %s: the type %s appears twice" % [id, r.id])
		seen[r.id] = true
	return out

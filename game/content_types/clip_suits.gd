class_name ClipSuits
extends Resource
## Which body types each clip suits (docs/pipeline/body-profiles.md). File:
## content/body_profiles/clip_suits.tres (id `clip_suits`). Pipeline data for the shared move library,
## never rules. A clip not listed suits the body type of the character it was made on (its
## content/body_profiles/<character>.tres), so only clips that suit more, or other, types are listed.

@export var id: StringName
## "<character the clip was made on>/<clip name>" -> the body type ids it suits, e.g.
## "welt/Ani_Skill01" -> ["standard", "broad"].
@export var marks: Dictionary[String, PackedStringArray] = {}


## The body types the clip suits: its mark, or else [the source character's own type].
## source_profile is the BodyProfile of the character in the key (null when it has none).
func suits(key: String, source_profile: BodyProfile) -> PackedStringArray:
	if marks.has(key):
		return marks[key]
	if source_profile != null and source_profile.body_type != &"":
		return PackedStringArray([String(source_profile.body_type)])
	return PackedStringArray()


## Checks the marks against the body types and the profiles that exist.
## profile_ids: the ids of every BodyProfile; types: the BodyTypes list.
func validate(types: BodyTypes, profile_ids: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for key in marks:
		var parts := key.split("/")
		if key.count("/") != 1 or parts[0] == "" or parts[1] == "":
			out.append("clip suits %s: the key \"%s\" must be <character>/<clip>" % [id, key])
			continue
		if not profile_ids.has(StringName(parts[0])):
			out.append("clip suits %s: %s has no body profile (content/body_profiles/%s.tres)" % [id, parts[0], parts[0]])
		var list: PackedStringArray = marks[key]
		if list.is_empty():
			out.append("clip suits %s: %s lists no body type" % [id, key])
		for t in list:
			if types == null or not types.has_type(StringName(t)):
				out.append("clip suits %s: %s names the body type \"%s\", which body_types.tres does not have" % [id, key, t])
	return out

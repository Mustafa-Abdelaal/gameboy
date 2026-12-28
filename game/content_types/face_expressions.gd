class_name FaceExpressions
extends Resource
## The faces of every character that has moving expressions. A hero's face is content/presentation/faces/<hero>.tres;
## content/presentation/face_expressions.tres holds faces of no hero. Paces and eye looks several faces use are
## files in content/presentation/face_parts/. load_all() joins the lists.
## FacePlayer (game/battle/face_player.gd) plays them. Look only: nothing here touches gameplay.

## The battle moments a face reacts to. The combatant view tells FacePlayer these names:
## idle (back to rest), attack, ultimate, hit, hit_heavy (a face without one uses hit), defeat, victory.
const MOMENTS: Array[StringName] = [&"idle", &"attack", &"ultimate", &"hit", &"hit_heavy", &"defeat", &"victory"]

const SHARED_PATH := "res://content/presentation/face_expressions.tres"
## One file per hero, named after the hero's id.
const HERO_DIR := "res://content/presentation/faces"

@export var id: StringName
@export var sets: Array[FaceSet] = []


## The shared file and every hero file as one list.
static func load_all() -> FaceExpressions:
	return ContentRegistry.joined_files(SHARED_PATH, HERO_DIR, &"sets") as FaceExpressions


## The face for a skin, or null when that skin has none.
func set_for(skin_id: StringName) -> FaceSet:
	for s in sets:
		if s != null and s.skin_id == skin_id:
			return s
	return null


## The face for the first of `skin_ids` that has one (SkinData.lineage_ids(): a skin without its own face wears its base's).
func set_for_any(skin_ids: Array[StringName]) -> FaceSet:
	for skin_id in skin_ids:
		var out := set_for(skin_id)
		if out != null:
			return out
	return null


func validate() -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	for s in sets:
		if s == null:
			out.append("face expressions %s: an entry is empty" % id)
			continue
		if seen.has(s.skin_id):
			out.append("face expressions %s: two faces for skin '%s'" % [id, s.skin_id])
		seen[s.skin_id] = true
		out.append_array(s.validate())
	return out

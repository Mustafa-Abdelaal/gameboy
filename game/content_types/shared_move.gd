class_name SharedMove
extends Resource
## One move of the shared move library (content/shared_moves/catalog.tres, docs/pipeline/shared-moves.md): a clip
## stored once, with the body type and weapon it was made for. Any character can be given it; the importer
## fits it to the new body (`import_clip --fit-body`). Pipeline data, never rules.

## Short unique id, used in sets and on the command line, e.g. `saber_heavy`.
@export var id: StringName
## The name people see in the workshop, e.g. "Saber: heavy sword swing".
@export var display_name: String
## The skin moment slot this move fills (one of SharedMoveCatalog.moments).
@export var moment: StringName
## The weapon it is made for (one of SharedMoveCatalog.weapons); `none` suits any hands.
@export var weapon: StringName
## Where the clip comes from: "<character id>/<clip name>" for a clip in that character's `imported` library
## (e.g. "welt/Ani_Skill01"), or "stock/<clip id>" for a clip of content/animation_catalog/stock_clips.json.
@export var source: String
## The body type of the character the clip was made on (content/body_profiles/<id>.tres `body_type`).
## For a stock clip, the body type the stock rig is closest to.
@export var source_body: StringName
## The body types the move is known to suit, the source's own included. The importer fits any body; this says
## where it was looked at and found fine.
@export var body_types: PackedStringArray = PackedStringArray()
## A looping clip (idle, stagger loop, victory).
@export var loop: bool = false
## Import without the hips' forward and sideways travel (the character stays on its spot; height and sway stay).
@export var no_root_motion: bool = false
## Import with the hips never moving sideways (clips that walk away and come back).
@export var in_place: bool = false
## One short sentence for people: what the move looks like.
@export var note: String = ""


## "welt" out of "welt/Ani_Skill01"; "stock" out of "stock/Stock_Idle".
func source_character() -> String:
	return source.get_slice("/", 0)


## "Ani_Skill01" out of "welt/Ani_Skill01".
func source_clip() -> String:
	return source.get_slice("/", 1) if source.contains("/") else ""


func is_stock() -> bool:
	return source_character() == "stock"


## The name the clip gets on the character that receives it (the library does not allow "/" in a name, so the
## `shared/` prefix of the plan is written `Shared_`).
func clip_name() -> String:
	return "Shared_" + String(id)


func suits_body(body_type: StringName) -> bool:
	return body_types.has(String(body_type))

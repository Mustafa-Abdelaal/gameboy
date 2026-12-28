class_name AttributeIcons
extends Resource
## Names, colours and pictures of the elements, classes and combat types, shared by the menus and
## the battle display. Values: content/ui/attribute_icons.tres. Drawn by AttributeBadge.

const PATH := "res://content/ui/attribute_icons.tres"
static var _cached: AttributeIcons

@export var entries: Array[AttributeIcon] = []
@export var font: Font
## The dark disc behind a picture, so it reads over a portrait.
@export var back_colour: Color
## The picture's side as a share of the badge's side.
@export var picture_share: float = 0.0
## The fallback letter's height as a share of the badge's side.
@export var letter_share: float = 0.0


## After a content reload: the next call reads the new file (Content.reload).
static func forget() -> void:
	_cached = null


static func get_icons() -> AttributeIcons:
	if _cached == null:
		_cached = load(PATH) as AttributeIcons
	return _cached


func entry(id: StringName) -> AttributeIcon:
	for found in entries:
		if found != null and found.id == id:
			return found
	return null


func name_of(id: StringName) -> String:
	var found := entry(id)
	return found.display_name if found != null else String(id).capitalize()


func colour_of(id: StringName) -> Color:
	var found := entry(id)
	return found.colour if found != null else Color.WHITE


## Problems: an element, class or combat type without an entry, a name or colour missing.
## A missing picture is allowed: the letter is drawn instead.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for id: StringName in Attributes.ELEMENTS + Attributes.CLASSES + Attributes.COMBAT_TYPES:
		var found := entry(id)
		if found == null:
			problems.append("attribute icons: no entry for '%s'" % id)
		elif found.display_name.strip_edges().is_empty() or found.colour.a <= 0.0:
			problems.append("attribute icons: '%s' needs a name and a visible colour" % id)
	if font == null:
		problems.append("attribute icons: font is missing")
	if picture_share <= 0.0 or picture_share > 1.0 or letter_share <= 0.0 or letter_share > 1.0:
		problems.append("attribute icons: picture_share and letter_share must be above 0 and at most 1")
	return problems

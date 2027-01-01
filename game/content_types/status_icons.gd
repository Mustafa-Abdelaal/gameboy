class_name StatusIcons
extends Resource
## The drawn picture of each kind of status, shown on hero cards, enemy plates and the target plate
## (StatusChips). Values: content/ui/status_icons.tres.

const PATH := "res://content/ui/status_icons.tres"
## The kinds a picture is needed for. A stat change uses the picture of its stat.
const KINDS: Array[StringName] = [&"shield", &"heal_over_time", &"attack", &"defense", &"speed",
		&"damage_dealt", &"damage_taken", &"damage_over_time", &"taunt", &"stun"]
static var _cached: StatusIcons

## Kind (see KINDS) to a white picture.
@export var pictures: Dictionary = {}
## Font of the turns left, the stacks and the "+2".
@export var font: Font
## The picture's side as a share of the icon's side.
@export var picture_share: float = 0.0
## Where the picture's middle sits, as a share of the icon (up and left of the middle keeps it clear of the numbers).
@export var picture_at: Vector2
## Height of a number's digits as a share of its font size (to sit it on the icon's bottom edge).
@export var digit_height_share: float = 0.0
## The dark outline round the little numbers, in pixels.
@export var number_outline: int = 0
## The up or down arrow of a stat change: its height as a share of the icon's side, and its colour.
@export var arrow_share: float = 0.0
@export var arrow_colour: Color


## After a content reload: the next call reads the new file (Content.reload).
static func forget() -> void:
	_cached = null


static func get_icons() -> StatusIcons:
	if _cached == null:
		_cached = load(PATH) as StatusIcons
	return _cached


static func kind_of(effect: StatusEffect) -> StringName:
	if effect is StatChangeEffect:  # in the order of StatChangeEffect.Stat
		return [&"attack", &"defense", &"speed", &"damage_dealt", &"damage_taken"][(effect as StatChangeEffect).stat]
	if effect is ShieldEffect:
		return &"shield"
	if effect is HealOverTimeEffect:
		return &"heal_over_time"
	if effect is DamageOverTimeEffect:
		return &"damage_over_time"
	if effect is TauntEffect:
		return &"taunt"
	if effect is StunEffect:
		return &"stun"
	return &""


func picture_of(effect: StatusEffect) -> Texture2D:
	return pictures.get(kind_of(effect)) as Texture2D


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for kind in KINDS:
		if pictures.get(kind) as Texture2D == null:
			problems.append("status icons: no picture for '%s'" % kind)
	if font == null:
		problems.append("status icons: font is missing")
	if picture_share <= 0.0 or picture_share > 1.0 or arrow_share <= 0.0 or arrow_share > 1.0 or number_outline < 0 or digit_height_share <= 0.0:
		problems.append("status icons: picture_share and arrow_share must be above 0 and at most 1, number_outline not below 0")
	return problems

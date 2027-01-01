class_name CollectionConfig
extends Resource
## The Collection's shelf and hero page (game/gallery/). Values: content/ui/collection.tres.
## Sizes are on the 1920x1080 design, times in seconds.

@export_group("Words")
@export var name_font_size: int = 0
@export var word_font_size: int = 0  ## the four parts on the left
@export var text_font_size: int = 0
@export var small_font_size: int = 0

@export_group("Layout")
@export var side_margin: float = 0.0
@export var column_width: float = 0.0
@export var column_top: float = 0.0
@export var column_bottom: float = 0.0
@export var move_text_width: float = 0.0
@export var shelf_name_top: float = 0.0
@export var list_width: float = 0.0
@export var list_top: float = 0.0
@export var row_height: float = 0.0
@export var row_gap: int = 0
@export var icon_side: float = 0.0
@export var line_width: float = 0.0
@export var line_color: Color

@export_group("Portraits")
@export var portrait_side: float = 0.0
@export var portrait_gap: int = 0
@export var portrait_top: float = 0.0
@export var portrait_clear: float = 0.0  ## kept free at each end of the portrait row (the Back button stands at the left)
@export var portrait_ring: float = 0.0
@export var portrait_points: int = 0  ## corners the round shape is drawn with

@export_group("Costs")
@export var cost_side: float = 0.0
@export var energy_color: Color

@export_group("Times")
@export var camera_time: float = 0.0
@export var grid_leave_time: float = 0.0
@export var list_delay: float = 0.0
@export var column_delay: float = 0.0
@export var fade_time: float = 0.0
@export var slide: float = 0.0
@export var hero_out_time: float = 0.0
@export var hero_in_delay: float = 0.0
@export var part_out_time: float = 0.0
@export var part_in_end: float = 0.0
@export var move_play_delay: float = 0.0  ## a move highlighted this long plays its clip

@export_group("Views")
@export var looks_turn_degrees: float = 0.0
@export var turn_time: float = 0.0
@export var hand_settle_time: float = 0.0  ## after a new figure: the pose is there, the hand can be found
@export var hand_fallback: Vector3  ## from the hero's place, for a model with no known hand bone
@export var click_slack: float = 0.0  ## pixels the pointer may move and still count as a click on the hero

const PATH := "res://content/ui/collection.tres"
static var _cached: CollectionConfig


## After a content reload: the next call reads the new file.
static func forget() -> void:
	_cached = null


static func get_config() -> CollectionConfig:
	if _cached == null:
		_cached = load(PATH) as CollectionConfig
	return _cached


func validate() -> Array[String]:
	var out: Array[String] = []
	for property in get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and property["type"] in [TYPE_INT, TYPE_FLOAT] \
				and float(get(property["name"])) <= 0.0:
			out.append("collection: %s must be above 0" % property["name"])
	if part_in_end <= part_out_time:
		out.append("collection: part_in_end must be after part_out_time")
	return out

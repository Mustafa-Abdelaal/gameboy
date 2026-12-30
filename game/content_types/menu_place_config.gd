class_name MenuPlaceConfig
extends Resource
## The one 3D place behind the main menu, team select and the Collection (game/ui/menu_place.gd).
## Values: content/ui/menu_place.tres. Metres are left-right, up, depth.

@export_group("Stage")
@export var places: PackedVector3Array  ## where heroes can stand
@export var hero_place: int  ## the place the three menus show their one hero on
## Camera spots by name, each seen from the place of the hero it looks at: left-right, height, distance, degrees up.
@export var spots: Dictionary[StringName, Vector4]
@export var fov: float
@export var go_time: float
@export var back_time: float  ## the camera on the way back
@export var arrive_gap: float  ## seconds between the squad's heroes arriving
@export var leave_time: float  ## seconds a hero takes to leave
@export var drift_metres: float  ## the camera never stands quite still
@export var drift_time: float  ## seconds for one left and right

@export_group("Sky and floor")
@export var stars: float
@export var clouds: float
@export var cloud_color: Color
@export var cloud_light_share: float  ## of the tint
@export var cloud_speed: float
@export var cloud_size: float
@export var middle_share: float  ## the sky's middle: this far from the top colour to the horizon
@export var horizon_share: float  ## of the tint
@export var floor_color: Color
@export var floor_grain: float
@export var pool_share: float  ## of the tint
@export var pool_metres: float  ## from the middle of the light on the floor to its edge
@export var pool_behind: float  ## metres behind the hero
@export var sky_metres: float
@export var tint_time: float

@export_group("Light")
@export var ambient_color: Color
@export var ambient_energy: float
@export var key_rotation: Vector3
@export var key_energy: float
@export var rim_rotation: Vector3  ## the light from behind, in the tint's colour
@export var rim_energy: float
@export var shadow_size: Vector2
@export var shadow_strength: float

@export_group("Arrival")
@export var figure_color: Color  ## the light a new hero arrives in
@export var figure_up_time: float  ## the old hero turns to light
@export var figure_fade_time: float  ## the new one gets their colours

const PATH := "res://content/ui/menu_place.tres"
static var _cached: MenuPlaceConfig


## After a content reload: the next call reads the new file.
static func forget() -> void:
	_cached = null


static func get_config() -> MenuPlaceConfig:
	if _cached == null:
		_cached = load(PATH) as MenuPlaceConfig
	return _cached

@export_group("Calm stars and soft horizon")
@export var star_size: float  ## next to a move's sky: below 1 smaller
@export var star_share: float  ## below 1 fewer
@export var star_vary: float  ## 0 to 1: how much their brightness differs
@export var mist: float  ## 0 to 1: the horizon's colour over the lower sky
@export var mist_height: float  ## how high it reaches (0 horizon, 1 straight up)
@export var floor_tint_share: float  ## how much of the tint the floor takes
@export var floor_fade_from: float  ## shares of sky_metres: from here the floor turns into the horizon
@export var floor_fade_to: float
@export var word_metres: float  ## how far from the camera the big faint word stands: behind every hero

@export_group("Empty place")
@export var ring_metres: float  ## how wide the circle on an empty place is
@export var ring_line_metres: float
@export var ring_color: Color

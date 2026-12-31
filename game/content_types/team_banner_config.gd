class_name TeamBannerConfig
extends Resource
## How the team banner between the start press and the battle looks (TeamBanner), and where the face is in each
## hero's big picture. The values live in content/ui/team_banner.tres. Sizes are in design pixels (1920x1080),
## times in seconds.

@export_group("Times")
@export var land_time: float  ## how long one strip takes to land
@export var land_step: float  ## the wait between one strip and the next
@export var land_curve: float  ## below 1 starts fast and settles
@export var flash_time: float  ## the light on a strip that has just landed
@export var hold_time: float  ## how long the banner stays when nothing is pressed
@export var read_ahead_wait: float  ## team select stands this long before the battle is read from disk behind it
@export var wait_limit: float  ## the banner never waits longer than this for a file: the battle starts anyway

@export_group("Strips")
@export var land_slide: float  ## how far along its own slant a strip comes in
@export var gap: float
@export var small_share: float  ## the width of a back row or support strip, as a share of a front one
@export var back_color: Color
@export var tint: float  ## how much of the element's color is in the strip
@export var edge_width: float
@export var shade_height: float  ## the dark foot of a strip, under the name
@export var drift: float  ## pixels a second the pictures keep moving

@export_group("Pictures and names")
@export var face_size: float
@export var face_middle: float  ## from the top of the screen
@export var icon_height: float  ## the part of the strip a small square portrait fills (a hero without a big picture)
@export var icon_middle: float  ## its middle, from the top of the screen
@export var icon_fade: float  ## how much of its foot fades out
@export var name_size: int
@export var name_bottom: float  ## from the foot of the screen
@export var name_side: float  ## space beside the name
@export var name_font: Font
@export var faces: Dictionary[StringName, Rect2]  ## hero -> the face's box, as shares of the big picture
@export var still_path: String  ## the banner's own picture (%s = hero id), for a hero without a big one

const PATH := "res://content/ui/team_banner.tres"
static var _cached: TeamBannerConfig


## After a content reload: the next call reads the new file (Content.reload).
static func forget() -> void:
	_cached = null


static func get_config() -> TeamBannerConfig:
	if _cached == null:
		_cached = load(PATH) as TeamBannerConfig
	return _cached

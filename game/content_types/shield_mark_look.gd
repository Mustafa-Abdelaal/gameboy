class_name ShieldMarkLook
extends Resource
## The thin mark a shield can show on its holder instead of the shared bubble (ShieldEffect.mark): one hexagon line
## with a small shield crest in it, floating at the chest and always facing the camera. Look only. The files:
## content/presentation/shield_marks/.

@export var color: Color
## How wide the hexagon is, in metres, and how thick its lines are, as a share of that width.
@export var width: float
@export var line: float
## How strong the lines are drawn (1 = fully), and how strong the crest inside is next to the hexagon.
@export_range(0.0, 1.0) var strength: float  # tune-ok
@export_range(0.0, 1.0) var crest_share: float  # tune-ok
## The soft shine round the lines (0 = none).
@export var shine: float
## Where it floats: metres above the chest and metres from the chest toward the camera, so the body does not swallow it.
@export var lift: float
@export var toward_camera: float
@export_group("In time")
## It appears this much larger and closes in over this many seconds.
@export var pop_scale: float
@export var pop_time: float
## While it lasts its strength breathes by this share, once per so many seconds.
@export_range(0.0, 1.0) var breath: float  # tune-ok
@export var breath_time: float
## The shield soaks a hit: how much brighter it flares, how much it grows, and the seconds back to rest.
@export var flash: float
@export var flash_scale: float
@export var flash_time: float


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for field in ["width", "line", "strength", "pop_scale", "pop_time", "breath_time", "flash", "flash_scale", "flash_time"]:
		if get(field) <= 0.0:
			problems.append("shield mark: %s must be above 0" % field)
	for field in ["shine", "toward_camera"]:
		if get(field) < 0.0:
			problems.append("shield mark: %s must not be negative" % field)
	return problems

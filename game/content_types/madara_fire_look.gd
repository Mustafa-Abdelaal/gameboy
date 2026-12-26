class_name MadaraFireLook
extends Resource
## The numbers of Madara's wall of fire (game/battle/madara_fire_tsunami.gd): sizes in metres, times in seconds
## from the moment the fire leaves his mouth. Presentation only.

@export var id: StringName
@export_group("Size")
## Used when no enemy is found ahead: metres from the mouth to the enemy line.
@export var reach_metres: float = 11.0
@export var wall_width: float = 30.0
@export var wall_height: float = 11.0
## Where the wall opens (metres ahead of the mouth) and how far past the enemy line it rolls.
@export var wall_start_ahead: float = 3.0
@export var wall_end_beyond: float = 1.0
## How far the middle of the wall runs ahead of its edges, and how far its crest hangs over.
@export var wall_bow: float = 4.0
@export var wall_lean: float = 2.2
## One drawn flame picture covers this many metres.
@export var lick_metres: float = 9.0
@export_group("Timing")
@export var jet_seconds: float = 0.22
@export var open_start: float = 0.16
@export var open_seconds: float = 0.55
@export var break_start: float = 1.7
@export var break_seconds: float = 0.65
@export var burn_start: float = 1.75
@export var burn_seconds: float = 1.45
## Everything is gone after this.
@export var total_seconds: float = 3.3
## How fast the flames climb, in flame pictures a second.
@export var climb_speed: float = 0.75
@export_group("Colours")
@export var colour_core: Color = Color(1.0, 0.97, 0.72)
@export var colour_yellow: Color = Color(1.0, 0.8, 0.2)
@export var colour_orange: Color = Color(1.0, 0.5, 0.04)
@export var colour_deep: Color = Color(0.93, 0.28, 0.01)
@export var colour_edge: Color = Color(0.5, 0.07, 0.02)
@export var colour_smoke: Color = Color(0.78, 0.66, 0.6)
@export var colour_smoke_shade: Color = Color(0.45, 0.32, 0.3)
## Brightness of the hottest two colours (above 1 blooms).
@export var glow_gain: float = 1.25
@export_group("Around the wall")
@export var smoke_count: int = 22
@export var patch_count: int = 18
@export var ember_count: int = 220
## How dark the fire leaves the one who breathes it (0 = as lit).
@export_range(0.0, 1.0) var silhouette: float = 0.82
@export var light_energy: float = 5.0


func validate() -> Array[String]:
	var out: Array[String] = []
	if wall_width <= 0.0 or wall_height <= 0.0 or lick_metres <= 0.0 or reach_metres <= 0.0:
		out.append("madara fire %s: sizes must be above 0" % id)
	if jet_seconds <= 0.0 or open_seconds <= 0.0 or break_seconds <= 0.0 or burn_seconds <= 0.0:
		out.append("madara fire %s: phase lengths must be above 0" % id)
	if open_start > break_start or break_start + break_seconds > total_seconds or burn_start + burn_seconds > total_seconds:
		out.append("madara fire %s: the wall must open before it breaks, and everything must end by total_seconds" % id)
	if smoke_count < 0 or patch_count < 0 or ember_count < 1:
		out.append("madara fire %s: counts must not be negative, ember_count above 0" % id)
	return out

class_name MadaraFireLook
extends Resource
## The numbers of Madara's wall of fire (game/battle/madara_fire_tsunami.gd): sizes in metres, times in seconds
## from the moment the fire leaves his mouth. Presentation only.

@export var id: StringName
@export_group("Size")
## Used when no enemy is found ahead: metres from the mouth to the enemy line.
@export var reach_metres: float = 11.0  # tune-ok
@export var wall_width: float = 30.0  # tune-ok
@export var wall_height: float = 11.0  # tune-ok
## Where the wall opens (metres ahead of the mouth) and how far past the enemy line it rolls.
@export var wall_start_ahead: float = 3.0  # tune-ok
@export var wall_end_beyond: float = 1.0
## How far the middle of the wall runs ahead of its edges, and how far its crest hangs over.
@export var wall_bow: float = 4.0  # tune-ok
@export var wall_lean: float = 2.2  # tune-ok
## One drawn flame picture covers this many metres.
@export var lick_metres: float = 12.0  # tune-ok
@export_group("Timing")
@export var jet_seconds: float = 0.12  # tune-ok
@export var open_start: float = 0.25  # tune-ok
@export var open_seconds: float = 0.55  # tune-ok
@export var break_start: float = 1.7  # tune-ok
@export var break_seconds: float = 0.65  # tune-ok
@export var burn_start: float = 1.75  # tune-ok
@export var burn_seconds: float = 1.45  # tune-ok
## Everything is gone after this.
@export var total_seconds: float = 3.3  # tune-ok
## How fast the flames climb, in flame pictures a second.
@export var climb_speed: float = 0.6  # tune-ok
@export_group("Colours")
## The pale inside of a lobe, the golden lobe, the strong orange base and the few darker gaps.
@export var colour_core: Color = Color(1.0, 0.9, 0.5)  # tune-ok
@export var colour_yellow: Color = Color(1.0, 0.72, 0.13)  # tune-ok
@export var colour_orange: Color = Color(1.0, 0.45, 0.02)  # tune-ok
@export var colour_deep: Color = Color(0.91, 0.29, 0.01)  # tune-ok
@export var colour_smoke: Color = Color(0.86, 0.79, 0.74)  # tune-ok
@export var colour_smoke_shade: Color = Color(0.62, 0.5, 0.48)  # tune-ok
## Brightness of the pale colour (above 1 blooms).
@export var glow_gain: float = 1.05  # tune-ok
@export_group("Around the wall")
## Flat rock scraps thrown along the foot of the wall, and long pale streaks that shoot outward.
@export var rock_count: int = 46  # tune-ok
@export var streak_count: int = 9  # tune-ok
@export var patch_count: int = 18  # tune-ok
@export var ember_count: int = 70  # tune-ok
## How dark the fire leaves the one who breathes it (0 = as lit).
@export_range(0.0, 1.0) var silhouette: float = 0.93  # tune-ok
@export var light_energy: float = 4.0  # tune-ok


func validate() -> Array[String]:
	var out: Array[String] = []
	if wall_width <= 0.0 or wall_height <= 0.0 or lick_metres <= 0.0 or reach_metres <= 0.0:
		out.append("madara fire %s: sizes must be above 0" % id)
	if jet_seconds <= 0.0 or open_seconds <= 0.0 or break_seconds <= 0.0 or burn_seconds <= 0.0:
		out.append("madara fire %s: phase lengths must be above 0" % id)
	if open_start > break_start or break_start + break_seconds > total_seconds or burn_start + burn_seconds > total_seconds:
		out.append("madara fire %s: the wall must open before it breaks, and everything must end by total_seconds" % id)
	if rock_count < 0 or streak_count < 0 or patch_count < 0 or ember_count < 1:
		out.append("madara fire %s: counts must not be negative, ember_count above 0" % id)
	return out

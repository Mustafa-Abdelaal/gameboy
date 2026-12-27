class_name MadaraFireLook
extends Resource
## The numbers of Madara's wall of fire (game/battle/madara_fire_tsunami.gd): sizes in metres, times in seconds
## from the moment the fire leaves his mouth. Presentation only.

@export var id: StringName
@export_group("Size")
## Used when no enemy is found ahead: metres from the mouth to the enemy line.
@export var reach_metres: float = 11.0  # tune-ok
## Where the petals are rooted; their points stand out past it. Its feet must stay on the arena's floor.
@export var wall_width: float = 22.0  # tune-ok
@export var wall_height: float = 6.5  # tune-ok
## The rock scraps, the embers and the fires left on the floor lie this wide around the enemies: less than the wall,
## which runs out of the picture on both sides.
@export var debris_width: float = 24.0  # tune-ok
## How far under the floor the point lies that the fire bursts from: more = larger, more upright petals.
@export var burst_depth: float = 3.2  # tune-ok
## Where the jet hits the floor and the wall opens (metres ahead of the mouth), and how far past the enemies it rolls.
@export var wall_start_ahead: float = 5.0  # tune-ok
@export var wall_end_beyond: float = 1.0
## How far the middle of the wall runs ahead of its edges, and how far its crest hangs over.
@export var wall_bow: float = 3.0  # tune-ok
@export var wall_lean: float = 2.0  # tune-ok
@export_group("Timing")
## First a small flame at the lips, which grows to `breath_radius` metres, then bursts to `burst_radius`: enough to fill
## the close-up. `breath_speed`: how fast its tongues run outward.
@export var breath_seconds: float = 0.2  # tune-ok
@export var burst_seconds: float = 0.16  # tune-ok
@export var breath_radius: float = 0.045  # tune-ok
@export var burst_radius: float = 1.4  # tune-ok
@export var breath_speed: float = 2.4  # tune-ok
## Then the jet leaves for the floor, and takes `jet_seconds` to get there.
@export var jet_start: float = 0.367  # tune-ok
@export var jet_seconds: float = 0.12  # tune-ok
@export var open_start: float = 0.4  # tune-ok
@export var open_seconds: float = 0.45  # tune-ok
## The front of the fire is at the enemies.
@export var arrive: float = 0.63  # tune-ok
@export var break_start: float = 1.57  # tune-ok
@export var break_seconds: float = 0.65  # tune-ok
@export var burn_start: float = 1.3  # tune-ok
@export var burn_seconds: float = 1.2  # tune-ok
## Everything is gone after this.
@export var total_seconds: float = 2.6  # tune-ok
## How fast the petals burst outward, in flame pictures a second, and how many pictures more while it opens.
@export var climb_speed: float = 0.35  # tune-ok
@export var open_burst: float = 0.5  # tune-ok
@export_group("Colours")
## The pale heart of a petal, its yellow, its golden stains, the strong orange between the petals, the deeper orange and
## the dark red of the fire behind. Above 1 on purpose: see "Tone of the screen".
@export var colour_core: Color = Color(1.464, 1.35, 0.485)  # tune-ok
@export var colour_yellow: Color = Color(1.264, 1.026, 0.0)  # tune-ok
@export var colour_gold: Color = Color(1.305, 0.809, 0.0)  # tune-ok
@export var colour_orange: Color = Color(1.0, 0.537, 0.151)  # tune-ok
@export var colour_deep: Color = Color(0.838, 0.396, 0.0)  # tune-ok
@export var colour_dark: Color = Color(0.618, 0.332, 0.0)  # tune-ok
@export var colour_smoke: Color = Color(0.86, 0.79, 0.74)  # tune-ok
@export var colour_smoke_shade: Color = Color(0.62, 0.5, 0.48)  # tune-ok
@export_group("Tone of the screen")
## The arenas' own tone curve turns every bright yellow into pale cream. While the wall stands, the battle's look is
## blended to these numbers (all else stays as the arena has it) and back again as it breaks up.
@export_range(1.0, 32.0) var tone_white: float = 3.0  # tune-ok
@export_range(0.5, 2.5) var tone_contrast: float = 1.3  # tune-ok
@export_range(0.0, 2.0) var tone_saturation: float = 1.5  # tune-ok
## Only colours brighter than this glow.
@export_range(0.0, 4.0) var tone_glow_threshold: float = 2.2  # tune-ok
@export var tone_in_seconds: float = 0.2  # tune-ok
@export var tone_out_seconds: float = 0.6  # tune-ok
@export_group("Around the wall")
## Flat rock scraps thrown along the foot of the wall, and long pale streaks that shoot outward.
@export var rock_count: int = 40  # tune-ok
@export var streak_count: int = 12  # tune-ok
@export var patch_count: int = 14  # tune-ok
@export var ember_count: int = 70  # tune-ok
## How dark the fire leaves the one who breathes it (0 = as lit).
@export_range(0.0, 1.0) var silhouette: float = 0.93  # tune-ok
## The same for the enemies the fire rolls over: dark shapes in it, a little of their own colour left.
@export_range(0.0, 1.0) var enemy_silhouette: float = 0.85  # tune-ok
## Seconds the dark shapes take to get their colours back once the wall starts to break: his face is in the next picture.
@export var silhouette_fade: float = 0.12  # tune-ok
@export var light_energy: float = 4.0  # tune-ok
## Metres the small flame at his lips lights his face, and how strongly (0 to 1).
@export var face_glow: float = 0.3  # tune-ok
@export_range(0.0, 1.0, 0.01) var face_glow_strength: float = 0.75  # tune-ok
@export var colour_face: Color = Color(1.12, 0.84, 0.64)  # tune-ok
## The shot of the jet from above (the camera's cuts, in seconds): the world goes dark but for the fire. night_light =
## the share of the arena's light that is left.
@export var night_start: float = 0.433  # tune-ok
@export var night_end: float = 0.7  # tune-ok
@export_range(0.0, 1.0, 0.01) var night_light: float = 0.12  # tune-ok
## The share of the fire's own lamps that is left in that shot, so he and the ground don't turn orange all over.
@export_range(0.0, 1.0, 0.01) var night_fire_light: float = 0.09  # tune-ok
## How strong the colours are in that shot (1 = as they are): the wall's own strong colours turn the dark ground bright red.
@export_range(0.0, 2.0, 0.01) var night_saturation: float = 0.95  # tune-ok


func validate() -> Array[String]:
	var out: Array[String] = []
	if wall_width <= 0.0 or wall_height <= 0.0 or debris_width <= 0.0 or burst_depth <= 0.0 or reach_metres <= 0.0:
		out.append("madara fire %s: sizes must be above 0" % id)
	if jet_seconds <= 0.0 or open_seconds <= 0.0 or break_seconds <= 0.0 or burn_seconds <= 0.0 or silhouette_fade <= 0.0:
		out.append("madara fire %s: phase lengths must be above 0" % id)
	if breath_seconds <= 0.0 or burst_seconds <= 0.0 or breath_radius <= 0.0 or burst_radius <= breath_radius:
		out.append("madara fire %s: the breath needs lengths above 0 and a burst larger than the small flame" % id)
	if breath_seconds + burst_seconds > jet_start or jet_start > open_start:
		out.append("madara fire %s: the breath bursts before the jet starts, and the jet starts before the wall opens" % id)
	if arrive <= open_start or arrive >= break_start:
		out.append("madara fire %s: the wall must reach the enemies after it opens and before it breaks" % id)
	if open_start > break_start or break_start + break_seconds > total_seconds or burn_start + burn_seconds > total_seconds:
		out.append("madara fire %s: the wall must open before it breaks, and everything must end by total_seconds" % id)
	if night_start < jet_start or night_end <= night_start or night_end >= break_start:
		out.append("madara fire %s: the dark shot starts once the jet runs and ends before the wall breaks" % id)
	if face_glow <= 0.0:
		out.append("madara fire %s: face_glow must be above 0" % id)
	if rock_count < 0 or streak_count < 0 or patch_count < 0 or ember_count < 1:
		out.append("madara fire %s: counts must not be negative, ember_count above 0" % id)
	return out

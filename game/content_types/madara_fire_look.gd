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
## How much deeper the colours of the wall get towards its crest (1 = like the darker fire behind it).
@export var wall_dark_top: float = 1.0  # tune-ok
## The stream from his mouth to the floor: how thick it is at his mouth, and at its end when it leaves and when it is widest (radius, metres).
@export var stream_root: float = 0.09  # tune-ok
@export var stream_from: float = 0.4  # tune-ok
@export var stream_to: float = 1.3  # tune-ok
## In that shot: how many metres the floor burns around the place it lands, how white (0 to 1), and how strongly the breath lights his body.
@export var stream_floor: float = 5.5  # tune-ok
@export_range(0.0, 1.0) var stream_white: float = 0.8  # tune-ok
@export var stream_light: float = 2.0  # tune-ok
@export_group("Over the ground")
## The fire runs from `travel_from` metres ahead of him to `travel_reach` of the way to the enemies, from `travel_start` to `open_start`,
## and grows on the way. `travel_curve` above 1 = it picks up speed. `travel_trail`: how far its sides reach back, in metres.
@export var travel_start: float = 0.8  # tune-ok
@export var travel_from: float = 1.6  # tune-ok
@export_range(0.1, 1.0) var travel_reach: float = 0.72  # tune-ok
@export var travel_curve: float = 1.25  # tune-ok
@export var travel_width_from: float = 1.2  # tune-ok
@export var travel_width_to: float = 9.0  # tune-ok
@export var travel_height_from: float = 1.2  # tune-ok
@export var travel_height_to: float = 5.0  # tune-ok
@export var travel_trail: float = 6.0  # tune-ok
## How strongly the fire lights the arena while it runs, against the full wall (1).
@export_range(0.0, 1.0) var travel_glow: float = 0.6  # tune-ok
## How bright the floor itself glows then (the wall has 0.85).
@export_range(0.0, 1.0) var travel_floor: float = 0.6  # tune-ok
## The running fire: how far under the floor its lobes burst from (more = more upright ones) and how far its crest hangs ahead, in metres.
@export var run_depth: float = 6.0  # tune-ok
@export var run_lean: float = 1.5  # tune-ok
## The rocks along its foot: how large, which share lies in the heap that is pushed along, and how long the others fly (seconds).
@export var run_rock_size: float = 1.2  # tune-ok
@export_range(0.0, 1.0) var run_rock_heap: float = 0.6  # tune-ok
@export var run_rock_seconds: float = 0.45  # tune-ok
## How large the pale streaks are that fly past the camera.
@export var streak_size: float = 1.6  # tune-ok
## Then it stands over the enemies, seen from their side: how large it is as that picture begins, how many metres before them it stops,
## for how long nothing moves on the hit, and how many metres a second it comes on after that.
@export var contact_width: float = 24.0  # tune-ok
@export var contact_height: float = 9.0  # tune-ok
## Metres before the enemies where the wave stands when the camera cuts to their side.
@export var contact_from: float = 11.0  # tune-ok
@export var contact_before: float = 3.0  # tune-ok
@export var hold_seconds: float = 0.083  # tune-ok
@export var contact_push: float = 5.0  # tune-ok
## From here (the next cut) the wall burns over the enemies. Like all times after `arrive` it does not count `hold_seconds`.
@export var roll_start: float = 1.9  # tune-ok
@export_group("Going out")
## The share of its height that is left when the wall has sunk.
@export_range(0.01, 1.0) var sink_height: float = 0.12  # tune-ok
@export var smoke_height: float = 6.0  # tune-ok
@export_range(0.0, 1.0) var smoke_amount: float = 0.7  # tune-ok
## How dark the burnt enemies stay, and until when.
@export_range(0.0, 1.0) var burnt: float = 0.5  # tune-ok
@export var burnt_until: float = 3.4  # tune-ok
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
## The share of the arena's light that is left while the fire burns.
@export_range(0.0, 1.0) var dusk_light: float = 0.6  # tune-ok
## The sky while the fire burns, over the ground and high up; how much it covers the arena's own (0 to 1), and how many metres away it is.
@export var colour_sky_low: Color = Color(0.5, 0.2, 0.08)  # tune-ok
@export var colour_sky_high: Color = Color(0.1, 0.04, 0.05)  # tune-ok
@export_range(0.0, 1.0) var sky_share: float = 1.0  # tune-ok
## Seconds the dark sky stays after the wall starts to sink.
@export var sky_waits := 0.2  # tune-ok
@export var sky_radius: float = 45.0  # tune-ok
@export var tone_in_seconds: float = 0.2  # tune-ok
@export var tone_out_seconds: float = 0.6  # tune-ok
@export_group("Around the wall")
## Flat rock scraps thrown along the foot of the wall, and long pale streaks that shoot outward.
@export var rock_count: int = 40  # tune-ok
## How often each scrap is torn up again, in seconds.
@export var rock_seconds: float = 0.9  # tune-ok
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
	if stream_root <= 0.0 or stream_from <= 0.0 or stream_to < stream_from:
		out.append("madara fire %s: the stream must be thicker than 0 and must not get narrower" % id)
	if travel_start < jet_start or travel_start >= open_start or roll_start < arrive or roll_start >= break_start:
		out.append("madara fire %s: the fire runs after the jet leaves and before the wall opens, and rolls over the enemies between arrive and break_start" % id)
	if minf(minf(travel_width_from, travel_width_to), minf(travel_height_from, travel_height_to)) <= 0.0 or minf(contact_width, contact_height) <= 0.0 \
			or travel_curve <= 0.0 or travel_trail <= 0.0 or rock_seconds <= 0.0 or smoke_height <= 0.0:
		out.append("madara fire %s: the running fire, the smoke and rock_seconds need sizes above 0" % id)
	if run_depth <= 0.0 or run_rock_size <= 0.0 or run_rock_seconds <= 0.0 or streak_size <= 0.0 or stream_floor <= 0.0 or stream_light < 0.0 or sky_radius <= 0.0:
		out.append("madara fire %s: the running fire, its rocks and streaks, the stream's floor and the sky need sizes above 0" % id)
	if contact_from < contact_before:
		out.append("madara fire %s: contact_from has to be at least contact_before" % id)
	if hold_seconds < 0.0 or hold_seconds > 0.2 or contact_push < 0.0:  # tune-ok
		out.append("madara fire %s: the stop on the hit is 0 to 0.2 seconds, contact_push not below 0" % id)
	if burnt_until < break_start or burnt_until >= total_seconds:
		out.append("madara fire %s: burnt_until lies between break_start and total_seconds" % id)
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

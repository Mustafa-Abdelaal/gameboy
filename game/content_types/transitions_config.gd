class_name TransitionsConfig
extends Resource
## How a battle opens and how its waves are announced: the glass that breaks into the arena, the wave
## banner, the boss warning and the small wave text in the corner. Every time is in seconds, every size
## in pixels of the 1920 x 1080 screen. Presentation only.

@export var id: StringName

@export_group("Breaking glass")
## The picture that breaks is what the screen showed just before. When there is none (the game started
## straight in a battle) the glass has this colour, lighter towards the point of impact.
@export var glass_color: Color
@export var glass_glow_color: Color
## Where the blow lands, as a share of the screen's width and height.
@export var glass_impact: Vector2
## Which break pattern: another number is another pattern.
@export var glass_seed: int
## The pattern is a web: rings round the impact, cut by spokes. A higher ring power packs the small
## pieces nearer to the impact; jitter (0 to below 1) is how irregular the web is.
@export var glass_rings: int
@export var glass_spokes: int
@export var glass_ring_power: float
@export var glass_jitter: float
## Share of the pieces cut in two again.
@export var glass_split_share: float
## The cracks run across the picture, everything holds still for a blink, then the pieces fall.
@export var crack_seconds: float
@export var hold_seconds: float
@export var fall_seconds: float
## How much later the pieces at the corners let go than the ones at the impact.
@export var fall_stagger: float
## How the pieces move: pushed away from the impact, pulled down, turning, coming at the viewer.
@export var fall_burst: float
@export var fall_gravity: float
@export var fall_turns: float
@export var fall_depth: float
## The bright line along a cut (alpha = strength), its width, and the light on a turning piece.
@export var glass_edge_color: Color
@export var glass_edge_width: float
@export var glass_shine_color: Color
@export var crack_sound: StringName
@export var shatter_sound: StringName

@export_group("Wave texts")
## `{wave}` and `{waves}` are filled in. A fight with a known number of waves, and an endless one.
## A fight of one wave shows no banner.
@export var wave_of_text: String
@export var wave_text: String
## The corner text's second line, only while enemies wait outside the arena (`{count}`).
@export var waiting_text: String
@export var corner_font_size: int
@export var corner_panel_color: Color
@export var corner_border_color: Color
@export var corner_margin: int
## The plate is at least this big (a longer text widens it).
@export var corner_size: Vector2

@export_group("Wave banner")
@export var banner_size: Vector2
## Height of the banner's middle, as a share of the screen's height.
@export var banner_height_share: float
## How far the left and right ends lean over, and the length of the line that runs off each end.
@export var banner_slant: float
@export var banner_tail: float
@export var banner_line_width: float
@export var banner_color: Color
@export var banner_accent_color: Color
@export var banner_text_color: Color
@export var banner_font_size: int
## It slides in, drifts slowly while it is read, and slides out.
@export var banner_in_seconds: float
@export var banner_hold_seconds: float
@export var banner_out_seconds: float
@export var banner_drift: float
@export var banner_sound: StringName
## The second line of the wave sign: its size, the gap above it, and its words for the enemies of the wave.
@export var banner_sub_font_size: int
@export var banner_line_gap: int
@export var one_enemy_text: String
@export var enemies_text: String

@export_group("Boss warning")
@export var warning_text: String
@export var warning_font_size: int
@export var warning_name_font_size: int
## Extra room between the letters of the warning word.
@export var warning_letter_gap: int
@export var warning_height: float
@export var warning_band_color: Color
## The rest of the screen darkens to this while the card is up (alpha = strength).
@export var warning_dim_color: Color
@export var warning_text_color: Color
@export var warning_name_color: Color
## The slanted stripes along the top and bottom of the band, and how fast they run.
@export var stripe_height: float
@export var stripe_width: float
@export var stripe_speed: float
@export var stripe_color: Color
@export var stripe_gap_color: Color
@export var warning_in_seconds: float
@export var warning_hold_seconds: float
@export var warning_out_seconds: float
## The warning word dims and brightens this many times while the card holds, down to this strength.
@export var warning_pulses: int
@export var warning_pulse_low: float
@export var warning_sound: StringName

@export_group("Order")
## Seconds after the glass breaks (or the wave starts) until the banner of the first wave, of a later
## wave, and until the HUD comes back in a later wave.
@export var opening_banner_delay: float
@export var wave_banner_delay: float
@export var wave_hud_delay: float


func enemies_words(count: int) -> String:
	return (one_enemy_text if count == 1 else enemies_text).format({"count": count})


func banner_seconds() -> float:
	return banner_in_seconds + banner_hold_seconds + banner_out_seconds


func warning_seconds() -> float:
	return warning_in_seconds + warning_hold_seconds + warning_out_seconds


func sounds() -> Array[StringName]:
	return [crack_sound, shatter_sound, banner_sound, warning_sound]


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id.is_empty():
		out.append("needs an id")
	for field: StringName in [&"glass_rings", &"glass_spokes", &"glass_ring_power", &"crack_seconds", &"fall_seconds",
			&"glass_edge_width", &"corner_font_size", &"banner_font_size", &"banner_sub_font_size", &"banner_in_seconds", &"banner_hold_seconds",
			&"banner_out_seconds", &"warning_font_size", &"warning_name_font_size", &"warning_height", &"stripe_height",
			&"stripe_width", &"warning_in_seconds", &"warning_hold_seconds", &"warning_out_seconds"]:
		if not get(field) > 0:
			out.append("%s must be above 0" % field)
	for field: StringName in [&"hold_seconds", &"fall_stagger", &"fall_burst", &"fall_gravity", &"corner_margin", &"banner_slant",
			&"banner_tail", &"banner_line_width", &"warning_pulses", &"opening_banner_delay", &"wave_banner_delay", &"wave_hud_delay"]:
		if not get(field) >= 0:
			out.append("%s must be 0 or more" % field)
	for field: StringName in [&"glass_jitter", &"glass_split_share", &"banner_height_share", &"warning_pulse_low"]:
		if not (get(field) >= 0.0 and get(field) <= 1.0):
			out.append("%s must be between 0 and 1" % field)
	if glass_spokes < 3:  # tune-ok
		out.append("glass_spokes must be 3 or more")
	if fall_stagger >= fall_seconds:
		out.append("fall_stagger must be shorter than fall_seconds, or the last pieces never fall")
	if banner_size.x <= 0.0 or banner_size.y <= 0.0:
		out.append("banner_size must be above 0")
	if not ("{wave}" in wave_of_text and "{waves}" in wave_of_text):
		out.append("wave_of_text needs {wave} and {waves}")
	if not "{wave}" in wave_text:
		out.append("wave_text needs {wave}")
	if not "{count}" in waiting_text:
		out.append("waiting_text needs {count}")
	if warning_text.is_empty():
		out.append("warning_text is empty")
	return out

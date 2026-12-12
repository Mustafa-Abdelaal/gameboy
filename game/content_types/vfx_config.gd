class_name VfxConfig
extends Resource
## The stylised anime look of the effects: star bursts, impact rings, speed lines,
## the ultimate cinematic and the status effects. Looks and timings only.
## One file: content/presentation/vfx.tres (referenced by the presentation config).
## Colors of attacks come from each EffectStyle; the ones here are the shared ones.

@export var id: StringName

@export_group("Hit impacts")
## Points of the star burst and its size/time as multiples of the style's flash size/time.
@export var star_points: int
@export var star_size: float
@export var star_time: float
@export var hit_ring_size: float
@export var hit_ring_time: float
## Extra hard-edged slash that crosses the first one on a heavy hit, a crit or an ultimate.
@export var cross_slash_scale: float
## Camera shake grows by this much per 1.0 of the target's max HP lost in one hit (capped).
@export var shake_damage_gain: float
@export var shake_share_cap: float
## Speed lines flashed around the target on heavy hits and crits.
@export var hit_lines_alpha: float
@export var hit_lines_time: float
@export var hit_lines_count: float

@export_group("Crit")
@export var crit_core_color: Color
@export var crit_flash_alpha: float
@export var crit_flash_time: float
@export var crit_star_scale: float
@export var crit_star_color: Color
## Damage number pop: starts this many times bigger and settles; crit and normal.
@export var crit_number_pop: float
@export var number_pop: float
@export var number_pop_time: float

@export_group("Ultimate cinematic")
## Seconds: dim and push in, hold on the banner, then ease out while the hits start.
@export var ult_in_time: float
@export var ult_hold_time: float
@export var ult_out_time: float
## How dark everything outside the spotlight gets, and the spotlight's size (share of screen height).
@export var ult_dim_color: Color
@export var ult_spot_radius: float
@export var ult_spot_soft: float
## Share of the way the camera moves toward the hero.
@export var ult_push: float
@export var ult_line_count: float
@export var ult_line_alpha: float
@export var ult_burst_size: float
@export var ult_burst_time: float
@export var ult_star_points: int
@export var ult_banner_font_size: int
@export var ult_banner_height: float
## Banner center height as a share of the screen height, its tilt in degrees and the text color.
@export var ult_banner_y: float
@export var ult_banner_tilt: float
@export var ult_banner_text_color: Color
@export var ult_banner_bar_alpha: float
@export var ult_banner_outline: int

@export_group("Heal")
@export var heal_color: Color
@export var heal_count: int
@export var heal_rise: float
@export var heal_time: float
@export var heal_size: float

@export_group("Shield")
@export var shield_color: Color
@export var shield_alpha: float
@export var shield_radius: float
@export var shield_pop_time: float
@export var shield_flash_alpha: float
@export var shield_flash_time: float
@export var shield_pulse: float
@export var shield_pulse_time: float

@export_group("Bleed")
@export var bleed_color: Color
@export var bleed_count: int
@export var bleed_size: float
@export var bleed_time: float
@export var bleed_tick_size: float
@export var bleed_tick_time: float

@export_group("Attack and defense changes")
@export var attack_up_color: Color
@export var defense_up_color: Color
@export var down_color: Color
@export var arrow_size: float
@export var arrow_count: int
@export var arrow_speed: float
@export var arrow_time: float
## While active: the looping aura, a few arrows at a time.
@export var aura_arrow_count: int
@export var aura_arrow_time: float

@export_group("Taunt")
@export var taunt_color: Color
@export var taunt_ring_radius: float
@export var taunt_pulse_time: float
@export var taunt_alpha: float

@export_group("Boss: bar and telegraph")
## The wide boss bar at the top of the screen (pixels at the 1920x1080 design size).
@export var boss_bar_top: float
@export var boss_bar_width: float
@export var boss_bar_height: float
@export var boss_bar_color: Color
@export var boss_name_font_size: int
@export var boss_hp_font_size: int
## Tick marks where the phases start.
@export var boss_tick_color: Color
@export var boss_tick_width: float
## Telegraph: red pulsing aura around the charging boss, marker ring under the marked hero.
@export var telegraph_color: Color
## {move} becomes the move name.
@export var telegraph_text: String
@export var telegraph_banner_top: float
## Pixels the banner and meter sit right of the screen center (keeps them off the hero name tags).
@export var telegraph_offset_x: float
@export var telegraph_banner_font_size: int
@export var telegraph_meter_width: float
@export var telegraph_meter_height: float
@export var telegraph_meter_color: Color
@export var telegraph_meter_text: String
@export var telegraph_aura_radius: float
@export var telegraph_aura_alpha: float
@export var telegraph_aura_pulse: float
@export var telegraph_pulse_time: float
@export var telegraph_light_energy: float
@export var telegraph_marker_diameter: float
@export var telegraph_marker_alpha: float
@export var telegraph_sparks: int
## Skipped attack and a stunned boss: text and how long it stays.
@export var miss_text: String
@export var stun_text: String
@export var notice_time: float
@export var notice_font_size: int
@export var notice_color: Color

@export_group("Follow-up turn")
@export var follow_up_text: String
@export var follow_up_time: float
@export var follow_up_font_size: int
@export var follow_up_color: Color

@export_group("Boss: break and phases")
@export var break_text: String
@export var break_time: float
@export var break_font_size: int
@export var break_color: Color
@export var break_flash_alpha: float
@export var break_flash_time: float
@export var break_shatter_count: int
@export var break_shatter_size: float
@export var break_shatter_speed: float
@export var break_shake: float
## The stagger wobble: tilt in degrees, one swing in seconds, number of swings.
@export var break_wobble_degrees: float
@export var break_wobble_time: float
@export var break_wobble_swings: int
## Banner and burst color of a phase cinematic (the dim and lines come from the ultimate settings).
@export var phase_color: Color
@export var phase_shake: float
@export var phase_shake_time: float

@export_group("Named effects (boss hooks)")
## play_named_effect(id, position) looks the id up here. Used: boss_break (ring and dust when a charge shatters).
@export var named_effects: Dictionary = {}


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if ult_in_time + ult_hold_time <= 0.0:
		problems.append("vfx: ult_in_time + ult_hold_time must be above 0")
	if star_points < 3:  # tune-ok
		problems.append("vfx: star_points must be at least 3")
	for key in named_effects:
		if not named_effects[key] is EffectStyle:
			problems.append("vfx: named effect %s is not an EffectStyle" % key)
	return problems

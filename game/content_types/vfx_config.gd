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
## An enemy's blow on a hero: the camera stands right behind the hero, so the hit effect's size (sparks,
## star, rings, speed lines) and the white body flash are multiplied by these (1 = same as on enemies).
@export var hero_hit_size: float = 1.0
@export var hero_hit_flash: float = 1.0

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
## Seconds: dim and push in, hold on the banner, then ease out while the hits start. The hold only times a
## boss phase: a hero's ultimate waits by the cue frames of `timelines/ultimate_template.tres`.
@export var ult_in_time: float
@export var ult_hold_time: float
@export var ult_out_time: float
## How dark everything outside the spotlight gets, and the spotlight's size (share of screen height).
@export var ult_dim_color: Color
@export var ult_spot_radius: float
@export var ult_spot_soft: float
## Unused since the camera polish pass (the cinematic zooms the field of view, see ult_fov_zoom).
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
## How solid the edge of the shield bubble looks (the body uses shield_alpha).
@export var shield_rim_alpha: float
@export var shield_radius: float
@export var shield_pop_time: float
@export var shield_flash_alpha: float
@export var shield_flash_time: float
@export var shield_pulse: float
@export var shield_pulse_time: float

@export_group("Bleed")
@export var bleed_color: Color
@export var bleed_count: int
## A falling drop of blood: its own darker colour, its size in metres, and how far round the chest drops start.
@export var bleed_drop_color: Color
@export var bleed_drop_radius: float
@export var bleed_drop_length: float
@export var bleed_drop_spread: float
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
## {move} becomes the move name, {hero} the marked hero's name.
@export var telegraph_text: String
## What {hero} becomes when the attack hits everyone.
@export var telegraph_everyone: String
## The line under the meter that says how to break the charge; {damage} becomes the damage needed.
@export var telegraph_hint_font_size: int
## Where the warning, its break meter and the boss's short notices stack: a column left of the boss, so they cover
## neither the boss, its bar, the turn list nor the subtitles. The height is what the warning may take.
@export var telegraph_area: Rect2
## The y of the short notices ("BROKEN!"), in the same column.
@export var notice_top: float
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
## The boss's turn lasts at least this long on the warning, so the wind-up and the mark are seen.
@export var telegraph_hold_time: float
## The floor mark under the marked hero: hooked blades, and seconds for one turn (0 = still).
@export var telegraph_marker_blades: int
@export var telegraph_marker_spin_time: float
## The fang over the marked hero's head: width and height, pixels above the name tag, how far it bobs, its word.
@export var telegraph_mark_size: Vector2
@export var telegraph_mark_lift: float
@export var telegraph_mark_bob: float
@export var telegraph_mark_text: String
@export var telegraph_mark_font_size: int
@export var telegraph_card_font_size: int  # the same word as a tag on the marked hero's card
## Skipped attack and a stunned boss: text and how long it stays.
@export var miss_text: String
@export var stun_text: String
@export var notice_time: float
@export var notice_font_size: int
@export var notice_color: Color

@export_group("Extra turn for breaking a boss")
@export var follow_up_text: String
@export var follow_up_time: float
@export var follow_up_font_size: int
@export var follow_up_color: Color
@export_group("Follow-up attack")
## The word over a hero whose follow-up attack starts (in follow_up_color), and the wait before the attack plays.
@export var follow_up_attack_text: String
@export var follow_up_attack_time: float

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
## Sound of a phase change (key of content/audio/) and seconds the battle waits after the
## cinematic, so the phase-change clip is seen.
@export var phase_sound: StringName
@export var phase_hold_time: float
## The boss bar from the second phase on: its color; {name} and {phase} make its title.
@export var phase_bar_color: Color
@export var phase_bar_title: String
## The floor sigil under a boss whose skin gives the phase a `phase_floor` color.
@export var phase_floor_diameter: float
@export var phase_floor_blades: int
@export var phase_floor_spin_time: float

@export_group("Hit layers (polish pass)")
## Directional shards thrown away from the attacker, by hit tier: light, heavy (or ultimate), crit.
@export var hit_shards_light: int
@export var hit_shards_heavy: int
@export var hit_shards_crit: int
@export var shard_speed: float
@export var shard_length: float
@export var shard_width: float
@export var shard_time: float
## Bright core flash behind the star, as a multiple of the style's flash size.
@export var core_flash_size: float
@export var core_flash_time: float
## Effects are sized for a camera this far away; farther targets get bigger billboards, up to the cap.
@export var view_ref_distance: float
@export var view_scale_max: float
## Camera punch (own offset and fov, never the camera position): world units, fov degrees, seconds.
@export var crit_punch: float
@export var heavy_punch: float
@export var punch_fov: float
@export var punch_time: float

@export_group("Weapon trails")
## Melee ribbon: half-length per unit of the style's slash size, tilt of the swipe in degrees (random up to this), width, how long it lives, tail share of the arc, points.
@export var trail_radius: float
@export var trail_tilt_degrees: float
@export var trail_width: float
@export var trail_time: float
@export var trail_tail: float
@export var trail_points: int
## Gun: the colored glow around the tracer is this many times wider than its white core.
@export var tracer_glow_mult: float
@export var muzzle_flare_size: float
@export var muzzle_flare_time: float

@export_group("Ultimate charge and release")
## Before the dim: an aura and rising motes on the hero, rings closing in. Skipped when autoplaying fast.
## A hero's ultimate starts the dim by the cue frames of `timelines/ultimate_template.tres`, so change both.
@export var ult_charge_time: float
@export var ult_charge_count: int
@export var ult_charge_rise: float
@export var ult_charge_radius: float
@export var ult_charge_rings: int
@export var ult_aura_alpha: float
## Freeze-frame on release: a white screen flash (the body freeze length is the ultimate tier of feedback.tres).
@export var ult_freeze_flash_alpha: float
@export var ult_freeze_flash_time: float
## Share of the field of view the camera zooms in during the cinematic (the camera itself never moves).
@export var ult_fov_zoom: float

@export_group("Heal and buff polish")
@export var heal_ring_height: float
@export var heal_mote_count: int
@export var heal_mote_size: float
@export var buff_mote_count: int
@export var buff_mote_size: float
@export var shield_hex_scale: float
@export var shield_wave_speed: float

@export_group("Defeat")
@export var defeat_shard_count: int
@export var defeat_mote_count: int
@export var defeat_time: float
@export var defeat_size: float
@export var defeat_speed: float
@export var defeat_rise: float

@export_group("Damage numbers")
## Sideways arc (pixels), random side jitter (pixels), stagger between numbers landing together.
@export var number_arc: float
@export var number_jitter: float
@export var number_stagger: float
@export var number_stagger_window: float
@export var number_shadow_color: Color
@export var number_shadow_offset: Vector2
@export var number_crit_start_color: Color
## A crit starts in the start color and settles into its own over this many seconds.
@export var number_crit_settle_time: float
## Font and outline per kind of number, and the "Blocked" pop.
@export var number_look: NumberLook
@export var element_fx: ElementFxLook

@export_group("Ground shadow")
@export var shadow_radius: float
@export var shadow_alpha: float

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
	if telegraph_marker_blades < 1 or phase_floor_blades < 1:  # tune-ok
		problems.append("vfx: telegraph_marker_blades and phase_floor_blades must be at least 1")
	if telegraph_everyone.is_empty():
		problems.append("vfx: telegraph_everyone must not be empty")
	if telegraph_hold_time < 0.0 or phase_hold_time < 0.0:
		problems.append("vfx: telegraph_hold_time and phase_hold_time must not be negative")
	if telegraph_mark_size.x <= 0.0 or telegraph_mark_size.y <= 0.0 or phase_floor_diameter <= 0.0:
		problems.append("vfx: telegraph_mark_size and phase_floor_diameter must be above 0")
	if element_fx == null:
		problems.append("vfx: element_fx is missing")
	else:
		problems.append_array(element_fx.validate())
	if number_look == null:
		problems.append("vfx: number_look is missing")
		return problems
	for kind: String in ["damage", "crit", "heal", "shield", "dot", "status", "blocked"]:
		var style: NumberStyle = number_look.get(kind)
		if style == null or style.font == null:
			problems.append("vfx: number_look %s needs a style with a font" % kind)
	if not number_look.area.has_area() or number_look.max_per_unit < 1 or number_look.capped_fade_time <= 0.0:
		problems.append("vfx: number_look needs an area, max_per_unit of at least 1 and a capped_fade_time above 0")
	if number_look.blocked_text.is_empty() or number_look.blocked_font_size <= 0:
		problems.append("vfx: number_look needs blocked_text and a blocked_font_size above 0")
	if number_look.spread_columns < 0 or number_look.spread_rows < 0 or number_look.spread_checks < 1 \
			or number_look.spread_readable_share <= 0.0 or number_look.spread_readable_share > 1.0:
		problems.append("vfx: number_look spread_columns and spread_rows must be 0 or more, spread_checks at least 1 and spread_readable_share between 0 and 1")
	return problems

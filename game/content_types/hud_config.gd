class_name HudConfig
extends Resource
## Look and timing of the in-battle 2D HUD (turn rail, party cards, action bar, skill-point
## pips, target marks, banners). Values live in content/presentation/battle_hud.tres.
## Sizes are in design pixels (the game is laid out for 1920x1080 and stretched).

@export_group("Panels")
@export var panel_color: Color
@export var panel_border_color: Color
@export var panel_border_width: int
## Size of the diagonal cut on the top-left and bottom-right corners of every panel (pixels),
## and the smaller cut for small pieces (pills, portraits).
@export var panel_cut: int
@export var panel_cut_small: int
## No text anywhere in the HUD is drawn smaller than this (pixels at the 1920x1080 design size).
@export var min_font_size: int
## The battle HUD look: the Saira font, dark cut-corner panels and buttons (content/ui/hud_theme.tres).
## Merged over the shared menu theme, so anything it does not define keeps the menu look.
@export var theme: Theme
@export var text_color: Color
@export var dim_text_color: Color
@export var outline_color: Color
@export var outline_size: int
@export var screen_margin: int

@export_group("Turn rail")
@export var rail_top: float
@export var rail_icon_size: float
@export var rail_current_size: float
@export var rail_gap: float
@export var rail_name_width: float
## Width of one turn-order chip (portrait, name, action value).
@export var rail_chip_width: float
## Heroes show their name and bars on their bottom card only; no floating tag over the 3D model.
@export var party_tags_visible: bool
## Smallest font a long name may shrink to before it gets an ellipsis.
@export var min_fit_font_size: int
@export var rail_slide_time: float
@export var rail_font_size: int
@export var rail_name_font_size: int
## The action value at the right end of a chip: its size and the room kept for it.
@export var rail_wait_font_size: int
@export var rail_wait_width: float
@export var rail_title_font_size: int
@export var rail_party_color: Color
@export var rail_enemy_color: Color
@export var rail_back_alpha: float
@export var rail_title: String

@export_group("Party cards")
@export var card_size: Vector2
@export var card_gap: float
@export var card_portrait_size: float
@export var card_ring_width: float
@export var card_name_font_size: int
@export var card_hp_height: float
@export var card_hp_font_size: int
@export var card_active_color: Color
@export var card_idle_border_color: Color
@export var card_dead_alpha: float
@export var ring_empty_color: Color
@export var ult_pill_size: Vector2
@export var ult_font_size: int
@export var ult_pulse_time: float
@export var ult_glow_width: float
## The portrait fills up with energy from the bottom: how dark the part still to fill is (0 to 1), and the
## bright line on top of the full part (pixels).
@export var ult_unfilled_dark: float
@export var ult_fill_line_width: float
## While the ultimate is ready a band of light crosses the portrait every ult_shine_every seconds, takes
## ult_shine_time to cross, is ult_shine_width of the portrait wide and leans by ult_shine_lean of it.
@export var ult_shine_color: Color
@export var ult_shine_every: float
@export var ult_shine_time: float
@export var ult_shine_width: float
@export var ult_shine_lean: float
@export var hotkey_font_size: int
@export var ult_hotkeys: PackedStringArray

## A hero's card jolts sideways when the hero is hit: pixels for a light hit and for a heavier one,
## how long it lasts (seconds) and swings per second.
@export var card_hit_shake_pixels: float
@export var card_hit_shake_heavy_pixels: float
@export var card_hit_shake_time: float
@export var card_hit_shake_frequency: float
@export_group("Bars")
@export var hp_trail_color: Color
@export var hp_heal_color: Color
@export var hp_fill_time: float
@export var hp_trail_delay: float
@export var hp_trail_time: float
@export var hp_low_share: float
@export var hp_low_color: Color
## HP bars are slanted slabs: how far (pixels) the top edge leans right of the bottom edge.
@export var hp_bar_slant: float
## Shield layers are drawn as the white toughness bar: its height over an enemy's head, on the target plate and
## under the boss's HP bar, its colours, and the outline. Up to toughness_max_blocks layers it is cut into blocks.
@export var toughness_tag_height: float
@export var toughness_plate_height: float
@export var toughness_boss_height: float
@export var toughness_color: Color
@export var toughness_empty_color: Color
@export var toughness_lost_color: Color
@export var toughness_broken_color: Color
@export var toughness_line_width: float
@export var toughness_max_blocks: int
@export var toughness_block_gap: float
## Seconds the lost part takes to shrink away, and the bar to fill up again after a break.
@export var toughness_loss_time: float
@export var toughness_refill_time: float
## Energy is a ring cut into this many blocks, with this gap (degrees) between them.
@export var energy_segments: int
@export var energy_segment_gap_degrees: float

@export_group("Action bar")
@export var action_size: Vector2
@export var action_gap: float
@export var action_font_size: int
@export var action_small_font_size: int
@export var action_icon_size: float
@export var action_normal_color: Color
@export var action_hover_color: Color
@export var action_selected_color: Color
@export var action_disabled_color: Color
@export var action_border_color: Color
@export var action_selected_border_color: Color
@export var action_pop_time: float
@export var action_pop_stagger: float
@export var action_pop_scale: float
@export var action_fade_time: float
@export var action_hotkeys: PackedStringArray
@export var swap_hotkey: String
## The key hint is a small light key cap in the button's corner: letters, cap, and the empty space around the letters.
@export var key_cap_text_color: Color
@export var key_cap_color: Color
@export var key_cap_padding: Vector2
@export var cost_dot_size: float
@export var cost_spend_color: Color
@export var cost_gain_color: Color
@export var tooltip_width: float
@export var tooltip_font_size: int
## Each action has its own outline: basic a slab with two small cuts (panel_cut), light a leaning
## parallelogram, heavy a deep-cut octagon, ultimate pointed sides with a double line, swap a plain box.
@export var action_slant: float
@export var action_heavy_cut: float
@export var action_point: float
## Gap between the outline and the button's contents, on top of the shape's own inset.
@export var action_padding: float
@export var action_line_width: float
@export var action_heavy_line_width: float
## Gap between the ultimate's outer and inner line.
@export var action_inner_line_gap: float

@export_group("Skill points")
@export var pip_size: float
@export var pip_gap: float
@export var pip_filled_color: Color
@export var pip_empty_color: Color
@export var pip_flash_color: Color
@export var pip_pulse_time: float
@export var pip_pulse_scale: float
@export var pip_caption: String
@export var pip_caption_font_size: int

@export_group("Hint line")
@export var hint_width: float
@export var hint_font_size: int
@export var actor_font_size: int
@export var confirm_font_size: int
@export var choose_hint: String

@export_group("Target marks")
@export var bracket_length: float
@export var bracket_width: float
## Stronger corners for the unit Enter will hit.
@export var bracket_selected_width: float
@export var bracket_selected_length: float
@export var bracket_pad: float
## The chosen enemy also gets a slowly turning ring of bracket_reticle_parts arcs on its body (radius as a share of
## the mark's width, seconds per turn, line width, how much of the circle is drawn), and a bigger pointer above it.
@export var bracket_reticle_radius: float
@export var bracket_reticle_parts: int
@export var bracket_reticle_drawn: float
@export var bracket_reticle_width: float
@export var bracket_reticle_turn_time: float
@export var bracket_selected_sign_size: float
## Dark edge around every mark (pixels on each side), so white marks can be read over a white floor.
@export var bracket_edge_width: float
@export var bracket_edge_color: Color
@export var bracket_pulse_time: float
@export var bracket_pulse_amount: float
@export var bracket_valid_color: Color
@export var bracket_picked_color: Color
@export var bracket_hover_color: Color
## Enemy marks are square corners with a down triangle on top; ally marks are two round side
## arcs with a plus on top, in this colour while the ally is only selectable.
@export var bracket_ally_color: Color
## Size (pixels) of the triangle or plus above the mark, and its gap to the rectangle.
@export var bracket_sign_size: float
@export var bracket_sign_gap: float
## Half the angle (degrees) each ally side arc covers.
@export var bracket_arc_degrees: float
@export var plate_width: float
@export var plate_top: float
@export var plate_name_font_size: int
@export var plate_font_size: int
@export var plate_slide: float
@export var plate_time: float

@export_group("Enemy tags")
@export var tag_width: float
@export var tag_bar_height: float
@export var tag_name_font_size: int
@export var tag_outline_size: int
## Smallest gap between two name tags on screen, and the highest a tag may sit (pixels from the top).
@export var tag_gap: float
@export var tag_min_top: float
@export var tag_back_name_alpha: float
## Enemy tags: narrower than the base width, smaller name, and how far above the model's head (pixels) they float.
@export var enemy_tag_width: float
@export var enemy_tag_name_font_size: int
@export var enemy_tag_lift: float
## Font size of the "Unit: Move" banner (the wave banner keeps banner_font_size).
@export var action_banner_font_size: int

@export_group("Banners")
@export var banner_top: float
@export var banner_top_boss: float
@export var banner_slide: float
@export var banner_in_time: float
@export var banner_out_time: float
@export var banner_font_size: int
@export var banner_color: Color
@export var banner_accent_color: Color
@export var toast_accent_color: Color
@export var toast_color: Color

@export_group("Result panel")
## Share of the screen width left free on the left; the panel is centred in what remains, so the
## heroes' victory poses stay in view. 0 centres it on the screen.
@export var result_area_left: float
## Metres the camera's picture slides sideways on a win (positive = the heroes move left on screen).
@export var result_camera_shift: float
@export var result_width: float
## Space inside the panel: left and right (x), top and bottom (y).
@export var result_padding: Vector2
@export var result_row_gap: int
@export var result_title_font_size: int
@export var result_stats_font_size: int
@export var result_button_height: float
@export var result_button_font_size: int
## The line under the title, in the result's colour.
@export var result_rule_size: Vector2
@export var result_dim_color: Color
## The panel rises result_slide pixels while it fades in over result_in_time seconds; its rows
## (title, line, numbers, buttons) follow one another result_row_stagger seconds apart.
@export var result_in_time: float
@export var result_slide: float
@export var result_row_stagger: float

@export_group("Subtitles")
## Widest a subtitle line may be before it wraps (pixels).
@export var subtitle_width: float
## Distance of the line's bottom edge from the screen's bottom, with the HUD up and hidden.
@export var subtitle_bottom: float
@export var subtitle_bottom_hud_hidden: float
@export var subtitle_speaker_font_size: int
@export var subtitle_font_size: int
@export var subtitle_shadow_color: Color
@export var subtitle_shadow_offset: Vector2i
## Spread of the soft shadow (pixels).
@export var subtitle_shadow_size: int
## Seconds to fade in and out.
@export var subtitle_fade_in: float
@export var subtitle_fade_out: float

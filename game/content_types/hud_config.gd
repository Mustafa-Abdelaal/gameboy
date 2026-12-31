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
## A window lower than this many pixels switches the display to compact (CompactHud).
@export var compact_window_height: int
## In compact mode, smaller text is drawn at this size (in 1920 x 1080 layout pixels).
@export var compact_min_font_size: int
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
@export var rail_chip_size: Vector2
@export var rail_current_size: Vector2
@export var rail_gap: float
@export var rail_face_pad: float
## Width of the blue or red side strip on a chip's left edge.
@export var rail_strip_width: float
## Heroes show their name and bars on their bottom card only; no floating tag over the 3D model.
@export var party_tags_visible: bool
## Smallest font a long name may shrink to before it gets an ellipsis.
@export var min_fit_font_size: int
@export var rail_slide_time: float
@export var rail_font_size: int
@export var rail_letter_font_size: int
## The action value at the right end of a chip.
@export var rail_wait_font_size: int
@export var rail_ult_text: String  # the mark on an ultimate's extra entry
@export var rail_party_color: Color
@export var rail_enemy_color: Color
@export var rail_back_alpha: float

@export_group("Party cards")
@export var card_size: Vector2
@export var card_gap: float
@export var card_hp_height: float
@export var card_hp_font_size: int
@export var card_active_color: Color
@export var card_idle_border_color: Color
@export var card_dead_alpha: float
@export var ring_empty_color: Color
## Where things sit inside a card (pixels from its top-left): the face, the ultimate orb, the HP bar (the
## number goes right-aligned above it), the gold bar of the hero whose turn it is and the status chips.
@export var card_face_rect: Rect2
@export var card_orb_center: Vector2
@export var card_orb_size: float
@export var card_orb_rim: float
## How solid the energy still filling the orb is (0 to 1); a ready orb is fully solid.
@export var card_orb_fill_alpha: float
## The orb's key badge: its offset from the orb's middle, its width and the key's font size.
@export var card_badge_offset: Vector2
@export var card_badge_size: float
@export var card_badge_font_size: int
@export var card_hp_rect: Rect2
@export var card_hp_number_font_size: int
@export var card_turn_bar: Rect2
@export var card_chips_at: Vector2
## The status icons under a hero card's bar (also the target plate's): side, and how many before "+2".
@export var card_status_size: float
@export var card_status_max: int
## The small back-row card has room for fewer.
@export var back_card_status_max: int
## How far (pixels) the card of the hero whose turn it is rises.
@export var card_lift: float
@export var ult_pulse_time: float
@export var ult_glow_width: float
@export var ult_fill_line_width: float
## A band of light crosses the orb once when the ultimate becomes ready, takes
## ult_shine_time to cross, is ult_shine_width of the portrait wide and leans by ult_shine_lean of it.
@export var ult_shine_color: Color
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
## While a move is aimed, the blocks it would take fade out and back once in this many seconds (at least 1),
## down to toughness_preview_dim of the empty colour.
@export var toughness_preview_time: float
@export_range(0.0, 1.0) var toughness_preview_dim: float

@export_group("Action bar")
@export var action_gap: float
## The round move buttons sit inside this box of the 1920x1080 design screen (anchored to the bottom right);
## each button's middle is given on the same screen. In order: basic, light, heavy, signature.
@export var action_area: Rect2
@export var action_centers: PackedVector2Array
@export var swap_center: Vector2
## The one big button of an aimed ultimate, high enough that its cast key clears the key strip.
@export var aim_center: Vector2
## Button widths: plain and picked (bigger), the signature move's, Swap's, and the one aimed-ultimate button.
@export var action_diameter: float
@export var action_picked_diameter: float
@export var signature_diameter: float
@export var signature_picked_diameter: float
@export var swap_diameter: float
@export var aim_diameter: float
@export var action_grow_time: float
## Widest a move's name under its button may be before it shrinks.
@export var action_name_width: float
@export var action_detail_pad: float  # side margin and corner of the dark plate behind "One enemy | 2 hits"
## Added between the two lines of a long move name (negative pulls them together).
@export var action_name_line_gap: float
## The symbol's width as a share of the button's, how far below the middle the cost diamonds sit (share of the
## radius), the glow round a picked button, and the heavy rim's notches.
@export var action_icon_share: float
@export var cost_height_share: float
@export var action_glow_width: float
@export var action_notches: int
@export var action_notch_degrees: float
@export var action_font_size: int
@export var action_small_font_size: int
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
## Gamepad buttons (JoyButton numbers), laid out as in Star Rail: the moves in action_hotkeys' order, swap,
## and each front hero's ultimate, which only counts while the trigger `ult_pad_axis` is held.
@export var action_pad_buttons: PackedInt32Array
@export var swap_pad_button: int
@export var ult_pad_axis: int
@export var ult_pad_press: float  ## how far down the trigger counts as held, 0 to 1
@export var ult_pad_buttons: PackedInt32Array
## Keys that move the target pick left and right across the screen (the arrows always do too).
@export var target_prev_hotkeys: PackedStringArray
@export var target_next_hotkeys: PackedStringArray
## The key hint is a small light key cap in the button's corner: letters, cap, and the empty space around the letters.
@export var key_cap_text_color: Color
@export var key_cap_color: Color
@export var key_cap_padding: Vector2
@export var cost_dot_size: float
@export var cost_spend_color: Color
@export var cost_gain_color: Color
@export var tooltip_width: float
@export var tooltip_font_size: int
@export var action_line_width: float
@export var action_heavy_line_width: float
## Gap between the ultimate's outer and inner line.
@export var action_inner_line_gap: float

@export_group("Skill points")
@export var pip_size: float
## The skill points' row: its right end measured from the screen's right edge, its middle from the bottom, and
## the number in front of the diamonds. The line naming whose turn it is sits above it.
@export var pip_row_right: float
@export var pip_row_middle: float
@export var pip_number_font_size: int
## A spent diamond of the picked move blinks once in this many seconds; a move that cannot be paid shakes them.
@export var pip_blink_time: float
@export var pip_shake_time: float
@export var pip_shake_pixels: float
## Casting: the picked button shrinks to action_press_scale and back over action_press_time.
@export var action_press_time: float
@export var action_press_scale: float
## Toughness breaks: its blocks fly toughness_break_spread pixels apart over toughness_break_time (ease is
## Godot's ease() curve), and the plate shakes sideways toughness_shake_waves times.
@export var toughness_break_time: float
@export var toughness_break_spread: float
@export var toughness_break_ease: float
@export var toughness_shake_time: float
@export var toughness_shake_pixels: float
@export var toughness_shake_waves: float
## The key strip's gap to the bottom of the screen.
## While a move plays the hero cards go `quiet_card_drop` pixels down, the turn rail `quiet_rail_shift`
## left, both to `quiet_alpha`; seconds to leave and to come back (BattleHud.set_quiet).
@export var quiet_card_drop: float
@export var quiet_rail_shift: float
@export var quiet_alpha: float
@export var quiet_leave_time: float
@export var quiet_back_time: float
@export var strip_bottom: float
@export var pip_gap: float
@export var pip_filled_color: Color
@export var pip_empty_color: Color
@export var pip_flash_color: Color
@export var pip_pulse_time: float
@export var pip_pulse_scale: float

@export_group("Key strip")
@export var hint_font_size: int
@export var actor_font_size: int
## The key strip: what the keys and the mouse are called there, the words beside them, and the spacing.
## The number keys (ultimates) and the target keys come from the hotkey lists above.
@export var cast_hotkey: String
@export var back_hotkey: String
@export var cast_mouse: String
@export var back_mouse: String
@export var strip_target: String
@export var strip_cast: String
@export var strip_release: String
@export var strip_ultimate: String
@export var strip_back: String
@export var strip_cancel: String
@export var strip_menu: String
@export var strip_hero: String
@export var strip_swap: String
@export var strip_aiming_title: String
@export var strip_swap_title: String
@export var strip_gap: float
@export var strip_item_gap: float

@export_group("Target marks")
## The reticle on the picked target: a ring reticle_size across with two arrows pointing in, snapping in from
## reticle_snap_scale times that size over reticle_snap_time, with a dark edge so it reads on a bright floor.
## reticle_chest_height is where it sits, from the feet (0) to the head (1).
@export var reticle_size: float
@export var reticle_width: float
@export var reticle_arrow_size: float
@export var reticle_snap_time: float
@export var reticle_snap_scale: float
@export var reticle_edge_width: float
@export var reticle_edge_color: Color
@export var reticle_enemy_color: Color
@export var reticle_ally_color: Color
@export var reticle_chest_height: float
## The area of a body the mouse can hover: width as a share of its height, grown by pick_pad pixels.
@export var pick_width_share: float
@export var pick_pad: float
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
## The enemy plate: HP bar height, weakness icons (size, gap, most shown), class icon size, status icons (size,
## most shown before "+N"), and how wide a hero in front is taken to be (share of its height on screen).
@export var enemy_bar_height: float
@export var weakness_icon_size: float
@export var weakness_gap: float
@export var weakness_max: int
@export var class_icon_size: float
## Elements and classes (battle display slice 7): a weakness the picked move matches (size, glow), the others'
## opacity; the advantage arrow; the target plate's icons and the room they take from the name; where the
## red "this enemy has the advantage" arrow sits on a hero card.
@export var weakness_match_size: float
@export var weakness_glow_width: float
@export var weakness_glow_color: Color
@export var weakness_dim_alpha: float
@export var advantage_up_color: Color
@export var advantage_down_color: Color
@export var advantage_arrow_size: Vector2
@export var advantage_line_width: float
@export var advantage_font_size: int
@export var advantage_gap: float
@export var plate_icon_size: float
@export var plate_icons_width: float
@export var card_threat_position: Vector2
@export var enemy_status_size: float
@export var enemy_status_max: int
@export var tag_hero_width_share: float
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
## In a boss fight the banner sits in the left column: the x of its left edge (its y is banner_top_boss).
@export var banner_left_boss: float
## Height of the line in the actor's side colour under a move's name.
@export var banner_underline: int
## The move's total at the right edge (TotalCounter): its words, sizes, how far the words stand above the
## number, the gold streak under it, and how it slides out.
@export var total_caption: String
@export var total_caption_font_size: int
@export var total_font_size: int
@export var total_caption_lift: float
@export var total_streak_color: Color
@export var total_streak_height: float
@export var total_slide: float
@export var total_slide_time: float
@export var toast_accent_color: Color
@export var toast_color: Color

@export_group("Result panel")
## Metres the camera's picture slides sideways on a win (positive = the heroes move left on screen).
## The panel itself is in ResultScreenConfig.
@export var result_camera_shift: float

@export_group("Subtitles")
## Widest a subtitle line may be before it wraps (pixels).
@export var subtitle_width: float
## While the move buttons show: the line's width, and how far from the screen's right edge it must end.
@export var subtitle_bar_width: float
@export var subtitle_bar_right_margin: float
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

class_name UiStyle
extends Resource
## Look numbers shared by every menu screen (colors, motion times). Values: content/ui/ui_style.tres.

@export var accent := Color(0.96, 0.80, 0.45)
@export var danger := Color(0.92, 0.36, 0.32)
@export var success := Color(0.45, 0.86, 0.58)
@export var text_main := Color(0.93, 0.94, 0.98)
@export var text_dim := Color(0.62, 0.65, 0.76)
@export var bg_top := Color(0.07, 0.08, 0.14)
@export var bg_bottom := Color(0.13, 0.11, 0.20)
@export var mote_color := Color(0.98, 0.86, 0.55, 0.6)
@export var emblem_color := Color(0.96, 0.80, 0.45, 0.13)
@export var emblem_x := 0.66
@export var emblem_radius := 0.36
@export var emblem_spin := 0.08
@export var mote_count := 36
@export var mote_speed := 14.0
@export var hover_scale := 1.04
@export var hover_brightness := 1.14
@export var hover_time := 0.12
@export var accent_bar_width := 5.0
@export var press_scale: float  ## how small a pressed button gets for a moment
@export var press_time: float  ## down and back
@export var card_hover_lift: float  ## a hero card in battle rises this far under the mouse
@export var panel_in_time := 0.28
@export var panel_in_slide := 18.0
@export var stagger_step := 0.045
@export var fade_time := 0.18

@export_group("Dialogs")
@export var dialog_width: float
@export var dialog_padding: float
@export var dialog_gap: int
@export var dialog_title_size: int
@export var dialog_button_height: float
@export var dialog_button_size: int

@export var dialog_open_time: float
@export var dialog_open_curve: float
@export var dialog_slide: float
@export var dialog_band_color: Color
@export var dialog_band_tilt: float  ## how much the band's long edges climb from left to right
@export var dialog_band_line: float
@export var dialog_close_time: float  ## the dark shape snapping shut after its pop-up is gone
@export var dialog_side_color: Color
@export var dialog_side_width: float  ## of the sheet from the left (pause), at half its height
@export var pause_title_size: int
@export var pause_row_height: float

@export_group("Stamped word")
@export var stamp_size: int
@export var stamp_letter_time: float  ## one letter coming down
@export var stamp_letter_step: float  ## the wait between one letter and the next
@export var stamp_letter_grow: float  ## how big a letter starts
@export var stamp_echo_offset: Vector2  ## the second print behind the letters

@export_group("End of a battle")
@export var result_sheet_time: float
@export var result_sheet_slide: float  ## how far right the sheet starts
@export var result_side: float  ## from the rows to the window's right side, at half its height
@export var result_lead: float  ## from the sheet's leaning edge to the rows
@export var result_edge_width: float
@export var result_title_height: float
@export var result_row_height: float
@export var result_row_padding: float
@export var result_hero_height: float
@export var result_rows_at: float  ## when the first row under the title comes in
@export var result_row_step: float
@export var result_row_time: float
@export var result_row_slide: float
@export var result_count_time: float  ## the numbers counting up

@export_group("Options and controls list")
@export var section_heading_size: int
@export var row_text_size: int
@export var table_head_size: int
@export var table_what_width: float
@export var table_keys_width: float
@export var table_pad_width: float
@export var table_gap: Vector2i
@export var slider_width: float
@export var slider_step: float
@export var slider_value_width: float
@export var options_column_gap: int
@export var options_row_height: float
@export var options_title_size: int

@export_group("Leaning shapes")
@export var slant: float  ## sideways pixels for each pixel of height
@export var strip_color: Color
@export var strip_edge_width: float

@export_group("Change of screen")
@export var wipe_cover_time: float
@export var wipe_hold_time: float
@export var wipe_reveal_time: float
@export var wipe_cover_curve: float  ## above 1 starts slower and ends faster
@export var wipe_reveal_curve: float  ## above 1 starts faster and ends slower
@export var wipe_max_step: float  ## the most one slow frame may move it, in seconds
@export var wipe_color: Color
@export var wipe_second_color: Color
@export var wipe_band_color: Color  ## the leaning bands on the sheet, so a covered screen is not plain dark
@export var wipe_band_width: float
@export var wipe_band_speed: float  ## pixels a second they drift
@export var wipe_stripe_width: float
@export var wipe_second_width: float

@export_group("Highlight bar")
@export var highlight_time: float
@export var highlight_lead_curve: float
@export var highlight_lag_curve: float
@export var highlight_text: Color
@export var highlight_shift: float
@export var highlight_rest: float  ## how strong the bar stays while a box has the focus
@export var highlight_overhang: float
@export var highlight_tail_gap: float
@export var highlight_tail_width: float
@export var highlight_shadow_offset: Vector2
@export var highlight_shadow_alpha: float
@export var highlight_flash_time: float
@export var highlight_flash_grow: float
@export var highlight_shine_every: float  ## seconds between two crossings of the light
@export var highlight_shine_rest: float  ## the light crosses in one part of this many
@export var highlight_shine_width: float
@export var highlight_shine_alpha: float

@export_group("Backdrop")
@export var backdrop_tint: Color
@export var tint_time: float
@export var glow_at: Vector2
@export var glow_strength: float
@export var glow_tightness: float
@export var band_strength: float
@export var band_speed: float
@export var nudge_size: float
@export var nudge_time: float

@export_group("Ghost word")
@export var ghost_color: Color
@export var ghost_size: int
@export var ghost_tilt: float  ## in radians, climbing to the right
@export var ghost_out_time: float
@export var ghost_in_time: float
@export var ghost_slide: float

@export_group("Entrance")
@export var enter_time: float
@export var enter_step: float
@export var enter_slide: float
@export var enter_wait_frames: int

@export_group("Drift")  ## between the screens of the menu place (UiDrift)
@export var drift_out_time: float
@export var drift_slide: float
@export var drift_list_delay: float  ## after the scene is changed: title and list
@export var drift_side_delay: float  ## then the side columns
@export var drift_hint_delay: float  ## then the key hints
@export var drift_step: float  ## between two pieces of one group
@export var drift_enter_time: float

@export_group("Main menu")
@export var hero_closeness: float  ## 1 is the whole body, more stands closer
@export var hero_fade_from: float
@export var hero_slide: float
@export var hero_slide_time: float
@export var explain_slide: float  ## the explaining line jumps in from this far
@export var entry_tints: Dictionary[String, Color]  ## the backdrop's color for each entry, by its text

const PATH := "res://content/ui/ui_style.tres"  # loaded on first use (a preload would loop back into this script)
static var _cached: UiStyle


## After a content reload: the next call reads the new file (Content.reload).
static func forget() -> void:
	_cached = null


static func get_style() -> UiStyle:
	if _cached == null:
		_cached = load(PATH) as UiStyle
	return _cached

@export_group("Key hints")
@export var hint_size: int  ## the keys and their words
@export var hint_gap: int  ## between two pairs

@export_group("Behind a pop-up")
@export var blur_level: float  ## which smaller copy of the picture is read: higher is blurrier
@export var blur_spread: float  ## pixels between the nine points that are averaged
@export var blur_mix: float  ## 0 to 1: how much of bg_top is mixed in

@export_group("Main menu life")
@export var menu_ghost_alpha: float  ## the big faint word on the main menu
@export var menu_name_size: int  ## the leader's name, bottom right
@export var menu_element_side: float
@export var menu_developer_size: int  ## the developer buttons, bottom left
@export var menu_developer_alpha: float
@export var menu_fade_time: float  ## the lists fade while a question is open
@export var squad_ready_wait: float  ## seconds on Battle before the squad's models are read
@export var hero_alive_first: float  ## seconds without a press before the leader moves
@export var hero_alive_every: float  ## and then again every so often
@export var hero_alive_blend: float

@export_group("Choice cards")
@export var card_size: Vector2
@export var card_gap: int
@export var card_picture_height: float
@export var card_name_size: int
@export var card_line_size: int
@export var card_frame_width: float
@export var card_bright: float  ## the chosen card's picture
@export var card_dim: float  ## how much darker the other is
@export var card_grow: float  ## the chosen card
@export var card_grow_time: float
@export var card_in_delay: float
@export var card_in_step: float
@export var card_in_slide: float
@export var card_in_time: float
@export var card_bottom: float  ## pixels under the cards

@export_group("Start of the game")
@export var first_fade_time: float  ## the first picture comes up from black

@export_group("Team select line-up")
@export var lineup_wait: float  ## after the last pick, before the line-up opens
@export var lineup_fade: float  ## the roster and panels go
@export var lineup_roster_after: float  ## the roster comes back this long after a hero is chosen
@export var lineup_name_size: int
@export var lineup_name_gap: float  ## pixels from the feet down to the name
@export var lineup_spot: Vector2  ## the part of the screen over each hero that can be pressed
@export var lineup_line_time: float
@export var lineup_line_size: Vector2  ## the gold line under the chosen hero's feet
@export var lineup_battle_bottom: float  ## "Battle" button: from the foot of the screen
@export var pick_flash_time: float  ## a picked hero lights up
@export var pick_clip_blend: float
@export var pick_leave_time: float  ## a removed hero turns to light and goes
@export var stamp_scale: float  ## the number stamps onto the tile from this size
@export var stamp_time: float
@export var start_frame_width: float  ## the white frame of the chosen Start button
@export var start_grow: float

@export_group("A battle won and lost")
@export var result_word_appear: float
@export var result_word_grow: float  ## how big VICTORY starts
@export var result_word_shrink_time: float
@export var result_word_move_at: float  ## when it leaves the middle for its place
@export var result_word_move_time: float
@export var result_streak_run: float  ## the line of light has crossed the screen
@export var result_streak_gone: float
@export var result_streak_height: float
@export var result_rows_at_won: float
@export var result_row_step_won: float  ## between two rows, won or lost
@export var result_buttons_at: float  ## the buttons of a won battle
@export var result_rows_at_lost: float
@export var result_defeat_fade: float  ## DEFEAT fading in
@export var result_defeat_color: Color
@export var result_defeat_echo: Color
@export var result_echo_alpha: float
@export var defeat_time: float  ## the colours drain before the panel
@export var defeat_grey: float  ## the share of colour taken away
@export var defeat_back: float  ## metres the camera steps back
@export var defeat_hud_fade: float

@export_group("Choices in battle")  ## "who steps in" and the wave's reward (BattleChoice)
@export var choice_card_size: Vector2
@export var choice_gap: int
@export var choice_heading_size: int
@export var choice_title_size: int
@export var choice_text_size: int
@export var choice_padding: int  ## inside the band, above and below; inside a card
@export var choice_picture_size: float
@export var choice_hp_size: Vector2  ## the HP bar on a hero's card
@export var choice_hp_color: Color
@export var choice_card_color: Color
@export var choice_frame_width: int
@export var choice_in_step: float
@export var choice_in_time: float
@export var choice_rise: float
@export var choice_grow: float  ## the chosen card
@export var choice_grow_time: float
@export var choice_bright: float
@export var choice_dim: float  ## the brightness of the cards not chosen
@export var choice_reward_icons: Dictionary[String, Texture2D]  ## by what a reward changes

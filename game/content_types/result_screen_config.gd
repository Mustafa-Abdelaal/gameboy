class_name ResultScreenConfig
extends Resource
## How the screens at the end of a battle look and what they say (Victory, Defeat). The values live in
## content/presentation/result_screen.tres. Sizes are in design pixels (1920x1080 at 16:9), times in
## seconds. The shared HUD colors (panel, text, outline) come from HudConfig. Class: ResultPanel.

@export var id: StringName

@export_group("Texts")
@export var victory_title: String
@export var defeat_title: String
## The title of an endless run the player ended with Give up.
@export var gave_up_title: String
@export var turns_text: String
@export var damage_text: String
@export var top_hero_text: String
## The button after a won battle, and the one that goes on in a node-map run.
@export var continue_text: String
## The two buttons after a lost battle.
@export var retry_text: String
@export var quit_text: String
## The three buttons after an endless run.
@export var play_again_text: String
@export var change_squad_text: String
@export var main_menu_text: String

@export_group("Panel")
## Where the panel's part of the screen starts, as a share of the width. The heroes stand left of it.
@export_range(0.0, 1.0) var area_left: float
@export var width: float
@export var padding: Vector2
@export var row_gap: int
@export var dim_color: Color
@export var title_font_size: int
@export var rule_size: Vector2
## The lines under the title: waves cleared, enemies defeated, best run, gold.
@export var info_font_size: int

@export_group("Numbers")
@export var number_name_font_size: int
@export var number_font_size: int
@export var number_color: Color
## The band behind each number.
@export var number_band_color: Color
@export var number_band_padding: Vector2

@export_group("Top hero")
@export var portrait_size: float
@export var hero_card_color: Color
@export var hero_card_padding: float
@export var hero_card_gap: int
@export var hero_caption_font_size: int
@export var hero_name_font_size: int
@export var hero_damage_font_size: int

@export_group("Buttons")
@export var button_height: float
@export var button_font_size: int
## The mark on the chosen button: a fill, a border and a bar at its left edge.
@export var chosen_fill_color: Color
@export var chosen_border_color: Color
@export var chosen_border_width: int
@export var chosen_bar_width: int

@export_group("Times")
## How long the panel and each of its rows take to appear.
@export var in_time: float
## How far below its place the panel starts.
@export var slide: float
## The wait between one row and the next.
@export var row_stagger: float
## How long the numbers count up from 0.
@export var count_time: float

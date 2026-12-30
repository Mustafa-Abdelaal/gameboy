class_name ResultScreenConfig
extends Resource
## How the screens at the end of a battle look and what they say (Victory, Defeat). The values live in
## content/presentation/result_screen.tres. Sizes are in design pixels (1920x1080 at 16:9). The sheet, the
## big title and all times are menu look: UiStyle, the `result_*` and `stamp_*` values. Class: ResultPanel.

@export var id: StringName

@export_group("Texts")
@export var victory_title: String
@export var defeat_title: String
## The title of an endless run the player ended with Give up.
@export var gave_up_title: String
@export var turns_text: String
@export var damage_text: String
@export var top_hero_text: String
## The button that goes on in a node-map run.
@export var continue_text: String
## In place of Play again after a lost battle.
@export var retry_text: String
## The three buttons after a battle outside a node-map run.
@export var play_again_text: String
@export var change_squad_text: String
@export var main_menu_text: String

@export_group("Panel")
## The width of the rows. The heroes stand left of them.
@export var width: float
@export var row_gap: int
@export var dim_color: Color

@export_group("Numbers")
@export var number_name_font_size: int
@export var number_font_size: int
@export var number_color: Color
## The leaning strip behind each number.
@export var number_band_color: Color

@export_group("Top hero")
@export var title_height: float  ## room for the stamped word
@export var line_height: float  ## a row with a name and a number
@export var hero_name_width: float  ## a longer name is drawn smaller
@export var bar_height: float
@export var bar_color: Color
@export var bar_back_color: Color
@export var fallen_bar_color: Color
## Rows that fit down the sheet. With a back row the ones who dealt the most are listed.
@export var hero_rows := 0
@export var fallen_shade: float  ## how bright a fallen hero's grey picture is
@export var best_line_width: float
@export var portrait_size: float
@export var hero_card_color: Color
@export var hero_card_gap: int
@export var hero_caption_font_size: int
@export var hero_name_font_size: int
@export var hero_damage_font_size: int

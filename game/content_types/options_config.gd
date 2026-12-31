class_name OptionsConfig
extends Resource
## What the Options screen offers. One file: content/options/options.tres.

@export var id: StringName
## The window sizes in the size picker.
@export var window_sizes: Array[Vector2i] = []
## Starting volumes (0..1) until the player moves a slider.
@export_range(0.0, 1.0) var default_master_volume: float = 1.0  # tune-ok
@export_range(0.0, 1.0) var default_music_volume: float = 0.6  # tune-ok
@export_range(0.0, 1.0) var default_sfx_volume: float = 0.8  # tune-ok
## How big the 3D picture is drawn, then shrunk to the screen, while "Sharper picture" is on.
@export var sharp_picture_scale: float = 1.0  # tune-ok

@export_group("Options screen")
@export var tab_names: PackedStringArray
## The line under the rows about the chosen setting, by the setting's node name.
@export var explain: Dictionary[String, String]
@export var title_size: int
@export var tab_size: int
@export var tab_gap: int
@export var tab_line_height: float
@export var tab_line_time: float
@export var tab_out_time: float
@export var tab_in_time: float
@export var tab_slide: float
@export var row_width: float
@export var row_height: float
## Between two rows, and between the blocks (title, tabs, rows, explaining line, buttons, key hints).
@export var row_gap: int
@export var block_gap: int
## Room inside a row, left of its name and right of its value.
@export var row_inset: float
@export var name_size: int
## Between a slider or a size and what stands right of it.
@export var value_gap: int
@export var slider_width: float
@export var number_width: float
@export var arrow_size: float
## The tabs, "Reset to defaults" and "Close".
@export var button_height: float
@export var button_text_size: int
@export var explain_size: int
@export var line_color: Color
@export var line_height: float
@export var icon_size: int
@export var switch_size: Vector2
@export var switch_inset: float
@export var switch_time: float
@export var controls_text_size: int
@export var controls_row_gap: int
@export var controls_column_gap: int
@export var controls_half_gap: int

@export_group("Pause")
@export var portrait_size: float
@export var hero_name_size: int
@export var wave_size: int
@export var hero_gap: int
@export var hp_bar_height: float
@export var squad_delay: float
@export var squad_step: float
@export var squad_slide: float
@export var hud_out_time: float
@export var hud_in_time: float
@export var fallen_brightness: float

@export_group("Questions")
## A question listed here gets this line under it and its two answers side by side.
@export var question_lines: Dictionary[String, String]
@export var question_title_size: int
@export var answer_width: float
@export var answer_gap: int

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
@export var panel_in_time := 0.28
@export var panel_in_slide := 18.0
@export var stagger_step := 0.045
@export var fade_time := 0.18
@export var fade_hold := 0.05

@export_group("Dialogs")
@export var dialog_dim: Color
@export var dialog_width: float
@export var dialog_padding: float
@export var dialog_gap: int
@export var dialog_title_size: int
@export var dialog_button_height: float
@export var dialog_button_size: int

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

const PATH := "res://content/ui/ui_style.tres"  # loaded on first use (a preload would loop back into this script)
static var _cached: UiStyle


static func get_style() -> UiStyle:
	if _cached == null:
		_cached = load(PATH) as UiStyle
	return _cached

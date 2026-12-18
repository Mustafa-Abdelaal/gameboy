class_name ResultPanel
extends Control
## The end-of-fight panel (Victory, Defeat) of battle.tscn. It takes its look from the HudConfig like the
## rest of the battle HUD (cut-corner panel, the result's colour on the title, border and line) and eases
## in. Texts and buttons belong to battle.gd.

@onready var _dim: ColorRect = $Dim
@onready var _area: Control = $Center
@onready var _panel: PanelContainer = $Center/Panel
@onready var _rows: VBoxContainer = $Center/Panel/VBox
@onready var _title: Label = $Center/Panel/VBox/ResultLabel
@onready var _rule: ColorRect = $Center/Panel/VBox/Rule
@onready var _stats: Label = $Center/Panel/VBox/StatsLabel
var _tween: Tween


## Shows the panel in `accent`. Without `animate` it is there at once (autoplay, captures).
func open(hud: HudConfig, accent: Color, animate: bool) -> void:
	_style(hud, accent)
	_reset()
	visible = true
	if not animate:
		return
	_dim.modulate.a = 0.0
	_area.modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_dim, "modulate:a", 1.0, hud.result_in_time)
	_tween.tween_property(_area, "modulate:a", 1.0, hud.result_in_time)
	_tween.tween_property(_area, "position:y", 0.0, hud.result_in_time).from(hud.result_slide) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var delay := 0.0
	for row: Control in _rows.get_children():
		if not row.visible:
			continue
		row.modulate.a = 0.0
		delay += hud.result_row_stagger
		_tween.tween_property(row, "modulate:a", 1.0, hud.result_in_time).set_delay(delay)


func close() -> void:
	_reset()
	visible = false


func _reset() -> void:
	if _tween != null:
		_tween.kill()
	_dim.modulate.a = 1.0
	_area.modulate.a = 1.0
	_area.offset_top = 0.0
	_area.offset_bottom = 0.0
	for row: Control in _rows.get_children():
		row.modulate.a = 1.0


func _style(hud: HudConfig, accent: Color) -> void:
	_dim.color = hud.result_dim_color
	_area.set_anchor_and_offset(SIDE_LEFT, hud.result_area_left, 0.0)
	var box := HudKit.panel_style(hud, hud.panel_color, accent)
	box.content_margin_left = hud.result_padding.x
	box.content_margin_right = hud.result_padding.x
	box.content_margin_top = hud.result_padding.y
	box.content_margin_bottom = hud.result_padding.y
	_panel.add_theme_stylebox_override("panel", box)
	_rows.custom_minimum_size.x = hud.result_width
	_rows.add_theme_constant_override("separation", hud.result_row_gap)
	_title.add_theme_font_size_override("font_size", hud.result_title_font_size)
	_title.add_theme_color_override("font_color", accent)
	_title.add_theme_color_override("font_outline_color", hud.outline_color)
	_title.add_theme_constant_override("outline_size", hud.outline_size)
	_rule.color = accent
	_rule.custom_minimum_size = hud.result_rule_size
	_stats.add_theme_font_size_override("font_size", hud.result_stats_font_size)
	_stats.add_theme_color_override("font_color", hud.dim_text_color)
	for button: Button in _rows.find_children("*", "Button", false, false):
		button.custom_minimum_size.y = hud.result_button_height
		button.add_theme_font_size_override("font_size", hud.result_button_font_size)

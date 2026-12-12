class_name TurnEntry
extends PanelContainer
## One box in the turn-order strip: a unit's name on its skin color. The
## unit whose turn it is now gets a colored border.

@onready var _label: Label = %NameLabel


func setup(unit: Combatant, is_current: bool, config: BattlePresentationConfig) -> void:
	_label.text = unit.display_name + (" (back)" if unit.in_back_row else "")
	var style := (get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	style.bg_color = unit.skin.placeholder_color.darkened(config.turn_strip_darken) if unit.skin != null else config.turn_strip_fallback_color
	style.border_color = config.actor_ring_color if is_current else Color.TRANSPARENT
	add_theme_stylebox_override("panel", style)

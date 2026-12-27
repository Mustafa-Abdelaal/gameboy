class_name ClassMark
extends Control
## An enemy's class icon with the advantage arrow hanging on its left, so neither the HP bar beside it
## nor the layout moves when the arrow comes and goes.

var badge: AttributeBadge
var arrow: AdvantageArrow
var _hud: HudConfig


func setup(hud: HudConfig, id: StringName) -> void:
	_hud = hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	custom_minimum_size = Vector2.ONE * hud.class_icon_size
	visible = not id.is_empty()
	if not id.is_empty():
		badge = AttributeBadge.make(id, hud.class_icon_size)
		badge.size = custom_minimum_size
		add_child(badge)
	arrow = AdvantageArrow.new()
	arrow.setup(hud)
	add_child(arrow)


func set_multiplier(multiplier: float) -> void:
	arrow.set_value(multiplier)
	arrow.position = Vector2(-arrow.size.x - _hud.advantage_gap, (_hud.class_icon_size - arrow.size.y) / 2.0)  # tune-ok
	visible = badge != null or arrow.visible

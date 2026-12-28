class_name WeaknessRow
extends HBoxContainer
## The elements an enemy is weak to, as a row of icons. While a move is picked, the icons the move's
## elements match grow and glow and the others fade (docs/plans/ui-battle-hud.md, part 10).

var _hud: HudConfig


## One icon and the glow behind it.
class Mark extends Control:
	var badge: AttributeBadge
	var lit := false
	var _hud: HudConfig

	func setup(hud: HudConfig, id: StringName) -> void:
		_hud = hud
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge = AttributeBadge.make(id, hud.weakness_icon_size)
		add_child(badge)
		resize(hud.weakness_icon_size)

	func resize(side: float) -> void:
		custom_minimum_size = Vector2.ONE * side
		badge.custom_minimum_size = custom_minimum_size
		badge.size = custom_minimum_size
		badge.queue_redraw()
		queue_redraw()

	func _draw() -> void:
		if lit:
			draw_circle(custom_minimum_size / 2.0, custom_minimum_size.x / 2.0 + _hud.weakness_glow_width, _hud.weakness_glow_color)  # tune-ok


func setup(hud: HudConfig, ids: Array[StringName]) -> void:
	_hud = hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", int(hud.weakness_gap))
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for id in ids.slice(0, hud.weakness_max):
		var mark := Mark.new()
		mark.setup(hud, id)
		add_child(mark)
	visible = get_child_count() > 0


## `picking` with the picked move's `elements`; false puts every icon back to normal.
func set_match(picking: bool, elements: Array[StringName] = []) -> void:
	for mark: Mark in get_children():
		var lit := picking and elements.has(mark.badge.id)
		mark.modulate.a = _hud.weakness_dim_alpha if picking and not lit else 1.0
		if lit != mark.lit:
			mark.lit = lit
			mark.resize(_hud.weakness_match_size if lit else _hud.weakness_icon_size)

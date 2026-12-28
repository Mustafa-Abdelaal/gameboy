class_name RunMapView
extends ScrollContainer
## The node map as a reusable strip, left to right. The nodes you may pick next are highlighted;
## clicking one emits node_chosen(id). It never changes the run: the screen decides what to do.
## Sizes come from the HubPresentationConfig.

signal node_chosen(id: int)

var _state: RunState
var _cfg: HubPresentationConfig
var _canvas: Control
var _buttons: Dictionary = {}  # node id -> Button
var _focus: Button


func setup(run: RunState, config: HubPresentationConfig) -> void:
	_state = run
	_cfg = config
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rows := 1
	for layer in run.map.layers:
		rows = maxi(rows, layer.size())
	var width := _cfg.map_column_width * run.map.layers.size() + _cfg.map_column_width * 0.3
	var height := _cfg.map_row_height * rows
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(width, height)
	add_child(_canvas)
	var available: Array[int] = []
	for n in run.available_nodes():
		available.append(n.id)
	for li in run.map.layers.size():
		var layer: Array = run.map.layers[li]
		var top := (height - _cfg.map_row_height * layer.size()) / 2.0 + (_cfg.map_row_height - _cfg.map_button_size.y) / 2.0
		for i in layer.size():
			var node := run.map.node(layer[i])
			var b := Button.new()
			b.text = node.map_label()
			b.add_theme_font_size_override("font_size", _cfg.map_font_size)
			b.size = _cfg.map_button_size
			b.custom_minimum_size = _cfg.map_button_size
			b.position = Vector2(_cfg.map_column_width * 0.15 + li * _cfg.map_column_width, top + i * _cfg.map_row_height)
			_style(b, node, available.has(node.id))
			_canvas.add_child(b)
			_buttons[node.id] = b
			if available.has(node.id):
				b.pressed.connect(func() -> void: node_chosen.emit(node.id))
				if _focus == null:
					_focus = b
	_canvas.draw.connect(_draw_links)
	if _focus != null:
		_focus.grab_focus.call_deferred()
		set_deferred("scroll_horizontal", maxi(int(_focus.position.x - _cfg.map_column_width), 0))


func _kind_color(node: RunNode) -> Color:
	match node.kind:
		RunNode.Kind.EASY_FIGHT:
			return Color(0.25, 0.45, 0.30)
		RunNode.Kind.HARD_FIGHT:
			return Color(0.60, 0.25, 0.22)
		RunNode.Kind.REWARD:
			return Color(0.60, 0.50, 0.15)
	return Color(0.45, 0.20, 0.55)  # boss


func _style(b: Button, node: RunNode, is_available: bool) -> void:
	var color := _kind_color(node)
	var cleared := _state.current_node >= 0 and node.layer <= _state.current().layer
	var sb := StyleBoxFlat.new()
	sb.skew = Vector2(UiStyle.get_style().slant, 0.0)
	sb.set_border_width_all(4 if is_available else 1)  # tune-ok: look only
	sb.border_color = Color.WHITE if is_available else Color(1, 1, 1, 0.25)
	sb.bg_color = color if is_available else color.darkened(0.55)
	if cleared:
		sb.bg_color = color.darkened(0.8)
		b.modulate = Color(1, 1, 1, 0.5)
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state_name, sb)
	var focus: StyleBoxFlat = sb.duplicate()  # keyboard focus: a thick accent border
	focus.set_border_width_all(6)  # tune-ok: look only
	focus.border_color = UiStyle.get_style().accent
	b.add_theme_stylebox_override("focus", focus)
	b.set_meta("no_fx", true)  # no straight accent bar on a leaning node
	if is_available:
		b.add_theme_stylebox_override("hover", focus)
	b.disabled = not is_available
	if _state.current_node == node.id:
		b.text += " (done)"


func _draw_links() -> void:
	var size := _cfg.map_button_size
	for node in _state.map.nodes:
		for next_id in node.next:
			var a: Button = _buttons[node.id]
			var b: Button = _buttons[next_id]
			var on_path := _state.current_node == node.id
			_canvas.draw_line(a.position + Vector2(size.x, size.y / 2.0), b.position + Vector2(0, size.y / 2.0), Color(1, 1, 1, 0.8 if on_path else 0.3), _cfg.map_link_width)  # tune-ok: look only

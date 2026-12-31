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
var _ready_ids: Array[int] = []

const ICONS := {RunNode.Kind.EASY_FIGHT: "sword", RunNode.Kind.HARD_FIGHT: "swords", RunNode.Kind.REWARD: "gift", RunNode.Kind.BOSS: "crown"}


func setup(run: RunState, config: HubPresentationConfig) -> void:
	_state = run
	_cfg = config
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_canvas = Control.new()
	add_child(_canvas)
	var available: Array[int] = []
	for n in run.available_nodes():
		available.append(n.id)
	for li in run.map.layers.size():
		for id: int in run.map.layers[li]:
			var node := run.map.node(id)
			var b := Button.new()
			b.name = "Node_%d" % id
			b.text = node.kind_label() + (" + shop" if node.has_item_shop else "")
			b.icon = MenuGlyph.texture(ICONS[node.kind], _cfg.map_icon_size)
			b.add_theme_font_size_override("font_size", _cfg.map_font_size)
			var size := _node_size(node)
			b.custom_minimum_size = size
			b.size = size
			_style(b, node, available.has(node.id))
			_canvas.add_child(b)
			_buttons[node.id] = b
			if available.has(node.id):
				_ready_ids.append(node.id)
				b.pressed.connect(func() -> void: node_chosen.emit(node.id))
				if _focus == null:
					_focus = b
	_canvas.draw.connect(_draw_links)
	resized.connect(_layout)
	_layout()
	if _focus != null:
		_focus.grab_focus.call_deferred()


## The layers share the whole width; a long map never gets narrower than the config's column and scrolls.
func _layout() -> void:
	var column := maxf(_cfg.map_column_width, size.x / _state.map.layers.size())
	var rows := 1
	for layer in _state.map.layers:
		rows = maxi(rows, layer.size())
	var height := _cfg.map_row_height * rows
	_canvas.custom_minimum_size = Vector2(column * _state.map.layers.size(), height)
	for li in _state.map.layers.size():
		var layer: Array = _state.map.layers[li]
		for i in layer.size():
			var b: Button = _buttons[layer[i]]
			var middle := Vector2(column * (li + 0.5), (height - _cfg.map_row_height * layer.size()) / 2.0 + _cfg.map_row_height * (i + 0.5))
			b.position = middle - b.size / 2.0
	_canvas.queue_redraw()
	if _focus != null:
		set_deferred("scroll_horizontal", maxi(int(_focus.position.x - column), 0))


func _process(_delta: float) -> void:
	if not _ready_ids.is_empty():
		_canvas.queue_redraw()


func _node_size(node: RunNode) -> Vector2:
	return _cfg.map_button_size * _cfg.map_boss_scale if node.kind == RunNode.Kind.BOSS else _cfg.map_button_size


func _kind_color(node: RunNode) -> Color:
	match node.kind:
		RunNode.Kind.EASY_FIGHT:
			return _cfg.map_easy_color
		RunNode.Kind.HARD_FIGHT:
			return _cfg.map_hard_color
		RunNode.Kind.REWARD:
			return _cfg.map_reward_color
	return _cfg.map_boss_color


func _style(b: Button, node: RunNode, is_available: bool) -> void:
	var color := _kind_color(node)
	var cleared := _state.current_node >= 0 and node.layer <= _state.current().layer
	var sb := StyleBoxFlat.new()
	sb.skew = Vector2(UiStyle.get_style().slant, 0.0)
	sb.set_border_width_all(4 if is_available else 1)  # tune-ok: look only
	sb.border_color = _cfg.map_ready_color if is_available else Color(1, 1, 1, 0.25)
	sb.bg_color = color if is_available else color.darkened(0.55)
	if cleared:
		sb.bg_color = color.darkened(0.8)
		b.modulate = Color(1, 1, 1, 0.5)
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state_name, sb)
	var focus: StyleBoxFlat = sb.duplicate()  # keyboard and gamepad focus: a thick white border
	focus.set_border_width_all(6)  # tune-ok: look only
	focus.border_color = Color.WHITE
	b.add_theme_stylebox_override("focus", focus)
	b.set_meta("no_fx", true)  # no straight accent bar on a leaning node
	if is_available:
		b.add_theme_stylebox_override("hover", focus)
	b.disabled = not is_available
	b.focus_mode = Control.FOCUS_ALL if is_available else Control.FOCUS_NONE
	if _state.current_node == node.id:
		b.text += " (done)"


## The lines between the nodes, and a pulsing arrow before each node that can be fought now.
func _draw_links() -> void:
	for node in _state.map.nodes:
		for next_id in node.next:
			var a: Button = _buttons[node.id]
			var b: Button = _buttons[next_id]
			var on_path := _state.current_node == node.id
			_canvas.draw_line(a.position + Vector2(a.size.x, a.size.y / 2.0), b.position + Vector2(0, b.size.y / 2.0), Color(1, 1, 1, 0.8 if on_path else 0.3), _cfg.map_link_width)  # tune-ok: look only
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU / _cfg.map_pulse_seconds)  # tune-ok: a wave from 0 to 1
	var arrow := _cfg.map_ready_arrow
	for id in _ready_ids:
		var b: Button = _buttons[id]
		var tip := b.position + Vector2(-beat * arrow.x / 2.0, b.size.y / 2.0)
		_canvas.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-arrow.x, -arrow.y / 2.0), tip + Vector2(-arrow.x, arrow.y / 2.0)]), _cfg.map_ready_color)

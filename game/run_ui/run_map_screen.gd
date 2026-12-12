class_name RunMapScreen
extends RunScreen
## The node map, left to right. Pick one highlighted node; it opens by kind (fight, shop, rest).

const COL_W := 190  # tune-ok: layout only
const ROW_H := 110
const BTN := Vector2(150, 84)

var _canvas: Control
var _buttons: Dictionary = {}  # node id -> Button
var _scroll: ScrollContainer


func _build() -> void:
	if state.is_finished():
		SaveStore.delete_run()
		_go(RunSession.OVER_SCENE)
		return
	RunSession.save()
	_root.add_child(_top_bar())
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root.add_child(_scroll)
	var rows := 1
	for layer in state.map.layers:
		rows = maxi(rows, layer.size())
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(COL_W * state.map.layers.size() + 40, ROW_H * rows + 40)  # tune-ok
	_scroll.add_child(_canvas)
	var available: Array[int] = []
	for n in state.available_nodes():
		available.append(n.id)
	var focus: Button
	for li in state.map.layers.size():
		var layer: Array = state.map.layers[li]
		var top := (ROW_H * rows - ROW_H * layer.size()) / 2.0 + 20  # tune-ok
		for i in layer.size():
			var node := state.map.node(layer[i])
			var b := _button(node.kind_label(), 24)  # tune-ok
			b.custom_minimum_size = BTN
			b.size = BTN
			b.position = Vector2(20 + li * COL_W, top + i * ROW_H)  # tune-ok
			_style(b, node, available.has(node.id))
			_canvas.add_child(b)
			_buttons[node.id] = b
			if available.has(node.id):
				b.pressed.connect(_choose.bind(node.id))
				if focus == null:
					focus = b
	_canvas.draw.connect(_draw_links)
	if focus != null:
		focus.grab_focus()
		_scroll.set_deferred("scroll_horizontal", maxi(int(focus.position.x) - 200, 0))  # tune-ok
	var menu := _button("Save and quit (main menu)", 24, Vector2(300, 56))  # tune-ok
	menu.size_flags_horizontal = Control.SIZE_SHRINK_END
	menu.pressed.connect(func() -> void:
		RunSession.clear()
		_go(RunSession.MENU_SCENE))
	_root.add_child(menu)


func _kind_color(node: RunNode) -> Color:
	match node.kind:
		RunNode.Kind.EASY_FIGHT:
			return Color(0.25, 0.45, 0.30)
		RunNode.Kind.HARD_FIGHT:
			return Color(0.60, 0.25, 0.22)
		RunNode.Kind.SHOP:
			return Color(0.60, 0.50, 0.15)
		RunNode.Kind.REST:
			return Color(0.20, 0.40, 0.60)
	return Color(0.45, 0.20, 0.55)  # boss


func _style(b: Button, node: RunNode, is_available: bool) -> void:
	var color := _kind_color(node)
	var cleared := state.current_node >= 0 and node.layer <= state.current().layer
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(8)  # tune-ok
	sb.set_border_width_all(4 if is_available else 1)  # tune-ok
	sb.border_color = Color.WHITE if is_available else Color(1, 1, 1, 0.25)
	sb.bg_color = color if is_available else color.darkened(0.55)
	if cleared:
		sb.bg_color = color.darkened(0.8)
		b.modulate = Color(1, 1, 1, 0.5)
	for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state_name, sb)
	b.disabled = not is_available
	if state.current_node == node.id:
		b.text += "\n(done)"


func _draw_links() -> void:
	for node in state.map.nodes:
		for next_id in node.next:
			var a: Button = _buttons[node.id]
			var b: Button = _buttons[next_id]
			var on_path := state.current_node == node.id
			_canvas.draw_line(a.position + Vector2(BTN.x, BTN.y / 2.0), b.position + Vector2(0, BTN.y / 2.0), Color(1, 1, 1, 0.8 if on_path else 0.3), 3.0)  # tune-ok


func _choose(id: int) -> void:
	if not state.choose_node(id):
		return
	match state.current().kind:
		RunNode.Kind.SHOP:
			_go(RunSession.SHOP_SCENE)
		RunNode.Kind.REST:
			_go(RunSession.REST_SCENE)
		_:
			_go(RunSession.BATTLE_SCENE)


func _auto_step() -> void:
	var nodes := state.available_nodes()
	if not nodes.is_empty():
		_choose(nodes[0].id)

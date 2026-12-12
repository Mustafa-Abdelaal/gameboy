class_name RunRestScreen
extends RunScreen
## A rest stop: pick one of the cards (a heal or a squad upgrade). That closes the node.


func _build() -> void:
	_root.add_child(_top_bar())
	_root.add_child(_label("Rest: pick one", 56, HORIZONTAL_ALIGNMENT_CENTER))  # tune-ok
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)  # tune-ok
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(row)
	var first: Button
	for card in state.rest_cards():
		var b := _button("%s\n\n%s" % [card.title, card.description], 26, Vector2(300, 240))  # tune-ok
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(_pick.bind(card))
		row.add_child(b)
		if first == null:
			first = b
	if first != null:
		first.grab_focus()


func _pick(card: RewardCard) -> void:
	state.apply_rest_card(card)
	_go(RunSession.MAP_SCENE)


func _auto_step() -> void:
	_pick(state.rest_cards()[0])

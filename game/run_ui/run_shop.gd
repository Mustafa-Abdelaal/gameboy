class_name RunShopScreen
extends RunScreen
## The shop: characters and a heal for sale. Leave closes the node.

var _items_box: HBoxContainer
var _bar_holder: VBoxContainer


func _build() -> void:
	_bar_holder = VBoxContainer.new()
	_root.add_child(_bar_holder)
	_root.add_child(_label("Shop", 56, HORIZONTAL_ALIGNMENT_CENTER))  # tune-ok
	_items_box = HBoxContainer.new()
	_items_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_items_box.add_theme_constant_override("separation", 24)  # tune-ok
	_items_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(_items_box)
	var leave := _button("Leave", 32, Vector2(300, 72))  # tune-ok
	leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	leave.pressed.connect(_leave)
	leave.name = "Leave"
	_root.add_child(leave)
	_refresh()


func _refresh() -> void:
	for c in _bar_holder.get_children():
		c.queue_free()
	_bar_holder.add_child(_top_bar())
	for c in _items_box.get_children():
		c.queue_free()
	for item in state.shop_stock():
		_items_box.add_child(_card(item))


func _card(item: ShopItem) -> Control:
	var text := ""
	var enabled := not item.sold and state.can_afford(item.price)
	if item.kind == ShopItem.Kind.CHARACTER:
		var have := state.owns(item.character)
		text = item.character.display_name + "\n\n"
		if have == null:
			text += "New character"
		elif state.stars_maxed(item.character):
			text += "Owned, max stars %s" % "★".repeat(have.star)
			enabled = false
		else:
			text += "Owned %s\nBuying makes it %s" % ["★".repeat(have.star), "★".repeat(have.star + 1)]
	else:
		text = "Heal squad\n\nRestores some HP"
	text += "\n\n%d gold" % item.price
	if item.sold:
		text += "\nSOLD"
	var b := _button(text, 26, Vector2(300, 260))  # tune-ok
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = not enabled
	b.pressed.connect(func() -> void:
		if state.buy(item):
			RunSession.save()
			_refresh())
	return b


func _leave() -> void:
	state.finish_node()
	_go(RunSession.MAP_SCENE)


func _auto_step() -> void:
	for item in state.shop_stock():
		if not item.sold and item.kind == ShopItem.Kind.CHARACTER and state.can_afford(item.price) and not (state.owns(item.character) != null and state.stars_maxed(item.character)):
			state.buy(item)
	_leave()

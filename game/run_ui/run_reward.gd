class_name RunRewardScreen
extends RunScreen
## A reward node: no fight. Opening it pays the extra gold; when the node holds the special item shop a
## "Visit item shop" button opens its own screen. Continue leaves the node (the shop is gone then).


func _build() -> void:
	var gained := state.open_reward()  # 0 when it was already opened (the save then shows the map next)
	RunSession.save()
	_root.add_child(_top_bar())
	_root.add_child(_label("Reward", 56, HORIZONTAL_ALIGNMENT_CENTER))  # tune-ok
	var text := "You found %d gold." % gained if gained > 0 else "Reward node."
	if state.item_shop_here():
		text += "\nThis node has an item shop. It is gone when you leave."
	if state.rarity_boost > 0.0:
		text += "\nRarer characters are more likely in the shop for the rest of the run."
	var info := _label(text, 32, HORIZONTAL_ALIGNMENT_CENTER)  # tune-ok
	_root.add_child(info)  # buttons follow right under the text (no stretching gap)
	if state.item_shop_here():
		var visit := _button("Visit item shop", 32, Vector2(300, 72))  # tune-ok
		visit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		visit.name = "VisitItemShop"
		visit.pressed.connect(func() -> void: _go(RunSession.ITEM_SHOP_SCENE))
		_root.add_child(visit)
	var next := _button("Continue", 32, Vector2(300, 72))  # tune-ok
	next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next.name = "Continue"
	next.pressed.connect(_leave)
	_root.add_child(next)
	next.grab_focus()
	UiFx.stagger(_root)


func _leave() -> void:
	state.leave_item_shop()
	RunSession.save()
	_go(RunSession.MAP_SCENE)


## Back is Continue, but asks first when an item shop would be lost with it.
func _on_back() -> void:
	if not state.item_shop_here():
		_leave()
		return
	var box := ChoiceBox.ask(self, "Leave the item shop behind?", ["Stay", "Leave"])
	box.answered.connect(func(index: int) -> void:
		if index == 1:
			_leave())


func _auto_step() -> void:
	state.leave_item_shop()
	_go(RunSession.MAP_SCENE)

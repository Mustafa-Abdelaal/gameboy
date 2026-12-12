class_name RunRewardScreen
extends RunScreen
## A reward node: no fight. Opening it pays the extra gold (and may open the item shop, which does not
## exist yet). The simple placeholder screen only shows what you got; the hub screen comes later.


func _build() -> void:
	var gained := state.open_reward()  # 0 when it was already opened (the save then shows the map next)
	RunSession.save()
	_root.add_child(_top_bar())
	_root.add_child(_label("Reward", 56, HORIZONTAL_ALIGNMENT_CENTER))  # tune-ok
	var text := "You found %d gold." % gained
	if state.item_shop_open:
		text += "\nAn item shop opened (not built yet)."
	if state.rarity_boost > 0.0:
		text += "\nRarer characters are more likely in the shop for the rest of the run."
	var info := _label(text, 32, HORIZONTAL_ALIGNMENT_CENTER)  # tune-ok
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(info)
	var next := _button("Continue", 32, Vector2(300, 72))  # tune-ok
	next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next.name = "Continue"
	next.pressed.connect(func() -> void: _go(RunSession.MAP_SCENE))
	_root.add_child(next)
	next.grab_focus()


func _auto_step() -> void:
	_go(RunSession.MAP_SCENE)

extends Control
## Team select: pick the squad (size from content/endless/endless.tres) in
## standing order, then start the battle. Picks are kept in RunSetup (memory only).

const MENU_SCENE := "res://game/main/main_menu.tscn"
const BATTLE_SCENE := "res://game/battle/battle.tscn"
const CARD_ICON_SIDE := 72.0
const CARD_SIZE := Vector2(190, 204)

var _heroes: Array[CharacterData] = []
var _picked: Array[CharacterData] = []
var _squad_size := 1
var _back_picked: Array[CharacterData] = []
var _back_size := 0
var _back_mode := false
var _support_picked: Array[CharacterData] = []
var _support_size := 0
var _support_mode := false
var _support_slot_buttons: Array[Button] = []
var _back_slot_buttons: Array[Button] = []
var _card_buttons: Dictionary = {}  # hero id -> Button
var _slot_buttons: Array[Button] = []
var _look_buttons: Array[Button] = []  # one per picked hero with more than one look

@onready var _cards: HFlowContainer = %Cards
@onready var _slots: HBoxContainer = %Slots
@onready var _back_slots: HBoxContainer = %BackSlots
@onready var _back_group: Control = %BackGroup
@onready var _mode_toggle: CheckButton = %BackModeToggle
@onready var _support_slots: HBoxContainer = %SupportSlots
@onready var _support_group: Control = %SupportGroup
@onready var _support_toggle: CheckButton = %SupportModeToggle
@onready var _detail: CharacterPanel = %CharacterPanel
@onready var _start: Button = %StartButton
@onready var _back: Button = %BackButton


func _ready() -> void:
	UiTheme.apply(self)
	UiTheme.swap_background(self)
	AudioHub.get_hub(get_tree()).play_music(&"menu_loop")  # same key again does nothing
	var registry := Content.registry
	_squad_size = maxi(registry.endless().squad_size, 1)
	for res in registry.all_of(&"CharacterData"):
		_heroes.append(res as CharacterData)
	_heroes.sort_custom(func(a: CharacterData, b: CharacterData) -> bool: return a.id < b.id)
	for hero in _heroes:
		_add_card(hero)
	for i in _squad_size:
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(200, 56)
		slot.pressed.connect(_remove_slot.bind(i))
		_slots.add_child(slot)
		_slot_buttons.append(slot)
	_back_size = maxi(registry.endless().back_row_size, 0)
	_back_group.visible = _back_size > 0
	for i in _back_size:
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(200, 56)
		slot.pressed.connect(_remove_back_slot.bind(i))
		_back_slots.add_child(slot)
		_back_slot_buttons.append(slot)
	_mode_toggle.toggled.connect(func(on: bool) -> void:
		_back_mode = on
		if on:
			_support_toggle.button_pressed = false
		_refresh())
	_support_size = maxi(registry.endless().support_size, 0)
	_support_group.visible = _support_size > 0
	for i in _support_size:
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(200, 56)
		slot.pressed.connect(_remove_support_slot.bind(i))
		_support_slots.add_child(slot)
		_support_slot_buttons.append(slot)
	_support_toggle.toggled.connect(func(on: bool) -> void:
		_support_mode = on
		if on:
			_mode_toggle.button_pressed = false
		_refresh())
	for hero in RunSetup.squad:
		var again := registry.character(hero.id)
		if again != null and _picked.size() < _squad_size and not _picked.has(again):
			_picked.append(again)
	if _picked.is_empty():
		var saved: Array[CharacterData] = []
		for id in SaveStore.load_squad():
			var found := registry.character(StringName(id))
			if found == null or saved.has(found):
				saved.clear()
				break
			saved.append(found)
		if saved.size() == _squad_size:
			_picked = saved
	_load_back_row(registry)
	_load_support(registry)
	if not _picked.is_empty():
		_show_detail(_picked[0])
	for arg in OS.get_cmdline_user_args():  # for screenshots: --hover=<hero id> shows that hero's panel
		if arg.begins_with("--hover="):
			var hovered := registry.character(StringName(arg.substr(8)))
			if hovered != null:
				_show_detail(hovered)
	_start.pressed.connect(_on_start)
	_back.pressed.connect(func() -> void: UiNav.go(get_tree(), MENU_SCENE))
	_refresh()


## The back row comes from the last run in memory, else from the save file.
## Anything that no longer fits (unknown hero, duplicate, already in front) is dropped.
func _load_back_row(registry: ContentRegistry) -> void:
	var ids := PackedStringArray()
	if not RunSetup.squad.is_empty():
		for hero in RunSetup.back_row:
			ids.append(str(hero.id))
	else:
		ids = SaveStore.load_back_row()
	for id in ids:
		var found := registry.character(StringName(id))
		if found != null and _back_picked.size() < _back_size and not _picked.has(found) and not _back_picked.has(found):
			_back_picked.append(found)


## The support zone comes from the last run in memory, else from the save file. Heroes
## that cannot be support any more, or are already placed, are dropped.
func _load_support(registry: ContentRegistry) -> void:
	var ids := PackedStringArray()
	if not RunSetup.squad.is_empty():
		for hero in RunSetup.support:
			ids.append(str(hero.id))
	else:
		ids = SaveStore.load_support()
	for id in ids:
		var found := registry.character(StringName(id))
		if found != null and found.can_be_support() and _support_picked.size() < _support_size \
				and not _picked.has(found) and not _back_picked.has(found) and not _support_picked.has(found):
			_support_picked.append(found)


func _add_card(hero: CharacterData) -> void:
	var card := Button.new()
	card.custom_minimum_size = CARD_SIZE
	card.clip_contents = true
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)  # tune-ok
	var badge := Label.new()  # a strip along the top of the card, so it never covers the icon
	badge.name = "Badge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge.custom_minimum_size.y = 20.0  # tune-ok: look only
	badge.add_theme_font_size_override("font_size", 14)  # tune-ok
	badge.add_theme_color_override("font_color", UiStyle.get_style().accent)
	box.add_child(badge)
	var icon := CharacterIcon.make(hero, CARD_ICON_SIDE)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	var name_label := Label.new()
	name_label.text = hero.display_name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.add_theme_font_size_override("font_size", 22)  # tune-ok
	box.add_child(name_label)
	var label := Label.new()
	label.text = "HP %d  SPD %d\nATK %d  DEF %d" % [hero.max_hp, hero.speed, hero.attack, hero.defense]
	label.theme_type_variation = &"CaptionLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	card.add_child(box)
	if not hero.can_be_support():
		card.tooltip_text = "no support skill"  # tune-ok
	card.pressed.connect(_on_card_pressed.bind(hero))
	card.mouse_entered.connect(_show_detail.bind(hero))
	card.focus_entered.connect(_show_detail.bind(hero))
	_cards.add_child(card)
	_card_buttons[hero.id] = card


func _on_card_pressed(hero: CharacterData) -> void:
	_show_detail(hero)
	if _picked.has(hero):
		_picked.erase(hero)
	elif _back_picked.has(hero):
		_back_picked.erase(hero)
	elif _support_picked.has(hero):
		_support_picked.erase(hero)
	elif _support_mode and _support_size > 0:
		if hero.can_be_support() and _support_picked.size() < _support_size:
			_support_picked.append(hero)
	elif _back_mode and _back_size > 0:
		if _back_picked.size() < _back_size:
			_back_picked.append(hero)
	elif _picked.size() < _squad_size:
		_picked.append(hero)
	_refresh()


func _remove_slot(index: int) -> void:
	if index < _picked.size():
		_picked.remove_at(index)
		_refresh()


func _remove_support_slot(index: int) -> void:
	if index < _support_picked.size():
		_support_picked.remove_at(index)
		_refresh()


func _remove_back_slot(index: int) -> void:
	if index < _back_picked.size():
		_back_picked.remove_at(index)
		_refresh()


func _refresh() -> void:
	for i in _slot_buttons.size():
		_slot_buttons[i].text = "%d: %s" % [i + 1, _picked[i].display_name] if i < _picked.size() else "%d: (empty)" % (i + 1)
	for hero in _heroes:
		var picked := _picked.has(hero)
		var color := Color(0.6, 1.0, 0.6) if picked else Color.WHITE
		if _back_picked.has(hero):
			color = Color(0.6, 0.8, 1.0)
		if _support_picked.has(hero):
			color = Color(1.0, 0.85, 0.5)
		elif _support_mode and not hero.can_be_support():
			color = Color(0.45, 0.45, 0.45)  # no support skill: greyed out for the support slot
		_card_buttons[hero.id].modulate = color
		var badge: Label = _card_buttons[hero.id].find_child("Badge", true, false)
		badge.text = "FRONT %d" % (_picked.find(hero) + 1) if picked else "BACK" if _back_picked.has(hero) else "SUPPORT" if _support_picked.has(hero) else ""
	for i in _back_slot_buttons.size():
		_back_slot_buttons[i].text = "%d: %s" % [i + 1, _back_picked[i].display_name] if i < _back_picked.size() else "%d: (empty)" % (i + 1)
	for i in _support_slot_buttons.size():
		_support_slot_buttons[i].text = "%d: %s" % [i + 1, _support_picked[i].display_name] if i < _support_picked.size() else "%d: (empty)" % (i + 1)
	_start.disabled = _picked.size() != _squad_size
	_refresh_looks()


## A "look" button beside Start for each picked hero (front or back row) who has more than one.
func _refresh_looks() -> void:
	for button in _look_buttons:
		button.get_parent().remove_child(button)
		button.queue_free()
	_look_buttons.clear()
	for hero in _picked + _back_picked:
		if not HeroLooks.has_choice(hero):
			continue
		var button := Button.new()
		button.name = "Look_%s" % hero.id
		button.text = "%s's look" % hero.display_name
		button.custom_minimum_size = Vector2(200, 64)
		button.pressed.connect(_open_looks.bind(hero, button))
		_start.get_parent().add_child(button)
		_look_buttons.append(button)


func _open_looks(hero: CharacterData, from: Button) -> void:
	LookPicker.open(self, hero).closed.connect(func() -> void:
		from.grab_focus()
		_show_detail(hero)
		_card_buttons[hero.id].find_children("*", "Control", true, false).map(func(c: Node) -> void: (c as Control).queue_redraw()))


func _show_detail(hero: CharacterData) -> void:
	_detail.show_hero(hero)


func _on_start() -> void:
	if _picked.size() != _squad_size:
		return
	RunSetup.squad = _picked.duplicate()
	RunSetup.back_row = _back_picked.duplicate()
	RunSetup.support = _support_picked.duplicate()
	var ids := PackedStringArray()
	for hero in _picked:
		ids.append(str(hero.id))
	var back_ids := PackedStringArray()
	for hero in _back_picked:
		back_ids.append(str(hero.id))
	var support_ids := PackedStringArray()
	for hero in _support_picked:
		support_ids.append(str(hero.id))
	SaveStore.save_squad(ids, back_ids, support_ids)
	RunSetup.rng_seed = randi()
	UiNav.cut(get_tree(), BATTLE_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		UiNav.go(get_tree(), MENU_SCENE)

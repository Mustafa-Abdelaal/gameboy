class_name BattleHud
extends Control
## The battle's 2D HUD as a scene (`battle_hud.tscn`): the turn rail (top-left), the hero cards
## (bottom-left), the actor name, skill points, action buttons and key strip (bottom-right), and the
## target plate (top right) and brackets. The layout containers live in the scene; the pieces that depend on
## the content (action buttons, hero cards, the rail, the plate) are generated here from `HudConfig`.
##
## The HUD never works out gameplay: `battle.gd` hands it what to show and listens to its signals.
## `hide_all()` / `show_all()` hide and show the whole HUD in one call (for the ultimate takeover).
## Developer overlays (the rehearsal timeline strip, the F10 tuning panel) are not part of it.

signal action_pressed(kind: MoveData.Kind)
signal swap_pressed
signal aim_pressed  # the one big button of an aimed ultimate
signal card_pressed(unit: Combatant)
## A move button that cannot be paid was clicked.
signal unaffordable_pressed
signal locked_pressed  # a locked action button or a locked ultimate's card was clicked

const ACTION_KINDS := [MoveData.Kind.BASIC, MoveData.Kind.LIGHT, MoveData.Kind.HEAVY, MoveData.Kind.SIGNATURE]

## How far out of the way the display is (set_quiet).
enum Quiet { NONE, MOVE, ULTIMATE }

## The device used last: the keys on screen are its names. Static: a new wave builds a new HUD.
## -1 = nothing pressed yet (then a plugged-in gamepad counts).
static var last_device := -1  # 0 keyboard and mouse, 1 gamepad

## The "Wave 1 of 2" plate, which the battle owns: it fades while a move plays.
var wave_sign: CanvasItem

var _hud: HudConfig
var _config: BattlePresentationConfig
var _turn_rail: TurnRail
var _action_buttons: Array[ActionButton] = []
var _swap_button: ActionButton
var _aim_button: ActionButton
var _pips: SkillPips
var _plate: TargetPlate
var _marks: TargetMarks
var _cards: Dictionary = {}  # unit key -> HeroCard
var _bar_actor: Combatant  # whose actions the bar shows (it pops in when this changes)
var _bar_tween: Tween
var _keys_tween: Tween
var _strip_title: Label
var _strip: PanelContainer
var _strip_items: HBoxContainer
var _slide_tween: Tween
var _slide_time := 0.0
var _quiet := Quiet.NONE
var _quiet_share := 0.0  # 0 = home, 1 = out of the way
var _quiet_tween: Tween
var _front: Array[Combatant] = []
var _aim_unit: Combatant
var _aim_key := ""
var _strip_data: Array = []  # [title, items] as the battle gave them, in keyboard names

@onready var _cards_column: VBoxContainer = %Cards
@onready var _back_cards_box: HBoxContainer = %BackCards
@onready var _hero_cards_box: HBoxContainer = %HeroCards
@onready var _column: Control = %ActionColumn
@onready var _actor_label: Label = %ActorLabel
@onready var _pip_row: HBoxContainer = %PipRow
@onready var _pip_number: Label = %PipNumber
@onready var _action_row: Control = %ActionRow
@onready var _key_box: VBoxContainer = %KeyBox


## Styles the scene's containers from the config and builds the generated pieces.
## Call once the HUD is in the tree (the theme is applied at the end).
func setup(hud: HudConfig, config: BattlePresentationConfig) -> void:
	_hud = hud
	_config = config
	var margin := float(hud.screen_margin)
	_turn_rail = TurnRail.new()
	_turn_rail.setup(hud, config)
	_turn_rail.position = Vector2(margin, hud.rail_top)
	add_child(_turn_rail)

	_cards_column.add_theme_constant_override("separation", int(hud.card_gap + hud.card_lift))
	_cards_column.offset_left = margin
	_cards_column.offset_bottom = -margin
	_back_cards_box.add_theme_constant_override("separation", int(hud.card_gap))
	_hero_cards_box.add_theme_constant_override("separation", int(hud.card_gap))

	var design := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width"),
			ProjectSettings.get_setting("display/window/size/viewport_height"))
	_place_from_corner(_action_row, Rect2(hud.action_area.position - design, hud.action_area.size))
	var points_right := -hud.pip_row_right
	_place_from_corner(_pip_row, Rect2(points_right, -hud.pip_row_middle, 0.0, 0.0))
	_style_label(_actor_label, hud.actor_font_size)
	_place_from_corner(_actor_label, Rect2(points_right, -hud.pip_row_middle - hud.pip_number_font_size, 0.0, 0.0))
	_key_box.add_theme_constant_override("separation", int(hud.strip_gap))
	_place_from_corner(_key_box, Rect2(-margin, -hud.strip_bottom, 0.0, 0.0))
	_pip_row.add_theme_constant_override("separation", int(hud.action_gap))
	_style_label(_pip_number, hud.pip_number_font_size)
	_pips = SkillPips.new()
	_pips.setup(hud)
	_pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pip_row.add_child(_pips)
	var glyphs := [ActionButton.Glyph.BASIC, ActionButton.Glyph.LIGHT, ActionButton.Glyph.HEAVY, ActionButton.Glyph.SIGNATURE]
	for i in glyphs.size():
		var button := ActionButton.new()
		button.setup(hud, glyphs[i], MoveData.Kind.keys()[ACTION_KINDS[i]].capitalize(), hud.action_hotkeys[i], hud.action_centers[i] - hud.action_area.position)
		button.pressed.connect(action_pressed.emit.bind(ACTION_KINDS[i]))
		button.locked_pressed.connect(locked_pressed.emit)
		button.denied_pressed.connect(func() -> void:
			_pips.shake()
			unaffordable_pressed.emit())
		button.set_meta("silent_press", true)  # the battle plays "move picked" or "cast" itself
		_action_row.add_child(button)
		_action_buttons.append(button)
	_swap_button = ActionButton.new()
	_swap_button.setup(hud, ActionButton.Glyph.SWAP, "Swap", hud.swap_hotkey, hud.swap_center - hud.action_area.position)
	_swap_button.name = "SwapButton"
	_swap_button.unique_name_in_owner = true
	_swap_button.pressed.connect(swap_pressed.emit)
	_action_row.add_child(_swap_button)
	_swap_button.owner = self
	# The aimed ultimate's button takes the move buttons' corner.
	_aim_button = ActionButton.new()
	_aim_button.setup(hud, ActionButton.Glyph.AIM, "", "", hud.aim_center - design)
	_aim_button.visible = false
	_aim_button.pressed.connect(aim_pressed.emit)
	var corner := Control.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(corner)
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)  # the plain anchors call keeps it where it was, top-left
	corner.add_child(_aim_button)
	_build_strip()

	_plate = TargetPlate.new()
	_plate.setup(hud, config)
	add_child(_plate)
	_marks = TargetMarks.new()
	_marks.setup(hud)
	add_child(_marks)
	UiTheme.apply(self, false)
	theme = HudKit.theme_for(hud)  # the battle look (Saira, cut-corner panels) over the shared menu theme
	_refresh_keys()


## The key strip under the action buttons: an optional line saying what is being picked, then the keys.
func _build_strip() -> void:
	_strip_title = HudKit.label(_hud, "", _hud.hint_font_size, _hud.card_active_color)
	_strip_title.name = "StripTitle"
	_strip_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_key_box.add_child(_strip_title)
	_strip = PanelContainer.new()
	_strip.name = "KeyStrip"
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.size_flags_horizontal = Control.SIZE_SHRINK_END
	_strip.add_theme_stylebox_override("panel", HudKit.panel_style(_hud, _hud.panel_color, _hud.panel_border_color, int(_hud.strip_gap), _hud.panel_cut_small))
	_strip.add_to_group(CompactHud.HIDE_GROUP)
	_key_box.add_child(_strip)
	_strip_items = HBoxContainer.new()
	_strip_items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip_items.add_theme_constant_override("separation", int(_hud.strip_item_gap))
	_strip.add_child(_strip_items)
	set_keys("", [])


## `box` measured from the screen's bottom-right corner (negative = up and left).
func _place_from_corner(piece: Control, box: Rect2) -> void:
	piece.offset_left = box.position.x
	piece.offset_top = box.position.y
	piece.offset_right = box.end.x
	piece.offset_bottom = box.end.y


func _style_label(label: Label, size: int, color: Color = Color(0, 0, 0, 0)) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", maxi(size, _hud.min_font_size))
	label.add_theme_color_override("font_color", color if color.a > 0.0 else _hud.text_color)
	label.add_theme_color_override("font_outline_color", _hud.outline_color)
	label.add_theme_constant_override("outline_size", _hud.outline_size)


# --- Hiding and showing ---------------------------------------------------------

## Hides every HUD element at once. Elements hidden on their own (the action bar in rehearsal)
## keep their own state, so `show_all()` brings back exactly what was there.
func hide_all() -> void:
	visible = false


func show_all() -> void:
	visible = true


## The battle's opening: the turn rail comes in from the left, the hero cards from below and the
## action column from the right, each from `distance` pixels away, over `time` seconds.
func slide_on(time: float, distance: float) -> void:
	set_quiet(Quiet.NONE, true)
	_slide_time = time
	_slide_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var pieces := {_turn_rail: Vector2.LEFT, _cards_column: Vector2.DOWN, _column: Vector2.RIGHT}
	for piece: Control in pieces:
		var home := Vector4(piece.offset_left, piece.offset_top, piece.offset_right, piece.offset_bottom)
		var place := _place_slid.bind(piece, home, pieces[piece] * distance)
		place.call(1.0)  # off screen from this frame on
		_slide_tween.tween_method(place, 1.0, 0.0, time)


## Puts a slide_on() still under way straight at its end.
func finish_slide() -> void:
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.custom_step(_slide_time)


## `share` of the way out: 1 = `away` from home, 0 = home.
func _place_slid(share: float, piece: Control, home: Vector4, away: Vector2) -> void:
	var by := away * share
	piece.offset_left = home.x + by.x
	piece.offset_top = home.y + by.y
	piece.offset_right = home.z + by.x
	piece.offset_bottom = home.w + by.y


## The display gets out of the way of a move: the hero cards go down and the turn rail left, both
## see-through (the cards still take clicks), and the wave sign fades. ULTIMATE leaves nothing of them.
func set_quiet(level: Quiet, at_once := false) -> void:
	if level == _quiet and not at_once:
		return
	_quiet = level
	if _quiet_tween != null:
		_quiet_tween.kill()
	finish_slide()  # both move the same pieces
	var share := 0.0 if level == Quiet.NONE else 1.0
	var alpha := 1.0
	if level != Quiet.NONE:
		alpha = _hud.quiet_alpha if level == Quiet.MOVE else 0.0
	var sign_alpha := 1.0 if level == Quiet.NONE else 0.0
	if at_once or not is_inside_tree():
		_shift_quiet(share)
		_turn_rail.modulate.a = alpha
		_cards_column.modulate.a = alpha
		if wave_sign != null:
			wave_sign.modulate.a = sign_alpha
		return
	var time := _hud.quiet_back_time if level == Quiet.NONE else _hud.quiet_leave_time
	_quiet_tween = create_tween().set_parallel()
	_quiet_tween.tween_method(_shift_quiet, _quiet_share, share, time)
	_quiet_tween.tween_property(_turn_rail, "modulate:a", alpha, time)
	_quiet_tween.tween_property(_cards_column, "modulate:a", alpha, time)
	if wave_sign != null:
		_quiet_tween.tween_property(wave_sign, "modulate:a", sign_alpha, time)


func _shift_quiet(share: float) -> void:
	var by := share - _quiet_share
	_quiet_share = share
	_turn_rail.offset_left -= by * _hud.quiet_rail_shift
	_turn_rail.offset_right -= by * _hud.quiet_rail_shift
	_cards_column.offset_top += by * _hud.quiet_card_drop
	_cards_column.offset_bottom += by * _hud.quiet_card_drop


# --- Which device the key names are for -----------------------------------------

func on_pad() -> bool:
	return last_device == 1 if last_device >= 0 else not Input.get_connected_joypads().is_empty()


func _input(event: InputEvent) -> void:
	var motion := event as InputEventJoypadMotion
	if event is InputEventJoypadButton or (motion != null and absf(motion.axis_value) > KeyHints.STICK_DEADZONE):
		_use_device(1)
	elif event is InputEventKey or event is InputEventMouseButton:
		_use_device(0)


func _use_device(device: int) -> void:
	var was := on_pad()
	last_device = device
	if was != on_pad():
		_refresh_keys()


## Every key name on the display, again, for the device in use.
func _refresh_keys() -> void:
	for i in _action_buttons.size():
		_action_buttons[i].set_key(_pad_name(_hud.action_pad_buttons[i]) if on_pad() else _hud.action_hotkeys[i])
	_swap_button.set_key(_pad_name(_hud.swap_pad_button) if on_pad() else _hud.swap_hotkey)
	for unit in _front:
		_cards[unit.key].set_hotkey(ult_hotkey(unit))
	if _aim_button.visible:
		_aim_key = ult_hotkey(_aim_unit)
		_aim_button.set_aim_keys(_cast_key(), _aim_key)
	_fill_strip()


func _pad_name(button: int) -> String:
	return ControlsTable.PAD_NAMES.get(button, str(button))


func _cast_key() -> String:
	return _pad_name(JOY_BUTTON_A) if on_pad() else _hud.cast_hotkey


## A key of the strip, given in keyboard names, as the gamepad calls it.
func _pad_key(key: String) -> String:
	if key == _hud.cast_hotkey:
		return _pad_name(JOY_BUTTON_A)
	if key == _hud.back_hotkey:
		return _pad_name(JOY_BUTTON_B)
	if key == "%s %s" % [_hud.target_prev_hotkeys[0], _hud.target_next_hotkeys[0]]:
		return _pad_name(JOY_BUTTON_DPAD_LEFT)
	if key == "%s-%s" % [_hud.ult_hotkeys[0], _hud.ult_hotkeys[-1]]:
		return ControlsTable.TRIGGER_NAMES.get(_hud.ult_pad_axis, key)
	return key


## Rehearsal mode: one hero and a dummy that never acts, so no action bar, target picking or rail.
func set_rehearsal() -> void:
	_column.visible = false
	_turn_rail.visible = false


# --- Hero cards -----------------------------------------------------------------

## Makes one card per unit, then lays them out (front row, back row).
func build_cards(party: Array[Combatant], back_row: Array[Combatant], can_ultimate := Callable()) -> void:
	_cards.clear()
	for unit in party + back_row:
		var card := HeroCard.new()
		card.setup(unit, _config, ult_hotkey(unit), can_ultimate)
		card.pressed.connect(func() -> void:
			if unit.is_locked(MoveData.Kind.ULTIMATE):
				locked_pressed.emit()
			card_pressed.emit(unit))
		_cards[unit.key] = card
	layout_cards(party, back_row)


## Puts the front row's cards in the lower row and the back row's in the compact row above.
func layout_cards(party: Array[Combatant], back_row: Array[Combatant]) -> void:
	for card: HeroCard in _cards.values():
		if card.get_parent() != null:
			card.get_parent().remove_child(card)
	_front = party.duplicate()
	for unit in party:
		_hero_cards_box.add_child(_cards[unit.key])
		_cards[unit.key].set_compact(false)
		_cards[unit.key].set_hotkey(ult_hotkey(unit))
	for unit in back_row:
		_back_cards_box.add_child(_cards[unit.key])
		_cards[unit.key].compact_width = back_card_width(back_row.size())
		_cards[unit.key].set_compact(true)
		_cards[unit.key].set_hotkey("")


## The full card width, or less when that many cards would run into the action buttons.
func back_card_width(back_count: int) -> float:
	return minf(_config.back_card_size.x, floorf(_config.back_row_room / maxi(back_count, 1) - _hud.card_gap))


## Bottom-left corner of the free room right of the back row's chips (where the supporters go), measured from
## the screen's left edge and up from its bottom.
func back_row_end(back_count: int) -> Vector2:
	return Vector2(_hud.screen_margin + back_count * (back_card_width(back_count) + _hud.card_gap),
			_hud.screen_margin + _hud.card_size.y + _hud.card_gap + _hud.card_lift)


func ult_hotkey(unit: Combatant) -> String:
	if unit.in_back_row or unit.slot >= _hud.ult_hotkeys.size():
		return ""
	if on_pad():
		return _pad_name(_hud.ult_pad_buttons[unit.slot])
	return _hud.ult_hotkeys[unit.slot]


func card_count() -> int:
	return _cards.size()


func ult_ready(unit: Combatant) -> bool:
	var card: HeroCard = _cards.get(unit.key)
	return card != null and card.ult_ready


## Tags the card of the hero the boss is aiming at; an empty key takes the tag off.
func set_target_mark(key: String, text := "", color := Color.WHITE, font_size := 0) -> void:
	for card_key: String in _cards:
		(_cards[card_key] as HeroCard).set_target_mark(text if card_key == key else "", color, font_size)


func set_active_card(key: String) -> void:
	for card_key: String in _cards:
		_cards[card_key].set_active(card_key == key)


## The red "this enemy has the advantage over you" arrow on one hero's card (1 takes it off).
func set_card_threat(key: String, multiplier: float) -> void:
	if _cards.has(key):
		_cards[key].set_threat(multiplier)


func shake_card(unit: Combatant, heavy: bool) -> void:
	if _cards.has(unit.key):
		_cards[unit.key].shake(heavy)


## Every card asks again whether its ultimate can fire.
func refresh_cards() -> void:
	for card: HeroCard in _cards.values():
		card.refresh()


## The unit's moves changed: the card looks again at whether its ultimate is ready.
func refresh_card(unit: Combatant) -> void:
	if _cards.has(unit.key):
		_cards[unit.key].refresh()


func set_card_hp(unit: Combatant, hp: int) -> void:
	if _cards.has(unit.key):
		_cards[unit.key].set_hp(hp, unit.max_hp)


func set_card_energy(unit: Combatant, value: int) -> void:
	if _cards.has(unit.key):
		_cards[unit.key].set_energy(value, unit.max_energy)


func card_status_event(unit: Combatant, ev: BattleEvent) -> void:
	if _cards.has(unit.key):
		_cards[unit.key].chips.on_event(ev)
		_cards[unit.key].refresh()  # a stun that lands or ends changes whether the ultimate glows


func clear_card_status(unit: Combatant) -> void:
	if _cards.has(unit.key):
		_cards[unit.key].chips.clear_all()
		_cards[unit.key].refresh()


# --- Turn order, actor, skill points, hint --------------------------------------

## `waits[i]` is the action value of `order[i]` (TurnTimes.of); `ults` are the heroes whose ultimate goes first.
func show_turns(order: Array[Combatant], waits: PackedFloat32Array, ults: Array[Combatant] = []) -> void:
	_turn_rail.refresh(order, waits, ults)


func turn_entry_count() -> int:
	return _turn_rail.entry_count()


func set_actor_text(text: String) -> void:
	_actor_label.text = text


## The key strip. `items` are [key, mouse, what it does] (an empty mouse is left out); `title` says what
## is being picked when that is not the current hero's move. No items: the strip is gone.
func set_keys(title: String, items: Array) -> void:
	if _keys_tween != null:
		_keys_tween.kill()
	_key_box.modulate.a = 1.0
	_strip_data = [title, items]
	_fill_strip()


func _fill_strip() -> void:
	var title: String = _strip_data[0] if not _strip_data.is_empty() else ""
	var items: Array = _strip_data[1] if not _strip_data.is_empty() else []
	for child in _strip_items.get_children():
		_strip_items.remove_child(child)
		child.queue_free()
	for item: Array in items:
		var group := HBoxContainer.new()
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		group.add_theme_constant_override("separation", int(_hud.strip_gap))
		group.add_child(KeyCap.make(_hud, _pad_key(item[0]) if on_pad() else item[0]))
		if not String(item[1]).is_empty() and not on_pad():
			group.add_child(KeyCap.make(_hud, item[1]))
		group.add_child(HudKit.label(_hud, item[2], _hud.hint_font_size))  # tune-ok
		_strip_items.add_child(group)
	_strip.visible = not items.is_empty()
	_strip_title.text = title
	_strip_title.visible = not title.is_empty() and not _aim_button.visible  # the big button names the move


func set_points(value: int, max_points: int, animate := true) -> void:
	_pips.set_points(value, max_points, animate)
	_pip_number.text = str(value)


## Where the target plate is on screen, empty while it is not shown.
func plate_rect() -> Rect2:
	return _plate.get_global_rect() if _plate != null and _plate.is_visible_in_tree() and _plate.modulate.a > 0.0 else Rect2()


## Two enemies with one name: the letter each wears in the turn order (unit key -> "A").
func set_letters(letters: Dictionary) -> void:
	_turn_rail.set_letters(letters)


## Nobody's turn (between actions, end screens): empties the rail and the actor name.
func clear_turn() -> void:
	_turn_rail.clear()
	_actor_label.text = ""


# --- Action buttons -------------------------------------------------------------

## Before the first turn of a wave: hides the blank buttons a fresh bar holds; the next hero's turn
## shows it again.
func hide_action_bar() -> void:
	for node in _turn_pieces():
		node.modulate.a = 0.0


## What only belongs on screen while a hero can pick a move: the name, the skill points and the buttons.
func _turn_pieces() -> Array[Control]:
	return [_actor_label, _pip_row, _action_row]


## Shows the action bar for `actor` (null: nobody can act, the bar fades out). `skills[i]` is the
## actor's move of kind `ACTION_KINDS[i]` (or null), `usable[i]` whether it can be used now.
func show_buttons(actor: Combatant, points: int, skills: Array, usable: Array, selected: MoveData, swap_mode: bool, back_row_exists: bool, can_swap: bool, targets: Array[Combatant] = []) -> void:
	_aim_button.visible = false
	var picked := selected if actor != null and not swap_mode else null
	_pips.preview(picked.skill_point_change if picked != null else 0)
	for i in _action_buttons.size():
		var button := _action_buttons[i]
		if actor == null and button.skill != null:
			continue  # fades out as it was, pressed-in pick included
		var skill: MoveData = skills[i]
		var locked: bool = actor != null and ACTION_KINDS[i] != MoveData.Kind.SIGNATURE and actor.is_locked(ACTION_KINDS[i])
		button.visible = skill != null or locked or (actor == null and ACTION_KINDS[i] != MoveData.Kind.SIGNATURE)  # the signature button only shows for a hero who has the move
		var kind_name: String = MoveData.Kind.keys()[ACTION_KINDS[i]].capitalize()
		button.show_move(skill, kind_name, skill != null and usable[i], skill != null and skill == selected and not swap_mode, targets, locked)
	_swap_button.visible = back_row_exists
	_swap_button.show_swap(actor != null and can_swap, swap_mode)
	if actor == null:
		_fade_keys()
	if actor != _bar_actor:
		_bar_actor = actor
		if _bar_tween != null:
			_bar_tween.kill()
		if actor != null:
			for node in _turn_pieces():
				node.modulate.a = 1.0
			var delay := 0.0
			for node in _action_row.get_children():
				var button := node as ActionButton
				if button.visible:
					button.pop_in(delay)
					delay += _hud.action_pop_stagger
		else:
			_bar_tween = create_tween().set_parallel()
			for node in _turn_pieces():
				_bar_tween.tween_property(node, "modulate:a", 0.0, _hud.action_fade_time)


## The key strip leaves with the buttons: fades, then empties.
func _fade_keys() -> void:
	if not is_inside_tree() or not (_strip.visible or _strip_title.visible):
		set_keys("", [])
		return
	if _keys_tween != null and _keys_tween.is_running():
		return
	_keys_tween = create_tween()
	_keys_tween.tween_property(_key_box, "modulate:a", 0.0, _hud.action_fade_time)
	_keys_tween.tween_callback(set_keys.bind("", []))


## A key or gamepad press moves what it acted on, as a click does.
func bump_action(index: int) -> void:
	UiFx.bump(_action_buttons[index])


func bump_card(unit: Combatant) -> void:
	if _cards.has(unit.key):
		UiFx.bump(_cards[unit.key])


func bump_swap() -> void:
	UiFx.bump(_swap_button)


## The picked button presses in as its move is cast.
func press_cast() -> void:
	for button in _action_buttons:
		if button.visible and button.button_pressed:
			button.press_in()


## A move key was pressed for a button that is dim: shakes the points when the cost is why.
func deny_action(index: int) -> void:
	var button := _action_buttons[index]
	if action_button_unaffordable(index):
		_pips.shake()


## The one big button of an aimed ultimate, in place of the move buttons.
func show_aim(ult: MoveData, unit: Combatant) -> void:
	_aim_key = ult_hotkey(unit)
	_aim_unit = unit
	_aim_button.show_aim(ult, _cast_key(), _aim_key)
	_aim_button.visible = true


func action_button_visible(index: int) -> bool:
	return _action_buttons[index].visible


func action_button_enabled(index: int) -> bool:
	return not _action_buttons[index].disabled


## Dim because the cost cannot be paid (not locked or empty).
func action_button_unaffordable(index: int) -> bool:
	var button := _action_buttons[index]
	return button.skill != null and button.disabled and not button.locked


func action_button_count() -> int:
	return _action_buttons.size()


func swap_available() -> bool:
	return _swap_button.visible and not _swap_button.disabled


func clear_swap_pressed() -> void:
	_swap_button.set_pressed_no_signal(false)


# --- Targets --------------------------------------------------------------------

## `points`: unit key -> where its reticle goes. A picked hero's card is outlined too (it may be off screen).
func update_marks(points: Dictionary) -> void:
	_marks.update_marks(points)
	for card_key: String in _cards:
		_cards[card_key].set_picked(points.has(card_key))


## The parts of the display a tag over a model must stay off.
func blocked_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for piece: Control in [_turn_rail, _cards_column, _action_row, _pip_row, _key_box, _plate]:
		if piece != null and piece.is_visible_in_tree() and piece.modulate.a > 0.01:  # tune-ok
			rects.append(piece.get_global_rect())
	return rects


## The name plate of the aimed-at unit; null hides it.
func show_plate(unit: Combatant, hp_color: Color, no_hp := false, matchup := {}) -> void:
	if unit == null:
		_plate.hide_plate()
	else:
		_plate.show_unit(unit, hp_color, no_hp, matchup)

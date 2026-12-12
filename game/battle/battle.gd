extends Node3D
## The playable battle. It never works out any gameplay itself: it asks the
## BattleSim what is allowed, sends the player's choice to the sim, and plays
## the returned BattleEvents back one at a time (each animation finishes
## before the next event starts). Looks and timings come from
## content/presentation/battle_presentation.tres.
##
## Keys: F9 reloads every content file and restarts the battle.
## User arg `--autoplay=<n>` (after `--`) plays the first n actions by itself,
## fast: heroes use their first usable skill on the first valid target.

## Emitted when the autoplayed actions are done (or the battle ended during them).
signal autoplay_finished
## Emitted when the end screen appears.
signal battle_finished(outcome: BattleSim.Outcome)

const MENU_SCENE := "res://game/main/main_menu.tscn"
const TEAM_SELECT_SCENE := "res://game/main/team_select.tscn"
const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const STATUS_SCENE := preload("res://game/battle/unit_status.tscn")
const TURN_ENTRY_SCENE := preload("res://game/battle/turn_entry.tscn")
const AUTOPLAY_ARG := "--autoplay="

## Actions to play by themselves at the start (hero and enemy turns both
## count). Negative: read `--autoplay=<n>` from the command line.
var autoplay_actions := -1
## Speed-up while autoplaying. 0 or less: use the config's autoplay_time_scale.
var autoplay_time_scale := 0.0

var sim: BattleSim
## The endless run the battles belong to.
var run: EndlessRun
var _run_seed := -1
var config: BattlePresentationConfig
## Combatant.key -> CombatantView
var views: Dictionary = {}
## Combatant.key -> UnitStatus
var statuses: Dictionary = {}

var _units_by_key: Dictionary = {}
var _enemy_middle := 0.0
## Goes up on every (re)start, so animations from an old battle stop early.
var _generation := 0
var _choosing := false
var _selected_skill: MoveData
var _selected_target: Combatant
var _lunging: CombatantView
var fx: EffectsPlayer
var _cur_move: MoveData  # the move whose events are playing (for effect styles)
var _cur_source: Combatant
var _autoplay_left := 0
var _autoplaying := false
var _run_autoplayed := false  # automatic runs never touch the saved best result
var _fast := false
## Combatant.key -> HeroCard
var _hero_cards: Dictionary = {}
var _move_total := 0
var _total_token := 0
var _swap_mode := false  # the player pressed Swap and is picking a back-row hero
var _swap_target: Combatant
var _replace_prompt: Control
var _support_cards: Dictionary = {}  # supporter key -> SupportCard

@onready var _camera: Camera3D = %Camera
@onready var _units_root: Node3D = %Units
@onready var _status_layer: Control = %StatusLayer
@onready var _number_layer: Control = %NumberLayer
@onready var _turn_strip: BoxContainer = %TurnStrip
@onready var _banner: Label = %Banner
@onready var _toast: Label = %Toast
@onready var _actor_label: Label = %ActorLabel
@onready var _skill_points_label: Label = %SkillPointsLabel
@onready var _hint_label: Label = %HintLabel
@onready var _action_buttons: Array[Button] = [%BasicButton, %LightButton, %HeavyButton]
@onready var _swap_button: Button = %SwapButton
@onready var _back_cards_box: HBoxContainer = %BackCards
@onready var _support_column: VBoxContainer = %SupportColumn
@onready var _support_buff_label: Label = %SupportBuffLabel
@onready var _confirm_button: Button = %ConfirmButton
@onready var _end_screen: Control = %EndScreen
@onready var _result_label: Label = %ResultLabel
@onready var _restart_button: Button = %RestartButton
@onready var _menu_button: Button = %MenuButton
@onready var _change_squad_button: Button = %ChangeSquadButton
@onready var _pause_menu: Control = %PauseMenu
@onready var _stats_label: Label = %StatsLabel
@onready var _wave_label: Label = %WaveLabel
@onready var _reward_screen: Control = %RewardScreen
@onready var _hero_cards_box: HBoxContainer = %HeroCards
@onready var _move_total_label: Label = %MoveTotalLabel
@onready var _cards_box: HBoxContainer = %Cards
var _hub: AudioHub


func _ready() -> void:
	get_viewport().physics_object_picking = true
	fx = EffectsPlayer.new()
	fx.name = "Effects"
	add_child(fx)
	_hub = AudioHub.get_hub(get_tree())
	var kinds := [MoveData.Kind.BASIC, MoveData.Kind.LIGHT, MoveData.Kind.HEAVY]
	for i in _action_buttons.size():
		_action_buttons[i].pressed.connect(_on_action_button.bind(kinds[i]))
	_swap_button.pressed.connect(_on_swap_button)
	_confirm_button.pressed.connect(_confirm_selected)
	_restart_button.pressed.connect(play_again)
	_menu_button.pressed.connect(_on_menu_pressed)
	_change_squad_button.pressed.connect(_on_change_squad_pressed)
	_pause_menu.resume_requested.connect(_close_pause)
	_pause_menu.give_up_requested.connect(_give_up)
	if autoplay_actions < 0:
		autoplay_actions = _autoplay_from_args()
	restart()


## A sound effect through the shared AudioHub (sound keys live in content/audio/audio.tres).
func _sfx(key: StringName) -> void:
	if _hub != null:
		_hub.play_sfx(key)


func _exit_tree() -> void:
	if is_instance_valid(_hub):
		_hub.set_ducked(false)
	get_tree().paused = false
	_set_fast(false)


func _process(_delta: float) -> void:
	for key: String in statuses:
		var raise := 0.0
		var unit: Combatant = _units_by_key[key]
		if unit.is_party() and not unit.in_back_row:
			raise = (sim.party.size() - 1 - unit.slot) * config.party_tag_stagger  # farther slots go higher
		statuses[key].follow(_camera.unproject_position(views[key].status_anchor()) - Vector2(0, raise))


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F9:
		reload_content()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and not _end_screen.visible:
		_open_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept") and _choosing:
		_confirm_selected()
		get_viewport().set_input_as_handled()


## Starts a new run from the current content (same seed unless play_again()).
func restart() -> void:
	var content := Content.registry
	if _run_seed < 0:
		_run_seed = RunSetup.rng_seed if RunSetup.rng_seed >= 0 else content.endless().rng_seed
	run = EndlessRun.new(content.endless(), content.balance(), content.upgrades(), _run_seed)
	_start_wave()


## The Play again button: a new run with a new seed.
func play_again() -> void:
	_run_seed = randi()
	restart()


## Builds the stage for the run's next wave. Heroes keep HP, energy and upgrades.
func _start_wave() -> void:
	_generation += 1
	_hub.set_ducked(false)
	_sfx(&"wave_start")
	_choosing = false
	_swap_mode = false
	_hide_replacement_prompt()
	_lunging = null
	_selected_skill = null
	_selected_target = null
	_set_fast(false)
	_clear_children(_units_root)
	_clear_children(_status_layer)
	_clear_children(_number_layer)
	views.clear()
	statuses.clear()
	_units_by_key.clear()
	_clear_children(_hero_cards_box)
	_clear_children(_back_cards_box)
	_clear_children(_support_column)
	_support_cards.clear()
	_hero_cards.clear()
	_total_token += 1
	_move_total_label.visible = false
	_end_screen.visible = false
	_reward_screen.visible = false
	_banner.visible = false

	config = Content.registry.presentation()
	_camera.fov = config.camera_fov
	fx.setup(_camera, config)
	_camera.look_at_from_position(config.camera_position, config.camera_look_at, Vector3.UP)
	sim = run.start_wave()
	_update_wave_label()
	for unit in sim.party + sim.back_row:
		_add_view(unit, _home_for(unit), _look_for(unit))
		if not unit.is_alive():
			views[unit.key].play_defeat()
			statuses[unit.key].play_defeat()
	_spawn_side(sim.enemies, config.enemy_center, config.enemy_slot_spacing, config.party_center)
	_skill_points_label.text = "%d/%d" % [sim.skill_points, sim.balance.skill_point_max]
	for unit in sim.party + sim.back_row:
		var card := HeroCard.new()
		card.setup(unit, config)
		card.pressed.connect(_on_card_pressed.bind(unit))
		_hero_cards[unit.key] = card
	_build_support_zone()
	_layout_cards()
	_show_buttons_for(null)

	if autoplay_actions >= 0:
		_autoplay_left = autoplay_actions
		autoplay_actions = -1  # applies to the whole run, set once
	_autoplaying = _autoplay_left > 0
	_run_autoplayed = _run_autoplayed or _autoplaying
	_set_fast(_autoplaying)
	_play(sim.start())


## Debug hot reload (F9): re-reads every file in content/ and restarts.
func reload_content() -> void:
	Content.reload()
	RunSetup.refresh(Content.registry)
	restart()
	_show_toast("Content reloaded")


func is_reward_visible() -> bool:
	return _reward_screen.visible


func is_autoplaying() -> bool:
	return _autoplaying


func is_end_screen_visible() -> bool:
	return _end_screen.visible


# --- Building the stage ------------------------------------------------------

## Where a hero stands: front row on the party line, back row offset behind it.
func _home_for(unit: Combatant) -> Vector3:
	var row := sim.back_row if unit.in_back_row else sim.party
	var middle := (row.size() - 1) / 2.0  # tune-ok
	var at := config.party_center + config.party_slot_spacing * (unit.slot - middle)
	return at + config.back_row_offset if unit.in_back_row else at


func _look_for(unit: Combatant) -> Vector3:
	var row := sim.back_row if unit.in_back_row else sim.party
	return config.enemy_center + config.party_slot_spacing * (unit.slot - (row.size() - 1) / 2.0)  # tune-ok


## Puts the hero cards in the big row (front) or the small strip (back row), in slot order.
## The support column (cards only, no 3D models) and the permanent-buff line.
func _build_support_zone() -> void:
	var skills: Array = []
	for unit in sim.support:
		var card := SupportCard.new()
		card.setup(unit, config)
		_support_column.add_child(card)
		_support_cards[unit.key] = card
		skills.append(unit.support_skill)
	var parts := SupportText.buff_parts(skills)
	_support_buff_label.text = "Support: " + ", ".join(parts) if not parts.is_empty() else ""
	_support_buff_label.visible = not parts.is_empty()


## Floating text on a support card.
func _support_pop(unit: Combatant, text: String) -> void:
	var card: SupportCard = _support_cards.get(unit.key)
	if card == null:
		return
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", config.support_card_font_size)
	label.add_theme_color_override("font_color", config.support_charge_color)
	label.add_theme_color_override("font_outline_color", config.number_outline_color)
	label.add_theme_constant_override("outline_size", config.number_outline_size)
	_number_layer.add_child(label)
	var start := card.get_global_rect().position + Vector2(8, -4)  # tune-ok
	label.position = start
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", start.y - config.number_rise, config.number_float_time)
	tween.tween_property(label, "modulate:a", 0.0, config.number_float_time).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)


func _layout_cards() -> void:
	for card: HeroCard in _hero_cards.values():
		if card.get_parent() != null:
			card.get_parent().remove_child(card)
	for unit in sim.party:
		_hero_cards_box.add_child(_hero_cards[unit.key])
		_hero_cards[unit.key].set_compact(false)
	for unit in sim.back_row:
		_back_cards_box.add_child(_hero_cards[unit.key])
		_hero_cards[unit.key].set_compact(true)


func _spawn_side(units: Array[Combatant], center: Vector3, spacing: Vector3, facing: Vector3) -> void:
	var middle := (units.size() - 1) / 2.0  # tune-ok
	if not units.is_empty() and not units[0].is_party():
		_enemy_middle = middle
	for unit in units:
		_spawn_unit(unit, middle, center, spacing, facing)


func _spawn_unit(unit: Combatant, middle: float, center: Vector3, spacing: Vector3, facing: Vector3) -> void:
	_add_view(unit, center + spacing * (unit.slot - middle), facing + spacing * (unit.slot - middle))


func _add_view(unit: Combatant, at: Vector3, look_target: Vector3) -> void:
	var view: CombatantView = VIEW_SCENE.instantiate()
	_units_root.add_child(view)
	view.fx = fx
	view.setup(unit, config)
	view.place(at, look_target)
	if unit.in_back_row:
		view.set_size_factor(config.back_row_scale)
	view.clicked.connect(_on_view_clicked)
	views[unit.key] = view
	_units_by_key[unit.key] = unit

	var status: UnitStatus = STATUS_SCENE.instantiate()
	_status_layer.add_child(status)
	status.setup(unit, config)
	statuses[unit.key] = status
	if not unit.is_party():
		status.z_index = -unit.slot  # the tag above a neighbour's bar keeps its chips readable
	status.set_compact(unit.in_back_row)


func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


# --- Playing events back -----------------------------------------------------

## Plays the events in order, then hands the next turn to the player, the
## enemy AI or the autoplayer.
func _play(events: Array[BattleEvent]) -> void:
	var gen := _generation
	_choosing = false
	_swap_mode = false
	_show_buttons_for(null)
	# The sim has already moved on to the next actor; rings come back on its TURN_STARTED.
	_clear_rings()
	for ev in events:
		await _present(ev)
		if gen != _generation:
			return
	if sim.needs_replacement():
		# Nothing else can run until a back-row hero steps in.
		if _autoplaying:
			sim.queue_replacement(sim.replacement_choices()[0])
			_play(sim.resolve_all())
		else:
			_show_replacement_prompt()
		return
	if _autoplaying and (_autoplay_left <= 0 or run.is_over()):
		_autoplaying = false
		_set_fast(false)
		autoplay_finished.emit()
	if sim.is_over() or events.is_empty():
		return
	if _fire_queued():
		return
	_next_turn()


## If an ultimate was queued while events played, plays it now. True if it did.
func _fire_queued() -> bool:
	if sim.is_over() or not sim.has_queued_actions():
		return false
	var events := sim.resolve_next()
	if events.is_empty():
		return _fire_queued()
	_play(events)
	return true


func _next_turn() -> void:
	var gen := _generation
	if sim.is_player_turn() and not _autoplaying:
		_begin_player_choice()
		return
	if not sim.is_player_turn():
		await _wait(config.assist_turn_delay if sim.current_actor().is_party() else config.enemy_turn_delay)
		if gen != _generation:
			return
		if _fire_queued():
			return
	if _autoplaying:
		_autoplay_left -= 1
		if _autoplay_left <= 0:
			_set_fast(false)  # the last autoplayed action plays at normal speed
	if sim.is_player_turn():
		var usable := sim.usable_actions()
		if usable.is_empty():
			_play(sim.skip_turn())
			return
		var skill: MoveData = usable[0]
		_play(sim.perform(skill, sim.valid_targets(skill)[0]))
	else:
		_play(sim.run_enemy_turn())


## Every await below can outlive the battle it belongs to (F9 or Restart
## starts a new one meanwhile), so after each await it returns if the
## generation changed, instead of touching the new battle's screen.
func _present(ev: BattleEvent) -> void:
	var gen := _generation
	match ev.type:
		BattleEvent.Type.TURN_STARTED:
			await _return_lunger()
			if gen != _generation:
				return
			_sfx(&"turn_start")
			if ev.source.is_party() and _style_for(ev.source, null).kind == EffectStyle.Kind.GUN:
				_sfx(&"pistol_reload")  # a pistol hero reloads as the next turn starts
			_actor_label.text = "%s's turn" % ev.source.display_name
			_refresh_turn_strip()
			_refresh_rings()
		BattleEvent.Type.ACTION_USED:
			await _return_lunger()
			if gen != _generation:
				return
			_move_total = 0
			_move_total_label.visible = false
			_banner.text = "%s: %s" % [ev.source.display_name, ev.move.display_name]
			_banner.visible = true
			_cur_move = ev.move
			_cur_source = ev.source
			var is_ult := ev.move != null and ev.move.kind == MoveData.Kind.ULTIMATE
			if is_ult:
				_sfx(&"ultimate_blast")
			if views.has(ev.source.key):
				views[ev.source.key].play_attack(is_ult, ev.move.id if ev.move != null else &"", 0)
				if is_ult:
					var uv: CombatantView = views[ev.source.key]
					fx.ultimate(_style_for(ev.source, ev.move), uv.global_position, uv.chest_position())
			if _style_for(ev.source, ev.move).kind == EffectStyle.Kind.SLASH:
				_sfx(&"swing")
			await _lunge(ev)
		BattleEvent.Type.TURN_SKIPPED:
			await _return_lunger()
			if gen != _generation:
				return
			_banner.text = ("%s: no target" if ev.source.in_back_row else "%s: no usable action, turn skipped") % ev.source.display_name
			_banner.visible = true
			await _wait(config.after_action_pause)
			if gen != _generation:
				return
			_banner.visible = false
		BattleEvent.Type.DAMAGE_DEALT:
			var font_size := config.crit_font_size if ev.is_crit else config.number_font_size
			var text := ("%d!" if ev.is_crit else "%d") % ev.amount
			_spawn_number(ev.target, text, config.crit_color if ev.is_crit else config.damage_color, font_size)
			statuses[ev.target.key].set_hp(ev.value, ev.target.max_hp)
			_card_hp(ev.target, ev.value)
			_add_move_total(ev.amount)
			await _hit_effects(ev)
			if gen != _generation:
				return
			await views[ev.target.key].flash().finished
		BattleEvent.Type.HEALED:
			_sfx(&"heal")
			_spawn_number(ev.target, "+%d" % ev.amount, config.heal_color, config.number_font_size)
			statuses[ev.target.key].set_hp(ev.value, ev.target.max_hp)
			_card_hp(ev.target, ev.value)
			await _wait(config.hit_flash_duration)
		BattleEvent.Type.STATUS_APPLIED:
			_status_chips(ev)
			var effect := ev.status.effect
			_sfx(&"status_apply")
			_sfx(&"buff_up" if effect.good else &"debuff_down")
			_spawn_number(ev.target, effect.pop_label(), config.status_good_pop_color if effect.good else config.status_bad_pop_color, config.status_pop_font_size)
			await _wait(config.hit_flash_duration)
		BattleEvent.Type.STATUS_EXPIRED, BattleEvent.Type.STATUS_TICKED:
			_status_chips(ev)
		BattleEvent.Type.SHIELD_ABSORBED:
			_status_chips(ev)
			_sfx(&"hit_shield")
			_spawn_number(ev.target, "Shield -%d" % ev.amount, config.shield_number_color, config.dot_font_size)
		BattleEvent.Type.DOT_TICK:
			_sfx(&"bleed_tick")
			_spawn_number(ev.target, "%d" % ev.amount, config.dot_color, config.dot_font_size)
			statuses[ev.target.key].set_hp(ev.value, ev.target.max_hp)
			_card_hp(ev.target, ev.value)
			await views[ev.target.key].flash().finished
		BattleEvent.Type.HIT_RETARGETED:
			pass  # the next damage number simply appears on the new target
		BattleEvent.Type.ENEMY_ENTERED:
			_sfx(&"enemy_growl")
			_spawn_unit(ev.target, _enemy_middle, config.enemy_center, config.enemy_slot_spacing, config.party_center)
			_update_wave_label()
		BattleEvent.Type.UNIT_DEFEATED:
			_sfx(&"hero_defeat" if ev.target.is_party() else &"enemy_defeat")
			statuses[ev.target.key].chips.clear_all()
			if _hero_cards.has(ev.target.key):
				_hero_cards[ev.target.key].chips.clear_all()
			statuses[ev.target.key].play_defeat()
			_card_hp(ev.target, 0)
			await views[ev.target.key].play_defeat().finished
		BattleEvent.Type.SKILL_POINTS_CHANGED:
			_sfx(&"skill_point")
			_skill_points_label.text = "%d/%d" % [ev.value, sim.balance.skill_point_max]
		BattleEvent.Type.ENERGY_CHANGED:
			if ev.amount > 0 and ev.target.max_energy > 0 and ev.value >= ev.target.max_energy and ev.value - ev.amount < ev.target.max_energy:
				_sfx(&"ultimate_charge")
			statuses[ev.target.key].set_energy(ev.value, ev.target.max_energy)
			if _hero_cards.has(ev.target.key):
				_hero_cards[ev.target.key].set_energy(ev.value, ev.target.max_energy)
		BattleEvent.Type.SWAPPED:
			_sfx(&"swap")
			await _return_lunger()
			if gen != _generation:
				return
			if ev.amount == 1:
				_banner.text = "%s steps in for %s" % [ev.target.display_name, ev.source.display_name]
			else:
				_banner.text = "%s swaps with %s" % [ev.source.display_name, ev.target.display_name]
			_banner.visible = true
			views[ev.source.key].relocate(_home_for(ev.source), config.back_row_scale, config.swap_duration)
			var came_forward: Tween = views[ev.target.key].relocate(_home_for(ev.target), 1.0, config.swap_duration)
			statuses[ev.source.key].set_compact(true)
			statuses[ev.target.key].set_compact(false)
			_layout_cards()
			await came_forward.finished
			if gen != _generation:
				return
			await _wait(config.after_action_pause)
			if gen != _generation:
				return
			_banner.visible = false
		BattleEvent.Type.SUPPORT_CHARGED:
			if _support_cards.has(ev.source.key):
				_support_cards[ev.source.key].set_charge(ev.value)
				_support_pop(ev.source, "+%d" % ev.amount)
		BattleEvent.Type.SUPPORT_FIRED:
			if _support_cards.has(ev.source.key):
				_support_cards[ev.source.key].flash(ev.value)
				_support_pop(ev.source, "Support!" if not ev.targets.is_empty() else "no target")
		BattleEvent.Type.BATTLE_ENDED:
			await _return_lunger()
			if gen != _generation:
				return
			_show_end(ev.outcome)


## The look of `unit`'s attacks for `move`: the skin's style, else the config's default.
func _style_for(unit: Combatant, move: MoveData) -> EffectStyle:
	var style: EffectStyle = null
	if unit.skin != null:
		style = unit.skin.style_for(move.id if move != null else &"")
	if style == null:
		style = config.default_hero_style if unit.is_party() else config.default_enemy_style
	return style


## Muzzle flash, tracer, sparks, shake and so on for one landed hit.
func _hit_effects(ev: BattleEvent) -> void:
	if ev.source == null or not views.has(ev.source.key) or not views.has(ev.target.key):
		return
	var move: MoveData = _cur_move if _cur_source == ev.source else null
	var style := _style_for(ev.source, move)
	if style == null:
		return
	var gen := _generation
	_sfx_hit(ev, style, move)
	var actor: CombatantView = views[ev.source.key]
	var target: CombatantView = views[ev.target.key]
	var weight := EffectsPlayer.Weight.NORMAL
	if move != null and move.kind == MoveData.Kind.ULTIMATE:
		weight = EffectsPlayer.Weight.ULTIMATE
	elif move != null and move.kind == MoveData.Kind.HEAVY:
		weight = EffectsPlayer.Weight.HEAVY
	if ev.hit_index > 0:
		actor.play_attack(weight == EffectsPlayer.Weight.ULTIMATE, move.id if move != null else &"", ev.hit_index)  # the next shot of a multi-hit move
	elif style.kind == EffectStyle.Kind.GUN:
		await _wait(config.shot_windup)  # let the aim pose show
		if gen != _generation:
			return
	await fx.hit(style, actor.muzzle_position(), target.chest_position(), target.global_position, weight, ev.is_crit)


## The attack sound of the style (gun shot, slash, bite...) plus how hard it lands (light, heavy, crit).
func _sfx_hit(ev: BattleEvent, style: EffectStyle, move: MoveData) -> void:
	if _hub == null or _hub.map == null:
		return
	var attack = _hub.map.kind_sounds.get(EffectStyle.Kind.keys()[style.kind])
	if attack != null:
		_sfx(StringName(attack))
	if ev.is_crit:
		_sfx(&"hit_crit")
	elif move != null and (move.kind == MoveData.Kind.HEAVY or move.kind == MoveData.Kind.ULTIMATE):
		_sfx(&"hit_heavy")
	else:
		_sfx(&"hit_light")


## Shows a status event on the unit's chips (and its hero card), in step with the playback.
func _status_chips(ev: BattleEvent) -> void:
	statuses[ev.target.key].chips.on_event(ev)
	if _hero_cards.has(ev.target.key):
		_hero_cards[ev.target.key].chips.on_event(ev)


func _card_hp(unit: Combatant, hp: int) -> void:
	if _hero_cards.has(unit.key):
		_hero_cards[unit.key].set_hp(hp, unit.max_hp)


## Adds a landed hit to the move total and keeps it on screen a moment after the last one.
func _add_move_total(amount: int) -> void:
	_move_total += amount
	_move_total_label.text = str(_move_total)
	_move_total_label.visible = true
	_total_token += 1
	var token := _total_token
	await _wait(config.move_total_hold)
	if token == _total_token and is_inside_tree():
		_move_total_label.visible = false


## Steps the actor toward its first target (not itself), if any.
func _lunge(ev: BattleEvent) -> void:
	if not views.has(ev.source.key):
		return  # a supporter has no model
	var actor_view: CombatantView = views[ev.source.key]
	var style := _style_for(ev.source, ev.move)
	var fraction := style.lunge_fraction if style != null and style.lunge_fraction >= 0.0 else config.lunge_fraction
	if fraction <= 0.0:
		return
	for target in ev.targets:
		if target != ev.source:
			var dest := actor_view.home_position.lerp(views[target.key].home_position, fraction)
			_lunging = actor_view
			await actor_view.move_to(dest, config.lunge_duration).finished
			return


## Walks the lunging actor back, then pauses briefly so the action can be read.
func _return_lunger() -> void:
	if _lunging == null:
		return
	var gen := _generation
	var view := _lunging
	_lunging = null
	await view.move_to(view.home_position, config.lunge_return_duration).finished
	if gen != _generation:
		return
	await _wait(config.after_action_pause)
	if gen != _generation:
		return
	_banner.visible = false


func _spawn_number(unit: Combatant, text: String, color: Color, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", config.number_outline_color)
	label.add_theme_constant_override("outline_size", config.number_outline_size)
	_number_layer.add_child(label)
	var point := _camera.unproject_position(views[unit.key].number_anchor())
	var start := point - label.get_combined_minimum_size() / 2.0  # tune-ok
	label.position = start
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", start.y - config.number_rise, config.number_float_time) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, config.number_float_time) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)


func _refresh_turn_strip() -> void:
	_clear_children(_turn_strip)
	var order := sim.preview_turns(config.turn_preview_count)
	for i in order.size():
		var entry: TurnEntry = TURN_ENTRY_SCENE.instantiate()
		_turn_strip.add_child(entry)
		entry.setup(order[i], i == 0, config)


## Rings: the actor's in one color; while choosing, valid targets in another
## and the target Enter will hit (all of them for "hit everyone" skills) in a third.
func _clear_rings() -> void:
	for key: String in views:
		views[key].set_ring(Color.TRANSPARENT)


func _refresh_rings() -> void:
	var actor := sim.current_actor()
	var valid: Array[Combatant] = []
	if _choosing and _swap_mode:
		valid = sim.replacement_choices()
	elif _choosing and _selected_skill != null:
		valid = sim.valid_targets(_selected_skill)
	for key: String in views:
		var unit: Combatant = _units_by_key[key]
		var color := Color.TRANSPARENT
		if not unit.is_alive():
			color = Color.TRANSPARENT
		elif valid.has(unit):
			var picked := unit == _swap_target if _swap_mode else (unit == _selected_target or not _selected_skill.needs_target_choice())
			color = config.selected_ring_color if picked else config.target_ring_color
		elif unit == actor:
			color = config.actor_ring_color
		views[key].set_ring(color)


# --- The player's choice -----------------------------------------------------

func _begin_player_choice() -> void:
	_choosing = true
	var actor := sim.current_actor()
	_show_buttons_for(actor)
	var usable := sim.usable_actions()
	if usable.is_empty():
		# Only bad data gets here (the validator flags a basic that costs skill points).
		_choosing = false
		_play(sim.skip_turn())
		return
	_select_skill(usable[0])


func _show_buttons_for(actor: Combatant) -> void:
	var kinds := [MoveData.Kind.BASIC, MoveData.Kind.LIGHT, MoveData.Kind.HEAVY]
	for i in _action_buttons.size():
		var button := _action_buttons[i]
		var skill: MoveData = actor.move_of_kind(kinds[i]) if actor != null else null
		button.visible = skill != null or actor == null
		button.disabled = skill == null or not sim.can_use(skill)
		button.set_pressed_no_signal(skill != null and skill == _selected_skill and not _swap_mode)
		var kind_name: String = MoveData.Kind.keys()[kinds[i]].capitalize()
		button.text = "%s\n%s\n%s" % [kind_name, skill.display_name, _cost_text(skill)] if skill != null else kind_name
		button.tooltip_text = skill.description if skill != null else ""
	_swap_button.visible = not sim.back_row.is_empty()
	_swap_button.disabled = actor == null or not sim.can_swap()
	_swap_button.set_pressed_no_signal(_swap_mode)
	_confirm_button.disabled = actor == null
	if actor == null:
		_hint_label.text = ""


func _cost_text(skill: MoveData) -> String:
	var parts := PackedStringArray()
	if skill.skill_point_change != 0:
		parts.append("%+d SP" % skill.skill_point_change)
	if skill.hit_count() > 0:
		parts.append("%d hit%s" % [skill.hit_count(), "" if skill.hit_count() == 1 else "s"])
	return ", ".join(parts) if not parts.is_empty() else "free"


## The Swap button: pick which back-row hero trades places (press again to cancel).
func _on_swap_button() -> void:
	if not _choosing:
		return
	if _swap_mode:
		_select_skill(_selected_skill)
		return
	if not sim.can_swap():
		_swap_button.set_pressed_no_signal(false)
		return
	_swap_mode = true
	var choices := sim.replacement_choices()
	if not choices.has(_swap_target):
		_swap_target = choices[0]
	_show_buttons_for(sim.current_actor())
	_update_hint()
	_refresh_rings()


func _do_swap(back_unit: Combatant) -> void:
	_swap_mode = false
	if sim.queue_swap(back_unit):
		_play(sim.resolve_all())


func _on_action_button(kind: MoveData.Kind) -> void:
	if not _choosing:
		return
	var actor := sim.current_actor()
	var skill := actor.move_of_kind(kind)
	if skill != null and sim.can_use(skill):
		_select_skill(skill)


## Clicking a hero card: queues that hero's ultimate at any moment. The sim
## checks again when it reaches the front of the queue, so a click during an
## animation fires once the action in progress has finished.
func _on_card_pressed(unit: Combatant) -> void:
	if sim == null or _end_screen.visible or _reward_screen.visible or _pause_menu.visible:
		return
	if _swap_mode and _choosing:
		if sim.replacement_choices().has(unit):
			_do_swap(unit)
		return
	var card: HeroCard = _hero_cards.get(unit.key)
	if card == null or not card.ult_ready or not sim.can_ultimate(unit):
		return
	var ult := sim.ultimate_of(unit)
	var targets := sim.valid_targets_for(unit, ult)
	var target := _default_target(ult, targets) if ult.needs_target_choice() else null
	if not sim.queue_ultimate(unit, target):
		return
	if _choosing:  # idle: nothing is playing, so start it now
		_play(sim.resolve_all())


func _select_skill(skill: MoveData) -> void:
	_swap_mode = false
	_selected_skill = skill
	var targets := sim.valid_targets(skill) if skill != null else ([] as Array[Combatant])
	if not targets.has(_selected_target):
		_selected_target = _default_target(skill, targets)
	_show_buttons_for(sim.current_actor())
	_update_hint()
	_refresh_rings()


## Keeps the last enemy aimed at; for ally skills picks the most hurt ally.
func _default_target(skill: MoveData, targets: Array[Combatant]) -> Combatant:
	if targets.is_empty():
		return null
	if skill.targets_opponents():
		return targets[0]
	var best := targets[0]
	for unit in targets:
		if float(unit.hp) / unit.max_hp < float(best.hp) / best.max_hp:
			best = unit
	return best


func _update_hint() -> void:
	if _swap_mode:
		_hint_label.text = "Swap with: %s. Click a highlighted back-row hero, or press Enter." % _swap_target.display_name
	elif _selected_skill == null:
		_hint_label.text = "No usable action."
	elif _selected_skill.needs_target_choice():
		_hint_label.text = "Target: %s. Click a highlighted unit, or press Enter." % _selected_target.display_name
	else:
		_hint_label.text = "Hits every highlighted unit. Press Enter or click one."


func _on_view_clicked(view: CombatantView) -> void:
	if not _choosing:
		return
	var unit: Combatant = _units_by_key[view.key]
	if _swap_mode:
		if sim.replacement_choices().has(unit):
			_do_swap(unit)
		return
	if _selected_skill == null:
		return
	if sim.valid_targets(_selected_skill).has(unit):
		_selected_target = unit
		_confirm_selected()


func _confirm_selected() -> void:
	if _swap_mode and _choosing:
		_do_swap(_swap_target)
		return
	if not _choosing or _selected_skill == null or not sim.can_use(_selected_skill):
		return
	_play(sim.perform(_selected_skill, _selected_target))


# --- Replacement ---------------------------------------------------------------

## A front-row hero fell: a dimmed panel lists the living back-row heroes. It
## cannot be closed; the battle waits for one of them to be picked.
func _show_replacement_prompt() -> void:
	_hide_replacement_prompt()
	var fallen := "A hero"
	for unit in sim.party:
		if not unit.is_alive():
			fallen = unit.display_name
	var prompt := Control.new()
	prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(config.bar_background_color, 0.5)  # tune-ok
	prompt.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prompt.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)  # tune-ok
	panel.add_child(box)
	var title := Label.new()
	title.text = "%s has fallen: who steps in?" % fallen
	title.add_theme_font_size_override("font_size", 32)  # tune-ok
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)  # tune-ok
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	for unit in sim.replacement_choices():
		var button := Button.new()
		button.text = "%s\nHP %d / %d" % [unit.display_name, unit.hp, unit.max_hp]
		button.custom_minimum_size = Vector2(200, 90)  # tune-ok
		button.add_theme_font_size_override("font_size", 22)  # tune-ok
		button.pressed.connect(_answer_replacement.bind(unit))
		row.add_child(button)
	var root := _pause_menu.get_parent()
	root.add_child(prompt)
	root.move_child(prompt, _pause_menu.get_index())
	_replace_prompt = prompt
	row.get_child(0).grab_focus()


func _hide_replacement_prompt() -> void:
	if _replace_prompt != null:
		_replace_prompt.queue_free()
		_replace_prompt = null


func _answer_replacement(back_unit: Combatant) -> void:
	if _replace_prompt == null or not sim.needs_replacement():
		return
	_hide_replacement_prompt()
	if sim.queue_replacement(back_unit):
		_play(sim.resolve_all())


func is_replacement_prompt_visible() -> bool:
	return _replace_prompt != null


# --- Screens and helpers -----------------------------------------------------

func _show_end(outcome: BattleSim.Outcome) -> void:
	_choosing = false
	_show_buttons_for(null)
	_clear_children(_turn_strip)
	_actor_label.text = ""
	run.record_wave_result()
	if outcome == BattleSim.Outcome.VICTORY:
		_sfx(&"victory")
		if run.reward_due():
			_show_rewards()
		else:
			_start_wave()
		return
	_show_defeat("Defeat")


func _open_pause() -> void:
	_pause_menu.visible = true
	get_tree().paused = true


func _close_pause() -> void:
	_pause_menu.visible = false
	get_tree().paused = false


## Pause menu, Give up: ends the run now and shows the end screen with the result so far.
func _give_up() -> void:
	_close_pause()
	_generation += 1  # stops every animation still playing
	_set_fast(false)
	_autoplaying = false
	_choosing = false
	_reward_screen.visible = false
	_banner.visible = false
	_show_buttons_for(null)
	_clear_children(_turn_strip)
	_actor_label.text = ""
	run.abandon()
	_show_defeat("Run over")


func _show_defeat(title: String) -> void:
	_stats_label.text = "Waves cleared: %d\nEnemies defeated: %d" % [run.waves_cleared, run.enemies_defeated]
	if not _run_autoplayed:
		var best := SaveStore.load_best()
		if SaveStore.record(run.waves_cleared, run.enemies_defeated):
			_stats_label.text += "\nNew best!"
		elif best.get("has_best", false):
			_stats_label.text += "\nBest: %d waves, %d enemies" % [best.get("waves_cleared", 0), best.get("enemies_defeated", 0)]
	_result_label.text = title
	_sfx(&"defeat")
	_hub.set_ducked(true)
	_result_label.add_theme_color_override("font_color", config.defeat_color)
	_end_screen.visible = true
	_restart_button.grab_focus()
	battle_finished.emit(BattleSim.Outcome.DEFEAT)


func _update_wave_label() -> void:
	_wave_label.text = "Wave %d\nEnemies waiting: %d" % [run.wave, run.enemies_queued()]


## The card overlay after a cleared wave. Clicking a card applies it and starts the next wave.
func _show_rewards() -> void:
	_choosing = false
	_show_buttons_for(null)
	_clear_children(_turn_strip)
	_actor_label.text = ""
	_clear_children(_cards_box)
	var cards := run.make_rewards()
	for card in cards:
		var button := Button.new()
		button.text = "%s\n%s" % [card.title, card.description]
		button.custom_minimum_size = Vector2(300, 200)  # tune-ok
		button.add_theme_font_size_override("font_size", 26)  # tune-ok
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_pick_card.bind(card))
		_cards_box.add_child(button)
	_reward_screen.visible = true
	if _autoplaying:
		_autopick(cards[0], _generation)


func _autopick(card: RewardCard, gen: int) -> void:
	await _wait(config.after_action_pause)
	if gen == _generation and _reward_screen.visible:
		_pick_card(card)


func _pick_card(card: RewardCard) -> void:
	if not _reward_screen.visible:
		return
	run.apply_card(card)
	_start_wave()


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	var tween := _toast.create_tween()
	tween.tween_interval(config.toast_duration)
	tween.tween_callback(_toast.hide)


## A pause that belongs to this node: if the battle is freed meanwhile, the
## waiting code is dropped instead of waking up on a freed object.
func _wait(seconds: float) -> Signal:
	return create_tween().tween_interval(seconds).finished


func _set_fast(on: bool) -> void:
	if fx != null:
		fx.fast = on
	if on:
		Engine.time_scale = autoplay_time_scale if autoplay_time_scale > 0 else config.autoplay_time_scale
	elif _fast:
		Engine.time_scale = 1.0
	_fast = on


func _on_change_squad_pressed() -> void:
	get_tree().change_scene_to_file(TEAM_SELECT_SCENE)


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


static func _autoplay_from_args() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(AUTOPLAY_ARG):
			return arg.trim_prefix(AUTOPLAY_ARG).to_int()
	return 0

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
var config: BattlePresentationConfig
## Combatant.key -> CombatantView
var views: Dictionary = {}
## Combatant.key -> UnitStatus
var statuses: Dictionary = {}

var _units_by_key: Dictionary = {}
## Goes up on every (re)start, so animations from an old battle stop early.
var _generation := 0
var _choosing := false
var _selected_skill: SkillData
var _selected_target: Combatant
var _lunging: CombatantView
var _autoplay_left := 0
var _autoplaying := false
var _fast := false

@onready var _camera: Camera3D = %Camera
@onready var _units_root: Node3D = %Units
@onready var _status_layer: Control = %StatusLayer
@onready var _number_layer: Control = %NumberLayer
@onready var _turn_strip: HBoxContainer = %TurnStrip
@onready var _banner: Label = %Banner
@onready var _toast: Label = %Toast
@onready var _actor_label: Label = %ActorLabel
@onready var _skill_points_label: Label = %SkillPointsLabel
@onready var _hint_label: Label = %HintLabel
@onready var _action_buttons: Array[Button] = [%BasicButton, %SkillButton, %UltimateButton]
@onready var _confirm_button: Button = %ConfirmButton
@onready var _end_screen: Control = %EndScreen
@onready var _result_label: Label = %ResultLabel
@onready var _restart_button: Button = %RestartButton
@onready var _menu_button: Button = %MenuButton


func _ready() -> void:
	get_viewport().physics_object_picking = true
	var kinds := [SkillData.Kind.BASIC, SkillData.Kind.SKILL, SkillData.Kind.ULTIMATE]
	for i in _action_buttons.size():
		_action_buttons[i].pressed.connect(_on_action_button.bind(kinds[i]))
	_confirm_button.pressed.connect(_confirm_selected)
	_restart_button.pressed.connect(restart)
	_menu_button.pressed.connect(_on_menu_pressed)
	if autoplay_actions < 0:
		autoplay_actions = _autoplay_from_args()
	restart()


func _exit_tree() -> void:
	_set_fast(false)


func _process(_delta: float) -> void:
	for key: String in statuses:
		statuses[key].follow(_camera.unproject_position(views[key].status_anchor()))


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F9:
		reload_content()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept") and _choosing:
		_confirm_selected()
		get_viewport().set_input_as_handled()


## Starts the battle from the current content (also the Restart button).
func restart() -> void:
	_generation += 1
	_choosing = false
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
	_end_screen.visible = false
	_banner.visible = false

	config = Content.registry.presentation()
	_camera.fov = config.camera_fov
	_camera.look_at_from_position(config.camera_position, config.camera_look_at, Vector3.UP)
	sim = BattleSim.from_sandbox(Content.registry.sandbox(), Content.registry.balance())
	_spawn_side(sim.party, config.party_center, config.party_slot_spacing, config.enemy_center)
	_spawn_side(sim.enemies, config.enemy_center, config.enemy_slot_spacing, config.party_center)
	_skill_points_label.text = "Skill points: %d / %d" % [sim.skill_points, sim.balance.skill_point_max]
	_show_buttons_for(null)

	_autoplay_left = maxi(autoplay_actions, 0)
	autoplay_actions = 0  # only the first battle autoplays
	_autoplaying = _autoplay_left > 0
	_set_fast(_autoplaying)
	_play(sim.start())


## Debug hot reload (F9): re-reads every file in content/ and restarts.
func reload_content() -> void:
	Content.reload()
	restart()
	_show_toast("Content reloaded")


func is_autoplaying() -> bool:
	return _autoplaying


func is_end_screen_visible() -> bool:
	return _end_screen.visible


# --- Building the stage ------------------------------------------------------

func _spawn_side(units: Array[Combatant], center: Vector3, spacing: Vector3, facing: Vector3) -> void:
	var middle := (units.size() - 1) / 2.0  # tune-ok
	for unit in units:
		var view: CombatantView = VIEW_SCENE.instantiate()
		_units_root.add_child(view)
		view.setup(unit, config)
		var at := center + spacing * (unit.slot - middle)
		view.place(at, facing + spacing * (unit.slot - middle))
		view.clicked.connect(_on_view_clicked)
		views[unit.key] = view
		_units_by_key[unit.key] = unit

		var status: UnitStatus = STATUS_SCENE.instantiate()
		_status_layer.add_child(status)
		status.setup(unit, config)
		statuses[unit.key] = status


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
	_show_buttons_for(null)
	# The sim has already moved on to the next actor; rings come back on its TURN_STARTED.
	_clear_rings()
	for ev in events:
		await _present(ev)
		if gen != _generation:
			return
	if _autoplaying and (_autoplay_left <= 0 or sim.is_over()):
		_autoplaying = false
		_set_fast(false)
		autoplay_finished.emit()
	if sim.is_over() or events.is_empty():
		return
	_next_turn()


func _next_turn() -> void:
	var gen := _generation
	if sim.is_player_turn() and not _autoplaying:
		_begin_player_choice()
		return
	if not sim.is_player_turn():
		await _wait(config.enemy_turn_delay)
		if gen != _generation:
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
		var skill: SkillData = usable[0]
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
			_actor_label.text = "%s's turn" % ev.source.display_name
			_refresh_turn_strip()
			_refresh_rings()
		BattleEvent.Type.ACTION_USED:
			await _return_lunger()
			if gen != _generation:
				return
			_banner.text = "%s: %s" % [ev.source.display_name, ev.skill.display_name]
			_banner.visible = true
			await _lunge(ev)
		BattleEvent.Type.TURN_SKIPPED:
			await _return_lunger()
			if gen != _generation:
				return
			_banner.text = "%s: no usable action, turn skipped" % ev.source.display_name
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
			await views[ev.target.key].flash().finished
		BattleEvent.Type.HEALED:
			_spawn_number(ev.target, "+%d" % ev.amount, config.heal_color, config.number_font_size)
			statuses[ev.target.key].set_hp(ev.value, ev.target.max_hp)
			await _wait(config.hit_flash_duration)
		BattleEvent.Type.UNIT_DEFEATED:
			statuses[ev.target.key].play_defeat()
			await views[ev.target.key].play_defeat().finished
		BattleEvent.Type.SKILL_POINTS_CHANGED:
			_skill_points_label.text = "Skill points: %d / %d" % [ev.value, sim.balance.skill_point_max]
		BattleEvent.Type.ENERGY_CHANGED:
			statuses[ev.target.key].set_energy(ev.value, ev.target.max_energy)
		BattleEvent.Type.BATTLE_ENDED:
			await _return_lunger()
			if gen != _generation:
				return
			_show_end(ev.outcome)


## Steps the actor toward its first target (not itself), if any.
func _lunge(ev: BattleEvent) -> void:
	var actor_view: CombatantView = views[ev.source.key]
	for target in ev.targets:
		if target != ev.source:
			var dest := actor_view.home_position.lerp(views[target.key].home_position, config.lunge_fraction)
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
	if _choosing and _selected_skill != null:
		valid = sim.valid_targets(_selected_skill)
	for key: String in views:
		var unit: Combatant = _units_by_key[key]
		var color := Color.TRANSPARENT
		if not unit.is_alive():
			color = Color.TRANSPARENT
		elif valid.has(unit):
			var picked := unit == _selected_target or not _selected_skill.needs_target_choice()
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
	var kinds := [SkillData.Kind.BASIC, SkillData.Kind.SKILL, SkillData.Kind.ULTIMATE]
	for i in _action_buttons.size():
		var button := _action_buttons[i]
		var skill: SkillData = actor.skill_of_kind(kinds[i]) if actor != null else null
		button.visible = skill != null or actor == null
		button.disabled = skill == null or not sim.can_use(skill)
		button.set_pressed_no_signal(skill != null and skill == _selected_skill)
		var kind_name: String = SkillData.Kind.keys()[kinds[i]].capitalize()
		button.text = "%s\n%s  (%s)" % [kind_name, skill.display_name, _cost_text(skill)] if skill != null else kind_name
		button.tooltip_text = skill.description if skill != null else ""
	_confirm_button.disabled = actor == null
	if actor == null:
		_hint_label.text = ""


func _cost_text(skill: SkillData) -> String:
	var parts := PackedStringArray()
	if skill.skill_point_change != 0:
		parts.append("%+d SP" % skill.skill_point_change)
	if skill.energy_cost > 0:
		parts.append("%d Energy" % skill.energy_cost)
	return ", ".join(parts) if not parts.is_empty() else "free"


func _on_action_button(kind: SkillData.Kind) -> void:
	if not _choosing:
		return
	var skill := sim.current_actor().skill_of_kind(kind)
	if skill != null and sim.can_use(skill):
		_select_skill(skill)


func _select_skill(skill: SkillData) -> void:
	_selected_skill = skill
	var targets := sim.valid_targets(skill) if skill != null else ([] as Array[Combatant])
	if not targets.has(_selected_target):
		_selected_target = _default_target(skill, targets)
	_show_buttons_for(sim.current_actor())
	_update_hint()
	_refresh_rings()


## Keeps the last enemy aimed at; for ally skills picks the most hurt ally.
func _default_target(skill: SkillData, targets: Array[Combatant]) -> Combatant:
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
	if _selected_skill == null:
		_hint_label.text = "No usable action."
	elif _selected_skill.needs_target_choice():
		_hint_label.text = "Target: %s. Click a highlighted unit, or press Enter." % _selected_target.display_name
	else:
		_hint_label.text = "Hits every highlighted unit. Press Enter or click one."


func _on_view_clicked(view: CombatantView) -> void:
	if not _choosing or _selected_skill == null:
		return
	var unit: Combatant = _units_by_key[view.key]
	if sim.valid_targets(_selected_skill).has(unit):
		_selected_target = unit
		_confirm_selected()


func _confirm_selected() -> void:
	if not _choosing or _selected_skill == null or not sim.can_use(_selected_skill):
		return
	_play(sim.perform(_selected_skill, _selected_target))


# --- Screens and helpers -----------------------------------------------------

func _show_end(outcome: BattleSim.Outcome) -> void:
	_choosing = false
	_show_buttons_for(null)
	_clear_children(_turn_strip)
	_actor_label.text = ""
	var won := outcome == BattleSim.Outcome.VICTORY
	_result_label.text = "Victory" if won else "Defeat"
	_result_label.add_theme_color_override("font_color", config.victory_color if won else config.defeat_color)
	_end_screen.visible = true
	_restart_button.grab_focus()
	battle_finished.emit(outcome)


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
	if on:
		Engine.time_scale = autoplay_time_scale if autoplay_time_scale > 0 else config.autoplay_time_scale
	elif _fast:
		Engine.time_scale = 1.0
	_fast = on


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


static func _autoplay_from_args() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(AUTOPLAY_ARG):
			return arg.trim_prefix(AUTOPLAY_ARG).to_int()
	return 0

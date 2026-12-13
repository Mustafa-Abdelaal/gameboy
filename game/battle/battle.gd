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
const AUTOPLAY_ARG := "--autoplay="
const STAGE_ARG := "--stage="

## Actions to play by themselves at the start (hero and enemy turns both
## count). Negative: read `--autoplay=<n>` from the command line.
var autoplay_actions := -1
## Speed-up while autoplaying. 0 or less: use the config's autoplay_time_scale.
var autoplay_time_scale := 0.0

var sim: BattleSim
var _stage_root: Node3D
var _default_env: Environment
var _default_sun_transform: Transform3D
## The endless run the battles belong to.
var run: EndlessRun
## Set when this battle is a fight of a node-map run (RunSession.state); then `run` is unused.
var run_state: RunState
var _run_gold := 0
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
## Hit marks of the attack that is playing (see ClipMarks): the second of the clip each hit
## lands on, empty when the clip has none (then the old timing runs). `_mark_clip` is the clip.
var _mark_times := PackedFloat32Array()
var _mark_clip: StringName
var _pending_hits := 0  # marked hits and timeline cues whose feedback is still playing
var _cues: CuePlayer  # plays moves that have a MoveTimeline (spec 07 job 3)
var _strip: TimelineStrip  # rehearsal mode: the timeline bar at the bottom
var _autoplay_left := 0
var _autoplaying := false
var _run_autoplayed := false  # automatic runs never touch the saved best result
var _fast := false
var _clock: BattleClock
var _clock_label: Label
## Combatant.key -> HeroCard
var _hero_cards: Dictionary = {}
var _move_total := 0
var _total_token := 0
var _swap_mode := false  # the player pressed Swap and is picking a back-row hero
var _swap_target: Combatant
var _replace_prompt: Control
var _support_cards: Dictionary = {}  # supporter key -> SupportCard
## The boss of this fight (null when none), its wide HP bar and the charge it is telegraphing.
var _boss: Combatant
var _boss_hud: BossHud
var _tele_active := false
var _tele_dealt := 0
var _boss_stunned := false
var _stage_actor: Combatant  # whose turn / action it is on screen (HSR camera)
var _revealed: Dictionary = {}  # hero key -> true while an action touches a hero who is not the actor
var _cam_tween: Tween

@onready var _camera: Camera3D = %Camera
@onready var _units_root: Node3D = %Units
@onready var _status_layer: Control = %StatusLayer
@onready var _number_layer: Control = %NumberLayer
@onready var _banner: Label = %Banner
@onready var _toast: Label = %Toast
@onready var _support_column: HBoxContainer = %SupportColumn
@onready var _support_buff_label: Label = %SupportBuffLabel
@onready var _end_screen: Control = %EndScreen
@onready var _result_label: Label = %ResultLabel
@onready var _restart_button: Button = %RestartButton
@onready var _menu_button: Button = %MenuButton
@onready var _change_squad_button: Button = %ChangeSquadButton
@onready var _pause_menu: Control = %PauseMenu
@onready var _stats_label: Label = %StatsLabel
@onready var _wave_label: Label = %WaveLabel
@onready var _reward_screen: Control = %RewardScreen
@onready var _move_total_label: Label = %MoveTotalLabel
@onready var _cards_box: HBoxContainer = %Cards
var _hub: AudioHub

# The 2D HUD is built in code by _build_hud() (every wave, so a content reload restyles it).
var _hud: HudConfig
var _hud_layer: Control
var _turn_rail: TurnRail
var _hero_cards_box: HBoxContainer
var _back_cards_box: HBoxContainer
var _actor_label: Label
var _hint_label: Label
var _confirm_button: Button
var _action_row: HBoxContainer
var _action_buttons: Array[ActionButton] = []
var _swap_button: ActionButton
var _pips: SkillPips
var _plate: TargetPlate
var _marks: TargetMarks
var _bar_actor: Combatant  # whose actions the bar shows (it pops in when this changes)
var _bar_tween: Tween
var _banner_tween: Tween
var _valid_now: Array[Combatant] = []  # the units a bracket is drawn around
var _rehearse_id: StringName = &""  # rehearsal mode (developer): the hero practising alone, else empty
var _rehearse_last := ""  # the last move key pressed in rehearsal: basic, light, heavy or ultimate
var _rehearse_pending := ""  # a move to play as soon as the fresh battle has started
const REHEARSE_ARG := "--rehearse="
const REHEARSE_MOVE_ARG := "--rehearse-move="
const REHEARSE_KEYS := {KEY_1: "basic", KEY_2: "light", KEY_3: "heavy", KEY_4: "ultimate"}
const REHEARSE_KINDS := {"basic": MoveData.Kind.BASIC, "light": MoveData.Kind.LIGHT, "heavy": MoveData.Kind.HEAVY}
var _target_mode := false  # the player picked an action on purpose, so Escape backs out of it
const ACTION_KINDS := [MoveData.Kind.BASIC, MoveData.Kind.LIGHT, MoveData.Kind.HEAVY, MoveData.Kind.SIGNATURE]


func _ready() -> void:
	get_viewport().physics_object_picking = true
	fx = EffectsPlayer.new()
	fx.name = "Effects"
	add_child(fx)
	_clock = BattleClock.new()
	_clock.name = "Clock"
	add_child(_clock)
	_clock.changed.connect(_on_clock_changed)
	_cues = CuePlayer.new()
	_cues.name = "Cues"
	add_child(_cues)
	_cues.setup(self)
	_hub = AudioHub.get_hub(get_tree())
	UiTheme.apply($HUD/Root)
	_register_inputs()
	_restart_button.pressed.connect(play_again)
	_menu_button.pressed.connect(_on_menu_pressed)
	_change_squad_button.pressed.connect(_on_change_squad_pressed)
	_pause_menu.resume_requested.connect(_close_pause)
	_pause_menu.give_up_requested.connect(_give_up)
	if autoplay_actions < 0:
		autoplay_actions = _autoplay_from_args()
	_rehearse_id = RunSetup.rehearse_hero
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(REHEARSE_ARG):
			_rehearse_id = StringName(arg.trim_prefix(REHEARSE_ARG))
		elif arg.begins_with(REHEARSE_MOVE_ARG):
			_rehearse_pending = arg.trim_prefix(REHEARSE_MOVE_ARG)
	if _rehearse_id != &"" and Content.registry.character(_rehearse_id) == null:
		push_warning("rehearsal: no hero '%s', using a normal battle" % _rehearse_id)
		_rehearse_id = &""
	restart()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--vfx="):
			_debug_vfx(arg.trim_prefix("--vfx="))
		elif arg.begins_with("--bossfx="):
			_debug_boss_fx(arg.trim_prefix("--bossfx="))


## Debug for screenshots: `--vfx=<name>@<seconds>` plays one effect (hit, heavy, crit, ult, heal, shield,
## shieldhit, bleed, bleedtick, atkup, defdown, taunt), then freezes the game that many seconds later.
func _debug_vfx(spec: String) -> void:
	var parts := spec.split("@")
	var wait := float(parts[1]) if parts.size() > 1 else 0.3  # tune-ok
	await get_tree().create_timer(0.3).timeout  # tune-ok
	var hero: CombatantView = views[sim.party[0].key]
	var foe: CombatantView = views[sim.enemies[0].key]
	var key: String = sim.party[0].key
	var style := _style_for(sim.party[0], null)
	match parts[0]:
		"hit", "heavy", "crit":
			var weight := EffectsPlayer.Weight.HEAVY if parts[0] == "heavy" else EffectsPlayer.Weight.NORMAL
			fx.hit(style, hero.muzzle_position(), foe.chest_position(), foe.global_position, weight, parts[0] == "crit", 0.3)  # tune-ok
		"ult":
			fx.ultimate_cinematic(style, sim.party[0].display_name, hero.global_position, hero.chest_position())
		"heal":
			fx.heal(hero.global_position, hero.chest_position())
		"shield", "shieldhit":
			fx.status_applied(hero, key, load("res://content/statuses/placeholder_shield.tres"))
			if parts[0] == "shieldhit":
				await get_tree().create_timer(0.5).timeout  # tune-ok
				fx.shield_hit(key)
		"bleed":
			fx.status_applied(foe, sim.enemies[0].key, load("res://content/statuses/placeholder_bleed.tres"))
		"bleedtick":
			fx.bleed_tick(foe.chest_position())
		"atkup":
			fx.status_applied(hero, key, load("res://content/statuses/placeholder_attack_up.tres"))
		"defdown":
			fx.status_applied(foe, sim.enemies[0].key, load("res://content/statuses/placeholder_defense_down.tres"))
		"taunt":
			fx.status_applied(hero, key, load("res://content/statuses/placeholder_taunt.tres"))
	if wait < 0.0:
		return  # no freeze: the screenshot's frame count picks the moment
	await get_tree().create_timer(wait).timeout
	get_tree().paused = true


## Debug for screenshots: `--boss` starts a node-map run (normal) already standing on its boss node.
func _debug_jump_to_boss() -> void:
	RunSession.start(&"normal")
	var state := RunSession.state
	state.current_node = state.map.boss_node().id
	state._node_open = true


## Debug: `--bossphase=<n>` puts the boss's HP one point above the threshold of its n-th phase (1 = the
## first phase after the opening), so the next hit starts that phase.
func _debug_boss_phase() -> void:
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--bossphase="):
			continue
		var n := arg.trim_prefix("--bossphase=").to_int()
		for unit in sim.enemies:
			var enemy := unit.data as EnemyData
			if enemy != null and n >= 1 and n <= enemy.phases.size():
				unit.hp = int(unit.max_hp * enemy.phases[n - 1].hp_threshold / 100.0) + 1  # tune-ok
				unit.phases_started = n - 1


## Debug: `--bossfx=<telegraph|retarget|meter|break|miss|phase1|phase2>@<seconds>` plays the boss
## events by hand through the normal presentation, then freezes the game that many seconds after the last one starts.
func _debug_boss_fx(spec: String) -> void:
	var parts := spec.split("@")
	var wait := float(parts[1]) if parts.size() > 1 else 0.6  # tune-ok
	await get_tree().create_timer(0.3).timeout  # tune-ok
	if _boss == null:
		return
	var enemy := _boss.data as EnemyData
	var drown: MoveData
	for phase in enemy.phases:
		for entry in phase.moves:
			if entry.telegraphed:
				drown = entry.move
	var threshold := int(_boss.max_hp * 0.12)  # tune-ok
	var events: Array[BattleEvent] = []
	var tele := BattleEvent.new(BattleEvent.Type.BOSS_TELEGRAPH)
	tele.source = _boss
	tele.target = sim.party[0]
	tele.move = drown
	tele.amount = threshold
	tele.value = 1
	match parts[0]:
		"telegraph":
			events = [tele]
		"retarget":
			var again := BattleEvent.new(BattleEvent.Type.BOSS_TELEGRAPH)
			again.source = _boss
			again.target = sim.party[mini(1, sim.party.size() - 1)]
			again.move = drown
			again.amount = threshold
			events = [tele, again]
		"meter":
			var hit := BattleEvent.new(BattleEvent.Type.DAMAGE_DEALT)
			hit.source = sim.party[0]
			hit.target = _boss
			hit.amount = int(threshold * 0.6)  # tune-ok
			hit.value = _boss.hp - hit.amount
			events = [tele, hit]
		"break":
			var broke := BattleEvent.new(BattleEvent.Type.BOSS_BREAK)
			broke.source = _boss
			broke.move = drown
			broke.amount = threshold
			broke.value = threshold
			events = [tele, broke]
		"miss":
			var skipped := BattleEvent.new(BattleEvent.Type.TURN_SKIPPED)
			skipped.source = _boss
			events = [tele, skipped]
		"phase1", "phase2":
			var started := BattleEvent.new(BattleEvent.Type.BOSS_PHASE_STARTED)
			started.source = _boss
			started.amount = 0 if parts[0] == "phase1" else 1
			started.phase = enemy.phases[started.amount]
			events = [started]
	for i in events.size():
		if i == events.size() - 1:
			_present(events[i])
		else:
			await _present(events[i])
	if wait < 0.0:
		return
	await get_tree().create_timer(wait).timeout
	get_tree().paused = true


## A sound effect through the shared AudioHub (sound keys live in content/audio/audio.tres).
func _sfx(key: StringName) -> void:
	if _hub != null:
		_hub.play_sfx(key)


func _exit_tree() -> void:
	if is_instance_valid(_hub):
		_hub.set_ducked(false)
	get_tree().paused = false
	_set_fast(false)
	if is_instance_valid(_clock):
		_clock.reset()  # time scale and audio speed back to 1 for the next scene


func _process(_delta: float) -> void:
	for key: String in statuses:
		var raise := 0.0
		var unit: Combatant = _units_by_key[key]
		if unit.is_party() and not unit.in_back_row:
			# With only the actor on screen there is nothing to stagger against: the tag sits on the head.
			raise = 0.0 if config.only_actor_visible else (sim.party.size() - 1 - unit.slot) * config.party_tag_stagger
		elif unit.is_party() and unit.in_back_row:
			raise = config.back_tag_lift + (unit.slot % 2) * config.back_tag_stagger  # tune-ok
		elif not unit.is_party():
			raise = _hud.enemy_tag_lift
		statuses[key].follow(_camera.unproject_position(views[key].status_anchor()) - Vector2(0, raise))
	_separate_tags()
	_update_target_marks()


## Pushes visible name tags up until no two overlap (a minimum gap from the HUD data), and keeps
## each one inside the screen's top margin. The tag lowest on screen stays put.
func _separate_tags() -> void:
	var tags: Array[UnitStatus] = []
	for key: String in statuses:
		var tag: UnitStatus = statuses[key]
		if tag.visible and tag.modulate.a > 0.01 and tag.get_combined_minimum_size().y > 1.0:  # tune-ok
			tags.append(tag)
	tags.sort_custom(func(a: UnitStatus, b: UnitStatus) -> bool: return a.position.y + a.size.y > b.position.y + b.size.y)
	var placed: Array[UnitStatus] = []
	for tag in tags:
		var moved := true
		var guard := 0
		while moved and guard < tags.size():
			moved = false
			guard += 1
			for other in placed:
				var across := tag.position.x < other.position.x + other.size.x and other.position.x < tag.position.x + tag.size.x
				var down := tag.position.y + tag.size.y + _hud.tag_gap > other.position.y and other.position.y + other.size.y + _hud.tag_gap > tag.position.y
				if across and down:
					# Resolve sideways first (away from the other tag), so tags stay on their own heads.
					var tag_mid := tag.position.x + tag.size.x / 2.0  # tune-ok
					var other_mid := other.position.x + other.size.x / 2.0  # tune-ok
					if tag_mid >= other_mid:
						tag.position.x = other.position.x + other.size.x + _hud.tag_gap
					else:
						tag.position.x = other.position.x - _hud.tag_gap - tag.size.x
					moved = true
		tag.position.y = maxf(tag.position.y, _hud.tag_min_top)
		placed.append(tag)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F9:
		reload_content()
		get_viewport().set_input_as_handled()
	elif key != null and key.pressed and not key.echo and _rehearsal_key(key.keycode):
		get_viewport().set_input_as_handled()
	elif key != null and key.pressed and not key.echo and _clock_key(key.keycode):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and not _end_screen.visible:
		if _choosing and _swap_mode:
			_select_skill(_selected_skill)  # leave swap mode
		elif _choosing and _target_mode:
			_target_mode = false
			_select_skill(null)  # back out of target mode
			_stage_camera(sim.current_actor(), true)
		else:
			_open_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept") and _choosing:
		_confirm_selected()
		get_viewport().set_input_as_handled()
	elif _choosing and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up")):
		_cycle_target(-1)
		get_viewport().set_input_as_handled()
	elif _choosing and (event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down")):
		_cycle_target(1)
		get_viewport().set_input_as_handled()
	elif _hotkey_pressed(event):
		get_viewport().set_input_as_handled()


# --- Rehearsal mode (spec 07 job 2) ---------------------------------------------

## The practice room: one hero alone against the training dummy of content/encounters/rehearsal.tres,
## same seed every time, so every replay of a move is identical.
func _rehearsal_sim() -> BattleSim:
	var content := Content.registry
	var enemies: Array = []
	var encounter := content.encounter(&"rehearsal")
	if encounter != null:
		enemies.assign(encounter.enemies)
	var seed_value := content.sandbox().rng_seed
	return BattleSim.new([content.character(_rehearse_id)], enemies, content.balance(), seed_value)


## Plays the start of the fresh battle, then the move that was asked for (if any).
func _rehearsal_begin() -> void:
	var gen := _generation
	await _play(sim.start())
	if gen != _generation or _rehearse_pending.is_empty():
		return
	var which := _rehearse_pending
	_rehearse_pending = ""
	_rehearsal_fire(which)


## 1 basic, 2 light, 3 heavy, 4 ultimate, R replays the last one. Each press rebuilds the whole battle.
func _rehearsal_key(keycode: Key) -> bool:
	if _rehearse_id == &"" or _pause_menu.visible:
		return false
	var which := ""
	if REHEARSE_KEYS.has(keycode):
		which = REHEARSE_KEYS[keycode]
	elif keycode == KEY_R:
		which = _rehearse_last
	else:
		return false
	if not which.is_empty():
		_rehearsal_run(which)
	return true


## Starts the battle over from the same start and plays `which` on it.
func _rehearsal_run(which: String) -> void:
	_rehearse_last = which
	_rehearse_pending = which
	restart()


## Fires one move on the fresh battle: the hero's own move of that kind, or the ultimate with
## full energy (queued and resolved the same way the game does for a click on the hero card).
func _rehearsal_fire(which: String) -> void:
	var actor := sim.current_actor()
	if actor == null or not actor.is_party():
		return
	if which == "ultimate":
		actor.energy = actor.max_energy
		var ult := sim.ultimate_of(actor)
		if ult == null:
			_show_toast("No ultimate")
			return
		var targets := sim.valid_targets_for(actor, ult)
		var target := _default_target(ult, targets) if ult.needs_target_choice() else null
		if sim.queue_ultimate(actor, target):
			_play(sim.resolve_all())
		return
	var move := actor.move_of_kind(REHEARSE_KINDS.get(which, MoveData.Kind.BASIC))
	if move == null or not sim.can_use(move):
		_show_toast("Cannot use %s" % which)
		return
	_play(sim.perform(move, _default_target(move, sim.valid_targets(move))))


## The key hint at the bottom of the screen in rehearsal mode.
func _rehearsal_hint() -> void:
	var label := HudKit.label(_hud, "1 Basic  2 Light  3 Heavy  4 Ultimate  R Replay  F6 Slow  F7 Pause  F8 Step", _hud.hint_font_size)
	label.name = "RehearsalHint"
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	label.offset_bottom = -float(_hud.screen_margin)
	_hud_layer.add_child(label)
	_strip = TimelineStrip.new()
	_strip.name = "TimelineStrip"
	_strip.cues = _cues
	_strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_strip.offset_left = float(_hud.screen_margin) + TimelineStrip.LEFT_INSET
	_strip.offset_right = -float(_hud.screen_margin)
	_strip.offset_bottom = -float(_hud.screen_margin + _hud.hint_font_size * 2)
	_strip.offset_top = _strip.offset_bottom - TimelineStrip.BAR_HEIGHT
	_hud_layer.add_child(_strip)


## Developer-mode debug keys for the battle clock: F6 cycles slow motion, F7 pauses, F8 steps one frame.
func _clock_key(keycode: Key) -> bool:
	if _clock == null or not AnimationMapStore.developer_mode():
		return false
	match keycode:
		KEY_F6:
			_clock.cycle_slow()
		KEY_F7:
			_clock.toggle_pause()
		KEY_F8:
			_clock.step()
		_:
			return false
	return true


## Shows the clock's speed in the top-left corner ("0.25x", "PAUSED"); hidden at normal speed.
func _on_clock_changed() -> void:
	if _clock_label == null:
		_clock_label = Label.new()
		_clock_label.name = "ClockLabel"
		_clock_label.position = Vector2(12, 8)  # tune-ok
		_clock_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))  # tune-ok
		_clock_label.add_theme_color_override("font_outline_color", Color.BLACK)  # tune-ok
		_clock_label.add_theme_constant_override("outline_size", 6)  # tune-ok
		_clock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$HUD.add_child(_clock_label)
	var text := _clock.label()
	_clock_label.text = text
	_clock_label.visible = not text.is_empty()


## Hotkeys: 1-4 pick an action, Q/W/E/R fire the ultimate of the hero in that front slot, Tab swaps.
func _hotkey_pressed(event: InputEvent) -> bool:
	if sim == null or _end_screen.visible or _reward_screen.visible or _pause_menu.visible:
		return false
	for i in _action_buttons.size():
		if event.is_action_pressed("battle_action_%d" % i):
			if _choosing and _action_buttons[i].visible:
				_on_action_button(ACTION_KINDS[i], true)
			return true
	for unit in sim.party:
		if not unit.in_back_row and event.is_action_pressed("battle_ult_%d" % unit.slot):
			_on_card_pressed(unit)
			return true
	if event.is_action_pressed("battle_swap"):
		if _swap_button.visible and not _swap_button.disabled:
			_on_swap_button()
		return true
	return false


## Adds the battle's own input actions at runtime (project.godot is not touched): the keys come
## from the hotkey labels in the HUD config, the gamepad buttons are fixed.
func _register_inputs() -> void:
	var hud := Content.registry.presentation().hud
	var pad := [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER]
	for i in hud.action_hotkeys.size():
		_add_action("battle_action_%d" % i, hud.action_hotkeys[i], pad[i] if i < pad.size() else -1)
	for i in hud.ult_hotkeys.size():
		_add_action("battle_ult_%d" % i, hud.ult_hotkeys[i], -1)
	_add_action("battle_swap", hud.swap_hotkey, JOY_BUTTON_BACK)


func _add_action(action: String, key_name: String, pad_button: int) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var key := InputEventKey.new()
	key.physical_keycode = OS.find_keycode_from_string(key_name)
	InputMap.action_add_event(action, key)
	if pad_button >= 0:
		var button := InputEventJoypadButton.new()
		button.button_index = pad_button
		InputMap.action_add_event(action, button)


## Arrow keys (or the d-pad): move the target pick to the previous or next valid unit.
func _cycle_target(step: int) -> void:
	var list: Array[Combatant] = []
	var current: Combatant
	if _swap_mode:
		list = sim.replacement_choices()
		current = _swap_target
	elif _selected_skill != null and _selected_skill.needs_target_choice():
		list = sim.valid_targets(_selected_skill)
		current = _selected_target
	if list.size() < 2:  # tune-ok
		return
	var picked: Combatant = list[posmod(list.find(current) + step, list.size())]
	if _swap_mode:
		_swap_target = picked
	else:
		_selected_target = picked
	_update_hint()
	_refresh_rings()
	if not _swap_mode:
		_stage_pick_camera()


## Starts a new run from the current content (same seed unless play_again()).
func restart() -> void:
	var content := Content.registry
	if RunSession.state == null and "--boss" in OS.get_cmdline_user_args():
		_debug_jump_to_boss()
	if "--fullsquad" in OS.get_cmdline_user_args():
		_debug_full_squad()
	if RunSession.state == null and "--hubweapons" in OS.get_cmdline_user_args():  # screenshots: a run fight with weapons held
		RunSession.start_demo(5)  # tune-ok
		RunSession.give_demo_weapons()
		RunSession.state.choose_node(RunSession.state.available_nodes()[0].id)
	run_state = RunSession.state
	if _run_seed < 0:
		_run_seed = RunSetup.rng_seed if RunSetup.rng_seed >= 0 else content.endless().rng_seed
	run = EndlessRun.new(content.endless(), content.balance(), content.upgrades(), _run_seed)
	_start_wave()


## Debug for screenshots: `--fullsquad` starts with 4 front, 4 back and 1 support hero.
func _debug_full_squad() -> void:
	var content := Content.registry
	RunSetup.squad = _heroes_by_id(content, ["brann", "dax", "garrow", "kiana"])
	RunSetup.back_row = _heroes_by_id(content, ["mora", "zephyra", "ashbrand", "liora"])
	RunSetup.support = _heroes_by_id(content, ["orrin"])


func _heroes_by_id(content: ContentRegistry, ids: Array) -> Array[CharacterData]:
	var out: Array[CharacterData] = []
	for id: String in ids:
		out.append(content.character(StringName(id)))
	return out


## The Play again button: a new run with a new seed.
func play_again() -> void:
	if run_state != null:
		_continue_run()
		return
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
	_pending_hits = 0  # feedback of the old battle never finishes counting
	_cues.clear()
	_selected_skill = null
	_selected_target = null
	_set_fast(false)
	_clear_children(_units_root)
	_clear_children(_status_layer)
	_clear_children(_number_layer)
	views.clear()
	statuses.clear()
	_units_by_key.clear()
	_clear_children(_support_column)
	_support_cards.clear()
	_hero_cards.clear()
	_total_token += 1
	_move_total_label.visible = false
	_end_screen.visible = false
	_reward_screen.visible = false
	_hide_banner(true)
	if _boss_hud != null:
		_boss_hud.queue_free()
	_boss_hud = null
	_boss = null
	_tele_active = false
	_tele_dealt = 0
	_boss_stunned = false
	_stage_actor = null
	_revealed.clear()
	if _cam_tween != null:
		_cam_tween.kill()

	config = Content.registry.presentation()
	_build_hud()
	_camera.fov = config.cam_fov if config.only_actor_visible else config.camera_fov
	fx.setup(_camera, config)
	_camera.look_at_from_position(config.camera_position, config.camera_look_at, Vector3.UP)
	if _rehearse_id != &"":
		sim = _rehearsal_sim()
	else:
		sim = run_state.start_battle() if run_state != null else run.start_wave()
	_debug_boss_phase()
	_apply_stage()
	fx.apply_glow(($WorldEnvironment as WorldEnvironment).environment)
	_update_wave_label()
	for unit in sim.party + sim.back_row:
		_add_view(unit, _home_for(unit), _look_for(unit))
		if not unit.is_alive():
			views[unit.key].play_defeat()
			statuses[unit.key].play_defeat()
	_spawn_side(sim.enemies, config.enemy_center, config.enemy_slot_spacing, config.party_center)
	_setup_boss()
	_refresh_pair_idles()
	_pips.set_points(sim.skill_points, sim.balance.skill_point_max, false)
	for unit in sim.party + sim.back_row:
		var card := HeroCard.new()
		card.setup(unit, config, _ult_hotkey(unit))
		card.pressed.connect(_on_card_pressed.bind(unit))
		_hero_cards[unit.key] = card
	_build_support_zone()
	_layout_cards()
	_show_buttons_for(null)
	_stage_refresh()
	_stage_camera(null, false)

	if autoplay_actions >= 0:
		_autoplay_left = autoplay_actions
		autoplay_actions = -1  # applies to the whole run, set once
	_autoplaying = _autoplay_left > 0
	_run_autoplayed = _run_autoplayed or _autoplaying
	_set_fast(_autoplaying)
	if _rehearse_id != &"":
		_rehearsal_begin()
		return
	if run != null:
		_announce_wave()
	_play(sim.start())


## Endless: the notice at the start of each wave ("WAVE 3", or "BOSS WAVE"). It fades by itself.
func _announce_wave() -> void:
	_show_banner(config.boss_wave_banner_text if run.is_boss_wave() else config.wave_banner_text % run.wave, true)
	var gen := _generation
	await _wait(config.wave_banner_time)
	if gen == _generation:
		_hide_banner()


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


## True while the LAST autoplayed action (number n of --autoplay=n) is being played, at
## normal speed. tools/capture_clip.sh records exactly this stretch.
func is_last_autoplay_action_running() -> bool:
	return _autoplaying and _autoplay_left <= 0


func is_end_screen_visible() -> bool:
	return _end_screen.visible


# --- Building the stage ------------------------------------------------------

## Builds the environment for this fight (sky, floor, props, particles) from a StageData,
## or brings back the plain scene look when no stage applies.
func _apply_stage() -> void:
	var world_env: WorldEnvironment = $WorldEnvironment
	var sun: DirectionalLight3D = $Sun
	var floor_node: MeshInstance3D = $Floor
	if _stage_root == null:
		_stage_root = Node3D.new()
		_stage_root.name = "Stage"
		add_child(_stage_root)
		_default_env = world_env.environment
		_default_sun_transform = sun.transform
	var data := _pick_stage()
	floor_node.visible = data == null
	if data == null:
		StageBuilder.clear(_stage_root)
		world_env.environment = _default_env
		sun.transform = _default_sun_transform
		sun.light_color = Color.WHITE  # tune-ok
		sun.light_energy = 1.0
		return
	StageBuilder.build(data, _stage_root, world_env, sun)


## The stage of this fight: the `--stage=<id>` argument, else the run's or endless list. Null = plain look.
func _pick_stage() -> StageData:
	var content := Content.registry
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(STAGE_ARG):
			var forced := content.stage(StringName(arg.trim_prefix(STAGE_ARG)))
			if forced != null:
				return forced
	if _rehearse_id != &"":
		var rehearsal := content.encounter(&"rehearsal")
		return rehearsal.stage if rehearsal != null else null
	if run_state != null:
		var node := run_state.current()
		if node.kind == RunNode.Kind.BOSS and run_state.config.boss_stage != null:
			return run_state.config.boss_stage
		return _stage_from(run_state.config.stages, node.id)
	if run.pattern_stage() != null:
		return run.pattern_stage()
	return _stage_from(content.endless().stages, run.wave - 1)


static func _stage_from(list: Array[StageData], index: int) -> StageData:
	if list.is_empty():
		return null
	return list[posmod(index, list.size())]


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


## Boss fights: the wide bar replaces the boss's small HP bar, and the boss gets its opening look.
func _setup_boss() -> void:
	for unit in sim.enemies:
		var enemy := unit.data as EnemyData
		if enemy == null or enemy.phases.is_empty() or not views.has(unit.key):
			continue
		_boss = unit
		_boss_hud = BossHud.new()
		$HUD/Root.add_child(_boss_hud)
		_boss_hud.setup(unit, config)
		statuses[unit.key].set_boss_mode()
		views[unit.key].set_phase_look(unit.phases_started)
		return


func _is_boss(unit: Combatant) -> bool:
	return unit != null and unit == _boss


## The boss's charge is over (fired, broken or skipped): aura, marker, banner and meter go.
func _clear_telegraph() -> void:
	if _boss == null:
		return
	fx.telegraph_clear(_boss.key)
	_boss_hud.hide_telegraph()
	_tele_active = false
	_tele_dealt = 0


## Damage that reached the boss while it charges moves the break meter.
func _boss_hit(ev: BattleEvent, add_to_meter := true) -> void:
	if not _is_boss(ev.target):
		return
	_boss_hud.set_hp(ev.value, ev.target.max_hp)
	if add_to_meter and _tele_active:
		_tele_dealt += ev.amount
		_boss_hud.set_meter(_tele_dealt)


func _layout_cards() -> void:
	for card: HeroCard in _hero_cards.values():
		if card.get_parent() != null:
			card.get_parent().remove_child(card)
	for unit in sim.party:
		_hero_cards_box.add_child(_hero_cards[unit.key])
		_hero_cards[unit.key].set_compact(false)
		_hero_cards[unit.key].set_hotkey(_ult_hotkey(unit))
	for unit in sim.back_row:
		_back_cards_box.add_child(_hero_cards[unit.key])
		_hero_cards[unit.key].set_compact(true)
		_hero_cards[unit.key].set_hotkey("")


func _ult_hotkey(unit: Combatant) -> String:
	if unit.in_back_row or unit.slot >= _hud.ult_hotkeys.size():
		return ""
	return _hud.ult_hotkeys[unit.slot]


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
	_show_run_weapon(view, unit)
	if unit.in_back_row:
		view.set_size_factor(config.back_row_scale)
	view.clicked.connect(_on_view_clicked)
	views[unit.key] = view
	fx.add_blob_shadow(view)
	_units_by_key[unit.key] = unit

	var status: UnitStatus = STATUS_SCENE.instantiate()
	_status_layer.add_child(status)
	status.setup(unit, config)
	statuses[unit.key] = status
	if not unit.is_party():
		status.z_index = -unit.slot  # the tag above a neighbour's bar keeps its chips readable
	status.set_compact(unit.in_back_row)


## A party hero holding a weapon from the run shows it in the hand (a placeholder shape by class).
func _show_run_weapon(view: CombatantView, unit: Combatant) -> void:
	if run_state == null or not unit.is_party():
		return
	for hero in run_state.all_heroes():
		if hero.data == unit.data:
			view.set_run_weapon(hero.weapon, Content.registry.weapon_looks())
			return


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
	await _drain_hits()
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
	if _autoplaying and (_autoplay_left <= 0 or (run_state == null and run.is_over())):
		_autoplaying = false
		_set_fast(false)
		autoplay_finished.emit()
	if sim.is_over() or events.is_empty():
		return
	if _rehearse_id != &"":
		return  # rehearsal: after the move nothing else happens, the hero waits for the next key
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
			for card_key: String in _hero_cards:
				_hero_cards[card_key].set_active(card_key == ev.source.key)
			_stage_set_actor(ev.source)
			_stage_camera(ev.source, true)
			_refresh_turn_strip()
			_refresh_rings()
		BattleEvent.Type.ACTION_USED:
			await _return_lunger()
			if gen != _generation:
				return
			_move_total = 0
			_move_total_label.visible = false
			if _is_boss(ev.source) and _tele_active:
				_clear_telegraph()  # the charged attack fires
			_show_banner("%s: %s" % [ev.source.display_name, ev.move.display_name])
			_cur_move = ev.move
			_cur_source = ev.source
			_stage_action(ev)
			var is_ult := ev.move != null and ev.move.kind == MoveData.Kind.ULTIMATE
			if is_ult:
				_sfx(&"ultimate_blast")
			_mark_times = PackedFloat32Array()
			var timeline := _cues.timeline_for(ev)  # a move with a timeline is played by the cue player
			if timeline == null:
				_cues.clear()
			var played: StringName = &""
			if views.has(ev.source.key):
				played = views[ev.source.key].play_attack(is_ult, ev.move.id if ev.move != null else &"", 0, ev.move)
				if not (is_ult and ev.source.is_party()):  # a cinematic ultimate runs on its own clock
					_load_marks(ev, played)
				if is_ult:
					var uv: CombatantView = views[ev.source.key]
					if ev.source.is_party():
						await fx.ultimate_cinematic(_style_for(ev.source, ev.move), ev.source.display_name, uv.global_position, uv.chest_position(), Color(0, 0, 0, 0), uv)  # tune-ok
						if gen != _generation:
							return
					else:
						fx.ultimate(_style_for(ev.source, ev.move), uv.global_position, uv.chest_position())
			if _style_for(ev.source, ev.move).kind == EffectStyle.Kind.SLASH:
				_sfx(&"swing_heavy" if ev.move != null and ev.move.kind == MoveData.Kind.HEAVY else &"swing")
			if timeline != null:
				_cues.begin(ev, timeline, played)
			else:
				await _lunge(ev)
		BattleEvent.Type.TURN_SKIPPED:
			await _return_lunger()
			if gen != _generation:
				return
			if _is_boss(ev.source) and (_tele_active or _boss_stunned):
				var text := config.vfx.miss_text if _tele_active else config.vfx.stun_text
				_clear_telegraph()
				_boss_stunned = false
				_boss_hud.notice(text, config.vfx.notice_time)
				await _wait(config.vfx.notice_time)
				return
			if ev.amount > 0:
				_show_banner("%s is %s: turn lost" % [ev.source.display_name, "stunned" if ev.amount == 1 else "broken"])
			else:
				_show_banner(("%s: no target" if ev.source.in_back_row else "%s: no usable action, turn skipped") % ev.source.display_name)
			await _wait(config.after_action_pause)
			if gen != _generation:
				return
			_hide_banner()
		BattleEvent.Type.DAMAGE_DEALT:
			if _cues.handles(ev):
				await _cues.hit(ev)  # returns at the blow's contact; its cues play on by themselves
				if gen != _generation:
					return
			elif _marks_apply(ev):
				await _wait_for_mark(ev)  # hold until the blow lands in the clip
				if gen != _generation:
					return
				_marked_hit(ev)  # not awaited: the next hit's mark must not wait for this one's effects
			else:
				await _damage_feedback(ev, false)
				if gen != _generation:
					return
		BattleEvent.Type.HEALED:
			_stage_reveal(ev.target)
			_sfx(&"heal")
			if views.has(ev.target.key):
				fx.heal(views[ev.target.key].global_position, views[ev.target.key].chest_position())
			_spawn_number(ev.target, "+%d" % ev.amount, config.heal_color, config.number_font_size)
			statuses[ev.target.key].set_hp(ev.value, ev.target.max_hp)
			_card_hp(ev.target, ev.value)
			_boss_hit(ev, false)
			await _wait(config.hit_flash_duration)
		BattleEvent.Type.STATUS_APPLIED:
			_stage_reveal(ev.target)
			_status_chips(ev)
			var effect := ev.status.effect
			if views.has(ev.target.key):
				fx.status_applied(views[ev.target.key], ev.target.key, effect)
			_sfx(&"status_apply")
			_sfx(&"buff_up" if effect.good else &"debuff_down")
			_spawn_number(ev.target, effect.pop_label(), config.status_good_pop_color if effect.good else config.status_bad_pop_color, config.status_pop_font_size, 1.0, config.status_pop_outline_size, false)
			await _wait(config.hit_flash_duration)
		BattleEvent.Type.STATUS_EXPIRED, BattleEvent.Type.STATUS_TICKED:
			_status_chips(ev)
			if ev.type == BattleEvent.Type.STATUS_EXPIRED and ev.status != null:
				fx.status_removed(ev.target.key, ev.status.effect)
		BattleEvent.Type.SHIELD_ABSORBED:
			_stage_reveal(ev.target)
			_status_chips(ev)
			_sfx(&"hit_shield")
			fx.shield_hit(ev.target.key)
			_spawn_number(ev.target, "Shield -%d" % ev.amount, config.shield_number_color, config.dot_font_size)
		BattleEvent.Type.DOT_TICK:
			_stage_reveal(ev.target)
			_sfx(&"bleed_tick")
			if views.has(ev.target.key):
				fx.bleed_tick(views[ev.target.key].chest_position())
			_spawn_number(ev.target, "%d" % ev.amount, config.dot_color, config.dot_font_size)
			statuses[ev.target.key].set_hp(ev.value, ev.target.max_hp)
			_card_hp(ev.target, ev.value)
			_boss_hit(ev)
			await views[ev.target.key].flash().finished
		BattleEvent.Type.HIT_RETARGETED:
			pass  # the next damage number simply appears on the new target
		BattleEvent.Type.ENEMY_ENTERED:
			_sfx(&"enemy_growl")
			_spawn_unit(ev.target, _enemy_middle, config.enemy_center, config.enemy_slot_spacing, config.party_center)
			_update_wave_label()
			_pop_in(ev.target)
		BattleEvent.Type.BOSS_PHASE_STARTED:
			await _present_phase(ev)
			if gen != _generation:
				return
		BattleEvent.Type.BOSS_TELEGRAPH:
			await _present_telegraph(ev)
			if gen != _generation:
				return
		BattleEvent.Type.FOLLOW_UP_TURN:
			if _boss_hud != null:
				var v := config.vfx
				_boss_hud.notice(v.follow_up_text, v.follow_up_time, v.follow_up_font_size, v.follow_up_color)
				await _wait(v.follow_up_time)
				if gen != _generation:
					return
		BattleEvent.Type.STATUS_CLEANSED:
			_stage_reveal(ev.target)
			_sfx(&"heal")
			if views.has(ev.target.key):
				fx.heal(views[ev.target.key].global_position, views[ev.target.key].chest_position())
			_spawn_number(ev.target, (ev.effect as CleanseEffect).label(), config.status_good_pop_color, config.status_pop_font_size)
			await _wait(config.hit_flash_duration)
		BattleEvent.Type.LAYER_LOST:
			_sfx(&"hit_shield")
			statuses[ev.target.key].set_layers(ev.amount, ev.value)
		BattleEvent.Type.LAYERS_BROKEN:
			_sfx(&"hit_heavy")
			statuses[ev.target.key].set_layers(0, ev.target.layers_max, true)
			_spawn_number(ev.target, "BROKEN!", config.crit_color, config.crit_font_size)
			if views.has(ev.target.key):
				fx.play_named_effect(&"boss_break", views[ev.target.key].global_position)
			await _wait(config.hit_flash_duration)
		BattleEvent.Type.LAYERS_REFILLED:
			statuses[ev.target.key].set_layers(ev.amount, ev.target.layers_max)
		BattleEvent.Type.BOSS_BREAK:
			await _present_break(ev)
			if gen != _generation:
				return
		BattleEvent.Type.UNIT_DEFEATED:
			await _drain_hits()
			if gen != _generation:
				return
			_stage_reveal(ev.target)
			_sfx(&"hero_defeat" if ev.target.is_party() else &"enemy_defeat")
			fx.clear_auras(ev.target.key)
			fx.defeat(views[ev.target.key].global_position, views[ev.target.key].chest_position(), _style_for(ev.target, null).color if _style_for(ev.target, null) != null else config.crit_color)
			if _is_boss(ev.target):
				_clear_telegraph()
				_boss_hud.set_hp(0, ev.target.max_hp)
			statuses[ev.target.key].chips.clear_all()
			if _hero_cards.has(ev.target.key):
				_hero_cards[ev.target.key].chips.clear_all()
			statuses[ev.target.key].play_defeat()
			_card_hp(ev.target, 0)
			_refresh_pair_idles()
			await views[ev.target.key].play_defeat(AnimationResolver.event_context(ev)).finished
			if gen != _generation:
				return
			await _play_kill_callback(ev)
		BattleEvent.Type.SKILL_POINTS_CHANGED:
			_sfx(&"skill_point")
			_pips.set_points(ev.value, sim.balance.skill_point_max)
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
				_show_banner("%s steps in for %s" % [ev.target.display_name, ev.source.display_name])
			else:
				_show_banner("%s swaps with %s" % [ev.source.display_name, ev.target.display_name])
			_stage_reveal(ev.source)
			_stage_reveal(ev.target)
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
			_hide_banner()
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


## Pair idles (spec 06): every unit with a view that is alive counts as present, front row,
## back row and enemies alike. Each view is told its pair clip (or none) in the same frame,
## so both partners restart their idle together. Presentation only; the sim is not asked anything.
func _refresh_pair_idles() -> void:
	var interactions := Content.registry.animation_interactions()
	var present: Array = []
	for unit in sim.party + sim.back_row + sim.enemies:
		if unit.is_alive() and views.has(unit.key):
			present.append(unit.data.get("id"))
	for unit in sim.party + sim.back_row + sim.enemies:
		if views.has(unit.key):
			var clip := AnimationResolver.pair_idle_clip(interactions, unit.data.get("id"), present) if unit.is_alive() else &""
			views[unit.key].set_pair_idle(clip)


## Kill callbacks (spec 06): after a victim's defeat, a living killer plays its callback clip, if
## one is declared. A kill by a damage-over-time effect has no move and no callback.
func _play_kill_callback(ev: BattleEvent) -> void:
	if ev.source == null or ev.move == null or not ev.source.is_alive() or not views.has(ev.source.key):
		return
	var clip := AnimationResolver.kill_callback_clip(Content.registry.animation_interactions(), ev.source.data.get("id"), ev.target.data.get("id"), ev.move.id)
	if clip == &"":
		return
	var view: CombatantView = views[ev.source.key]
	var tween := view.play_callback(clip)
	if tween != null and tween.is_valid():
		await tween.finished


## A unit that steps onto the field mid-fight (a wave, a boss summon) pops in with a puff of dust.
func _pop_in(unit: Combatant) -> void:
	if not views.has(unit.key):
		return
	_refresh_pair_idles()
	var view: CombatantView = views[unit.key]
	view.scale = Vector3.ONE * 0.05  # tune-ok
	view.create_tween().tween_property(view, "scale", Vector3.ONE, config.swap_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tag: UnitStatus = statuses[unit.key]
	tag.modulate.a = 0.0
	tag.create_tween().tween_property(tag, "modulate:a", 1.0, config.swap_duration)
	fx.dust(view.home_position, _style_for(unit, null).color, 14)  # tune-ok


## Phase cinematic: the ultimate's style (dim, burst, camera push, banner) with the phase name,
## then the boss takes on the new phase's look. Its summon, heal and shield events follow as usual.
func _present_phase(ev: BattleEvent) -> void:
	var gen := _generation
	await _return_lunger()
	if gen != _generation or not views.has(ev.source.key):
		return
	var view: CombatantView = views[ev.source.key]
	var look := ev.amount + 1
	var tint := config.vfx.phase_color
	var skin := ev.source.skin
	if skin != null and not skin.phase_tints.is_empty():
		var t := skin.phase_tints[mini(look, skin.phase_tints.size() - 1)]
		if t.a > 0.0:
			tint = Color(t, 1.0)
	_sfx(&"ultimate_blast")
	view.play_attack(true)
	fx.shake(config.vfx.phase_shake, config.vfx.phase_shake_time)
	await fx.ultimate_cinematic(_style_for(ev.source, null), ev.phase.display_name if ev.phase != null else "", view.global_position, view.chest_position(), tint, view)
	if gen != _generation:
		return
	view.set_phase_look(look)


## The boss spends its turn marking a hero: red aura on the boss, ring under the hero, banner and break meter.
func _present_telegraph(ev: BattleEvent) -> void:
	var gen := _generation
	await _return_lunger()
	if gen != _generation or _boss_hud == null or not views.has(ev.source.key):
		return
	var again := _tele_active  # a repeat means the marked hero fell: the marker moves, the meter stays
	_tele_active = true
	if not again:
		_tele_dealt = 0
		_sfx(&"enemy_growl")
	var hero_view: CombatantView = views.get(ev.target.key) if ev.target != null else null
	fx.telegraph_start(views[ev.source.key], ev.source.key, hero_view)
	_boss_hud.show_telegraph(ev.move.display_name if ev.move != null else "", ev.amount, _tele_dealt)
	await _wait(config.after_action_pause)


## The charge breaks: shards, a flash, BROKEN!, and the boss staggers.
func _present_break(ev: BattleEvent) -> void:
	var gen := _generation
	await _return_lunger()
	if gen != _generation or _boss_hud == null or not views.has(ev.source.key):
		return
	var vfx := config.vfx
	_sfx(&"boss_break")
	_boss_hud.set_meter(ev.value)
	_tele_active = false
	_boss_stunned = true
	_sfx(&"hit_crit")
	var view: CombatantView = views[ev.source.key]
	fx.boss_break(view, ev.source.key)
	view.wobble(vfx.break_wobble_degrees, vfx.break_wobble_time, vfx.break_wobble_swings)
	_boss_hud.hide_telegraph()
	_boss_hud.notice(vfx.break_text, vfx.break_time, vfx.break_font_size, vfx.break_color)
	await _wait(vfx.break_time)


## The look of `unit`'s attacks for `move`: the skin's style, else the config's default.
func _style_for(unit: Combatant, move: MoveData) -> EffectStyle:
	var style: EffectStyle = null
	if unit.skin != null:
		style = unit.skin.style_for(move.id if move != null else &"")
	if style == null:
		style = config.default_hero_style if unit.is_party() else config.default_enemy_style
	return style


## Everything one landed hit shows: damage number, HP bars, effects, sound, the target's flash and reaction.
func _damage_feedback(ev: BattleEvent, marked: bool) -> void:
	var gen := _generation
	_show_damage(ev)
	await _hit_effects(ev, marked)
	if gen != _generation:
		return
	await views[ev.target.key].flash(AnimationResolver.event_context(ev)).finished


## The number part of a landed hit: damage number, HP bars (tag and card), boss bar, move total.
## A move timeline's `number` cue calls it on its own.
func _show_damage(ev: BattleEvent) -> void:
	_stage_reveal(ev.target)
	var font_size := config.crit_font_size if ev.is_crit else config.number_font_size
	var text := ("%d!" if ev.is_crit else "%d") % ev.amount
	_spawn_number(ev.target, text, config.crit_color if ev.is_crit else config.damage_color, font_size, config.vfx.crit_number_pop if ev.is_crit else config.vfx.number_pop)
	statuses[ev.target.key].set_hp(ev.value, ev.target.max_hp)
	_card_hp(ev.target, ev.value)
	_boss_hit(ev)
	_add_move_total(ev.amount)


## Looks up the hit marks of the clip the attacker just started and turns them into one time per hit.
func _load_marks(ev: BattleEvent, clip: StringName) -> void:
	_mark_clip = clip
	if clip == &"" or ev.move == null:
		return
	var view: CombatantView = views[ev.source.key]
	var holder := view.holder_id()
	var marks := Content.registry.clip_marks(holder, clip)
	_mark_times = ClipMarks.hit_times(marks, ev.move.hit_count(), view.clip_length(clip), Content.registry.clip_marks_gap(holder, clip))


## True when this damage event is one blow of the attack whose clip has hit marks.
func _marks_apply(ev: BattleEvent) -> bool:
	return not _mark_times.is_empty() and ev.source == _cur_source and ev.move == _cur_move and views.has(ev.source.key)


## Waits until the attacker's clip has reached the mark of this hit. Returns at once when the mark
## has passed or the clip ended. A hit-stop freezes the clip, so later marks wait with it.
func _wait_for_mark(ev: BattleEvent) -> void:
	var gen := _generation
	var view: CombatantView = views[ev.source.key]
	var at := _mark_times[mini(ev.hit_index, _mark_times.size() - 1)]
	while view.clip_position(_mark_clip) < at:
		await get_tree().process_frame
		if gen != _generation or not is_instance_valid(view):
			return


## One blow at its mark: shows the feedback (which holds the bodies for the hit-stop).
func _marked_hit(ev: BattleEvent) -> void:
	var gen := _generation
	_pending_hits += 1
	await _damage_feedback(ev, true)
	if gen == _generation:
		_pending_hits -= 1


## Waits for the feedback of marked hits that is still playing.
func _drain_hits() -> void:
	var gen := _generation
	while _pending_hits > 0 and gen == _generation:
		await get_tree().process_frame


## Muzzle flash, tracer, sparks, shake and so on for one landed hit. `marked` = the hit is timed
## by a clip mark, so the clip is not restarted and no aim pause is added.
func _hit_effects(ev: BattleEvent, marked := false) -> void:
	if ev.source == null or not views.has(ev.source.key) or not views.has(ev.target.key):
		return
	var move: MoveData = _cur_move if _cur_source == ev.source else null
	var style := _style_for(ev.source, move)
	if style == null:
		return
	var gen := _generation
	_hit_stop(ev, move)
	_sfx_hit(ev, style, move)
	var actor: CombatantView = views[ev.source.key]
	var target: CombatantView = views[ev.target.key]
	var weight := EffectsPlayer.Weight.NORMAL
	if move != null and move.kind == MoveData.Kind.ULTIMATE:
		weight = EffectsPlayer.Weight.ULTIMATE
	elif move != null and move.kind == MoveData.Kind.HEAVY:
		weight = EffectsPlayer.Weight.HEAVY
	if marked:
		pass
	elif ev.hit_index > 0:
		actor.play_attack(weight == EffectsPlayer.Weight.ULTIMATE, move.id if move != null else &"", ev.hit_index, move)  # the next shot of a multi-hit move
	elif style.kind == EffectStyle.Kind.GUN:
		await _wait(config.shot_windup)  # let the aim pose show
		if gen != _generation:
			return
	await fx.hit(style, actor.muzzle_position(), target.chest_position(), target.global_position, weight, ev.is_crit, float(ev.amount) / maxf(float(ev.target.max_hp), 1.0))


## Hit-stop: holds the attacker's and the target's bodies for the length of this hit's tier
## (FeedbackLibrary has the tiers and frames). Skipped while autoplaying fast.
## `forced_tier` (a FeedbackLibrary.Tier, -1 = none) is a timeline cue's own tier instead of the hit's.
func _hit_stop(ev: BattleEvent, move: MoveData, forced_tier := -1) -> void:
	if fx.fast or config.feedback == null:
		return
	var lib := config.feedback
	var tier: FeedbackLibrary.Tier = _hit_tier(ev, move) if forced_tier < 0 else forced_tier
	var seconds := lib.hitstop_seconds(tier)
	views[ev.source.key].freeze_body(seconds)
	views[ev.target.key].freeze_body(seconds)


## The feedback tier of one landed hit (kill, ultimate, crit, heavy or light).
func _hit_tier(ev: BattleEvent, move: MoveData) -> FeedbackLibrary.Tier:
	var kind_is := func(kind: MoveData.Kind) -> bool: return move != null and move.kind == kind
	return config.feedback.tier_for(ev.value <= 0, kind_is.call(MoveData.Kind.ULTIMATE), ev.is_crit, kind_is.call(MoveData.Kind.HEAVY), ev.hit_tier)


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
			var duration := config.lunge_duration
			if not _mark_times.is_empty():
				duration = minf(duration, _mark_times[0])  # arrive by the first blow
			await actor_view.move_to(dest, duration).finished
			return


## Walks the lunging actor back, then pauses briefly so the action can be read.
func _return_lunger() -> void:
	await _drain_hits()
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
	_hide_banner()


func _spawn_number(unit: Combatant, text: String, color: Color, font_size: int, pop := 1.0, outline := -1, drift := true) -> void:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", config.number_outline_color)
	label.add_theme_constant_override("outline_size", config.number_outline_size if outline < 0 else outline)
	_number_layer.add_child(label)
	var point := _camera.unproject_position(views[unit.key].number_anchor())
	var start := point - label.get_combined_minimum_size() / 2.0  # tune-ok
	label.position = start
	fx.animate_number(label, start, pop, config.number_rise, config.number_float_time, drift)


func _refresh_turn_strip() -> void:
	_turn_rail.refresh(sim.preview_turns(config.turn_preview_count))


## Rings: the actor's in one color; while choosing, valid targets in another
## and the target Enter will hit (all of them for "hit everyone" skills) in a third.
func _clear_rings() -> void:
	_valid_now.clear()
	for key: String in views:
		views[key].set_ring(Color.TRANSPARENT)


func _refresh_rings() -> void:
	var actor := sim.current_actor()
	var valid: Array[Combatant] = []
	if _choosing and _swap_mode:
		valid = sim.replacement_choices()
	elif _choosing and _selected_skill != null:
		valid = sim.valid_targets(_selected_skill)
	_valid_now = valid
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


# --- The 2D HUD ----------------------------------------------------------------

## Builds the whole HUD from the HudConfig: the turn rail (top-left), the hero cards (bottom-left),
## the actions, hint and skill points (bottom-right), and the target plate and brackets.
func _build_hud() -> void:
	if _hud_layer != null:
		_hud_layer.get_parent().remove_child(_hud_layer)  # leaves the tree now, so the unique names are free
		_hud_layer.queue_free()
	_hud = config.hud
	var margin := float(_hud.screen_margin)
	var root: Control = $HUD/Root
	_hud_layer = Control.new()
	_hud_layer.name = "HudLayer"
	_hud_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hud_layer)
	root.move_child(_hud_layer, 0)  # under the banner, toast and menus

	_turn_rail = TurnRail.new()
	_turn_rail.setup(_hud, config)
	_turn_rail.position = Vector2(margin, _hud.rail_top)
	_hud_layer.add_child(_turn_rail)

	var cards := VBoxContainer.new()  # back row above the front row
	cards.add_theme_constant_override("separation", int(_hud.card_gap))
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	cards.offset_left = margin
	cards.offset_bottom = -margin
	cards.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hud_layer.add_child(cards)
	_back_cards_box = _boxed(cards, "BackCards")
	_hero_cards_box = _boxed(cards, "HeroCards")

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(_hud.action_gap))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	column.offset_right = -margin
	column.offset_bottom = -margin
	column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hud_layer.add_child(column)
	_actor_label = HudKit.label(_hud, "", _hud.actor_font_size)
	_actor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(_actor_label)
	var hint_row := HBoxContainer.new()
	hint_row.alignment = BoxContainer.ALIGNMENT_END
	hint_row.add_theme_constant_override("separation", int(_hud.action_gap))
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(hint_row)
	_hint_label = HudKit.label(_hud, "", _hud.hint_font_size, _hud.dim_text_color)
	_hint_label.custom_minimum_size.x = _hud.hint_width
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_row.add_child(_hint_label)
	_confirm_button = Button.new()
	_confirm_button.name = "ConfirmButton"
	_confirm_button.text = "Confirm (Enter)"
	_confirm_button.focus_mode = Control.FOCUS_NONE
	_confirm_button.add_theme_font_size_override("font_size", _hud.confirm_font_size)
	_confirm_button.pressed.connect(_confirm_selected)
	hint_row.add_child(_confirm_button)
	var pip_row := HBoxContainer.new()
	pip_row.alignment = BoxContainer.ALIGNMENT_END
	pip_row.add_theme_constant_override("separation", int(_hud.action_gap))
	pip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(pip_row)
	pip_row.add_child(HudKit.label(_hud, _hud.pip_caption, _hud.pip_caption_font_size, _hud.dim_text_color))
	_pips = SkillPips.new()
	_pips.setup(_hud)
	pip_row.add_child(_pips)
	_action_row = HBoxContainer.new()
	_action_row.add_theme_constant_override("separation", int(_hud.action_gap))
	_action_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_action_row)
	_action_buttons.clear()
	var glyphs := [ActionButton.Glyph.BASIC, ActionButton.Glyph.LIGHT, ActionButton.Glyph.HEAVY, ActionButton.Glyph.SIGNATURE]
	for i in glyphs.size():
		var button := ActionButton.new()
		button.setup(_hud, glyphs[i], MoveData.Kind.keys()[ACTION_KINDS[i]].capitalize(), _hud.action_hotkeys[i])
		button.pressed.connect(_on_action_button.bind(ACTION_KINDS[i]))
		_action_row.add_child(button)
		_action_buttons.append(button)
	_swap_button = ActionButton.new()
	_swap_button.setup(_hud, ActionButton.Glyph.SWAP, "Swap", _hud.swap_hotkey)
	_swap_button.name = "SwapButton"
	_swap_button.unique_name_in_owner = true
	_swap_button.pressed.connect(_on_swap_button)
	_action_row.add_child(_swap_button)
	_swap_button.owner = self
	_bar_actor = null

	_plate = TargetPlate.new()
	_plate.setup(_hud, config)
	_hud_layer.add_child(_plate)
	_marks = TargetMarks.new()
	_marks.setup(_hud)
	_hud_layer.add_child(_marks)
	if _rehearse_id != &"":
		column.visible = false  # no action bar or target picking in rehearsal
		_turn_rail.visible = false  # one hero and a dummy that never acts: nothing to show
		_rehearsal_hint()
	_notice_style(_banner, _hud.banner_accent_color, _hud.banner_color)
	_notice_style(_toast, _hud.toast_accent_color, _hud.toast_color)
	UiTheme.apply(_hud_layer, false)


func _boxed(parent: Control, box_name: String) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.name = box_name
	box.unique_name_in_owner = true
	box.add_theme_constant_override("separation", int(_hud.card_gap))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	box.owner = self
	return box


## Every frame: brackets around the units the action can hit, and the name plate of the hovered
## (else the picked) target.
func _update_target_marks() -> void:
	if _marks == null or sim == null:
		return
	if not _choosing or _valid_now.is_empty():
		_marks.update_marks({}, {})
		_plate.hide_plate()
		return
	var mouse := get_viewport().get_mouse_position()
	var rects := {}
	var colors := {}
	var hovered: Combatant
	for unit in _valid_now:
		if not views.has(unit.key):
			continue
		var feet := _camera.unproject_position(views[unit.key].global_position)
		var head := _camera.unproject_position(views[unit.key].status_anchor())
		var height := absf(feet.y - head.y)
		var width := height * 0.6  # tune-ok
		var rect := Rect2(feet.x - width / 2.0, minf(feet.y, head.y), width, height).grow(_hud.bracket_pad)  # tune-ok
		rects[unit.key] = rect
		var picked: bool = unit == _swap_target if _swap_mode else (unit == _selected_target or not _selected_skill.needs_target_choice())
		if rect.has_point(mouse):
			hovered = unit
		colors[unit.key] = _hud.bracket_picked_color if picked else _hud.bracket_valid_color
	if hovered != null:
		colors[hovered.key] = _hud.bracket_hover_color
	_marks.update_marks(rects, colors)
	var shown := hovered if hovered != null else (_swap_target if _swap_mode else _selected_target)
	if shown != null:
		_plate.show_unit(shown, config.party_hp_color if shown.is_party() else config.enemy_hp_color)
	else:
		_plate.hide_plate()


# --- The player's choice -----------------------------------------------------

func _begin_player_choice() -> void:
	_choosing = true
	_target_mode = false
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
	var points := sim.skill_points if sim != null else 0
	for i in _action_buttons.size():
		var button := _action_buttons[i]
		var skill: MoveData = actor.move_of_kind(ACTION_KINDS[i]) if actor != null else null
		button.visible = skill != null or (actor == null and ACTION_KINDS[i] != MoveData.Kind.SIGNATURE)  # the signature button only shows for a hero who has the move
		var kind_name: String = MoveData.Kind.keys()[ACTION_KINDS[i]].capitalize()
		button.show_move(skill, kind_name, skill != null and sim.can_use(skill), skill != null and skill == _selected_skill and not _swap_mode, points)
	_swap_button.visible = sim != null and not sim.back_row.is_empty()
	_swap_button.show_swap(actor != null and sim.can_swap(), _swap_mode)
	_confirm_button.disabled = actor == null
	if actor == null:
		_hint_label.text = ""
	if actor != _bar_actor:
		_bar_actor = actor
		if _bar_tween != null:
			_bar_tween.kill()
		if actor != null:
			_action_row.modulate.a = 1.0
			var delay := 0.0
			for node in _action_row.get_children():
				var button := node as ActionButton
				if button.visible:
					button.pop_in(delay)
					delay += _hud.action_pop_stagger
		else:
			_bar_tween = create_tween()
			_bar_tween.tween_property(_action_row, "modulate:a", 0.0, _hud.action_fade_time)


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


func _on_action_button(kind: MoveData.Kind, _from_key := false) -> void:
	if not _choosing:
		return
	var actor := sim.current_actor()
	var skill := actor.move_of_kind(kind)
	if skill != null and sim.can_use(skill):
		_target_mode = true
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
	_try_ultimate(unit)


func _try_ultimate(unit: Combatant) -> void:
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
	_stage_pick_camera()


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
		_hint_label.text = _hud.choose_hint
	elif _selected_skill.needs_target_choice():
		_hint_label.text = "Target: %s (white). Click another, or press Enter." % _selected_target.display_name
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
	_target_mode = false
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
	_turn_rail.clear()
	_actor_label.text = ""
	if run_state != null:
		_show_run_end(outcome)
		return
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
	_hide_banner(true)
	_show_buttons_for(null)
	_turn_rail.clear()
	_actor_label.text = ""
	if run_state != null:
		_on_menu_pressed()  # giving up a node-map run: back to the main menu
		return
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


## End of a fight in a node-map run: pay the gold, then the one button goes to the map
## (or the run-over screen after a defeat or the boss).
func _show_run_end(outcome: BattleSim.Outcome) -> void:
	_run_gold = run_state.finish_battle(sim)
	var won := outcome == BattleSim.Outcome.VICTORY
	_result_label.text = "Victory" if won else "Defeat"
	_result_label.add_theme_color_override("font_color", config.victory_color if won else config.defeat_color)
	_stats_label.text = "Gold won: %d\nGold: %d" % [_run_gold, run_state.gold] if won else "Your squad fell."
	_sfx(&"victory" if won else &"defeat")
	_restart_button.text = "Continue"
	_change_squad_button.visible = false
	_end_screen.visible = true
	_restart_button.grab_focus()
	battle_finished.emit(outcome)
	if _run_autoplayed:
		await _wait(0.2)  # tune-ok
		_continue_run()


func _continue_run() -> void:
	if RunSession.state != null and RunSession.state.is_finished():
		get_tree().change_scene_to_file(RunSession.OVER_SCENE)
	else:
		get_tree().change_scene_to_file(RunSession.MAP_SCENE)


func _update_wave_label() -> void:
	if _rehearse_id != &"":
		_wave_label.text = "Rehearsal"
		return
	if run_state != null:
		_wave_label.text = "%s\nNode %d / %d" % [run_state.current().kind_label(), run_state.nodes_cleared + 1, run_state.map.nodes.size()]
		return
	var title := "Wave %d" % run.wave
	if run.is_boss_wave():
		title += "  (boss)"
	_wave_label.text = "%s\nEnemies waiting: %d" % [title, run.enemies_queued()]


## The card overlay after a cleared wave. Clicking a card applies it and starts the next wave.
func _show_rewards() -> void:
	_choosing = false
	_show_buttons_for(null)
	_turn_rail.clear()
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
	_toast.modulate.a = 0.0
	var tween := _toast.create_tween()
	tween.tween_property(_toast, "modulate:a", 1.0, _hud.banner_in_time)
	tween.tween_interval(config.toast_duration)
	tween.tween_property(_toast, "modulate:a", 0.0, _hud.banner_out_time)
	tween.tween_callback(_toast.hide)


## The one notice style: a dark plate with a gold edge that slides down from above and fades in.
func _show_banner(text: String, wave := false) -> void:
	_banner.text = text
	_banner.add_theme_font_size_override("font_size", _hud.banner_font_size if wave else _hud.action_banner_font_size)
	var center := _banner.get_parent() as Control
	var top: float = _hud.banner_top_boss if _boss_hud != null else _hud.banner_top
	if _banner_tween != null:
		_banner_tween.kill()
	_banner.visible = true
	_banner.modulate.a = 0.0
	center.position.y = top - _hud.banner_slide
	_banner_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, _hud.banner_in_time)
	_banner_tween.tween_property(center, "position:y", top, _hud.banner_in_time)


func _hide_banner(immediate := false) -> void:
	if _banner_tween != null:
		_banner_tween.kill()
	if immediate or not _banner.visible:
		_banner.visible = false
		return
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, _hud.banner_out_time)
	_banner_tween.tween_callback(_banner.hide)


func _notice_style(label: Label, accent: Color, bg: Color) -> void:
	var style := HudKit.panel_style(_hud, bg, accent, _hud.banner_font_size / 2)  # tune-ok
	style.border_width_left = _hud.banner_font_size / 4  # tune-ok
	style.content_margin_left = _hud.banner_font_size
	style.content_margin_right = _hud.banner_font_size
	label.add_theme_stylebox_override("normal", style)
	label.add_theme_font_size_override("font_size", _hud.banner_font_size)
	label.add_theme_color_override("font_color", _hud.text_color)
	label.add_theme_color_override("font_outline_color", _hud.outline_color)
	label.add_theme_constant_override("outline_size", _hud.outline_size)


## A pause that belongs to this node: if the battle is freed meanwhile, the
## waiting code is dropped instead of waking up on a freed object.
func _wait(seconds: float) -> Signal:
	return create_tween().tween_interval(seconds).finished


func _set_fast(on: bool) -> void:
	if fx != null:
		fx.fast = on
	if _clock != null:
		if on:
			_clock.set_speed(autoplay_time_scale if autoplay_time_scale > 0 else config.autoplay_time_scale)
		elif _fast:
			_clock.set_speed(1.0)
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


# --- HSR-style staging: camera behind the actor, only the actor on screen ------------
# The maths is in BattleCamera (pure, tested); this part moves the nodes. Nothing here
# touches the sim, and views are hidden, never freed, so swaps and defeats keep working.

func _stage_set_actor(unit: Combatant) -> void:
	_stage_actor = unit
	_revealed.clear()
	_stage_refresh()


## A hero an action touches (hit, healed, buffed) shows for the length of that action.
func _stage_reveal(unit: Combatant) -> void:
	if unit == null or not unit.is_party() or _revealed.has(unit.key):
		return
	_revealed[unit.key] = true
	_stage_refresh()


## The start of an action: shows its targets and glides/pushes the camera for it. Ultimates
## keep their own cinematic, so the camera is only re-aimed for them, not pushed.
func _stage_action(ev: BattleEvent) -> void:
	var changed := _stage_actor != ev.source
	if changed:
		_stage_set_actor(ev.source)
	for target in ev.targets:
		_stage_reveal(target)
	if not config.only_actor_visible or ev.move == null:
		return
	if ev.move.kind == MoveData.Kind.ULTIMATE:
		if _cam_tween != null:
			_cam_tween.kill()  # the cinematic owns the camera now
		if changed:
			_stage_camera(ev.source, false)  # another hero's ultimate: cut to behind that hero
		return
	var focus_unit: Combatant = null
	for target in ev.targets:
		if target != ev.source and views.has(target.key):
			focus_unit = target
			break
	_stage_camera(ev.source, true, ev, focus_unit)


## Shows or hides every hero's model (and its name tag) from the current actor and reveals.
func _stage_refresh() -> void:
	if config == null:
		return
	for key: String in views:
		var unit: Combatant = _units_by_key[key]
		if not unit.is_party():
			continue
		var view: CombatantView = views[key]
		var on := BattleCamera.party_visible(config.only_actor_visible, unit.in_back_row, unit == _stage_actor, _revealed.has(key))
		if on and not view.visible:
			_stage_pop(view, unit, statuses[key])
		view.visible = on
		statuses[key].visible = on


## A hero appearing: a quick grow-in and tag fade (front row only, back row keeps its own size).
func _stage_pop(view: CombatantView, unit: Combatant, tag: UnitStatus) -> void:
	if config.actor_fade_time <= 0.0 or _fast or unit.in_back_row:
		return
	view.scale = Vector3.ONE * config.actor_pop_scale
	view.create_tween().tween_property(view, "scale", Vector3.ONE, config.actor_fade_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tag.modulate.a = 0.0
	tag.create_tween().tween_property(tag, "modulate:a", 1.0, config.actor_fade_time)


func _living_homes(units: Array[Combatant]) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for unit in units:
		if unit.is_alive() and views.has(unit.key):
			points.append(views[unit.key].home_position)
	return points


## Aims the camera for `actor` (null = the whole party). Glides there over cam_blend_time.
## A hero actor: behind it, looking at the enemy group. An enemy actor: behind the party
## (or behind the hero it hits, once the action is known), looking at that enemy.
func _stage_camera(actor: Combatant, animate: bool, action: BattleEvent = null, focus_unit: Combatant = null) -> void:
	if not config.only_actor_visible or sim == null:
		return
	var party_mid := BattleCamera.centroid(_living_homes(sim.party))
	var enemy_mid := BattleCamera.centroid(_living_homes(sim.enemies))
	var anchor := party_mid
	var toward := enemy_mid
	if actor != null and actor.is_party() and not actor.in_back_row and views.has(actor.key):
		anchor = views[actor.key].home_position
	elif actor != null and not actor.is_party() and views.has(actor.key):
		toward = views[actor.key].home_position
		if action != null:
			var hit: Array[Vector3] = []
			for target in action.targets:
				if target.is_party() and not target.in_back_row and views.has(target.key):
					hit.append(views[target.key].home_position)
			if not hit.is_empty():
				anchor = BattleCamera.centroid(hit)
	var has_focus := focus_unit != null and focus_unit != actor
	var focus: Vector3 = views[focus_unit.key].home_position if has_focus else Vector3.ZERO
	var framing := BattleCamera.frame(anchor, toward, focus, has_focus, config.cam_attack_push, config.cam_attack_look_share, config)
	_stage_move_camera(framing, animate)


## Target picking: the view stays behind the actor but leans toward the aimed enemy.
func _stage_pick_camera() -> void:
	if not config.only_actor_visible or sim == null or _selected_target == null or not views.has(_selected_target.key):
		return
	var actor := sim.current_actor()
	if actor == null or not actor.is_party() or actor.in_back_row or not views.has(actor.key):
		return
	var enemy_mid := BattleCamera.centroid(_living_homes(sim.enemies))
	var focus: Vector3 = views[_selected_target.key].home_position
	var framing := BattleCamera.frame(views[actor.key].home_position, enemy_mid, focus, _selected_target != actor, config.cam_pick_push, config.cam_pick_look_share, config)
	_stage_move_camera(framing, true)


func _stage_move_camera(framing: Array[Vector3], animate: bool) -> void:
	if _cam_tween != null:
		_cam_tween.kill()
	if not animate or _fast or config.cam_blend_time <= 0.0 or not is_inside_tree():
		_camera.look_at_from_position(framing[0], framing[1], Vector3.UP)
		return
	var from_pos := _camera.global_position
	var from_look := from_pos + (-_camera.global_basis.z) * from_pos.distance_to(framing[1])
	_cam_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_cam_tween.tween_method(_stage_cam_step.bind(from_pos, from_look, framing[0], framing[1]), 0.0, 1.0, config.cam_blend_time)


func _stage_cam_step(t: float, from_pos: Vector3, from_look: Vector3, to_pos: Vector3, to_look: Vector3) -> void:
	_camera.look_at_from_position(from_pos.lerp(to_pos, t), from_look.lerp(to_look, t), Vector3.UP)

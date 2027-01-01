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
const START_WAVE_ARG := "--startwave="  # captures: the first battle starts at this wave
const GOLDEN_ARG := "--golden"  # play content/encounters/golden.tres (two waves, then victory) instead of endless
const GOLDEN_ENCOUNTER_ID := &"golden"
const OPENING_ARG := "--opening"  # still captures skip the first wave's opening unless this is given
const LIGHTING_ARG := "--lighting="  # developer: blend to this lighting preset after the start

## Actions to play by themselves at the start (hero and enemy turns both
## count). Negative: read `--autoplay=<n>` from the command line.
var autoplay_actions := -1
## Speed-up while autoplaying. 0 or less: use the config's autoplay_time_scale.
var autoplay_time_scale := 0.0

var sim: BattleSim
var _stage_root: Node3D
var _default_env: Environment
var _taken_over := false  # a takeover hid the bars and the end of the move brings them back
var _takeover: TakeoverStage  # the dark, spotlight and wipe of a hero's ultimate
var _pace: UltimatePace  # short repeats, target slow motion and skip of a hero's ultimate
var _move_uses := {}  # "unit key/move id" -> times used in this battle (SkinData.repeat_timelines)
## The one owner of the battle's light: blends presets (game/battle/lighting_director.gd).
var lighting: LightingDirector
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
## The defeat in the batch being played that ends the wave (null = none): it gets the kill move.
var _wave_ender: BattleEvent
var _ult: BattleEvent  # the ACTION_USED of a hero's ultimate that is not over yet, else null
var _after_ult: Array[BattleEvent] = []  # what its blows caused: plays once it is over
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
var _late_kills: Array[BattleEvent] = []  # defeats in the middle of a move whose kill callback waits for its end
var _cues: CuePlayer  # plays moves that have a MoveTimeline (spec 07 job 3)
var _strip: TimelineStrip  # rehearsal mode: the timeline bar at the bottom
var _tuning: TuningPanel  # rehearsal + developer mode: sliders for the numbers being tuned (F10)
var _autoplay_left := 0
var _autoplaying := false
var _run_autoplayed := false  # automatic runs never touch the saved best result
var _fast := false
var _clock: BattleClock
var _impact: ImpactFrame
var _warmup: ShaderWarmup  # one per battle scene: compiled pipelines outlive a restart
var _clock_label: Label
## Combatant.key -> HeroCard
var _move_total := 0
var _blow_total := BlowTotal.new()
## Unit key to its damage numbers still in the air (see _cap_numbers).
var _unit_numbers: Dictionary = {}
## The banner's plate as _notice_style made it.
var _banner_plate: StyleBox
var _total_token := 0
var _swap_mode := false  # the player pressed Swap and is picking a back-row hero
var _swap_target: Combatant
var _replace_prompt: BattleChoice
## True while a lost battle keeps the music away: a move that ends afterwards must not bring it back.
var _lost_quiet := false
var _before_pause: Control  # what had the highlight when the pause menu opened
var _support_cards: Dictionary = {}  # supporter key -> SupportCard
## The boss of this fight (null when none), its wide HP bar and the charge it is telegraphing.
var _boss: Combatant
var _boss_hud: BossHud
var _hud_was_visible: Dictionary = {}  # node -> was it visible before hide_hud()
var _tele_active := false
var _tele_dealt := 0
var _boss_stunned := false
var _stage_actor: Combatant  # whose turn / action it is on screen (HSR camera)
var _revealed: Dictionary = {}  # hero key -> true while an action touches a hero who is not the actor
var _director: CameraDirector
var _victory_tween: Tween  # the camera making room for the result panel
## The first wave's opening (entrances, camera sweep, HUD slide-on). Off in headless runs (the tests).
var opening_enabled := _opening_by_default()
var _opening_on := false  # it is playing: a key or click skips it
var _opening: Tween  # its timed entrances and HUD reveal
var _entry: BattleEntry  # the breaking glass, the wave banner and the boss warning

@onready var _camera: Camera3D = %Camera
@onready var _units_root: Node3D = %Units
@onready var _status_layer: Control = %StatusLayer
@onready var _number_layer: Control = %NumberLayer
@onready var _banner: Label = %Banner
@onready var _toast: Label = %Toast
@onready var _support_column: HBoxContainer = %SupportColumn
@onready var _support_buff_label: Label = %SupportBuffLabel
@onready var _end_screen: ResultPanel = %EndScreen
var _tally := BattleTally.new()  # the numbers of the end screen
@onready var _result_label: Label = %ResultLabel
@onready var _restart_button: Button = %RestartButton
@onready var _menu_button: Button = %MenuButton
@onready var _change_squad_button: Button = %ChangeSquadButton
@onready var _pause_menu: Control = %PauseMenu
@onready var _stats_label: Label = %StatsLabel
@onready var _wave_label: Label = %WaveLabel
@onready var _reward_screen: Control = %RewardScreen
@onready var _move_total_label: Label = %MoveTotalLabel
var _cards_box: HBoxContainer  # the reward cards on screen
var _hub: AudioHub
var _voices: VoiceDirector  # heroes' lines at battle moments

# The 2D HUD is the scene battle_hud.tscn (BattleHud), set up again every wave so a content reload restyles it.
const HUD_SCENE := preload("res://game/battle/battle_hud.tscn")
var _hud: HudConfig
var hud: BattleHud
var _banner_tween: Tween
var _move_banner_up := false  # the banner shows a move's name, which leaves when the move is over
var _valid_now: Array[Combatant] = []  # the units a bracket is drawn around
var _rehearse_id: StringName = &""  # rehearsal mode (developer): the hero practising alone, else empty
var _rehearse_last := ""  # the last move key pressed in rehearsal: basic, light, heavy or ultimate
var _rehearse_pending := ""  # a move to play as soon as the fresh battle has started
var _rehearse_enemy: StringName = &""  # rehearsal mode: the enemy to practise on, else the training dummy
var _rehearse_repeat := false  # rehearsal mode: every use counts as a later one
const REHEARSE_MOVE_ARG := "--rehearse-move="
const REHEARSE_ENEMY_ARG := "--rehearse-enemy="  # practise against this enemy instead of the dummy
const REHEARSE_REPEAT_ARG := "--rehearse-repeat"  # play moves as from their second use in a battle (SkinData.repeat_timelines)
const REHEARSE_CRIT_ARG := "--rehearse-crit"  # every hit of the practising hero that can crit does
const REHEARSE_CHANGED_ARG := "--rehearse-changed"  # the practising hero starts with his changed moves
const REHEARSE_KEYS := {KEY_Q: "basic", KEY_E: "light", KEY_R: "heavy", KEY_1: "ultimate", KEY_KP_1: "ultimate"}
const REHEARSE_REPLAY_KEY := KEY_T
const REHEARSE_KINDS := {"basic": MoveData.Kind.BASIC, "light": MoveData.Kind.LIGHT, "heavy": MoveData.Kind.HEAVY}
var _target_mode := false  # the player picked another move than the default, so Escape backs out of it
var _aiming: Combatant  # the hero whose called ultimate is waiting for its target to be confirmed, else null
var _ult_focus: Combatant  # the hero whose ultimate has the view (aimed or playing), or a hero the computer plays, else null
var _ult_focus_listed := true  # whether that hero gets an extra entry on top of the turn list (ultimates only)
var _turn_order: Array[Combatant] = []  # the turn list as of the last turn start; ultimate entries go on top
var _turn_waits := PackedFloat32Array()
var _unaimed: Array[Combatant] = []  # heroes whose ultimate the player called but has not confirmed yet
const ACTION_KINDS := [MoveData.Kind.BASIC, MoveData.Kind.LIGHT, MoveData.Kind.HEAVY, MoveData.Kind.SIGNATURE]


func _ready() -> void:
	process_priority = 102  # the name tags are placed after the camera and the fighters have moved this frame  # tune-ok
	get_viewport().physics_object_picking = true
	fx = EffectsPlayer.new()
	fx.name = "Effects"
	add_child(fx)
	_director = CameraDirector.new()
	_director.name = "CameraDirector"
	add_child(_director)
	fx.director = _director
	_clock = BattleClock.new()
	_clock.name = "Clock"
	add_child(_clock)
	_clock.changed.connect(_on_clock_changed)
	_pace = UltimatePace.new()
	_pace.name = "UltimatePace"
	add_child(_pace)
	_pace.setup(_clock)
	lighting = LightingDirector.new()
	lighting.name = "Lighting"
	add_child(lighting)
	_takeover = TakeoverStage.new()
	_takeover.name = "Takeover"
	add_child(_takeover)
	_impact = ImpactFrame.new()
	_impact.name = "ImpactFrame"
	_impact.setup(fx, _camera)
	add_child(_impact)
	_cues = CuePlayer.new()
	_cues.name = "Cues"
	add_child(_cues)
	_cues.setup(self)
	_entry = BattleEntry.new()
	add_child(_entry)
	_entry.setup(self)
	_hub = AudioHub.get_hub(get_tree())
	_voices = VoiceDirector.new()
	_voices.name = "Voices"
	add_child(_voices)
	_voices.setup(_hub)
	_voices.team = _team_ids
	UiTheme.apply($HUD/Root)
	$HUD/Root.theme = HudKit.theme_for(Content.registry.presentation().hud)  # Saira and cut-corner panels for the whole battle HUD
	_register_inputs()
	_restart_button.pressed.connect(play_again)
	_menu_button.pressed.connect(_on_menu_pressed)
	_change_squad_button.pressed.connect(_on_change_squad_pressed)
	_pause_menu.resume_requested.connect(_close_pause)
	_pause_menu.give_up_requested.connect(_give_up)
	_pause_menu.restart_requested.connect(func() -> void:
		_close_pause()
		restart())
	if autoplay_actions < 0:
		autoplay_actions = _autoplay_from_args()
	_rehearse_id = RunSetup.rehearse_hero
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(RunSetup.REHEARSE_ARG):
			if not RunSetup.rehearse_flag_used:  # after the menu forwarded it, later battles are normal
				_rehearse_id = StringName(arg.trim_prefix(RunSetup.REHEARSE_ARG))
		elif arg.begins_with(REHEARSE_MOVE_ARG):
			_rehearse_pending = arg.trim_prefix(REHEARSE_MOVE_ARG)
		elif arg.begins_with(REHEARSE_ENEMY_ARG):
			_rehearse_enemy = StringName(arg.trim_prefix(REHEARSE_ENEMY_ARG))
		elif arg == REHEARSE_REPEAT_ARG:
			_rehearse_repeat = true
	if _rehearse_id != &"" and Content.registry.character(_rehearse_id) == null:
		printerr(RunSetup.unknown_hero_message(_rehearse_id, Content.registry))
		_rehearse_id = &""
	if _rehearse_id != &"" and AnimationMapStore.developer_mode():
		_tuning = (load("res://game/battle/tuning_panel.tscn") as PackedScene).instantiate()
		_tuning.setup(self, _cues)
		$HUD/Root.add_child(_tuning)
		_tuning.visible = "--tuning-open" in OS.get_cmdline_user_args()  # captures only
	restart()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(LIGHTING_ARG):  # captures: blend to a lighting preset (content/lighting/<id>.tres)
			var preset := Content.registry.find(&"LightingPreset", StringName(arg.trim_prefix(LIGHTING_ARG))) as LightingPreset
			if preset != null:
				lighting.blend_to(preset)
		elif arg.begins_with("--vfx="):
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
			fx.ultimate_cinematic(style, SkinData.banner_name(sim.party[0].skin, sim.party[0].display_name), hero.global_position, hero.chest_position())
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


## Debug for captures: `--bossmove=<move id>` (with `--golden`) starts on the boss's wave; the boss
## goes first and uses only that move, never telegraphed. `--audiolog` prints every sound played.
func _debug_boss_move_id() -> StringName:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bossmove="):
			return StringName(arg.trim_prefix("--bossmove="))
	return &""


## Debug for captures (with `--golden --startwave=2 --autoplay=1`): `--endnow=<living heroes>` leaves every
## enemy 1 HP and only the first so many heroes standing, and the first of them takes the turn: the win picture.
func _debug_end_now() -> void:
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--endnow="):
			continue
		var living := arg.trim_prefix("--endnow=").to_int()
		for i in range(living, sim.party.size()):
			sim.party[i].hp = 0
		for unit in sim.enemies:
			unit.hp = 1
			var enemy := unit.data as EnemyData
			unit.phases_started = enemy.phases.size() if enemy != null else 0
		sim.party[0].action_value = 0.0
		sim._current = sim.party[0]


func _debug_boss_move() -> void:
	if "--audiolog" in OS.get_cmdline_user_args():
		AudioHub.log_plays = true
	var move := Content.registry.find(&"MoveData", _debug_boss_move_id()) as MoveData
	if move == null:
		return
	for unit in sim.enemies:
		var enemy := unit.data as EnemyData
		if enemy != null and not enemy.phases.is_empty():
			var entry := EnemyMoveEntry.new()
			entry.move = move
			entry.weight = 1.0
			unit.enemy_entries.assign([entry])
			unit.moves.assign([move])
			unit.action_value = 0.0
			sim._current = unit  # the turn order was already worked out: hand him the first turn


## Debug for captures (with `--golden`): `--enemymove=<move id>` gives the first enemy that has the
## move only that one and the first turn, `--heromove=<move id>` does the same for a hero, and
## `--enemyhp=<n>` sets every enemy's HP with no shield layers, `--enemylayers=<n>` leaves every enemy that
## has shield layers <n> of them (1 = the next hit breaks it). Sounds print with `--audiolog`.
func _debug_enemies() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--enemyhp="):
			for unit in sim.enemies:
				unit.hp = arg.trim_prefix("--enemyhp=").to_int()
				unit.layers = 0
				unit.layers_max = 0
		elif arg.begins_with("--enemylayers="):
			for unit in sim.enemies:
				unit.layers = mini(unit.layers, arg.trim_prefix("--enemylayers=").to_int())
		elif arg.begins_with("--enemymove="):
			var id := StringName(arg.trim_prefix("--enemymove="))
			for unit in sim.enemies:
				for entry: EnemyMoveEntry in unit.enemy_entries:
					if entry.move.id == id:
						unit.enemy_entries.assign([entry])
						_debug_first_turn(unit, entry.move)
		elif arg.begins_with("--heromove="):
			var id := StringName(arg.trim_prefix("--heromove="))
			for unit in sim.party:
				for move: MoveData in unit.moves:
					if move.id == id:
						_debug_first_turn(unit, move)


## Debug for captures: `--heroskin=<skin id>` sends the hero who has that look in its `skins` in with it.
func _debug_hero_skin() -> void:
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--heroskin="):
			continue
		var found := false
		for unit in sim.party + sim.back_row:
			for skin in (unit.data as CharacterData).skins:
				if skin.id == StringName(arg.trim_prefix("--heroskin=")):
					unit.skin = skin
					found = true
		if not found:
			push_warning("%s: no hero in this battle has that look in its skins" % arg)


func _debug_first_turn(unit: Combatant, move: MoveData) -> void:
	unit.moves.assign([move])
	unit.action_value = 0.0
	sim._current = unit  # the turn order was already worked out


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


## A sound effect through the shared AudioHub (sound keys live in content/audio/).
func _sfx(key: StringName, muffled := false) -> void:
	if _hub != null:
		_hub.play_sfx(key, muffled)


func _exit_tree() -> void:
	_generation += 1  # a move may still be playing: whatever waits on it ends here, as on a restart
	if is_instance_valid(_hub):
		_hub.set_ducked(false)
		_hub.set_music_override(&"")
		_end_victory()
	get_tree().paused = false
	_set_fast(false)
	if is_instance_valid(_clock):
		_clock.reset()  # time scale and audio speed back to 1 for the next scene


func _process(_delta: float) -> void:
	if _move_banner_up:
		_banner.self_modulate.a = 0.0 if _is_close_up(_face_boxes()) else 1.0  # tune-ok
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
		statuses[key].set_cue_hidden(views[key].is_cue_hidden() or _director.hides_tags())
		var top: Vector3 = views[key].status_anchor()
		if not unit.is_party():  # an enemy's plate sits above its real head, which tall ones carry higher
			var body: float = _director.body_heights.get(key, 0.0)
			top.y = maxf(top.y, views[key].global_position.y + body)
		statuses[key].follow(_camera.unproject_position(top) - Vector2(0, raise))
	_separate_tags()
	_update_target_marks()


## Keeps visible tags off each other, off the heroes standing in front of their enemy and off the display
## (turn order, cards, target plate). The tag lowest on screen stays put.
func _separate_tags() -> void:
	var tags: Array[UnitStatus] = []
	for key: String in statuses:
		var tag: UnitStatus = statuses[key]
		if tag.visible and not tag.is_cue_hidden() and tag.modulate.a > 0.01 and tag.get_combined_minimum_size().y > 1.0:  # tune-ok
			tags.append(tag)
	tags.sort_custom(func(a: UnitStatus, b: UnitStatus) -> bool: return a.position.y + a.size.y > b.position.y + b.size.y)
	var blocked: Array[Rect2] = []
	if hud != null:
		blocked = hud.blocked_rects()
	var placed: Array[UnitStatus] = []
	for tag in tags:
		_lift_over_heroes(tag)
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
		for rect in blocked:
			_push_out(tag, rect.grow(_hud.tag_gap))
		placed.append(tag)


## A hero standing in front of an enemy pushes its tag up above the hero's head, never across it.
func _lift_over_heroes(tag: UnitStatus) -> void:
	var enemy: Combatant = _units_by_key[statuses.find_key(tag)]
	if enemy.is_party():
		return
	var eye := _camera.global_position
	for hero in sim.party:
		if not views.has(hero.key):
			continue
		var view: CombatantView = views[hero.key]
		if not view.is_visible_in_tree() or view.is_cue_hidden():
			continue
		if eye.distance_to(view.global_position) >= eye.distance_to(views[enemy.key].global_position):
			continue
		var body := _screen_body(hero, _hud.tag_hero_width_share)
		if Rect2(tag.position, tag.size).intersects(body):
			tag.position.y = body.position.y - tag.size.y - _hud.tag_gap


## Moves a tag out of a part of the display by the shortest way that stays on screen.
func _push_out(tag: UnitStatus, rect: Rect2) -> void:
	var box := Rect2(tag.position, tag.size)
	if not box.intersects(rect):
		return
	var screen := Rect2(Vector2.ZERO, tag.get_viewport_rect().size)
	var best := Vector2.ZERO
	for move: Vector2 in [Vector2(rect.position.x - box.end.x, 0), Vector2(rect.end.x - box.position.x, 0),
			Vector2(0, rect.position.y - box.end.y), Vector2(0, rect.end.y - box.position.y)]:
		if screen.encloses(Rect2(box.position + move, box.size)) and (best == Vector2.ZERO or move.length() < best.length()):
			best = move
	tag.position += best


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if _voices != null and event.is_pressed() and not event.is_echo() and (key != null or event is InputEventMouseButton or event is InputEventJoypadButton):
		_voices.skip_exchange()  # the opening's skip key; the press is not used up, so it still does its own job
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F9 and AnimationMapStore.developer_mode():
		reload_content()
		get_viewport().set_input_as_handled()
	elif _opening_on and event.is_pressed() and not event.is_echo() and (key != null or event is InputEventMouseButton or event is InputEventJoypadButton):
		skip_opening()
		get_viewport().set_input_as_handled()
	elif _pad_ultimate(event):
		get_viewport().set_input_as_handled()
	elif key != null and key.pressed and not key.echo and _rehearsal_key(key.keycode):
		get_viewport().set_input_as_handled()
	elif key != null and key.pressed and not key.echo and _clock_key(key.keycode):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and _end_screen.visible:  # back: highlight the way out
		_sfx(&"ui_back")
		_menu_button.grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		_sfx(&"ui_back")
		if not _take_back():
			_open_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_pause") and not _end_screen.visible:
		_open_pause()
		get_viewport().set_input_as_handled()
	elif _choosing and _is_right_click(event) and not _end_screen.visible:
		if _take_back():
			_sfx(&"ui_back")
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept") and _choosing:
		_sfx(&"ui_confirm" if _swap_mode or _selected_skill != null else &"ui_error")
		if _aiming == null and _selected_skill != null and not _swap_mode:
			hud.bump_action(ACTION_KINDS.find(_selected_skill.kind))
		_confirm_selected()
		get_viewport().set_input_as_handled()
	elif _choosing and (event.is_action_pressed("battle_target_prev") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up")):
		_cycle_target(-1)
		get_viewport().set_input_as_handled()
	elif _choosing and (event.is_action_pressed("battle_target_next") or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down")):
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
	if _rehearse_enemy != &"" and not enemies.is_empty():
		enemies = [_practice_enemy(_rehearse_enemy, enemies[0])]
	var seed_value := content.sandbox().rng_seed
	var practice := BattleSim.new([content.character(_rehearse_id)], enemies, content.balance(), seed_value)
	if REHEARSE_CRIT_ARG in OS.get_cmdline_user_args():
		practice.party[0].crit_chance = 1.0
	if REHEARSE_CHANGED_ARG in OS.get_cmdline_user_args():
		practice.party[0].transform()
	return practice


## `id`'s looks and size with the dummy's hp, attack, speed and moves, so it never falls or really acts. A copy in
## memory; an unknown id keeps the dummy.
func _practice_enemy(id: StringName, dummy: EnemyData) -> EnemyData:
	var real := Content.registry.enemy(id)
	if real == null:
		push_warning("rehearsal: no enemy '%s', using the training dummy" % id)
		return dummy
	var copy := real.duplicate() as EnemyData
	copy.max_hp = dummy.max_hp
	copy.attack = dummy.attack
	copy.speed = dummy.speed
	copy.moves = dummy.moves
	copy.phases = [] as Array[BossPhase]
	return copy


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
	if keycode == KEY_F10 and _tuning != null:
		_tuning.toggle()
		return true
	if REHEARSE_KEYS.has(keycode):
		which = REHEARSE_KEYS[keycode]
	elif keycode == REHEARSE_REPLAY_KEY:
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
			_enter_ult_focus(actor, false)
			_play(sim.resolve_all())
		return
	var move := actor.move_of_kind(REHEARSE_KINDS.get(which, MoveData.Kind.BASIC))
	if move == null or not sim.can_use(move):
		_show_toast("Cannot use %s" % which)
		return
	_play(sim.perform(move, _default_target(move, sim.valid_targets(move))))


## The key hint at the bottom of the screen in rehearsal mode.
func _rehearsal_hint() -> void:
	var label := HudKit.label(_hud, "Q Basic  E Light  R Heavy  1 Ultimate  T Replay  F6 Slow  F7 Pause  F8 Step" + ("  F10 Tuning" if _tuning != null else ""), _hud.hint_font_size)
	label.name = "RehearsalHint"
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	label.offset_bottom = -float(_hud.screen_margin)
	_add_overlay(label)
	_strip = TimelineStrip.new()
	_strip.name = "TimelineStrip"
	_strip.cues = _cues
	_strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_strip.offset_left = float(_hud.screen_margin) + TimelineStrip.LEFT_INSET
	_strip.offset_right = -float(_hud.screen_margin)
	_strip.offset_bottom = -float(_hud.screen_margin + _hud.hint_font_size * 2)  # tune-ok
	_strip.offset_top = _strip.offset_bottom - TimelineStrip.BAR_HEIGHT
	_add_overlay(_strip)


## Developer overlays sit beside the HUD, not in it: `hud.hide_all()` leaves them alone.
func _add_overlay(node: Control) -> void:
	$HUD/Root.add_child(node)
	$HUD/Root.move_child(node, 1)


## Hides every gameplay HUD element in one call (for the ultimate takeover): the HUD scene plus the
## pieces that still live in this scene (wave label, support zone and its buff line,
## the overhead name and HP tags, the boss bar, the clock label). The move total and developer overlays stay.
## `show_hud()` brings back exactly what was visible before; things hidden on purpose stay hidden.
func hide_hud() -> void:
	if not _hud_was_visible.is_empty():
		return
	for node: CanvasItem in [_wave_label, _support_column, _support_buff_label, _status_layer, _boss_hud, _clock_label]:
		if node != null and is_instance_valid(node):
			_hud_was_visible[node] = node.visible
			node.visible = false
	hud.hide_all()


func show_hud() -> void:
	var total_came := _move_total_label.visible  # a move that hides the HUD may count its total meanwhile
	hud.show_all()
	for node: CanvasItem in _hud_was_visible:
		if is_instance_valid(node):
			node.visible = _hud_was_visible[node]
	_move_total_label.visible = _move_total_label.visible or total_came
	_hud_was_visible.clear()


## The `takeover` cue of a hero's ultimate: the HUD hides, the stage goes dark under a spotlight and the
## music dips, until `end_takeover` (the move is over) or `_stop_move` (it is broken off).
func begin_takeover(hero: CombatantView, skin: SkinData = null) -> void:
	if fx.fast or config.ultimate_takeover == null:
		return
	var data := takeover_data(skin)
	_taken_over = true
	_hide_banner(true)  # the hero's own name card says it; the small label would lie over the picture
	hide_hud()
	_hub.set_ducked(true)
	_takeover.enter(hero, data, lighting)


## The takeover this skin's ultimate uses: its own, else everyone's.
func takeover_data(skin: SkinData) -> UltimateTakeover:
	return skin.ultimate_takeover if skin != null and skin.ultimate_takeover != null else config.ultimate_takeover


## The `lights_up` cue: the stage's own light returns in the middle of the move, the bars and the music wait for its end.
func end_takeover_dark() -> void:
	_takeover.leave()


func end_takeover() -> void:
	_pace.end()  # also when there was no takeover
	if not _taken_over:
		return
	_taken_over = false
	_takeover.leave()
	show_hud()
	_hub.set_ducked(false)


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


## Escape and right click: takes back a called ultimate, leaves swap mode or goes back to the
## default move. False when there was nothing to take back.
func _take_back() -> bool:
	if _aiming != null:
		_cancel_aim()
	elif _choosing and _swap_mode:
		_select_skill(_selected_skill)  # leave swap mode
	elif _choosing and _target_mode:
		_target_mode = false
		_select_skill(sim.usable_actions()[0])
		_director.show_turn(sim.current_actor(), true)
	else:
		return false
	return true


static func _is_right_click(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	return click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT


## Hotkeys (content/presentation/battle_hud.tres): the move keys pick a move and, pressed again, use
## it; the number keys call the ultimate of the hero in that front place; Tab swaps.
func _hotkey_pressed(event: InputEvent) -> bool:
	if sim == null or _end_screen.visible or _reward_screen.visible or _pause_menu.visible:
		return false
	for i in hud.action_button_count():
		if event.is_action_pressed("battle_action_%d" % i):
			if _choosing and hud.action_button_visible(i):
				if not hud.action_button_enabled(i):  # a usable one sounds in _on_action_button
					_sfx(&"ui_denied" if hud.action_button_unaffordable(i) else &"ui_error")
				hud.deny_action(i)
				hud.bump_action(i)
				_on_action_button(ACTION_KINDS[i], true)
			return true
	for unit in sim.party:
		if not unit.in_back_row and event.is_action_pressed("battle_ult_%d" % unit.slot):
			_call_ultimate(unit)
			return true
	if event.is_action_pressed("battle_swap"):
		if hud.swap_available():
			_sfx(&"ui_click")
			hud.bump_swap()
			_on_swap_button()
		return true
	return false


## A front hero's ultimate by number key or gamepad: sound and movement at once, then the card's click.
func _call_ultimate(unit: Combatant) -> void:
	var works := sim.replacement_choices().has(unit) if _swap_mode and _choosing else hud.ult_ready(unit) and sim.can_ultimate(unit)
	_sfx(&"ui_confirm" if works else &"ui_error")
	hud.bump_card(unit)
	_on_card_pressed(unit)


## Star Rail's gamepad: with the trigger held, a face button calls a front hero's ultimate and does
## nothing else (no move, no back). Buttons and trigger: content/presentation/battle_hud.tres.
func _pad_ultimate(event: InputEvent) -> bool:
	var button := event as InputEventJoypadButton
	if button == null or not button.pressed or not Input.is_action_pressed("battle_ult_modifier"):
		return false
	var slot := Content.registry.presentation().hud.ult_pad_buttons.find(button.button_index)
	if slot < 0:
		return false
	if sim == null or _end_screen.visible or _reward_screen.visible or _pause_menu.visible:
		return true
	for unit in sim.party:
		if not unit.in_back_row and unit.slot == slot:
			_call_ultimate(unit)
	return true


## Adds the battle's own input actions at runtime (project.godot is not touched): the keys come
## from the hotkey labels in the HUD config, the gamepad buttons from its pad numbers.
static func _register_inputs() -> void:
	var hud := Content.registry.presentation().hud
	var pad := hud.action_pad_buttons
	for i in hud.action_hotkeys.size():
		_add_action("battle_action_%d" % i, hud.action_hotkeys[i], pad[i] if i < pad.size() else -1)
	for i in hud.ult_hotkeys.size():
		_add_action("battle_ult_%d" % i, hud.ult_hotkeys[i], -1)
	_add_action("battle_swap", hud.swap_hotkey, hud.swap_pad_button)
	if not InputMap.has_action("battle_ult_modifier"):
		InputMap.add_action("battle_ult_modifier", hud.ult_pad_press)
		var trigger := InputEventJoypadMotion.new()
		trigger.axis = hud.ult_pad_axis as JoyAxis
		trigger.axis_value = 1.0
		InputMap.action_add_event("battle_ult_modifier", trigger)
	for key_name in hud.target_prev_hotkeys:
		_add_action("battle_target_prev", key_name, -1)
	for key_name in hud.target_next_hotkeys:
		_add_action("battle_target_next", key_name, -1)


## A digit also answers to the same key on the numpad. Called once per key, so an action with several
## keys gets them all.
static func _add_action(action: String, key_name: String, pad_button: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var codes: Array[Key] = [OS.find_keycode_from_string(key_name)]
	if key_name.is_valid_int() and key_name.length() == 1:
		codes.append(KEY_KP_0 + key_name.to_int() as Key)
	for code in codes:
		var key := InputEventKey.new()
		key.physical_keycode = code
		if not InputMap.action_has_event(action, key):
			InputMap.action_add_event(action, key)
	if pad_button >= 0:
		var button := InputEventJoypadButton.new()
		button.button_index = pad_button
		if not InputMap.action_has_event(action, button):
			InputMap.action_add_event(action, button)


## A/D, W/S, the arrows or the d-pad: the previous or next valid unit, left to right on screen.
func _cycle_target(step: int) -> void:
	var list: Array[Combatant] = []
	var current: Combatant
	if _swap_mode:
		list = sim.replacement_choices()
		current = _swap_target
	elif _selected_skill != null and _selected_skill.needs_target_choice():
		list = _targets_of(_selected_skill)
		current = _selected_target
	if list.size() < 2:  # tune-ok
		return
	list.sort_custom(_left_of)
	_sfx(&"ui_tick")
	var picked: Combatant = list[posmod(list.find(current) + step, list.size())]
	if _swap_mode:
		_swap_target = picked
	else:
		_selected_target = picked
	_update_hint()
	_refresh_rings()
	if not _swap_mode:
		_director.show_pick(_selected_target)


## True when `a` stands left of `b` on screen.
func _left_of(a: Combatant, b: Combatant) -> bool:
	if not views.has(a.key) or not views.has(b.key):
		return false
	return _camera.unproject_position(views[a.key].global_position).x < _camera.unproject_position(views[b.key].global_position).x


## The units `skill` can go on: the aiming hero's while an ultimate is aimed, else the current actor's.
func _targets_of(skill: MoveData) -> Array[Combatant]:
	return sim.valid_targets_for(_aiming, skill) if _aiming != null else sim.valid_targets(skill)


## Starts a new run from the current content (same seed unless play_again()).
func restart() -> void:
	_stop_aiming()
	_tally.reset()
	_pace.forget()
	_move_uses.clear()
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
	var fixed: EncounterData = null
	if run_state == null and _rehearse_id == &"":
		fixed = _golden_encounter()
	run = EndlessRun.new(content.endless(), content.balance(), content.upgrades(), _run_seed, fixed)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(START_WAVE_ARG):  # captures: `--startwave=2` begins at that wave
			run.wave = maxi(arg.trim_prefix(START_WAVE_ARG).to_int() - 1, 0)
	_start_wave()


## True while the move `unit` used last is not its first use of `move` in this battle: it then plays the
## skin's repeat look. The same answer from one ACTION_USED of the move to the next.
func is_repeat(unit: Combatant, move: MoveData) -> bool:
	return unit != null and move != null and _move_uses.get("%s/%s" % [unit.key, move.id], 0) > 1


func _count_use(ev: BattleEvent) -> void:
	if ev.move == null or ev.source == null:
		return
	var used := "%s/%s" % [ev.source.key, ev.move.id]
	_move_uses[used] = _move_uses.get(used, 1 if _rehearse_repeat else 0) + 1
	if views.has(ev.source.key):
		views[ev.source.key].repeat_move = ev.move.id if is_repeat(ev.source, ev.move) else &""


## The fixed fight to play instead of endless (the golden battle): set by `--golden` or RunSetup.fixed_encounter.
## Null = endless.
func _golden_encounter(flag_given := GOLDEN_ARG in OS.get_cmdline_user_args()) -> EncounterData:
	if flag_given and not RunSetup.golden_flag_used:
		RunSetup.golden_flag_used = true  # the flag counts once; restarts replay it through fixed_encounter
		RunSetup.fixed_encounter = GOLDEN_ENCOUNTER_ID
	var id := RunSetup.fixed_encounter
	if id == &"":
		return null
	var encounter := Content.registry.encounter(id)
	if encounter == null:
		push_warning("golden: no encounter '%s', playing endless" % id)
	elif encounter.wave_count() > 1 and _debug_boss_move_id() != &"":
		encounter = encounter.duplicate() as EncounterData
		encounter.waves = encounter.waves.slice(-1)
	return encounter


## Debug for screenshots: `--fullsquad` starts with 4 front, 4 back and 1 support hero.
func _debug_full_squad() -> void:
	var content := Content.registry
	RunSetup.squad = _heroes_by_id(content, ["welt", "madara", "archer", "kiana"])
	RunSetup.back_row = _heroes_by_id(content, ["alice", "saber", "mydei", "phainon"])
	RunSetup.support = _heroes_by_id(content, ["mash"])


func _heroes_by_id(content: ContentRegistry, ids: Array) -> Array[CharacterData]:
	var out: Array[CharacterData] = []
	for id: String in ids:
		out.append(content.character(StringName(id)))
	return out


## The Play again button: a new run with a new seed. Retry, after a fixed fight: the same fight from its start.
func play_again() -> void:
	if run_state != null:
		_continue_run()
		return
	if run.encounter == null:
		_run_seed = randi()
	restart()


## Breaks off the move that is playing, for a restart, the next wave and Give up. Its remaining cues never
## fire, so whatever an ultimate's opening switched on is put back here: the dim, the zoom and the name
## banner ease out, the HUD shows again and the music returns to its volume.
func _stop_move() -> void:
	_cues.cut_world_stop()  # first: held hits still count and find everything in its place
	_generation += 1  # stops every animation still playing
	_opening_on = false
	if _opening != null:
		_opening.kill()
	_entry.finish()
	_clock.end_punch()
	_cues.clear()
	_cues.sweep_floor()
	_takeover.stop()
	_taken_over = false
	_pace.end()
	_ult = null
	_after_ult.clear()
	fx.ult_overlay_out()
	fx.ult_banner_out()
	if not _hud_was_visible.is_empty():
		show_hud()
	_hub.set_ducked(false)
	_hub.set_music_override(&"")
	_end_victory()


## Undoes the victory and defeat moments (and is harmless without one): the jingle is cut, the scene's music may
## play again, the colours are back and the camera is centred. The combat HUD comes back through show_hud.
func _end_victory() -> void:
	_hub.stop_sfx(&"victory")
	_hub.stop_sfx(&"defeat")
	_hub.release_music()
	_lost_quiet = false
	_hub.return_music()
	if _victory_tween != null:
		_victory_tween.kill()
	_camera.h_offset = 0.0
	if lighting != null:
		lighting.set_grey(0.0)
	if _director != null:
		_director.stand_back = 0.0
	_fade_display(1.0)


## Builds the stage for the run's next wave. Heroes keep HP, energy and upgrades.
func _start_wave() -> void:
	_stop_move()
	_entry.refresh()
	if _presents() and run.wave == 0:  # a battle begins: what was on screen breaks away from it
		_entry.glass.hold(_entry.look)
	_impact.stop()  # before the fighters go
	FlashLimiter.keep_room(false)
	_voices.rules = Content.registry.voice_rules() if _rehearse_id == &"" else null
	_voices.reset()
	_choosing = false
	_swap_mode = false
	_hide_replacement_prompt()
	_lunging = null
	_pending_hits = 0  # feedback of the old battle never finishes counting
	_late_kills.clear()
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
	_total_token += 1
	_move_total_label.visible = false
	_end_screen.close()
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
	_ult_focus = null
	_director.ult_focus = null
	_turn_order.clear()
	_turn_waits.clear()
	_revealed.clear()

	config = Content.registry.presentation()
	_clock.configure(config.slow_motion_steps)
	_build_hud()
	_director.setup(_camera, config.camera_rig)
	_director.staged = config.only_actor_visible
	_director.team_on_enemy_turns = config.team_visible_outside_hero_turns
	_director.views = views
	_director.fast = _fast
	_director.set_sway(true)
	_director.place_fixed(config.camera_position, config.camera_look_at, config.camera_fov)
	fx.setup(_camera, config)
	if _rehearse_id != &"":
		sim = _rehearsal_sim()
	else:
		sim = run_state.start_battle() if run_state != null else run.start_wave()
	_director.sim = sim
	_debug_boss_phase()
	_debug_boss_move()
	_debug_enemies()
	_debug_end_now()
	HeroLooks.dress(sim.party + sim.back_row)
	_debug_hero_skin()
	if not _keeps_stage():
		_apply_stage()
	_update_wave_label()
	# with a wave sign the sound comes with the sign (TransitionsConfig.banner_sound), not before it
	if not _presents() or run_state != null or WaveBanner.title(_entry.look, run) == "":
		_sfx(&"wave_start")
	for unit in sim.party + sim.back_row:
		_add_view(unit, _home_for(unit), _look_for(unit))
		if not unit.is_alive():
			views[unit.key].play_defeat()
			statuses[unit.key].play_defeat()
	_spawn_side(sim.enemies, config.enemy_center, config.enemy_slot_spacing, config.party_center)
	_setup_boss()
	_refresh_pair_idles()
	for unit in sim.party + sim.back_row:  # a changed hero may have been revived or left behind between waves
		_hub.warm([(unit.data as CharacterData).changed_theme])
		_theme_on_field(unit, unit.is_alive() and not unit.in_back_row)
	hud.set_points(sim.skill_points, sim.balance.skill_point_max, false)
	hud.build_cards(sim.party, sim.back_row, sim.can_ultimate)
	_build_support_zone()
	_show_buttons_for(null)
	_stage_refresh()
	_director.show_turn(null, false)
	fx.warm_up(_effect_styles_in_battle())
	_impact.warm_up(views.values())

	if autoplay_actions >= 0:
		_autoplay_left = autoplay_actions
		autoplay_actions = -1  # applies to the whole run, set once
	# Rehearsal never takes a next turn, so autoplay there would wait forever (the capture tool hung on it).
	_autoplaying = _autoplay_left > 0 and _rehearse_id == &""
	_run_autoplayed = _run_autoplayed or _autoplaying
	_set_fast(_autoplaying)
	if _rehearse_id != &"":
		_rehearsal_begin()
		return
	if not _presents():
		_entry.announce()  # else it is part of the staged start
	_start_after_arrival()


## The wave's arrival move plays out, then the first turn starts (its shot glides on from there).
func _start_after_arrival() -> void:
	var gen := _generation
	hud.hide_action_bar()
	if _warmup == null and ShaderWarmup.wanted():
		_warmup = ShaderWarmup.new()
		add_child(_warmup)
		await _warmup.run(self)
		if gen != _generation:
			return
	if _presents():
		_start_opening()
	elif _keeps_stage() and _boss != null:
		_boss_arrives()
	else:
		_wave_arrives()
	while _director.is_moving() or (_opening_on and _opening.is_running()):
		await get_tree().process_frame
		if gen != _generation:
			return
	_opening_on = false
	if run.wave == 1:  # a later wave is the same battle
		_voices.offer_exchange(&"battle_start", sim.party)
	_play(sim.start())


static func _opening_by_default() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var args := OS.get_cmdline_user_args()
	return OPENING_ARG in args or not Array(args).any(func(a: String) -> bool: return a.begins_with("--screenshot="))


## Every wave start is staged (glass, banner, warning: see BattleEntry); not in rehearsal or autoplay.
func _presents() -> bool:
	return opening_enabled and _rehearse_id == &"" and maxi(autoplay_actions, _autoplay_left) <= 0


## Only a fight's first wave gets the long opening over the heroes; not in a map run, not before a boss.
func wants_opening() -> bool:
	return _presents() and run_state == null and run.wave == 1 and _boss == null


## Plays the staged start of the wave: BattleEntry writes it on the `_opening` tween.
func _start_opening() -> void:
	_opening_on = true
	hide_hud()
	_opening = create_tween().set_parallel()
	_entry.start(_opening)


## A wave without a boss: its camera move, and the enemies with an appear effect come in with it.
func _wave_arrives() -> void:
	_director.play_named(config.camera_rig.wave_move, null)
	if not _fast:
		for unit in sim.enemies:
			if unit.skin != null and unit.skin.appear_fx != null:
				_enter(unit)


## A unit's arrival: its entrance clip, plus its skin's appear effect and sound.
func _enter(unit: Combatant) -> void:
	views[unit.key].play_moment(&"entrance")
	if unit.skin != null and unit.skin.appear_fx != null:
		views[unit.key].play_moment_fx(unit.skin.appear_fx)
		_sfx(unit.skin.appear_fx.sound)
	_foe_line(unit, &"entrance")


## Who is in the team, for the lines that are only said with a certain hero there.
func _team_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	if sim != null:
		for unit: Combatant in sim.party + sim.back_row + sim.support:
			var hero := unit.data as CharacterData
			if hero != null:
				out.append(hero.id)
	return out


## An enemy's own spoken line at one of VoiceRules.FOE_MOMENTS. Heroes speak through VoiceDirector instead.
func _foe_line(unit: Combatant, moment: StringName) -> void:
	if unit == null or unit.is_party() or unit.skin == null:
		return
	var table := unit.skin.moment_voice_sounds
	var key := StringName(table.get(moment, table.get(String(moment), &"")))
	_sfx(key)
	if _voices != null and sim != null:
		_voices.answer(moment, key, sim.party)


func _reveal_hud() -> void:
	show_hud()
	hud.slide_on(config.opening_hud_slide_time, config.opening_hud_slide_distance)


## Jumps to the opening's end: the camera on its last key, everyone idle, the HUD in place.
func skip_opening() -> void:
	if not _opening_on:
		return
	_opening_on = false
	_opening.kill()
	_entry.skip()
	_director.skip_move()
	for unit in sim.enemies + sim.party:
		views[unit.key].settle()
	show_hud()
	hud.finish_slide()
	if _boss_hud != null:
		_boss_hud.finish_slide()


## The boss comes into the arena, with anyone at its side: its entrance clip under its own camera move, a hit,
## the boss music, and the boss bar sliding in. `_stop_move` takes the music back.
func _boss_arrives() -> void:
	_hub.set_music_override(config.boss_music_key)
	_sfx(config.boss_arrival_sound)
	for unit in sim.enemies:
		views[unit.key].visible = true  # hidden while the warning was up
		if not _fast:
			_enter(unit)
	if _fast:
		views[_boss.key].play_moment(&"entrance")
	_director.play_named(config.camera_rig.boss_move, null, _boss)
	if not _fast:
		_boss_hud.slide_in(config.boss_bar_slide_delay, config.boss_bar_slide_time, config.boss_bar_slide_distance)


## True from the second wave of a fixed fight on: the arena stays as it is (no rebuild, no scene change).
func _keeps_stage() -> bool:
	return run != null and run_state == null and run.encounter != null and run.wave > 1 and _stage_root != null


## Debug hot reload (F9): re-reads every file in content/ and restarts.
func reload_content() -> void:
	if _warmup != null:
		_warmup.set_scenes.clear()
		_warmup.schedule_scenes.clear()  # a held scene would bring its old look back from the cache
	Content.reload()
	ToonLook.clear_cache()  # reloaded presets are new objects; drop the old materials and textures
	RunSetup.refresh(Content.registry)
	if run_state != null and not run_state.is_open():
		_continue_run.call_deferred()  # the fight is already booked: never fight it twice
	else:
		restart()
	if _tuning != null:
		_tuning.refresh(true)  # the old objects are gone, so unsaved edits too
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
		lighting.bind(world_env, sun, _stage_root)
		lighting.set_base(config.plain_lighting)
		return
	StageBuilder.build(data, _stage_root, world_env, sun)
	lighting.bind(world_env, sun, _stage_root)
	lighting.set_base(data.lighting)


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
	_place_support_zone()
	var parts := SupportText.buff_parts(skills)
	_support_buff_label.text = "Support: " + ", ".join(parts) if not parts.is_empty() else ""
	_support_buff_label.visible = not parts.is_empty()


## The supporters sit at the right end of the back-row chips, the permanent-buff line just above that row.
func _place_support_zone() -> void:
	var at := hud.back_row_end(sim.back_row.size())
	var height := config.back_card_size.y
	_support_column.add_theme_constant_override("separation", int(config.hud.card_gap))
	_place_bottom_left(_support_column, Rect2(at.x, at.y, sim.support.size() * (config.support_icon_size + config.hud.card_gap), height))
	var line := _support_buff_label.get_combined_minimum_size()
	_place_bottom_left(_support_buff_label, Rect2(config.hud.screen_margin, at.y + height + config.hud.card_gap, line.x, line.y))


## `box`: x from the left edge, y from the bottom edge up, and the size.
func _place_bottom_left(piece: Control, box: Rect2) -> void:
	piece.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	piece.offset_left = box.position.x
	piece.offset_right = box.end.x
	piece.offset_bottom = -box.position.y
	piece.offset_top = -box.end.y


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
		if unit.phases_started > 0:
			_boss_hud.set_phase(enemy.phases[unit.phases_started - 1].display_name)
		return


func _is_boss(unit: Combatant) -> bool:
	return unit != null and unit == _boss


## The boss's charge is over (fired, broken or skipped): aura, marker, banner and meter go.
func _clear_telegraph() -> void:
	if _boss == null:
		return
	fx.telegraph_clear(_boss.key)
	_boss_hud.hide_telegraph()
	hud.set_target_mark("")
	if views.has(_boss.key):
		views[_boss.key].end_charge()
	_tele_active = false
	_tele_dealt = 0


## The shield layers left, on the unit's tag and, for the boss, under the wide bar.
func _show_layers(unit: Combatant, left: int, most: int, broken := false) -> void:
	statuses[unit.key].set_layers(left, most, broken)
	if _is_boss(unit) and _boss_hud != null:
		_boss_hud.set_layers(left, most, broken)


## Damage that reached the boss while it charges moves the break meter.
func _boss_hit(ev: BattleEvent, add_to_meter := true) -> void:
	if not _is_boss(ev.target):
		return
	_boss_hud.set_hp(ev.value, ev.target.max_hp)
	if add_to_meter and _tele_active:
		_tele_dealt += ev.amount
		_boss_hud.set_meter(_tele_dealt)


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
	view.idle_foe = _first_foe_view.bind(unit)
	if unit.skin != null and unit.skin.stand_forward != 0.0:
		at += (look_target - at).normalized() * unit.skin.stand_forward
	view.place(at, look_target)
	_show_run_weapon(view, unit)
	view.set_changed(unit.transformed, true)
	_director.body_heights[unit.key] = BodyMeasure.height_of(view, config, Content.registry)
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


## The view of the first opponent of `unit` still standing: where an idle variation's eyes go. Null when none.
func _first_foe_view(unit: Combatant) -> CombatantView:
	for other in (sim.enemies if unit.is_party() else sim.party):
		if other.is_alive() and views.has(other.key):
			return views[other.key]
	return null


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
	_settle_if_decided()  # before any wait: leaving during the ending must not lose the fight
	_tally.count(events)
	var gen := _generation
	_choosing = false
	_swap_mode = false
	_show_buttons_for(null)
	hud.set_quiet(BattleHud.Quiet.MOVE)
	# The sim has already moved on to the next actor; rings come back on its TURN_STARTED.
	_clear_rings()
	_wave_ender = _wave_ending_defeat(events)
	_cues.expect(events)
	for ev in events:
		if _ult != null:
			if UltimatePace.plays_after(ev):
				_after_ult.append(ev)
				continue
			if UltimatePace.closes(ev):
				await _finish_ultimate()
				if gen != _generation:
					return
		if not _late_kills.is_empty() and UltimatePace.closes(ev):
			await _finish_late_kills()
			if gen != _generation:
				return
		if ev.type == BattleEvent.Type.UNIT_DEFEATED and _cues.blows_left(ev):
			_fall_beside_the_move(ev)  # not awaited: the attacker's next blows come on time
			continue
		await _present(ev)
		if gen != _generation:
			return
	await _drain_hits()
	if gen != _generation:
		return
	await _finish_late_kills()
	if gen != _generation:
		return
	_cues.settle_bodies()
	await _finish_ultimate()
	if gen != _generation:
		return
	end_takeover()  # also a move with no blow (a heal), or one cut short
	_end_move_banner()
	_leave_ult_focus()  # back to whoever was interrupted, if this was an ultimate
	if not sim.is_over():
		_refresh_turn_strip()  # a move that ends no turn (an ultimate) can still change speeds and the order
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
	if sim.is_over():
		return
	if events.is_empty() or _rehearse_id != &"":
		hud.set_quiet(BattleHud.Quiet.NONE)
		return  # rehearsal: after the move nothing else happens, the hero waits for the next key
	if _fire_queued():
		return
	_next_turn()


## Waits until a hero's ultimate is completely over (every cue run, the attacker's clip and the camera
## done, the lights and HUD back), then plays what its blows caused, all at once.
func _finish_ultimate() -> void:
	if _ult == null:
		return
	var gen := _generation
	await _drain_hits()
	if gen != _generation:
		return
	_cues.settle_bodies()
	var view: CombatantView = views.get(_ult.source.key)
	var clip := view.ultimate_clip() if view != null else &""  # a `clip` cue may have changed it
	# Up to the clip's end in the skin (SkinData.clip_ends): the still tail of a Star Rail clip is skipped.
	if clip != &"" and view.clip_position(clip) < view.clip_end(clip):
		await _wait(view.clip_end(clip) - view.clip_position(clip))
	# Not is_blending(): a camera move started mid-blend leaves it true for good. A blend back runs
	# out during the fade below.
	while gen == _generation and _director.is_moving():
		await get_tree().process_frame
	if gen != _generation:
		return
	var lit := _takeover.is_on()
	end_takeover()
	hud.set_quiet(BattleHud.Quiet.MOVE)  # the cards are back for what the ultimate caused
	if lit:
		var data := config.ultimate_takeover
		await _wait(maxf(data.fade_seconds, data.lighting.blend_out_seconds if data.lighting != null else 0.0))
		if gen != _generation:
			return
	var caused := _after_ult.duplicate()
	_after_ult.clear()
	_ult = null
	await _play_together(caused)


## Plays `events` at the same time and returns when the last one is done.
func _play_together(events: Array[BattleEvent]) -> void:
	var gen := _generation
	var left := [events.size()]
	for ev in events:
		if ev == _wave_ender and not _autoplaying:
			_clock.punch(config.kill_slow_scale, config.kill_slow_time)  # its blow landed inside the ultimate
		_present_counted(ev, left)
	while left[0] > 0 and gen == _generation:
		await get_tree().process_frame


func _present_counted(ev: BattleEvent, left: Array) -> void:
	await _present(ev)
	left[0] -= 1


## If an ultimate was queued while events played, plays it now. True if it did.
func _fire_queued() -> bool:
	if sim.is_over() or not sim.has_queued_actions():
		return false
	var next := sim.next_queued()
	if next.kind == QueuedAction.Kind.ULTIMATE and _unaimed.has(next.actor):
		if not sim.can_ultimate(next.actor):
			_unaimed.erase(next.actor)
			sim.cancel_next()
			_show_turn_strip()
			return _fire_queued()
		if not _autoplaying:
			_begin_aim(next.actor)
			return true
		_unaimed.erase(next.actor)
	if next.kind == QueuedAction.Kind.ULTIMATE:
		_enter_ult_focus(next.actor, false)
	var events := sim.resolve_next()
	if events.is_empty():
		_leave_ult_focus()
		return _fire_queued()
	_play(events)
	return true


func _next_turn() -> void:
	var gen := _generation
	hud.refresh_cards()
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
	if _cues.hold_event(ev):
		return  # time stands still for its target: it shows with the held hits
	var gen := _generation
	match ev.type:
		BattleEvent.Type.TURN_STARTED:
			await _return_lunger()
			if gen != _generation:
				return
			_ult_focus = null  # the new turn takes the view
			_director.ult_focus = null
			end_takeover()
			_end_move_banner()
			_sfx(&"turn_start")
			# The skin's own style, not _style_for: its fallback is a gun style and would make every plain hero reload.
			var own_style: EffectStyle = ev.source.skin.effect_style if ev.source.skin != null else null
			if ev.source.is_party() and own_style != null and own_style.kind == EffectStyle.Kind.GUN:
				_sfx(&"pistol_reload")  # a pistol hero reloads as the next turn starts
			if ev.source.is_party() and views.has(ev.source.key):
				views[ev.source.key].begin_ready()  # not awaited: the player can act at once
			if ev.source.is_party():
				_voices.offer(&"turn_start", ev.source)
			hud.set_actor_text("%s's turn" % ev.source.display_name)
			hud.set_active_card(ev.source.key)
			_show_threats(ev.source)
			_stage_set_actor(ev.source)
			_director.show_turn(ev.source, true)
			_refresh_turn_strip()
			_refresh_rings()
		BattleEvent.Type.ACTION_USED:
			await _return_lunger()
			if gen != _generation:
				return
			end_takeover()
			if ev.source.in_back_row and ev.source != _ult_focus:
				_take_view(ev.source, ev.move.kind == MoveData.Kind.ULTIMATE)
			_move_total = 0
			_blow_total.clear()
			_move_total_label.visible = false
			if _is_boss(ev.source) and _tele_active:
				_clear_telegraph()  # the charged attack fires
			_show_banner(ev.move.display_name, false, _hud.rail_enemy_color if ev.source in sim.enemies else _hud.rail_party_color)
			_move_banner_up = true
			_cur_move = ev.move
			_cur_source = ev.source
			_count_use(ev)  # before anything asks for this use's timeline or clip
			_stage_action(ev)
			var is_ult := ev.move != null and ev.move.kind == MoveData.Kind.ULTIMATE
			FlashLimiter.keep_room(false)  # an earlier ultimate may have ended before its last hit
			if is_ult and _own_sound(ev.source, ev.move, true).is_empty():
				_sfx(&"ultimate_blast")
			_mark_times = PackedFloat32Array()
			var timeline := _cues.timeline_for(ev)  # a move with a timeline is played by the cue player
			if timeline == null:
				_cues.clear()
			var played: StringName = &""
			if views.has(ev.source.key):
				played = views[ev.source.key].play_attack(is_ult, ev.move.id if ev.move != null else &"", 0, ev.move)
				for t in ev.targets:  # the head turns to the first opponent hit (look only)
					if t.is_party() != ev.source.is_party() and views.has(t.key):
						views[ev.source.key].look_toward(views[t.key].chest_position())
						break
				if not (is_ult and ev.source.is_party()):  # a hero's ultimate runs on its own clock
					_load_marks(ev, played)
				if is_ult and not ev.source.is_party():
					var uv: CombatantView = views[ev.source.key]
					_keep_finisher_room(ev)  # no opening: the opening flash would be too close to the hits
					fx.ultimate(_style_for(ev.source, ev.move), uv.global_position, uv.chest_position())
			if timeline == null or not timeline.hits_in_turn:  # else it is a cue of the opening
				_sfx_swing(ev)
			if is_ult and ev.source.is_party():
				_ult = ev
				hud.set_quiet(BattleHud.Quiet.ULTIMATE)
			if is_ult and ev.source.is_party() and not fx.fast:
				_pace.begin(ev.source.key, timeline, takeover_data(ev.source.skin))
			elif not ev.source.is_party() and not fx.fast and timeline != null and timeline.cues.any(func(c: TimelineCue) -> bool: return c.kind == &"takeover"):
				_pace.begin(ev.source.key, timeline, takeover_data(ev.source.skin))  # a boss move with a stage of its own
			if timeline != null:
				_cues.begin(ev, timeline, played)
				await _cues.opening()  # a hero's ultimate: its hits and heals wait until this is over
				if gen != _generation:
					return
				if is_ult:
					_keep_finisher_room(ev)
			else:
				await _lunge(ev)
		BattleEvent.Type.TURN_SKIPPED:
			await _return_lunger()
			if gen != _generation:
				return
			if views.has(ev.source.key):
				views[ev.source.key].end_ready()
			# A stunned or broken boss that is still charging keeps its wind-up: the sim fires it later.
			if _is_boss(ev.source) and (_boss_stunned or (_tele_active and ev.amount == 0)):
				var text := config.vfx.miss_text if _tele_active else config.vfx.stun_text
				if _boss_stunned and views.has(ev.source.key):
					views[ev.source.key].end_stagger()  # the stun is over: stagger_recover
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
			if ev.source != null and ev.move != null and ev.move.kind == MoveData.Kind.ULTIMATE and ev.target != null:
				_pace.hit(ev.source.key, views.get(ev.target.key))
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
			if ev.target.is_party() and ev.source != ev.target and ev.amount > 0:  # the line thanks a teammate
				_voices.offer(&"healed", ev.target)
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
			_impact.warm_up([views[ev.target.key]])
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
		BattleEvent.Type.FOLLOW_UP_ATTACK:
			await _return_lunger()
			if gen != _generation:
				return
			end_takeover()
			_take_view(ev.source, false)
			_spawn_number(ev.source, config.vfx.follow_up_attack_text, config.vfx.follow_up_color, config.status_pop_font_size)
			await _wait(config.vfx.follow_up_attack_time)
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
			_show_layers(ev.target, ev.amount, ev.value)
		BattleEvent.Type.LAYERS_BROKEN:
			_sfx(&"layers_break")
			if not _fast:
				_clock.punch(config.break_slow_scale, config.break_slow_time)
			_show_layers(ev.target, 0, ev.target.layers_max, true)
			_weakness_break(ev.target, ev.source)
			_foe_line(ev.target, &"broken")
			if ev.source != null and ev.source.is_party():
				_voices.offer(&"weakness_break", ev.source)
			if views.has(ev.target.key):
				if _element_palette(ev.source) == null:
					fx.play_named_effect(&"boss_break", views[ev.target.key].global_position)
				fx.shake(config.vfx.break_shake)
				views[ev.target.key].begin_stagger()  # the skin's stagger moments, if it has any
			# Not over a move that holds the camera: a break in the middle of a wall of fire would cut into the fire.
			if not ev.target.is_party() and not _director.is_holding():
				_director.play_named(config.camera_rig.stagger_move, ev.source, ev.target)
			await _wait(config.hit_flash_duration)
		BattleEvent.Type.LAYERS_REFILLED:
			_show_layers(ev.target, ev.amount, ev.target.layers_max)
			if views.has(ev.target.key) and ev.target.is_alive():
				views[ev.target.key].end_stagger()
		BattleEvent.Type.BOSS_BREAK:
			await _present_break(ev)
			if gen != _generation:
				return
		BattleEvent.Type.UNIT_DEFEATED:
			await _drain_hits()
			if gen != _generation:
				return
			await _present_fall(ev)
			if gen != _generation:
				return
			await _play_kill_callback(ev)
		BattleEvent.Type.SKILL_POINTS_CHANGED:
			_sfx(&"skill_point")
			hud.set_points(ev.value, sim.balance.skill_point_max)
		BattleEvent.Type.ENERGY_CHANGED:
			if ev.amount > 0 and not ev.target.is_locked(MoveData.Kind.ULTIMATE) and ev.target.max_energy > 0 and ev.value >= ev.target.max_energy and ev.value - ev.amount < ev.target.max_energy:
				_sfx(&"ult_ready" if ev.target.is_party() else &"ultimate_charge")
				if ev.target.is_party():
					_voices.offer(&"ultimate_ready", ev.target)
			statuses[ev.target.key].set_energy(ev.value, ev.target.max_energy)
			hud.set_card_energy(ev.target, ev.value)
		BattleEvent.Type.TRANSFORMED:
			# Placeholder until the change has its own effect and clip. The buttons read the new moves next turn.
			hud.refresh_card(ev.source)
			_theme_on_field(ev.source, true)
			if views.has(ev.source.key):
				views[ev.source.key].set_changed(true)
				fx.ultimate(_style_for(ev.source, ev.move), views[ev.source.key].global_position, views[ev.source.key].chest_position())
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
			_theme_on_field(ev.source, false)
			_theme_on_field(ev.target, true)
			views[ev.source.key].end_ready()  # a hero that swaps out on its turn drops the ready pose
			views[ev.source.key].relocate(_home_for(ev.source), config.back_row_scale, config.swap_duration)
			var came_forward: Tween = views[ev.target.key].relocate(_home_for(ev.target), 1.0, config.swap_duration)
			statuses[ev.source.key].set_compact(true)
			statuses[ev.target.key].set_compact(false)
			hud.layout_cards(sim.party, sim.back_row)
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
			if gen == _generation:
				end_takeover()
			while _director.is_holding() and gen == _generation:  # the last kill's move runs out
				await get_tree().process_frame
			if gen == _generation:  # a back-row winner must not stay out behind the victory line-up
				_ult_focus = null
				_director.ult_focus = null
			if gen == _generation and ev.outcome == BattleSim.Outcome.VICTORY and _is_last_fight():
				_voices.offer_one(&"battle_won", sim.party, _cur_source)
				await _victory_moment()
			elif gen == _generation and ev.outcome == BattleSim.Outcome.DEFEAT:
				await _defeat_moment()
			if gen != _generation:
				return
			_show_end(ev.outcome)


## One unit falls, from the sound to the end of its death clip.
func _present_fall(ev: BattleEvent) -> void:
	_stage_reveal(ev.target)
	if ev.target.skin != null and not ev.target.skin.defeat_sound.is_empty():
		_sfx(ev.target.skin.defeat_sound)
	else:
		_sfx(&"hero_defeat" if ev.target.is_party() else &"enemy_defeat")
	_theme_on_field(ev.target, false)
	fx.clear_auras(ev.target.key)
	fx.defeat(views[ev.target.key].global_position, views[ev.target.key].chest_position(), _style_for(ev.target, null).color if _style_for(ev.target, null) != null else config.crit_color)
	if _is_boss(ev.target):
		_clear_telegraph()
		_boss_hud.set_hp(0, ev.target.max_hp)
	statuses[ev.target.key].chips.clear_all()
	hud.clear_card_status(ev.target)
	statuses[ev.target.key].play_defeat()
	_card_hp(ev.target, 0)
	_refresh_pair_idles()
	_frame_defeat(ev)
	await views[ev.target.key].play_defeat(AnimationResolver.event_context(ev)).finished


## A defeat while the same move still has blows to land on others: the body falls as soon as the move is done with it,
## beside the attacker's clip and path. What the killer does after a kill waits for the end of the move.
func _fall_beside_the_move(ev: BattleEvent) -> void:
	var gen := _generation
	_late_kills.append(ev)
	_pending_hits += 1
	await _cues.let_body_finish(ev.target)
	if gen == _generation:
		await _present_fall(ev)
	if gen == _generation:
		_pending_hits -= 1


## The move is over: its early kills have fallen, and now the killer answers them.
func _finish_late_kills() -> void:
	if _late_kills.is_empty():
		return
	var gen := _generation
	await _drain_hits()
	if gen != _generation:
		return
	var kills := _late_kills.duplicate()
	_late_kills.clear()
	for ev: BattleEvent in kills:
		await _play_kill_callback(ev)
		if gen != _generation:
			return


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
	end_takeover()  # the boss has a cinematic of its own
	var view: CombatantView = views[ev.source.key]
	var look := ev.amount + 1
	var tint := config.vfx.phase_color
	var skin := ev.source.skin
	if skin != null and not skin.phase_tints.is_empty():
		var t := skin.phase_tints[mini(look, skin.phase_tints.size() - 1)]
		if t.a > 0.0:
			tint = Color(t, 1.0)
	_sfx(config.vfx.phase_sound)
	_foe_line(ev.source, &"phase_change")
	if config.boss_phase_music_key != &"":
		_hub.set_music_override(config.boss_phase_music_key)
	if not view.play_moment(&"phase_change"):
		view.play_attack(true)
	_director.play_named(config.camera_rig.boss_move, null, ev.source)
	fx.shake(config.vfx.phase_shake)
	await fx.ultimate_cinematic(_style_for(ev.source, null), ev.phase.display_name if ev.phase != null else "", view.global_position, view.chest_position(), tint, view)
	if gen != _generation:
		return
	view.set_phase_look(look)
	if _boss_hud != null and ev.phase != null:
		_boss_hud.set_phase(ev.phase.display_name)
	if not fx.fast:
		await _wait(config.vfx.phase_hold_time)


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
	views[ev.source.key].begin_charge()
	fx.telegraph_start(views[ev.source.key], ev.source.key, hero_view)
	_boss_hud.show_telegraph(ev.move.display_name if ev.move != null else "", ev.amount, _tele_dealt, ev.target.display_name if ev.target != null else "")
	_boss_hud.mark_hero(_camera, hero_view)
	hud.set_target_mark(ev.target.key if ev.target != null else "", config.vfx.telegraph_mark_text, config.vfx.telegraph_color, config.vfx.telegraph_card_font_size)
	await _wait(config.after_action_pause if fx.fast else config.vfx.telegraph_hold_time)


## The charge breaks: shards, a flash, the break text, and the boss staggers.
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
	view.end_charge()  # before the stagger, so the stagger does not queue the wind-up
	var breaker := _element_palette(_cur_source)  # whose blows broke the charge
	fx.boss_break(view, ev.source.key, breaker.pick(&"element", vfx.break_color) if breaker != null else Color(0, 0, 0, 0))
	view.begin_stagger()  # the skin's stagger moments, if it has any
	view.wobble(vfx.break_wobble_degrees, vfx.break_wobble_time, vfx.break_wobble_swings)
	_boss_hud.hide_telegraph()
	hud.set_target_mark("")
	_weakness_break(ev.source, _cur_source)
	_foe_line(ev.source, &"broken")
	await _wait(vfx.break_time)


## Every effect style a fighter of this battle can hit with (each skin's default and per-move styles,
## the config's defaults and the named boss effects), once each, for EffectsPlayer.warm_up.
func _effect_styles_in_battle() -> Array:
	var out: Array = []
	var add := func(style: Variant) -> void:
		if style != null and not out.has(style):
			out.append(style)
	for unit in sim.party + sim.back_row + sim.enemies:
		if unit.skin == null:
			continue
		add.call(unit.skin.effect_style)
		for style in unit.skin.move_effect_styles.values():
			add.call(style)
	add.call(config.default_hero_style)
	add.call(config.default_enemy_style)
	if config.vfx != null:
		for style in config.vfx.named_effects.values():
			add.call(style)
	return out


## The look of `unit`'s attacks for `move`: the skin's style, else the config's default.
func _style_for(unit: Combatant, move: MoveData) -> EffectStyle:
	var style: EffectStyle = null
	if unit.skin != null:
		style = unit.skin.style_for(move.id if move != null else &"")
	if style == null:
		style = config.default_hero_style if unit.is_party() else config.default_enemy_style
	return style


## How big a hit's effect is drawn and how strong the body flash is: toned down on a hero (VfxConfig).
func _hit_size(target: Combatant) -> float:
	return config.vfx.hero_hit_size if config.vfx != null and target.is_party() else 1.0


func _flash_share(target: Combatant) -> float:
	return config.vfx.hero_hit_flash if config.vfx != null and target.is_party() else 1.0


## Everything one landed hit shows: damage number, HP bars, effects, sound, the target's flash and reaction.
func _damage_feedback(ev: BattleEvent, marked: bool) -> void:
	var gen := _generation
	_show_damage(ev)
	await _hit_effects(ev, marked)
	if gen != _generation:
		return
	_impact_frame(ev)
	await views[ev.target.key].flash(AnimationResolver.event_context(ev), _hit_tier(ev, ev.move), _flash_share(ev.target), _blow_dir(ev)).finished


## World direction of a hit's blow (attacker to target); zero when there is no attacker.
func _blow_dir(ev: BattleEvent) -> Vector3:
	if ev.source == null or not views.has(ev.source.key):
		return Vector3.ZERO
	return views[ev.target.key].global_position - views[ev.source.key].global_position


## The impact frame of a landed hit that wants one. Called once per hit at its contact.
func _impact_frame(ev: BattleEvent) -> void:
	if not _wants_impact(ev):
		return
	var at := _camera.unproject_position((views[ev.target.key] as CombatantView).chest_position())
	var finisher := _is_finisher(ev)
	if finisher and _cues.finisher(ev) == &"white_gold":
		fx.finisher_flash()
		FlashLimiter.keep_room(false)
		return
	if not _cues.no_drawing(ev):  # the hit still counts as one that wants it: no screen flash in its place
		_impact.play(config.feedback, views.values(), at / get_viewport().get_visible_rect().size, finisher)
	if finisher:
		FlashLimiter.keep_room(false)


## The impact frame an `impact` cue asks for: `seconds` long, on a normal move's main hit. False when it may not show.
func show_impact_cue(ev: BattleEvent, seconds: float) -> bool:
	if fx.fast or config.feedback == null or not views.has(ev.target.key):
		return false
	var at := _camera.unproject_position((views[ev.target.key] as CombatantView).chest_position())
	return _impact.play(config.feedback, views.values(), at / get_viewport().get_visible_rect().size, false, seconds)


func is_impact_showing() -> bool:
	return _impact.is_showing()


## True when this landed hit asks for an impact frame: a crit, a kill or the last hit of an ultimate
## (FeedbackLibrary.wants_impact). Inside an ultimate only its last hit asks, so an early crit or kill can't
## take the moment from it. Never while autoplaying fast. Such a hit has no screen flash of its own, not even
## when the impact frame is refused. A move with an `impact` cue has its one drawing there, so no hit of it asks.
func _wants_impact(ev: BattleEvent) -> bool:
	if fx.fast or config.feedback == null or not views.has(ev.target.key) or _cues.has_impact_cue(ev):
		return false
	var finisher := _is_finisher(ev)
	if not finisher and ev.move != null and ev.move.kind == MoveData.Kind.ULTIMATE:
		return false
	return config.feedback.wants_impact(ev.value <= 0, finisher, ev.is_crit)


func _is_finisher(ev: BattleEvent) -> bool:
	return ev.move != null and ev.move.kind == MoveData.Kind.ULTIMATE and _cues.is_last_blow(ev)


## The ultimate `ev` starts hitting: the flash limiter keeps room for the impact frame of its last hit.
func _keep_finisher_room(ev: BattleEvent) -> void:
	FlashLimiter.keep_room(not fx.fast and config.feedback != null and config.feedback.impact_on_ultimate_finisher and ev.move.hit_count() > 0)


## The number part of a landed hit: damage number, HP bars (tag and card), boss bar, move total.
## A move timeline's `number` cue calls it on its own.
## `as_one`: the hits of this move read as one blow, so one number shows their sum (BlowTotal).
func _show_damage(ev: BattleEvent, as_one := false) -> void:
	_stage_reveal(ev.target)
	var shown := _blow_total.add(ev) if as_one else [ev.amount, ev.is_crit]
	var element := _element_palette(ev.source)
	_element_spark(ev, element)
	if not shown.is_empty():
		var crit: bool = shown[1]
		var color := config.crit_color if crit else config.damage_color
		if element != null:
			color = element.pick(&"element", color)
		_spawn_number(ev.target, ("%d!" if crit else "%d") % shown[0], color, config.crit_font_size if crit else config.number_font_size,
				config.vfx.crit_number_pop if crit else config.vfx.number_pop)
	statuses[ev.target.key].set_hp(ev.value, ev.target.max_hp)
	_card_hp(ev.target, ev.value)
	if ev.target.is_party():
		hud.shake_card(ev.target, config.feedback != null and _hit_tier(ev, ev.move) != FeedbackLibrary.Tier.LIGHT)
	_boss_hit(ev)
	if not shown.is_empty():
		_add_move_total(shown[0])
	_kill_slow(ev)
	_sfx_hurt(ev)


## The element colours of a hero (SkinData.fx_palette), or null.
func _element_palette(unit: Combatant) -> SceneFxPalette:
	return unit.skin.fx_palette if unit != null and unit.skin != null else null


## The shared hit spark under a landed hit, in the hitter's element colours.
func _element_spark(ev: BattleEvent, palette: SceneFxPalette) -> void:
	var look := config.vfx.element_fx
	if palette == null or look == null or ev.amount <= 0 or not views.has(ev.target.key):
		return
	if ev.source != null and not _style_for(ev.source, ev.move).element_spark:
		return
	if _cues.brings_own_hit(ev):
		return
	var size := look.size_light
	if ev.is_crit or ev.value <= 0:
		size = look.size_crit
	elif config.feedback != null and _hit_tier(ev, ev.move) != FeedbackLibrary.Tier.LIGHT:
		size = look.size_heavy
	fx.element_burst(look.hit, palette, (views[ev.target.key] as CombatantView).chest_position(), size * _hit_size(ev.target))


## A broken toughness bar: the burst and the "Weakness Break" text on the unit, in the breaker's element.
func _weakness_break(target: Combatant, breaker: Combatant) -> void:
	var look := config.vfx.element_fx
	if look == null or not views.has(target.key):
		return
	var chest: Vector3 = (views[target.key] as CombatantView).chest_position()
	var palette := _element_palette(breaker)
	var color := config.vfx.break_color
	if palette != null:
		color = palette.pick(&"element", color)
		fx.element_burst(look.break_burst, palette, chest)
	BreakPop.spawn(_number_layer, _camera.unproject_position(chest), config.vfx.break_text, color, config.vfx.break_font_size, look)


## The target's own grunt for a hit it survives (a death has the defeat sound).
func _sfx_hurt(ev: BattleEvent) -> void:
	if ev.target.skin == null or ev.value <= 0:
		return
	var heavy := config.feedback != null and _hit_tier(ev, ev.move) != FeedbackLibrary.Tier.LIGHT
	_sfx(ev.target.skin.hurt_heavy_sound if heavy else ev.target.skin.hurt_sound)


## The blow that drops the wave's last enemy lands in slow motion. Not while autoplaying.
func _kill_slow(ev: BattleEvent) -> void:
	if _ult == null and _wave_ender != null and ev.target == _wave_ender.target and ev.value <= 0 and not _autoplaying:
		_clock.punch(config.kill_slow_scale, config.kill_slow_time)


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
	_cues.end_world_stop()  # a body that stands still would never be done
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
	await fx.hit(style, actor.muzzle_position(), target.chest_position(), target.global_position, weight, ev.is_crit, float(ev.amount) / maxf(float(ev.target.max_hp), 1.0), true, not _wants_impact(ev), _hit_size(ev.target))


## Hit-stop: holds the attacker's and the target's bodies for the length of this hit's tier
## (FeedbackLibrary has the tiers and frames). Skipped while autoplaying fast.
## `forced_tier` (a FeedbackLibrary.Tier, -1 = none) is a timeline cue's own tier instead of the hit's,
## `forced_seconds` (0 = none) its own length instead of the tier's, `attacker_keeps` the share of its pace the attacker keeps.
func _hit_stop(ev: BattleEvent, move: MoveData, forced_tier := -1, forced_seconds := 0.0, attacker_keeps := 0.0) -> void:
	if fx.fast or config.feedback == null:
		return
	var lib := config.feedback
	var tier: FeedbackLibrary.Tier = _hit_tier(ev, move) if forced_tier < 0 else forced_tier
	var seconds := forced_seconds if forced_seconds > 0.0 else lib.hitstop_seconds(tier)
	views[ev.source.key].freeze_body(seconds, attacker_keeps)
	var target_view: CombatantView = views[ev.target.key]
	var blow_dir: Vector3 = target_view.global_position - views[ev.source.key].global_position
	var is_basic := move != null and move.kind == MoveData.Kind.BASIC
	var kills := _kills(ev, move)
	var strength := 1.0 if kills else lib.blow_share(tier, is_basic, ev.move == null or _cues.is_last_blow(ev))
	if ev.source != ev.target and move != null and move.delivery == MoveData.Delivery.MELEE and _is_close(views[ev.source.key], target_view, lib.follow_through_reach):
		views[ev.source.key].follow_through(lib, tier, blow_dir, strength)
	var has_ring := _cues.plays_recipe(ev)
	var stagger := func() -> void:
		target_view.freeze_body(seconds)
		target_view.react(lib, tier, blow_dir, seconds, strength, kills, has_ring)
	if not _cues.hold(&"hitstop", ev.target, stagger):
		stagger.call()


## True when the two bodies stand within `metres` of each other on the floor, wherever a move has brought them.
func _is_close(one: CombatantView, other: CombatantView, metres: float) -> bool:
	var between := (other.global_position + other.path_offset()) - (one.global_position + one.path_offset())
	return Vector2(between.x, between.z).length() <= metres


## True when this blow fells its target on the spot. A kill inside a hero's ultimate lands like its other blows: the
## death waits until the ultimate is over.
func _kills(ev: BattleEvent, move: MoveData) -> bool:
	return ev.value <= 0 and not (_ult != null and ev.source == _ult.source and move == _ult.move)


## The feedback tier of one landed hit (kill, ultimate, crit, heavy or light).
func _hit_tier(ev: BattleEvent, move: MoveData) -> FeedbackLibrary.Tier:
	var kind_is := func(kind: MoveData.Kind) -> bool: return move != null and move.kind == kind
	return config.feedback.tier_for(_kills(ev, move), kind_is.call(MoveData.Kind.ULTIMATE), ev.is_crit, kind_is.call(MoveData.Kind.HEAVY), ev.hit_tier)


## The skin's own swing (`swing` true) or hit sound for `move`, or empty for the defaults.
func _own_sound(unit: Combatant, move: MoveData, swing: bool) -> StringName:
	if unit == null or unit.skin == null or move == null:
		return &""
	var table: Dictionary = unit.skin.move_swing_sounds if swing else unit.skin.move_hit_sounds
	return StringName(table.get(move.id, table.get(String(move.id), &"")))


## The sound of the attacker's swing: the skin's own for this move, else the default of a blade.
func _sfx_swing(ev: BattleEvent) -> void:
	if ev.source.skin != null and ev.move != null:
		_sfx(StringName(ev.source.skin.move_voice_sounds.get(ev.move.id, &"")))
	var own_swing := _own_sound(ev.source, ev.move, true)
	if not own_swing.is_empty():
		_sfx(own_swing)
	elif _style_for(ev.source, ev.move).kind == EffectStyle.Kind.SLASH:
		_sfx(&"swing_heavy" if ev.move != null and ev.move.kind == MoveData.Kind.HEAVY else &"swing")


## The attack sound of the style (gun shot, slash, bite...) plus how hard it lands (light, heavy, crit).
func _sfx_hit(ev: BattleEvent, style: EffectStyle, move: MoveData, muffled := false) -> void:
	if _hub == null or _hub.map == null:
		return
	var own_hit := _own_sound(ev.source, move, false)
	if own_hit.is_empty():
		var attack = _hub.map.kind_sounds.get(EffectStyle.Kind.keys()[style.kind])
		if attack != null:
			_sfx(StringName(attack), muffled)
	else:
		_sfx(own_hit, muffled)
	if ev.is_crit:
		_sfx(&"hit_crit", muffled)
	elif not own_hit.is_empty():
		pass  # the skin's own hit sound already carries the impact
	elif move != null and (move.kind == MoveData.Kind.HEAVY or move.kind == MoveData.Kind.ULTIMATE):
		_sfx(&"hit_heavy", muffled)
	else:
		_sfx(&"hit_light", muffled)


## Shows a status event on the unit's chips (and its hero card), in step with the playback.
func _status_chips(ev: BattleEvent) -> void:
	statuses[ev.target.key].chips.on_event(ev)
	hud.card_status_event(ev.target, ev)


func _card_hp(unit: Combatant, hp: int) -> void:
	hud.set_card_hp(unit, hp)


## Adds a landed hit to the move total; from the second hit on it shows, and stays a moment after the last one.
func _add_move_total(amount: int) -> void:
	var first := _move_total == 0
	_move_total += amount
	if first:
		return
	TotalCounter.present(_move_total_label, _move_total)
	_total_token += 1
	var token := _total_token
	await _wait(config.move_total_hold)
	if token == _total_token and is_inside_tree():
		TotalCounter.leave(_move_total_label, _hud)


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
	var move := _generation
	await _drain_hits()
	if move != _generation:
		return
	_cues.settle_bodies()  # the paths have ended by themselves; this is for a reaction left held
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
	var look := config.vfx.number_look
	var faces := _face_boxes()
	if _is_close_up(faces):
		label.free()
		return
	var anchor: Vector3 = views[unit.key].number_anchor()
	var head: Vector3 = views[unit.key].head_position(Vector3.INF)
	if head.is_finite():
		anchor = head + Vector3.UP * look.above_head
	fx.number_keep_off = faces
	fx.number_keep_off.append_array(_panel_boxes())
	var point := _camera.unproject_position(anchor)
	if _director.numbers_follow():
		_number_layer.add_child(FollowingNumber.new(label, _camera, anchor, config.vfx.number_look.area))
	else:
		_number_layer.add_child(label)
	var start := point - label.get_combined_minimum_size() / 2.0  # tune-ok
	label.position = start
	fx.animate_number(label, start, pop, config.number_rise, config.number_float_time, drift)
	_cap_numbers(unit.key, label)


## Where every fighter's face is on screen now.
func _face_boxes() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var radius := config.vfx.number_look.face_radius
	for key: String in views:
		var view: CombatantView = views[key]
		var head := view.head_position(Vector3.INF)
		if not view.is_visible_in_tree() or not head.is_finite() or _camera.is_position_behind(head):
			continue
		var at := _camera.unproject_position(head)
		var half := _camera.unproject_position(head + _camera.global_basis.x * radius).distance_to(at)
		out.append(Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2.0))  # tune-ok
	return out


## The target plate (with its gap) and the tags over the fighters.
func _panel_boxes() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var plate := hud.plate_rect()
	if plate.has_area():
		out.append(plate.grow(config.vfx.number_look.panel_gap))
	for key: String in statuses:
		var tag: Control = statuses[key]
		if tag.is_visible_in_tree():
			out.append(tag.get_global_rect())
	return out


## A head on screen is so large that words would lie over the picture.
func _is_close_up(faces: Array[Rect2]) -> bool:
	var view := get_viewport().get_visible_rect()
	var limit := view.size.y * config.vfx.number_look.close_up_share
	return faces.any(func(box: Rect2) -> bool: return box.size.y > limit and view.has_point(box.get_center()))


## One unit keeps only so many numbers in the air: the oldest goes early.
func _cap_numbers(key: Variant, label: Label) -> void:
	var live: Array = _unit_numbers.get(key, []).filter(func(n: Variant) -> bool: return is_instance_valid(n) and not n.is_queued_for_deletion())
	live.append(label)
	var look := config.vfx.number_look
	while live.size() > look.max_per_unit:
		var old: Label = live.pop_front()
		old.create_tween().tween_property(old, "self_modulate:a", 0.0, look.capped_fade_time).finished.connect(old.queue_free)
	_unit_numbers[key] = live


## Two enemies with one name get "A" and "B", on their faces in the turn order and over their heads.
func _name_twins() -> void:
	var same: Dictionary = {}  # display name -> the enemies that carry it
	for unit in sim.enemies:
		if not same.has(unit.display_name):
			same[unit.display_name] = []
		same[unit.display_name].append(unit)
	var letters: Dictionary = {}
	for group: Array in same.values():
		if group.size() < 2:  # tune-ok
			continue
		for i in group.size():
			letters[group[i].key] = String.chr("A".unicode_at(0) + i)
			if statuses.has(group[i].key):
				statuses[group[i].key].set_letter(letters[group[i].key])
	hud.set_letters(letters)


func _refresh_turn_strip() -> void:
	_name_twins()
	_turn_order = sim.preview_turns(config.turn_preview_count)
	_turn_waits = TurnTimes.of(_turn_order, sim.balance.action_value_base, sim.balance.assist_turn_delay_multiplier)
	_show_turn_strip()


## The turn list, with one extra entry on top for each ultimate that is waiting or playing, in order.
func _show_turn_strip() -> void:
	var ults: Array[Combatant] = []
	for action in sim.action_queue:
		if action.kind == QueuedAction.Kind.ULTIMATE and action.actor.is_alive():
			ults.append(action.actor)
	if _ult_focus != null and _ult_focus_listed and not ults.has(_ult_focus):
		ults.push_front(_ult_focus)  # playing: already off the queue
	hud.show_turns(_turn_order, _turn_waits, ults)


## The view, the card and the stage go to `unit`.
func _focus(unit: Combatant, animate: bool) -> void:
	if unit.is_party() and views.has(unit.key):
		views[unit.key].begin_ready()
	hud.set_active_card(unit.key)
	_show_threats(unit)
	_stage_set_actor(unit)
	_director.show_turn(unit, animate)


## `hero`'s ultimate takes the view, on anybody's turn and from the back row too. `listed` false: it is
## another move, so the turn list gets no extra entry.
func _enter_ult_focus(hero: Combatant, animate: bool, listed := true) -> void:
	_ult_focus = hero
	_ult_focus_listed = listed
	_director.ult_focus = hero
	_focus(hero, animate)
	_show_turn_strip()


## A hero who attacks by itself (the computer plays the back row and the follow-up attacks) takes the view: its
## body is on screen only while it holds it. The next TURN_STARTED or the end of `_play` gives the view back.
func _take_view(hero: Combatant, is_ultimate: bool) -> void:
	if _ult_focus != null and _ult_focus != hero and views.has(_ult_focus.key):
		views[_ult_focus.key].end_ready()
	_enter_ult_focus(hero, not is_ultimate, is_ultimate)


## The ultimate is over or taken back: view and list return to the unit whose turn it is.
func _leave_ult_focus() -> void:
	if _ult_focus == null:
		return
	var hero := _ult_focus
	var actor := sim.current_actor()
	_ult_focus = null
	_director.ult_focus = null
	if actor == null:
		return  # the battle is over: the end screen has the view
	if hero != actor and views.has(hero.key):
		views[hero.key].end_ready()
	_focus(actor, true)
	_show_turn_strip()


## Rings: the actor's in one color; while choosing, valid targets in another
## and the target Enter will hit (all of them for "hit everyone" skills) in a third.
func _clear_rings() -> void:
	_valid_now.clear()
	for key: String in views:
		views[key].set_ring(Color.TRANSPARENT)


func _refresh_rings() -> void:
	var actor := _ult_focus if _ult_focus != null else sim.current_actor()
	var valid: Array[Combatant] = []
	if _choosing and _swap_mode:
		valid = sim.replacement_choices()
	elif _choosing and _selected_skill != null:
		valid = _targets_of(_selected_skill)
	_valid_now = valid
	_stage_refresh()  # picking an ally shows the allies that can be picked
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

## The subtitle strip sits beside the HUD, so an ultimate's takeover leaves it up.
func _build_subtitles() -> void:
	var old := get_node_or_null("HUD/Root/Subtitles")
	if old != null:
		old.get_parent().remove_child(old)
		old.queue_free()
	var strip := SubtitleStrip.new()
	strip.name = "Subtitles"
	_add_overlay(strip)
	strip.setup(_hud, Content.registry.subtitles(), hud, _hub)


## Instances the HUD scene (`battle_hud.tscn`) and sets it up from the HudConfig. The old one, if any,
## is replaced, so a content reload restyles it.
func _build_hud() -> void:
	if hud != null:
		hud.get_parent().remove_child(hud)  # leaves the tree now, so the unique names are free
		hud.queue_free()
	_hud = config.hud
	$HUD/Root.theme = HudKit.theme_for(_hud)  # a content reload (F9) restyles the whole HUD
	for overlay_name in ["RehearsalHint", "TimelineStrip"]:  # the rehearsal overlays are rebuilt with the HUD
		var old := get_node_or_null("HUD/Root/" + overlay_name)
		if old != null:
			old.get_parent().remove_child(old)
			old.queue_free()
	var root: Control = $HUD/Root
	hud = HUD_SCENE.instantiate()
	root.add_child(hud)
	root.move_child(hud, 0)  # under the banner, toast and menus
	hud.wave_sign = _wave_label
	_wave_label.modulate.a = 1.0
	hud.setup(_hud, config)
	_build_subtitles()
	var compact := CompactHud.new()
	compact.setup(_hud, get_node("HUD"))
	add_child(compact)
	hud.action_pressed.connect(_on_action_button)
	hud.swap_pressed.connect(_on_swap_button)
	hud.aim_pressed.connect(_confirm_selected)
	hud.card_pressed.connect(_on_card_pressed)
	hud.locked_pressed.connect(_sfx.bind(&"ui_error"))
	hud.unaffordable_pressed.connect(_sfx.bind(&"ui_denied"))
	if _rehearse_id != &"":
		hud.set_rehearsal()
		_rehearsal_hint()
	_notice_style(_banner, _hud.banner_accent_color, _hud.banner_color)
	_banner_plate = _banner.get_theme_stylebox("normal")
	TotalCounter.dress(_move_total_label, _hud)
	_notice_style(_toast, _hud.toast_accent_color, _hud.toast_color)


## Every frame: the reticle on the picked target (on each one when the move hits everyone), and the name plate
## of the hovered (else the picked) target.
func _update_target_marks() -> void:
	if hud == null or sim == null:
		return
	_update_matchups()
	if not _choosing or _valid_now.is_empty():
		hud.update_marks({})
		hud.show_plate(null, Color.WHITE)  # tune-ok
		return
	var mouse := get_viewport().get_mouse_position()
	var points := {}
	var hovered: Combatant
	for unit in _valid_now:
		if not views.has(unit.key):
			continue
		var rect := _screen_body(unit, _hud.pick_width_share).grow(_hud.pick_pad)
		var picked: bool = unit == _swap_target if _swap_mode else (unit == _selected_target or not _selected_skill.needs_target_choice())
		if rect.has_point(mouse):
			hovered = unit
		if picked:
			var feet := _camera.unproject_position(views[unit.key].global_position)
			var head := _camera.unproject_position(views[unit.key].status_anchor())
			points[unit.key] = feet.lerp(head, _hud.reticle_chest_height)
	hud.update_marks(points)
	var shown := hovered if hovered != null else (_swap_target if _swap_mode else _selected_target)
	var matchup := {}
	if shown != null and not shown.is_party() and _picked_move() != null and _valid_now.has(shown):
		matchup = sim.matchup(_picking_actor(), _picked_move(), shown)
	hud.show_plate(shown, config.party_hp_color if shown != null and shown.is_party() else config.enemy_hp_color, _is_boss(shown), matchup)


func _picking_actor() -> Combatant:
	return _aiming if _aiming != null else sim.current_actor()


## The move the player is aiming, else null.
func _picked_move() -> MoveData:
	return _selected_skill if _choosing and not _swap_mode else null


## Every enemy the picked move can target shows whether it matches: weakness icons and the advantage arrow.
func _update_matchups() -> void:
	var move := _picked_move()
	for unit in sim.enemies:
		if not statuses.has(unit.key):
			continue
		var picking := move != null and _valid_now.has(unit)
		var elements: Array[StringName] = []
		var multiplier := 1.0
		var removes := 0
		if picking:
			var answer := sim.matchup(_picking_actor(), move, unit)
			elements = EffectContext.elements_of(_picking_actor(), move)
			multiplier = answer["class_multiplier"] * answer["type_multiplier"]
			removes = answer["layers"]
		statuses[unit.key].set_match(picking, elements, multiplier, removes)
		if _is_boss(unit) and _boss_hud != null:
			_boss_hud.set_match(picking, elements, multiplier, removes)


## On an enemy's turn, a red arrow on the card of each hero it has the advantage over.
func _show_threats(actor: Combatant) -> void:
	for unit in sim.party:
		var multiplier := 1.0
		if not actor.is_party():
			var answer := sim.matchup(actor, null, unit)
			multiplier = answer["class_multiplier"] * answer["type_multiplier"]
		hud.set_card_threat(unit.key, multiplier)


## Where a unit's body is on screen: from its feet to its head, `width_share` of that height wide.
func _screen_body(unit: Combatant, width_share: float) -> Rect2:
	var feet := _camera.unproject_position(views[unit.key].global_position)
	var head := _camera.unproject_position(views[unit.key].status_anchor())
	var height := absf(feet.y - head.y)
	var width := height * width_share
	return Rect2(feet.x - width / 2.0, minf(feet.y, head.y), width, height)  # tune-ok


# --- The player's choice -----------------------------------------------------

func _begin_player_choice() -> void:
	_choosing = true
	hud.set_quiet(BattleHud.Quiet.NONE)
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
	var skills: Array = []
	var usable: Array = []
	for kind in ACTION_KINDS:
		var skill: MoveData = actor.move_of_kind(kind) if actor != null else null
		skills.append(skill)
		usable.append(skill != null and sim.can_use(skill))
	hud.show_buttons(actor, sim.skill_points if sim != null else 0, skills, usable, _selected_skill, _swap_mode,
			sim != null and not sim.back_row.is_empty(), actor != null and sim.can_swap(),
			sim.valid_targets(_selected_skill) if actor != null and _selected_skill != null else ([] as Array[Combatant]))


## The Swap button: pick which back-row hero trades places (press again to cancel).
func _on_swap_button() -> void:
	if not _choosing or _aiming != null:
		return
	if _swap_mode:
		_select_skill(_selected_skill)
		return
	if not sim.can_swap():
		hud.clear_swap_pressed()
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


## A move button or its key: picks the move; the picked one again uses it.
func _on_action_button(kind: MoveData.Kind, _from_key := false) -> void:
	if not _choosing or _aiming != null:
		return
	var actor := sim.current_actor()
	var skill := actor.move_of_kind(kind)
	if skill == null or not sim.can_use(skill):
		return
	if skill == _selected_skill and not _swap_mode:
		_sfx(&"ui_confirm")
		_confirm_selected()
		return
	_sfx(&"ui_select")
	_target_mode = skill != sim.usable_actions()[0]
	_select_skill(skill)


## A hero card or its number key: calls that hero's ultimate at any moment. It joins the action
## queue; when it reaches the front the player picks its target and confirms. The same card or key
## again confirms.
func _on_card_pressed(unit: Combatant) -> void:
	if sim == null or _end_screen.visible or _reward_screen.visible or _pause_menu.visible:
		return
	if _swap_mode and _choosing:
		if sim.replacement_choices().has(unit):
			_do_swap(unit)
		return
	if unit == _aiming:
		_confirm_selected()
		return
	_try_ultimate(unit)


func _try_ultimate(unit: Combatant) -> void:
	if _unaimed.has(unit) or not hud.ult_ready(unit) or not sim.can_ultimate(unit):
		return
	var ult := sim.ultimate_of(unit)
	var targets := sim.valid_targets_for(unit, ult)
	var target := _default_target(ult, targets) if ult.needs_target_choice() else null
	if not sim.queue_ultimate(unit, target):
		return
	_unaimed.append(unit)
	_show_turn_strip()  # the extra entry shows at once, also while something else plays
	if _choosing and _aiming == null:  # idle: nothing is playing, so aim it now
		_fire_queued()


## The queued ultimate of `unit` is next: show what it hits and wait for the player.
func _begin_aim(unit: Combatant) -> void:
	_aiming = unit
	_choosing = true
	_swap_mode = false
	_target_mode = false
	_selected_skill = sim.ultimate_of(unit)
	_selected_target = _default_target(_selected_skill, _targets_of(_selected_skill))
	_show_buttons_for(null)
	hud.set_quiet(BattleHud.Quiet.NONE)
	_total_token += 1  # an enemy's total from before must not stay up while aiming
	_move_total_label.visible = false
	hud.show_aim(_selected_skill, unit)
	_enter_ult_focus(unit, true)
	_update_hint()
	_refresh_rings()
	_director.show_pick(_selected_target)


func _stop_aiming() -> void:
	_aiming = null
	_ult_focus = null
	_director.ult_focus = null
	_unaimed.clear()


## Takes the aimed ultimate back before it is used: no energy spent, play goes on where it was.
func _cancel_aim() -> void:
	_unaimed.erase(_aiming)
	_aiming = null
	_choosing = false
	_selected_skill = null
	sim.cancel_next()
	_clear_rings()
	_leave_ult_focus()
	_resume()


func _resume() -> void:
	if not _fire_queued():
		_next_turn()


func _select_skill(skill: MoveData) -> void:
	_swap_mode = false
	_selected_skill = skill
	var targets := sim.valid_targets(skill) if skill != null else ([] as Array[Combatant])
	if not targets.has(_selected_target):
		_selected_target = _default_target(skill, targets)
	var actor := sim.current_actor()
	if skill != null and actor != null and views.has(actor.key):
		views[actor.key].ready_for(skill.id)
	_show_buttons_for(actor)
	_update_hint()
	_refresh_rings()
	_director.show_pick(_selected_target)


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


## The key strip for what can be done right now: [key, mouse, what it does] (BattleHud.set_keys).
func _update_hint() -> void:
	var pick := "%s %s" % [_hud.target_prev_hotkeys[0], _hud.target_next_hotkeys[0]]
	if _swap_mode:
		hud.set_keys(_hud.strip_swap_title % _swap_target.display_name, [[pick, "", _hud.strip_hero],
				[_hud.cast_hotkey, _hud.cast_mouse, _hud.strip_swap], [_hud.back_hotkey, _hud.back_mouse, _hud.strip_back]])
		return
	if _selected_skill == null:
		hud.set_keys("", [])
		return
	var keys: Array = []
	if _selected_skill.needs_target_choice():
		keys.append([pick, "", _hud.strip_target])
	keys.append([_hud.cast_hotkey, _hud.cast_mouse, _hud.strip_release if _aiming != null else _hud.strip_cast])
	if _aiming == null:
		keys.append(["%s-%s" % [_hud.ult_hotkeys[0], _hud.ult_hotkeys[-1]], "", _hud.strip_ultimate])
	# The back key and the right click take something back when there is something; else Esc opens the menu.
	if _aiming != null:
		keys.append([_hud.back_hotkey, _hud.back_mouse, _hud.strip_cancel])
	elif _target_mode:
		keys.append([_hud.back_hotkey, _hud.back_mouse, _hud.strip_back])
	else:
		keys.append([_hud.back_hotkey, "", _hud.strip_menu])
	hud.set_keys(_hud.strip_aiming_title % _aiming.display_name if _aiming != null else "", keys)


## A click on a unit picks it; a click on the picked one (or on any unit of a move that hits them
## all) uses the move.
func _on_view_clicked(view: CombatantView) -> void:
	if not _choosing:
		return
	var unit: Combatant = _units_by_key[view.key]
	if _swap_mode:
		if sim.replacement_choices().has(unit):
			_sfx(&"ui_confirm")
			_do_swap(unit)
		return
	if _selected_skill == null or not _targets_of(_selected_skill).has(unit):
		return
	if unit == _selected_target or not _selected_skill.needs_target_choice():
		_sfx(&"ui_confirm")
		_confirm_selected()
		return
	_sfx(&"ui_tick")
	_selected_target = unit
	_update_hint()
	_refresh_rings()
	_director.show_pick(_selected_target)


func _confirm_selected() -> void:
	if _swap_mode and _choosing:
		_do_swap(_swap_target)
		return
	if not _choosing or _selected_skill == null:
		return
	if _aiming != null:
		_unaimed.erase(_aiming)
		_aiming = null
		_choosing = false
		hud.press_cast()
		sim.retarget_next(_selected_target if _selected_skill.needs_target_choice() else null)
		var events := sim.resolve_next()
		if events.is_empty():
			_leave_ult_focus()
			_resume()
		else:
			_play(events)
		return
	if not sim.can_use(_selected_skill):
		return
	_target_mode = false
	hud.press_cast()
	_play(sim.perform(_selected_skill, _selected_target))


# --- Replacement ---------------------------------------------------------------

## A front-row hero fell: a band of cards (BattleChoice) lists the living back-row heroes. It
## cannot be closed; the battle waits for one of them to be picked.
func _show_replacement_prompt() -> void:
	_hide_replacement_prompt()
	var fallen := "A hero"
	for unit in sim.party:
		if not unit.is_alive():
			fallen = unit.display_name
			break  # the first fallen hero is the one whose place is taken (BattleSim)
	var prompt := BattleChoice.new("%s has fallen: who steps in?" % fallen)
	for unit in sim.replacement_choices():
		prompt.add_hero(_hud, unit, _answer_replacement.bind(unit))
	var root := _pause_menu.get_parent()
	root.add_child(prompt)
	root.move_child(prompt, _pause_menu.get_index())
	_replace_prompt = prompt
	prompt.start()
	hud.refresh_cards()


func _hide_replacement_prompt() -> void:
	if _replace_prompt != null:
		_replace_prompt.close()
		_replace_prompt = null


func _answer_replacement(back_unit: Combatant) -> void:
	if _replace_prompt == null or _end_screen.visible or not sim.needs_replacement():
		return
	_hide_replacement_prompt()
	if sim.queue_replacement(back_unit):
		_fire_queued()  # the replacement first, then any ultimate still waiting for its target


func is_replacement_prompt_visible() -> bool:
	return _replace_prompt != null


# --- Screens and helpers -----------------------------------------------------

func _show_end(outcome: BattleSim.Outcome) -> void:
	_choosing = false
	_stop_aiming()
	_show_buttons_for(null)
	hud.clear_turn()
	if run_state != null:
		_show_run_end(outcome)
		return
	run.record_wave_result()
	if outcome == BattleSim.Outcome.VICTORY:
		_stage_set_actor(null)  # wave change or victory: the whole team
		if run.encounter != null and run.is_final_wave():
			_show_fixed_fight_end(true)
		elif run.reward_due():
			_show_rewards()
		else:
			_start_wave()
		return
	if run.encounter != null:
		_show_fixed_fight_end(false)
		return
	_show_defeat(ResultPanel.look().defeat_title)


## The end of a fixed fight (the golden battle): Victory after its last wave, Defeat if the squad fell.
## Nothing is written to the endless best result.
func _show_fixed_fight_end(won: bool) -> void:
	_result_label.text = ResultPanel.look().victory_title if won else ResultPanel.look().defeat_title
	_stats_label.text = "Waves cleared: %d / %d\nEnemies defeated: %d" % [run.waves_cleared, run.encounter.wave_count(), run.enemies_defeated]
	if not won:
		_sfx(&"defeat")  # the win's jingle already played in _victory_moment
	_hub.set_ducked(true)
	hide_hud()
	_hide_banner(true)  # the last move's name plate
	_entry.banner.finish()  # the wave sign never lies over the result's word
	if not won:
		_show_lost_world()
	_end_screen.open(_hud, config.victory_color if won else config.defeat_color, not _fast, _tally,
			ResultPanel.Choice.WON if won else ResultPanel.Choice.LOST, _result_heroes())
	battle_finished.emit(BattleSim.Outcome.VICTORY if won else BattleSim.Outcome.DEFEAT)


func _open_pause() -> void:
	if not _pause_menu.visible:
		_before_pause = get_viewport().gui_get_focus_owner()
		AudioHub.get_hub(get_tree()).set_paused(true)
		_pause_menu.step_back(hide_hud, _hud_was_visible.is_empty(), sim.party if sim != null else [],
				WaveBanner.title(_entry.look, run) if run_state == null else "")
		_pause_menu.decided = &"" if run_state != null or sim == null or not sim.is_over() \
				else &"lost" if sim.outcome == BattleSim.Outcome.DEFEAT else &"won" if _is_last_fight() else &"wave"
	_pause_menu.visible = true
	get_tree().paused = true


func _close_pause() -> void:
	_pause_menu.visible = false
	get_tree().paused = false
	AudioHub.get_hub(get_tree()).set_paused(false)
	_pause_menu.step_forward(show_hud)
	# keys and gamepad go back to where they were: a reward card, the prompt's buttons
	if is_instance_valid(_before_pause) and _before_pause.is_inside_tree() and _before_pause.is_visible_in_tree():
		_before_pause.grab_focus()
	elif _replace_prompt != null:
		(_replace_prompt.find_children("*", "Button", true, false)[0] as Button).grab_focus()


## Pause menu, Give up: ends the run now and shows the end screen with the result so far. A fight the sim
## has already decided keeps its result: giving up during the ending never turns a win into a loss.
func _give_up() -> void:
	_close_pause()
	if run_state == null and sim != null and sim.is_over():
		if sim.outcome == BattleSim.Outcome.DEFEAT or _is_last_fight():
			return  # the ending plays on, shows that result and counts it once
		run.record_wave_result()  # a won wave counts; then give up as usual
	_stop_move()
	_set_fast(false)
	_autoplaying = false
	_choosing = false
	_stop_aiming()
	_hide_replacement_prompt()
	_reward_screen.visible = false
	_hide_banner(true)
	_show_buttons_for(null)
	hud.clear_turn()
	if run_state != null:
		_on_menu_pressed()  # leaving a run's fight: the menu, and Continue brings the run back as saved at the hub
		return
	run.abandon()
	if run.encounter != null:
		_show_fixed_fight_end(false)
		return
	_show_defeat(ResultPanel.look().gave_up_title)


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
	hide_hud()
	_hide_banner(true)  # the last move's name plate
	_show_lost_world()
	_end_screen.open(_hud, config.defeat_color, not _fast, _tally, ResultPanel.Choice.ENDLESS, _result_heroes())
	battle_finished.emit(BattleSim.Outcome.DEFEAT)


## Books and saves a run fight the moment the sim has decided it, before the ending is shown.
func _settle_if_decided() -> void:
	if run_state == null or sim == null or not sim.is_over() or not run_state.is_open():
		return
	_run_gold = run_state.finish_battle(sim, false)
	RunSession.save()


## End of a fight in a node-map run: pay the gold, then the one button goes to the map
## (or the run-over screen after a defeat or the boss).
func _show_run_end(outcome: BattleSim.Outcome) -> void:
	_settle_if_decided()  # already booked when a move decided it
	var won := outcome == BattleSim.Outcome.VICTORY
	_result_label.text = ResultPanel.look().victory_title if won else ResultPanel.look().defeat_title
	_stats_label.text = "Gold won: %d\nGold: %d" % [_run_gold, run_state.gold] if won else "Your squad fell."
	if won:
		for line in RunScreen.drop_lines(run_state):
			_stats_label.text += "\n" + line
	if not won:
		_sfx(&"defeat")
	hide_hud()
	_hide_banner(true)  # the last move's name plate
	if not won:
		_show_lost_world()
	_end_screen.open(_hud, config.victory_color if won else config.defeat_color, not _fast, _tally, ResultPanel.Choice.RUN,
			_result_heroes(), not won)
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
	var text := "Rehearsal"
	if _rehearse_id == &"" and run_state != null:
		text = "%s\nStop %d / %d" % [run_state.current().kind_label(), run_state.nodes_cleared + (1 if run_state.is_open() else 0), run_state.map.layers.size()]
	elif _rehearse_id == &"":
		text = WaveBanner.corner_words(_entry.look, run)
	_entry.write_corner(_wave_label, text)


## The card overlay after a cleared wave. Clicking a card applies it and starts the next wave.
func _show_rewards() -> void:
	_choosing = false
	_show_buttons_for(null)
	hud.clear_turn()
	_clear_children(_reward_screen)
	var choice := BattleChoice.new("Wave cleared: pick a reward")
	var cards := run.make_rewards()
	for card in cards:
		choice.add_reward(_hud, card, _pick_card.bind(card))
	_cards_box = choice.cards
	_reward_screen.add_child(choice)
	_reward_screen.visible = true
	choice.start()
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
	if card.kind == RewardCard.Kind.REVIVE:
		_voices.offer(&"revived", card.hero)


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	_toast.modulate.a = 0.0
	var tween := _toast.create_tween()
	tween.tween_property(_toast, "modulate:a", 1.0, _hud.banner_in_time)
	tween.tween_interval(config.toast_duration)
	tween.tween_property(_toast, "modulate:a", 0.0, _hud.banner_out_time)
	tween.tween_callback(_toast.hide)


## The one notice style: a dark plate with a gold edge that slides down from above and fades in. A move's
## name is underlined in `underline`, its side's colour.
func _show_banner(text: String, wave := false, underline := Color(0, 0, 0, 0)) -> void:
	_move_banner_up = false
	_banner.self_modulate.a = 1.0
	_banner.text = text
	_banner.add_theme_font_size_override("font_size", _hud.banner_font_size if wave else _hud.action_banner_font_size)
	MoveBanner.dress(_banner, _hud, _banner_plate, underline)
	var center := _banner.get_parent() as Control
	var top := MoveBanner.place(center, _banner, _hud, _boss_hud != null)
	if _banner_tween != null:
		_banner_tween.kill()
	_banner.visible = true
	_banner.modulate.a = 0.0
	center.position.y = top - _hud.banner_slide
	_banner_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, _hud.banner_in_time)
	_banner_tween.tween_property(center, "position:y", top, _hud.banner_in_time)


## The move's name plate fades once its move is over; a wave banner or a notice is left alone.
func _end_move_banner() -> void:
	if _move_banner_up:
		_move_banner_up = false
		_hide_banner()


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
	if _director != null:
		_director.fast = on


func _on_change_squad_pressed() -> void:
	RunSetup.picked_squad = true  # the same battle, golden or endless, with the new squad
	get_tree().paused = false
	UiNav.go(get_tree(), TEAM_SELECT_SCENE)


func _on_menu_pressed() -> void:
	get_tree().paused = false
	UiNav.go(get_tree(), MENU_SCENE)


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


## The defeat that ends the wave: the last enemy to fall in a batch that won. Null otherwise.
func _wave_ending_defeat(events: Array[BattleEvent]) -> BattleEvent:
	if sim.outcome != BattleSim.Outcome.VICTORY:
		return null
	for i in range(events.size() - 1, -1, -1):
		if events[i].type == BattleEvent.Type.UNIT_DEFEATED and not events[i].target.is_party():
			return events[i]
	return null


## A fighter falls: the wave's last enemy gets the kill move, any other fall a small field-of-view jolt.
func _frame_defeat(ev: BattleEvent) -> void:
	var rig := config.camera_rig
	if ev == _wave_ender:
		_director.play_named(rig.kill_move, ev.source, ev.target)
	else:
		_director.fov_kick(rig.kill_fov_kick, rig.kill_fov_time)


## No wave follows a win here: a node-map battle, or the last wave of a fixed fight.
func _is_last_fight() -> bool:
	return run_state != null or (run.encounter != null and run.is_final_wave())


## The heroes the result screen lists: the whole squad, back row included.
func _result_heroes() -> Array[Combatant]:
	var heroes: Array[Combatant] = sim.party.duplicate()
	heroes.append_array(sim.back_row)
	return heroes


## The loss: before the panel the colours drain, the music goes down, the camera steps back and the display fades.
## Giving up from the pause menu has no such moment: _show_lost_world sets the same picture at once.
func _defeat_moment() -> void:
	_show_buttons_for(null)
	hud.clear_turn()
	_hide_banner(true)
	if _fast:
		return
	var style := UiStyle.get_style()
	_lost_quiet = true
	_hub.silence_music(style.defeat_time)
	_victory_tween = create_tween().set_parallel()
	_victory_tween.tween_method(lighting.set_grey, 0.0, style.defeat_grey, style.defeat_time)
	_victory_tween.tween_property(_director, "stand_back", style.defeat_back, style.defeat_time) \
			.set_trans(Tween.TRANS_SINE)
	_victory_tween.tween_method(_fade_display, 1.0, 0.0, style.defeat_hud_fade)
	await _wait(style.defeat_time)


## The grey, quiet picture behind a lost battle's panel. Restart undoes it (_end_victory).
func _show_lost_world() -> void:
	var style := UiStyle.get_style()
	if _victory_tween != null:
		_victory_tween.kill()
	lighting.set_grey(style.defeat_grey)
	_director.stand_back = style.defeat_back
	_lost_quiet = true
	_hub.silence_music(0.0 if _fast else style.defeat_time)
	_fade_display(1.0)  # hidden by now, so it is whole again when it comes back


func _fade_display(alpha: float) -> void:
	for node: CanvasItem in [hud, _wave_label, _support_column, _support_buff_label, _status_layer, _boss_hud]:
		if node != null and is_instance_valid(node):
			node.modulate.a = alpha


## The win: the battle music fades out, the jingle plays, the combat HUD goes, every front-row hero comes
## on screen and celebrates and the camera swings round to face them, framed to leave room on the right for
## the result panel, which follows rig.victory_panel_delay later.
func _victory_moment() -> void:
	_hub.stop_music()
	_sfx(&"victory")
	_show_buttons_for(null)
	hud.clear_turn()
	hide_hud()
	_hide_banner(true)  # the last move's name plate
	if _fast:
		_camera.h_offset = _hud.result_camera_shift
	else:
		_victory_tween = create_tween()
		_victory_tween.tween_property(_camera, "h_offset", _hud.result_camera_shift, config.camera_rig.victory_panel_delay)
	_stage_set_actor(null)
	_line_up_for_victory()
	for unit in sim.party:
		if unit.is_alive() and views.has(unit.key):
			views[unit.key].play_moment(&"victory")
			if unit.skin != null and not _fast:
				views[unit.key].play_moment_fx(unit.skin.victory_fx)
	var hitter := _cur_source if _cur_source != null and _cur_source.is_alive() and sim.party.has(_cur_source) else null
	_director.play_named(config.camera_rig.victory_move, hitter)
	if not _fast:
		await _wait(config.camera_rig.victory_panel_delay)


## The win picture: the living heroes close together, side by side in their slot order, facing the enemies'
## side (where the victory camera stands); the fallen are not in it. Looks only.
func _line_up_for_victory() -> void:
	var rig := config.camera_rig
	var living: Array[Combatant] = []
	for unit in sim.party:
		if not views.has(unit.key):
			continue
		if unit.is_alive():
			living.append(unit)
		else:
			views[unit.key].visible = false
	if rig.victory_spacing <= 0.0:
		return
	var ahead := config.enemy_center - config.party_center
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	var right := ahead.cross(Vector3.UP)
	if right.dot(config.party_slot_spacing) < 0.0:
		right = -right
	for i in living.size():
		var off := i - (living.size() - 1) / 2.0  # tune-ok
		var at := config.party_center + right * off * rig.victory_spacing - ahead * absf(off) * rig.victory_step_back
		views[living[i].key].place(at, at + ahead)
		views[living[i].key].set_ring(Color.TRANSPARENT)


## A changed hero's own music (CharacterData.changed_theme): it starts with the change, goes quiet while the hero is
## down or in the back row and carries on from there. The hub ends it with the battle.
func _theme_on_field(unit: Combatant, on_field: bool) -> void:
	var hero := unit.data as CharacterData
	if hero == null or not unit.transformed or hero.changed_theme.is_empty():
		return
	_hub.start_hero_theme(hero.changed_theme)  # does nothing when it is already there
	_hub.set_hero_theme_audible(on_field, hero.changed_theme)


## The start of an action: shows its targets and aims the camera (a hero's move keeps the target
## pick framing, an enemy's the enemy turn one; the move's own camera cues take over from there).
## Ultimates keep their own cinematic.
func _stage_action(ev: BattleEvent) -> void:
	var changed := _stage_actor != ev.source
	if changed:
		_stage_set_actor(ev.source)
	for target in ev.targets:
		_stage_reveal(target)
	if not config.only_actor_visible or ev.move == null:
		return
	if ev.move.kind == MoveData.Kind.ULTIMATE:
		if changed:
			_director.show_actor(ev.source, _director.idle_shot_name(), false)  # another hero's ultimate: cut to behind that hero
		return
	var focus_unit: Combatant = null
	for target in ev.targets:
		if target != ev.source and views.has(target.key):
			focus_unit = target
			break
	_director.show_actor(ev.source, &"target_pick" if ev.source.is_party() else &"enemy_turn", true, ev, focus_unit)


## Shows or hides every hero's model (and its name tag) from the current actor and reveals.
func _stage_refresh() -> void:
	if config == null:
		return
	var hero_turn := not config.team_visible_outside_hero_turns or (_stage_actor != null and _stage_actor.is_party())
	for key: String in views:
		var unit: Combatant = _units_by_key[key]
		if not unit.is_party():
			continue
		var view: CombatantView = views[key]
		var picking := _choosing and _selected_skill != null and not _selected_skill.targets_opponents() and _valid_now.has(unit)
		var on := unit == _ult_focus or BattleCamera.party_visible(config.only_actor_visible, unit.in_back_row, unit == _stage_actor, _revealed.has(key) or picking, hero_turn)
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

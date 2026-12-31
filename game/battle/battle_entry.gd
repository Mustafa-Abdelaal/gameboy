class_name BattleEntry
extends Node
## Stages the start of every wave for the battle scene: the glass that breaks into the arena, the wave
## banner, the boss warning, and when the camera, the fighters and the HUD come in between them.
## battle.gd owns the tween these are written on (`_opening`), so killing that one tween stops the plan;
## `finish` then clears the screen. Numbers: content/presentation/transitions.tres.

const CARD_LAYER := 100  # over the HUD and the ultimate's layers, under the glass  # tune-ok

var look: TransitionsConfig
var glass := GlassShatter.new()
var banner := WaveBanner.new()
var warning := BossWarning.new()
var _battle: Node3D
var _arrival := Callable()  # the camera move (with the boss) that has not begun yet


func setup(battle: Node3D) -> void:
	_battle = battle
	add_child(glass)
	var cards := CanvasLayer.new()
	cards.layer = CARD_LAYER
	add_child(cards)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = HudKit.theme_for(Content.registry.presentation().hud)
	cards.add_child(root)
	root.add_child(warning)
	root.add_child(banner)
	refresh()


## Reads the numbers again (a hot reload of content/ brings new ones).
func refresh() -> void:
	look = Content.registry.find(&"TransitionsConfig", &"transitions") as TransitionsConfig


## The corner text of the running fight.
func write_corner(label: Label, text: String) -> void:
	label.text = text
	var plate: StyleBox = StyleBoxEmpty.new()
	if text != "":
		plate = HudKit.panel_style(Content.registry.presentation().hud, look.corner_panel_color, look.corner_border_color, look.corner_margin)
	label.add_theme_stylebox_override("normal", plate)
	label.add_theme_font_size_override("font_size", look.corner_font_size)
	label.custom_minimum_size = look.corner_size if text != "" else Vector2.ZERO
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.offset_left = label.offset_right  # as wide as its text, growing to the left
	label.offset_bottom = label.offset_top


## Only the banner, over whatever is going on.
func announce() -> void:
	var text: String = WaveBanner.title(look, _battle.run) if _battle.run_state == null else ""
	if text != "" and not _battle._end_screen.visible:  # never over the result's word
		var boss: Combatant = _battle._boss
		var count: int = _battle.sim.enemies.size() + _battle.run.enemies_queued()
		banner.present(look, text, boss.display_name if boss != null else look.enemies_words(count), boss != null)


## Writes the start of the wave on `plan` (a parallel tween). The plan ends when the HUD is in place.
func start(plan: Tween) -> void:
	var config: BattlePresentationConfig = _battle.config
	var lead := glass.shatter()
	var hud_at := lead + look.wave_hud_delay
	if _battle._boss != null:
		hud_at = _plan_boss(plan, lead)
	elif _battle.wants_opening():
		_plan_opening(plan, lead)
		hud_at = lead + config.opening_hud_delay
	else:
		_plan_wave(plan, lead)
	plan.tween_callback(_battle._reveal_hud).set_delay(hud_at)
	plan.tween_interval(maxf(hud_at + config.opening_hud_slide_time, lead + (look.fall_seconds if lead > 0.0 else 0.0)))


## Enemies arrive, the camera sweeps in over the heroes' entrances.
func _plan_opening(plan: Tween, lead: float) -> void:
	var config: BattlePresentationConfig = _battle.config
	_arrive_with(plan, lead, _battle._director.play_named.bind(config.camera_rig.opening_move, null))
	var heroes := 0
	for unit: Combatant in _battle.sim.enemies + _battle.sim.party:
		var delay := config.opening_enemy_delay
		if unit.is_party():
			delay = config.opening_hero_delay + config.opening_hero_stagger * heroes
			heroes += 1
			plan.tween_callback(_hero_enters.bind(unit)).set_delay(lead + delay)
		else:
			plan.tween_callback(_battle._enter.bind(unit)).set_delay(lead + delay)
	plan.tween_callback(announce).set_delay(lead + look.opening_banner_delay)


## A hero's entrance starts at once, on the camera's cut to the heroes. A run-in begins behind the hero's place,
## and the clip switch fade would show him sliding there from where he stood.
func _hero_enters(unit: Combatant) -> void:
	_battle._enter(unit)
	_battle.views[unit.key].cut_to_clip()


## A later wave, or a battle on the run map: the enemies appear under the wave's camera move.
func _plan_wave(plan: Tween, lead: float) -> void:
	_arrive_with(plan, lead, _battle._wave_arrives)
	plan.tween_callback(announce).set_delay(lead + look.wave_banner_delay)


## The arena stands empty for the banner and the warning, then the boss comes in. Returns when the HUD does.
func _plan_boss(plan: Tween, lead: float) -> float:
	for unit: Combatant in _battle.sim.enemies:
		_battle.views[unit.key].visible = false
	var warn_at := lead
	if _battle.run_state == null and WaveBanner.title(look, _battle.run) != "":
		plan.tween_callback(announce).set_delay(lead + look.wave_banner_delay)
		warn_at += look.wave_banner_delay + look.banner_seconds()
	elif lead > 0.0:
		warn_at += look.fall_seconds  # the glass is off the screen first
	plan.tween_callback(warning.present.bind(look, _battle._boss.display_name)).set_delay(warn_at)
	var boss_at := warn_at + look.warning_seconds() - look.warning_out_seconds
	_arrive_with(plan, boss_at, _battle._boss_arrives)
	return boss_at + _battle.config.boss_bar_slide_delay


func _arrive_with(plan: Tween, delay: float, arrival: Callable) -> void:
	_arrival = arrival
	plan.tween_callback(_arrive).set_delay(delay)


func _arrive() -> void:
	var arrival := _arrival
	_arrival = Callable()
	if arrival.is_valid():
		arrival.call()


## The player skips: what had to happen (the boss and its music, the camera move) still happens, now.
func skip() -> void:
	_arrive()
	finish()


## Clears the glass, the banner and the card off the screen at once.
func finish() -> void:
	_arrival = Callable()
	glass.finish()
	banner.finish()
	warning.finish()

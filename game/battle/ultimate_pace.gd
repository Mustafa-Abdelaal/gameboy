class_name UltimatePace
extends CanvasLayer
## The pace of a hero's ultimate: in full the first time in a battle and about `short_seconds` after
## that, the hit targets in slow motion, and a skip button that runs the rest very fast. Skipping drops
## nothing: every cue, hit and number still plays and the move ends the usual way, which restores the
## camera, HUD, lights and music. Numbers: UltimateTakeover. Presentation only.

const LAYER := 8  # over the name banner (7)  # tune-ok

var _clock: BattleClock
var _button: Button
var _data: UltimateTakeover
var _source := ""  # key of the hero whose ultimate is playing, "" = none
var _skipped := false
var _hurried := false  # a short repeat: its sounds still play at normal speed
var _timeline: MoveTimeline
var _seen := {}  # hero keys whose ultimate played in this battle
var _slowed: Array[CombatantView] = []


## How many times as fast a repeat plays so a move of `full_seconds` lasts `short_seconds` (never slower).
static func short_rate(full_seconds: float, short_seconds: float) -> float:
	return maxf(full_seconds / short_seconds, 1.0) if short_seconds > 0.0 else 1.0


## True for an event of a hero's ultimate that waits until the ultimate is over: what its blows caused.
static func plays_after(ev: BattleEvent) -> bool:
	match ev.type:
		BattleEvent.Type.UNIT_DEFEATED, BattleEvent.Type.LAYERS_BROKEN, BattleEvent.Type.BOSS_BREAK, BattleEvent.Type.SUPPORT_CHARGED, \
		BattleEvent.Type.FOLLOW_UP_POINTS:
			return true
		BattleEvent.Type.STATUS_APPLIED, BattleEvent.Type.STATUS_EXPIRED:
			# A buff on the party is the ultimate's own; an enemy's shield used up by a blow breaks after it.
			return ev.target != null and not ev.target.is_party()
	return false


## True for an event that is no part of the ultimate any more: it has to be over before this one plays.
## Not STATUS_EXPIRED: a blow that uses up a shield sends one in the middle of the ultimate.
static func closes(ev: BattleEvent) -> bool:
	return ev.type in [
		BattleEvent.Type.ACTION_USED, BattleEvent.Type.SUPPORT_FIRED, BattleEvent.Type.TURN_STARTED,
		BattleEvent.Type.TURN_SKIPPED, BattleEvent.Type.FOLLOW_UP_TURN, BattleEvent.Type.SWAPPED,
		BattleEvent.Type.BOSS_PHASE_STARTED, BattleEvent.Type.BOSS_TELEGRAPH, BattleEvent.Type.ENEMY_ENTERED,
		BattleEvent.Type.STATUS_TICKED, BattleEvent.Type.LAYERS_REFILLED,
		BattleEvent.Type.DOT_TICK, BattleEvent.Type.BATTLE_ENDED, BattleEvent.Type.FOLLOW_UP_ATTACK,
	]


func setup(clock: BattleClock) -> void:
	_clock = clock
	layer = LAYER
	_button = Button.new()
	_button.name = "SkipButton"
	_button.text = "Skip  >>"
	_button.focus_mode = Control.FOCUS_NONE
	_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_button.custom_minimum_size = Vector2(220, 72)  # tune-ok
	_button.position = -_button.custom_minimum_size - Vector2(48, 48)  # tune-ok
	_button.add_theme_font_size_override("font_size", 32)  # tune-ok
	_button.pressed.connect(skip)
	_button.visible = false
	add_child(_button)


func is_on() -> bool:
	return not _source.is_empty()


func is_skipped() -> bool:
	return is_on() and _skipped


## A new battle: every hero's next ultimate plays in full again.
func forget() -> void:
	_seen.clear()


## The ultimate of the hero `key` starts, played from `timeline` (null = none).
func begin(key: String, timeline: MoveTimeline, data: UltimateTakeover) -> void:
	end()
	if data == null:
		return
	_data = data
	_source = key
	_skipped = false
	_timeline = timeline
	_hurried = false
	if _seen.has(key) and timeline != null:
		_hurried = true
		_clock.set_cinematic(short_rate(float(timeline.total_frames()) / float(maxi(timeline.fps, 1)), data.short_seconds))
	_seen[key] = true
	_button.disabled = false
	_button.visible = true


## A blow of the ultimate lands on `target`.
func hit(source_key: String, target: CombatantView) -> void:
	if source_key != _source or _skipped or target == null or target.is_stopped() or _slowed.has(target):
		return
	target.set_time_factor(_data.target_slow_factor)
	_slowed.append(target)


func skip() -> void:
	if not is_on() or _skipped:
		return
	_skipped = true
	_button.disabled = true
	_release()
	_clock.set_cinematic(_data.skip_rate)


## The ultimate is over or broken off: normal speed everywhere, no button.
func end() -> void:
	if not is_on():
		return
	_source = ""
	_release()
	if _hurried or _skipped:
		_cut_long_sounds()
	_clock.set_cinematic(1.0)
	_button.visible = false


## The move ran faster than its sounds: the long ones its own timeline started must not ring into later turns.
func _cut_long_sounds() -> void:
	var hub := AudioHub.existing()
	if hub == null or _timeline == null:
		return
	for cue in _timeline.cues:
		if cue.kind == &"sfx" and cue.name != &"":
			hub.fade_out_long(cue.name)


func _release() -> void:
	for view in _slowed:
		if is_instance_valid(view):
			view.set_time_factor(1.0)
	_slowed.clear()

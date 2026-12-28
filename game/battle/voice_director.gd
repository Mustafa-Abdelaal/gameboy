class_name VoiceDirector
extends Node
## Heroes speak at battle moments (turn start, weakness break, battle won...). The battle scene offers
## a moment as it shows the event; the director rolls the chance, keeps the winner and starts it on the
## AudioHub's one voice player when that is silent. A move's own line and a hurt line are never cut: moment
## lines carry a lower `priority` in content/audio/, so those replace them. Rules: VoiceRules (content/).

var rules: VoiceRules
var rng := RandomNumberGenerator.new()
## Seconds of real time (voice lines don't slow down with the game).
var now := func() -> float: return Time.get_ticks_msec() / 1000.0  # tune-ok
## The sound key of the voice line sounding right now, &"" when silent.
var speaking := func() -> StringName: return &""
## Starts the line with this sound key.
var play := func(_key: StringName) -> void: pass

var _waiting: Dictionary = {}  # the one line that wants to speak: rule, unit, key, until
var _spoke := {}  # moment -> when it last started
var _mine := &""  # sound key of the moment line started last
var _mine_rank := 0
var _quiet_since := -1000.0  # tune-ok
var _heard := false  # my line was sounding at the last look


func setup(hub: AudioHub) -> void:
	rng.randomize()
	speaking = func() -> StringName: return hub.voice_key() if not hub.voice_path().is_empty() else &""
	play = func(key: StringName) -> void: hub.play_sfx(key)


## Forgets what waits and every cooldown (a new wave, a restart).
func reset() -> void:
	_waiting = {}
	_spoke.clear()


## One hero's moment. False when nothing will be said: no rule, no line for this hero, on cooldown, the
## chance failed, or a moment of higher rank is already waiting.
func offer(moment: StringName, unit: Combatant) -> bool:
	var units: Array[Combatant] = [unit]
	return offer_one(moment, units)


## A moment one hero of several speaks: `preferred` if that hero has a line, else any who has one.
func offer_one(moment: StringName, units: Array[Combatant], preferred: Combatant = null) -> bool:
	var row := rules.rule(moment) if rules != null else null
	if row == null:
		return false
	var able: Array[Combatant] = []
	for unit in units:
		if unit != null and unit.is_alive() and not _line(unit, moment).is_empty():
			able.append(unit)
	if able.is_empty():
		return false
	var time: float = now.call()
	if time - float(_spoke.get(moment, -1000000.0)) < row.cooldown:  # tune-ok
		return false
	if not _waiting.is_empty() and (_waiting.rule as VoiceMomentRule).rank > row.rank:
		return false
	if rng.randf() >= row.chance:
		return false
	var who: Combatant = preferred if able.has(preferred) else able[rng.randi_range(0, able.size() - 1)]
	_waiting = {"rule": row, "unit": who, "key": _line(who, moment), "until": time + row.wait}
	return true


func _line(unit: Combatant, moment: StringName) -> StringName:
	if unit.skin == null:
		return &""
	var table := unit.skin.moment_voice_sounds
	var key: Variant = table.get(moment, table.get(String(moment)))
	return &"" if key == null else StringName(key)


func _process(_delta: float) -> void:
	step()


## Starts the waiting line if it may, or drops it when it is too late or no longer true.
func step() -> void:
	var time: float = now.call()
	var sounding: StringName = speaking.call()
	if _heard and sounding != _mine:
		_quiet_since = time
	_heard = sounding != &"" and sounding == _mine
	if _waiting.is_empty():
		return
	var row: VoiceMomentRule = _waiting.rule
	var unit: Combatant = _waiting.unit
	var stale := row.moment == &"ultimate_ready" and unit.energy < unit.max_energy  # used already
	if not unit.is_alive() or stale or time > float(_waiting.until):
		_waiting = {}
		return
	var cut := row.cuts and sounding == _mine and row.rank > _mine_rank
	if not cut and (sounding != &"" or time - _quiet_since < rules.gap):
		return
	var key: StringName = _waiting.key
	_waiting = {}
	_mine = key
	_mine_rank = row.rank
	_spoke[row.moment] = time
	_heard = true
	if AudioHub.log_plays:
		print("voice: moment %s by %s at %.2f s (%s)" % [row.moment, unit.key, time, key])
	play.call(key)

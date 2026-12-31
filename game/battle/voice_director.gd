class_name VoiceDirector
extends Node
## Heroes speak at battle moments (turn start, weakness break, battle won...). The battle scene offers
## a moment as it shows the event; the director rolls the chance, keeps the winner and starts it on the
## AudioHub's one voice player when that is silent. A move's own line and a hurt line are never cut: moment
## lines carry a lower `priority` in content/audio/, so those replace them. Rules: VoiceRules (content/).
## An exchange is a line and a hero's answer to it: the answer waits for that line to end, and the player
## can skip the whole thing.

var rules: VoiceRules
var rng := RandomNumberGenerator.new()
## Seconds of real time (voice lines don't slow down with the game).
var now := func() -> float: return Time.get_ticks_msec() / 1000.0  # tune-ok
## The sound key of the voice line sounding right now, &"" when silent.
var speaking := func() -> StringName: return &""
## Starts the line with this sound key.
var play := func(_key: StringName) -> void: pass
## Cuts the voice line that is sounding.
var stop := func() -> void: pass
## The character ids of everyone in the team, back row and support included (SkinData.team_voice_sounds).
var team := func() -> Array[StringName]: return []

var _waiting: Dictionary = {}  # the one line that wants to speak: rule, unit, key, until
var _spoke := {}  # moment -> when it last started
var _mine := &""  # sound key of the moment line started last
var _mine_rank := 0
var _quiet_since := -1000.0  # tune-ok
var _heard := false  # my line was sounding at the last look
var _reply := {}  # the answer to come: rule, unit, key, after (the line it answers), until, heard, quiet
var _answer := &""  # sound key of the answer that is sounding
var _used := {}  # sound keys already said in this battle's exchanges


func setup(hub: AudioHub) -> void:
	rng.randomize()
	speaking = func() -> StringName: return hub.voice_key() if not hub.voice_path().is_empty() else &""
	play = func(key: StringName) -> void: hub.play_sfx(key)
	stop = func() -> void: hub._voice.stop()  # the subtitle and the mouth follow the voice player


## Forgets what waits and every cooldown (a new wave, a restart).
func reset() -> void:
	_waiting = {}
	_reply = {}
	_answer = &""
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
	if not _reply.is_empty() and (_reply.rule as VoiceMomentRule).rank > row.rank:
		return false  # an exchange is not talked into
	if rng.randf() >= row.chance:
		return false
	_reply = {}  # a moment of higher rank ends the exchange
	var about := able.filter(func(u: Combatant) -> bool: return not _team_line(u, moment).is_empty())
	var pick: Array = able if about.is_empty() else about
	var who: Combatant = preferred if able.has(preferred) else pick[rng.randi_range(0, pick.size() - 1)]
	_waiting = {"rule": row, "unit": who, "key": _line(who, moment), "until": time + row.wait}
	return true


## The battle's opening: one hero's moment, and another hero's answer to it.
func offer_exchange(moment: StringName, units: Array[Combatant]) -> bool:
	_used.clear()
	if not offer_one(moment, units):
		return false
	_used[_waiting.key] = true
	answer(moment, _waiting.key, units, _waiting.unit)
	return true


## `lead_key` has just been asked to speak (the line of `leading`): a hero other than `speaker` answers
## it after it ends. Lines not yet said in this battle come first. False when nobody will answer.
func answer(leading: StringName, lead_key: StringName, units: Array[Combatant], speaker: Combatant = null) -> bool:
	var row := rules.answer_to(leading) if rules != null else null
	if row == null or lead_key.is_empty():
		return false
	var able: Array[Combatant] = []
	var fresh: Array[Combatant] = []
	var among_heroes := leading == &"battle_start"  # a line about a teammate is no answer to an enemy
	for unit in units:
		if unit == null or unit == speaker or not unit.is_alive():
			continue
		var line := _line(unit, row.line_moment, among_heroes)
		if line.is_empty() or line == lead_key:
			continue
		able.append(unit)
		if not _used.has(line):
			fresh.append(unit)
	if able.is_empty() or rng.randf() >= row.chance:
		return false
	if not fresh.is_empty():
		able = fresh
	var who := able[rng.randi_range(0, able.size() - 1)]
	var key := _line(who, row.line_moment, among_heroes)
	_used[key] = true
	if not _waiting.is_empty() and (_waiting.rule as VoiceMomentRule).rank < row.rank:
		_waiting = {}
	_reply = {"rule": row, "unit": who, "key": key, "after": lead_key, "until": float(now.call()) + row.wait,
		"heard": false, "quiet": -1.0}  # tune-ok
	return true


## The player skips the talk: the exchange's line that is sounding stops and nothing more of it is said.
## Any other line (a move's, an ultimate's) is left alone. False when no exchange was going.
func skip_exchange() -> bool:
	var sounding: StringName = speaking.call()
	var answering := not _answer.is_empty() and sounding == _answer
	if _reply.is_empty() and not answering:
		return false
	if not _reply.is_empty():
		if not _waiting.is_empty() and _waiting.key == _reply.after:
			_waiting = {}
		answering = answering or sounding == _reply.after
		_reply = {}
	if answering:
		stop.call()
	_answer = &""
	return true


func _line(unit: Combatant, moment: StringName, with_team := true) -> StringName:
	if with_team:
		var about := _team_line(unit, moment)
		if not about.is_empty():
			return about
	if unit.skin == null:
		return &""
	var table := unit.skin.moment_voice_sounds
	var key: Variant = table.get(moment, table.get(String(moment)))
	return &"" if key == null else StringName(key)


## The hero's line about a teammate at this moment, &"" unless that teammate is in the team.
func _team_line(unit: Combatant, moment: StringName) -> StringName:
	if unit.skin == null:
		return &""
	var table := unit.skin.team_voice_sounds
	var lines: Dictionary = table.get(moment, table.get(String(moment), {}))
	if lines.is_empty():
		return &""
	var here: Array[StringName] = team.call()
	for id: Variant in lines:
		if here.has(StringName(id)):
			return StringName(lines[id])
	return &""


func _process(_delta: float) -> void:
	step()


## Starts the waiting line if it may, or drops it when it is too late or no longer true.
func step() -> void:
	var time: float = now.call()
	var sounding: StringName = speaking.call()
	if _heard and sounding != _mine:
		_quiet_since = time
	_heard = sounding != &"" and sounding == _mine
	if sounding != _answer:
		_answer = &""
	if not _reply.is_empty() and sounding == _reply.after:
		_reply.heard = true
	if _waiting.is_empty():
		_step_reply(time, sounding)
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
	_say(row, unit, key, time)


## Starts the answer once the line it answers has ended and its pause has passed.
func _step_reply(time: float, sounding: StringName) -> void:
	if _reply.is_empty():
		return
	var row: VoiceMomentRule = _reply.rule
	var unit: Combatant = _reply.unit
	if not unit.is_alive() or time > float(_reply.until):
		_reply = {}
		return
	if not _reply.heard or sounding != &"":
		_reply.quiet = -1.0  # tune-ok
		return
	if float(_reply.quiet) < 0.0:
		_reply.quiet = time
	if time - float(_reply.quiet) < row.pause:
		return
	var key: StringName = _reply.key
	_reply = {}
	_answer = key
	_mine = key
	_mine_rank = row.rank
	_heard = true
	_say(row, unit, key, time)


func _say(row: VoiceMomentRule, unit: Combatant, key: StringName, time: float) -> void:
	if AudioHub.log_plays:
		print("voice: moment %s by %s at %.2f s (%s)" % [row.moment, unit.key, time, key])
	play.call(key)

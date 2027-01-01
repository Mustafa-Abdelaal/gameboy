class_name CuePlayer
extends Node
## Plays a move from its MoveTimeline (spec 07 job 3). The battle hands it the ACTION_USED event
## (`begin`) and then each DAMAGE_DEALT event of that move (`hit`); every cue of the timeline then
## fires at its moment, on game time, so slow motion stretches it and a pause stops it.
##
## When a cue fires: the contact of hit i is the second its blow lands. With hit marks that is the
## mark in the attacker's clip, and "contact reached" means the clip's position got there (a
## hit-stop holds the clip, so later contacts come later with it). Without marks it is
## contact_frame / fps from the start of the move, plus the fallback gap for later hits.
## A cue at a frame <= 0 fires when the clip is that far from the contact (so a dash can start
## before the blow). A cue at a positive frame starts counting game time from the moment contact
## was seen, so a hit-stop at frame 0 delays nothing else.
## Scopes: MOVE cues fire once, from the first hit; EACH_HIT cues at every hit; FIRST_HIT cues only at the first hit.
## LAST_HIT: a kill can end a move early, so the battle tells which events come (`expect`). What the blow itself does
## (TimelineCue.BLOW_KINDS) then fires at the last hit that really lands on each target, what the one stage does
## (STAGE_KINDS) at the last hit that lands at all, and the rest (the way home, the camera...) at the planned final
## contact, so the attacker always finishes his move. The cue actions only call code the battle already has; the timing
## maths is in the static functions at the top (tests/unit/battle/test_cue_player.gd).
##
## A timeline with `hits_in_turn` (a party ultimate) plays one thing after another instead: first its
## opening (`opening`: the MOVE cues on the sheet's clock, the dash last), then each damage event from
## start to end (`_blow`) before the battle goes on to the next. There the contact is the moment the
## dash, or the blow before, is really over, so nothing has to be predicted. It waits on engine timers
## and tweens instead of looking once a frame, so a step never starts a frame late. With `hits_in_rounds`
## the blows of one round land together (on every target) and each round waits the sheet's gap.

## How long after the first contact an `impact` cue that never fired still holds the explosion back (seconds).
const DRAWING_LATE := 0.1  # tune-ok
## Shortest dash so a contact already close still shows some travel (seconds).
const MIN_TRAVEL := 0.05  # tune-ok
## A cue fires on the picture nearest to its frame: half a picture early at 60 a second is on time.
const LATE_BY := 1.0 / 120.0  # tune-ok
## The latest frame a thing in flight shows while its blow has not landed yet (a hair before 0).
const JUST_BEFORE := -0.01  # tune-ok

## The timeline of the move that is playing (the rehearsal strip draws it), or null.
var active: MoveTimeline
## Where the `fx_schedule` cue looks for its file (tests point it elsewhere).
var schedule_dir := FxSchedule.DIR
## Where the `prop` cue looks for its scene (tests point it elsewhere).
var prop_dir := PropCueConfig.SCENES
## Where the `set` cue looks for its scene (tests point it elsewhere).
var set_dir := StageSet.SCENES
## Shows the things of `prop` cues.
var prop_player: PropPlayer
## Stands the scenery of `set` cues around the enemies.
var set_player: StageSetPlayer
## Plays the effect scenes of an `fx_schedule` cue.
var schedule_player: FxSchedulePlayer
## Lights and dims the stage for `light` and `dim` cues.
var stage_player: StageCuePlayer
var arena_jolt: ArenaJolt
## Stopped time (the `world_stop` cue).
var world_stop: WorldStop
var _stop_ends_in := -1  # the battle generation in which a `world_stop` end cue waits for its frame, -1 = none
var _music_ask := 0  # raised by every music cue and by the end of a move: the newest one brings the music back
## More players, made while `schedule_player` is busy: several schedule cues start at the same moment
## (one player holds one schedule), and each plays beside the others.
var _extra_schedule_players: Array[FxSchedulePlayer] = []
## The effects of a move without a schedule of its own, in the attacker's colours (WeightRecipes), null = none.
var _recipe: WeightRecipe
var _recipe_pace := 1.0  # how fast its wind-up runs, to end on the first blow
## One player for each part of a recipe that is playing. Nothing waits for them: embers may fall into the next turn.
var _recipe_players: Array[FxSchedulePlayer] = []
## The two files a recipe is made from, held so that they are read from disk once and not in every fight's blow.
var _recipes: WeightRecipes
var _picks: FxPicks
## What those players already warned about (a missing effect or bone), shared, so each problem is told once a battle.
var _recipe_warned := {}
## Schedule cues this move has started: an area hit plays its LAST_HIT cues once per enemy.
var _started_schedules: Dictionary[TimelineCue, bool] = {}
## Speed cues and cues on the attacker's body this move has started, as [cue, hit index]: an area hit fires them
## once per enemy, but there is one world and one attacker.
var _started_once := {}
var _speed_left := 0.0  # game seconds a speed cue still holds
var _speed_punch := 0  # the number of that slow motion on the battle's clock
var _face_held_by: CombatantView  # whose face a face cue holds, null = nobody's
var _drawing_due := false  # an `impact` cue of this move has not fired yet
var _first_blow := -1.0  # hits_in_turn: game time the first blow landed, -1 = not yet

var _b  # the battle (Node3D); the player may use its members and its underscore helpers
var _tl: MoveTimeline
var _action: BattleEvent
var _clip: StringName
var _use_clip := false  # contact times come from the clip's marks (else from the frame numbers)
var _warped := false  # the clip runs on the sheet's time (MoveTimeline.fit_clip)
var _contacts := PackedFloat32Array()  # second of each hit's contact on the move clock
var _stamps := PackedFloat32Array()  # game time each contact was seen at, -1 = not yet
var _t := 0.0  # game seconds since this node started (frozen in pause, scaled in slow motion)
var _t0 := 0.0
var _gen := 0
var _expected: Array[BattleEvent] = []  # the events the battle is playing
var _last_on := {}  # Combatant -> the last hit index of this move that lands on it; empty = the events are not known
var _last_landing := 0  # the last hit index of this move that lands at all
var _on_body := []  # the cues at work on a target's body, as [its Combatant, cue, hit index]
var _started_move := false
var _round := -1  # hits_in_rounds: the hit index of the round in play, -1 = none yet
var _round_at := 0.0  # game time that round began
var _things := {}  # the name of each thing a prop cue showed in this move -> its id
var _warned := {}


func setup(battle) -> void:
	_b = battle
	world_stop = WorldStop.new()
	world_stop.name = "WorldStop"
	world_stop.setup(battle)
	world_stop.hurried = _hurried
	add_child(world_stop)
	schedule_player = _new_schedule_player()
	schedule_player.name = "FxSchedule"
	prop_player = PropPlayer.new()
	prop_player.name = "Props"
	prop_player.skipped = _ultimate_skipped
	prop_player.height_of = _height_of
	if _b.get("_director") != null:
		_b._director.thing_spot = thing_spot
	add_child(prop_player)
	stage_player = StageCuePlayer.new()
	stage_player.name = "StageCues"
	stage_player.skipped = _ultimate_skipped
	add_child(stage_player)
	arena_jolt = ArenaJolt.new()
	arena_jolt.name = "ArenaJolt"
	arena_jolt.skipped = _ultimate_skipped
	add_child(arena_jolt)
	set_player = StageSetPlayer.new()
	set_player.name = "StageSets"
	set_player.skipped = _ultimate_skipped
	add_child(set_player)
	if _b.get("_director") != null:
		_b._director.set_view = set_player.view


# --- Timing maths (static, tested) --------------------------------------------

static func seconds(frames: int, fps: int) -> float:
	return float(frames) / float(maxi(fps, 1))


## The second each of `hits` blows lands: from the clip's marks (see ClipMarks.hit_times), or
## without marks from the timeline's contact frame and its fallback gap between hits.
static func contact_times(timeline: MoveTimeline, hits: int, marks: PackedFloat32Array, clip_length: float, gap: float) -> PackedFloat32Array:
	hits = maxi(hits, 1)
	if not marks.is_empty():
		return ClipMarks.hit_times(marks, hits, clip_length, gap)
	var out := PackedFloat32Array()
	var first := seconds(timeline.contact_frame, timeline.fps)
	var step := seconds(timeline.fallback_hit_gap_frames, timeline.fps)
	for i in hits:
		out.append(first + step * float(i))
	return out


## The cues that start with hit `hit_index` of `hit_count`. `move_started` = an earlier hit already
## started the move's own (MOVE scope) cues.
static func cues_for_hit(timeline: MoveTimeline, hit_index: int, hit_count: int, move_started: bool) -> Array[TimelineCue]:
	var last := hit_index == hit_count - 1
	return cues_for_blow(timeline, hit_index, last, last, move_started)


## The same for a move that may end early. `last_on_target` = no later hit lands on this target, `last_of_move` = no
## later hit lands at all.
static func cues_for_blow(timeline: MoveTimeline, hit_index: int, last_on_target: bool, last_of_move: bool, move_started: bool) -> Array[TimelineCue]:
	return due_cues(timeline.cues, hit_index, last_on_target, last_of_move, move_started)


static func due_cues(cues: Array[TimelineCue], hit_index: int, last_on_target: bool, last_of_move: bool, move_started: bool) -> Array[TimelineCue]:
	var out: Array[TimelineCue] = []
	for cue in cues:
		if cue == null:
			continue
		match cue.scope:
			TimelineCue.Scope.MOVE:
				if not move_started:
					out.append(cue)
			TimelineCue.Scope.EACH_HIT:
				out.append(cue)
			TimelineCue.Scope.LAST_HIT:
				if last_on_target if cue.is_of_the_blow() else last_of_move:
					out.append(cue)
			TimelineCue.Scope.FIRST_HIT:
				if hit_index == 0:
					out.append(cue)
	return out


## The last hit index of the move `action` starts that lands on each target (Combatant -> int), read from the events
## that follow it. Empty when `action` is not among `events` or its move does no damage.
static func last_hits(events: Array[BattleEvent], action: BattleEvent) -> Dictionary:
	var out := {}
	var at := events.find(action)
	if at < 0:
		return out
	for ev in events.slice(at + 1):
		if ev.type == BattleEvent.Type.ACTION_USED:
			break
		if ev.type == BattleEvent.Type.DAMAGE_DEALT and ev.source == action.source and ev.move == action.move and ev.target != null:
			out[ev.target] = maxi(out.get(ev.target, 0), ev.hit_index)
	return out


## The hit whose contact times `cue` when it starts with hit `hit_index` of `hit_count`: the planned final one for a
## LAST_HIT cue that is about neither the blow nor the stage, else the hit itself.
static func timed_by(cue: TimelineCue, hit_index: int, hit_count: int) -> int:
	if cue.scope == TimelineCue.Scope.LAST_HIT and not cue.is_of_the_blow() and not TimelineCue.STAGE_KINDS.has(cue.kind):
		return hit_count - 1
	return hit_index


## Every cue firing of a whole move as {cue, hit, at} (seconds on the move clock), earliest first.
## Positive frames really count from the moment contact was seen, so with a hit-stop they come
## later than this plan says; the plan is for tests and tools.
static func schedule(timeline: MoveTimeline, contacts: PackedFloat32Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in contacts.size():
		for cue in cues_for_hit(timeline, i, contacts.size(), i > 0):
			var ref := 0 if cue.scope == TimelineCue.Scope.MOVE else i
			out.append({"cue": cue, "hit": i, "at": contacts[ref] + seconds(cue.frame, timeline.fps)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"] < b["at"])
	return out


## The time map that fits a clip into a `fit_clip` timeline: `marks` are the seconds into the clip
## of each blow, `times` the seconds into the move they must land at. The wind-up creeps (the readable
## hold), then the strike runs into the first blow, starting late in a long clip so it never has to go
## faster than `strike_max_rate`; a long wait between blows is jumped over. See CombatantView.warp_clip.
static func fit_keys(timeline: MoveTimeline, marks: PackedFloat32Array, times: PackedFloat32Array) -> PackedVector2Array:
	var first := times[0]
	var windup := minf(timeline.beat_seconds(&"wind-up", 0.0), first)
	var creep := windup * timeline.windup_rate
	var start := maxf(marks[0] - creep - (first - windup) * timeline.strike_max_rate, 0.0)
	var held := start + minf(creep, maxf(marks[0] - start, 0.0) * windup / first)
	var keys := PackedVector2Array([Vector2(0.0, start), Vector2(windup, held), Vector2(first, marks[0])])
	var follow := seconds(timeline.follow_through_frames, timeline.fps)
	for i in range(1, mini(marks.size(), times.size())):
		var gap := times[i] - times[i - 1]
		if marks[i] - marks[i - 1] > gap * timeline.strike_max_rate and follow < gap:
			keys.append(Vector2(times[i - 1] + follow, marks[i - 1] + follow))
			keys.append(Vector2(times[i - 1] + follow, marks[i] - (gap - follow) * timeline.strike_max_rate))
		keys.append(Vector2(times[i], marks[i]))
	return keys


# --- Starting and stopping a move ----------------------------------------------

## The timeline this ACTION_USED event plays with, or null (then the old attack path runs).
## Moves of units without a model never get one. An enemy's ultimate is only a burst unless its skin
## has its own timeline for it.
func timeline_for(ev: BattleEvent) -> MoveTimeline:
	if ev.move == null or ev.source == null or not _b.views.has(ev.source.key):
		return null
	if ev.move.kind == MoveData.Kind.ULTIMATE and not ev.source.is_party() \
			and (ev.source.skin == null or ev.source.skin.timeline_for(ev.move.id) == null):
		return null
	var repeat: bool = _b.has_method(&"is_repeat") and _b.is_repeat(ev.source, ev.move)
	return Content.registry.timeline_for(ev.source.skin, ev.move, not ev.source.is_party(), repeat)


## True while the move of this blow plays with a weight recipe; a hurried battle leaves the recipe out.
func plays_recipe(ev: BattleEvent) -> bool:
	return _recipe != null and _action != null and _action.source == ev.source and _action.move == ev.move and not _hurried()


## True when the move's own schedule has ready-made effects (`move.sh wire`) or a weight recipe plays: its hit effect is
## then in there, and the shared element spark would only lie on top of it.
func brings_own_hit(ev: BattleEvent) -> bool:
	if plays_recipe(ev):
		return true
	var timeline := timeline_for(ev)
	if timeline == null:
		return false
	for cue in timeline.cues:
		if cue == null or cue.kind != &"fx_schedule":
			continue
		var path := FxSchedule.path_for(cue.name, schedule_dir)
		var schedule := load(path) as FxSchedule if ResourceLoader.exists(path) else null
		if schedule != null and schedule.has_presets():
			return true
	return false


## The events the battle is about to play: they say which hit of each move is really the last.
func expect(events: Array[BattleEvent]) -> void:
	_expected = events


## Starts a move: the clip `clip` of the attacker has just started playing.
func begin(ev: BattleEvent, timeline: MoveTimeline, clip: StringName) -> void:
	_started_schedules.clear()
	clear()
	_tl = timeline
	active = timeline
	_action = ev
	_clip = clip
	_gen = _b._generation
	var view: CombatantView = _b.views[ev.source.key]
	var marks := PackedFloat32Array()
	var gap := 0.0
	if clip != &"" and not timeline.hits_in_turn:
		marks = Content.registry.clip_marks(view.holder_id(), clip)
		gap = Content.registry.clip_marks_gap(view.holder_id(), clip)
		if timeline.fit_clip and not marks.is_empty() and not timeline.fit_marks.is_empty():
			marks = timeline.fit_marks
	_use_clip = not marks.is_empty()
	_contacts = contact_times(timeline, ev.move.hit_count(), marks, view.clip_length(clip), gap)
	_warped = timeline.fit_clip and _use_clip
	if _warped:  # the clip is fitted to the sheet, not the sheet to the clip
		var at_frames := contact_times(timeline, ev.move.hit_count(), PackedFloat32Array(), 0.0, 0.0)
		view.warp_clip(clip, fit_keys(timeline, _contacts, at_frames))
		_contacts = at_frames
	_stamps = PackedFloat32Array()
	_stamps.resize(_contacts.size())
	_stamps.fill(-1.0)
	_last_on = last_hits(_expected, ev)
	_last_landing = _contacts.size() - 1 if _last_on.is_empty() else mini(_last_on.values().max(), _contacts.size() - 1)
	_t0 = _t
	_drawing_due = _has_impact() and not _hurried()
	_tell_faces_the_contacts()
	_begin_recipe(ev)


## Nobody blinks around a blow: every fighter's face hears when this move's blows come.
func _tell_faces_the_contacts() -> void:
	var left := PackedFloat32Array()
	for contact in _contacts:
		left.append(contact - _clock())
	for view: CombatantView in _b.views.values():
		view.expect_face_contacts(left)


## Plays the opening of a `hits_in_turn` move and returns when it is over: every MOVE cue at its frame,
## one after the other, so the dash (the last one) has arrived. The battle awaits it before the move's
## first event, so a move without a blow (a heal) has its opening too. Returns at once for any other
## timeline. Autoplaying fast waits for no frame, only for the dash.
func opening() -> void:
	if _tl == null or not _tl.hits_in_turn:
		return
	var gen := _gen
	for cue in MoveTimeline.in_order(_tl.cues):
		if cue.scope != TimelineCue.Scope.MOVE:
			continue
		if not _b.fx.fast and not await _until(_tl.contact_frame + cue.frame):
			return
		await _fire(cue, _action, 0)
		if gen != _b._generation:
			return
	# The blow comes when the opening is over: a thing in flight still needs its frames until then.
	if not _hurried() and _tl.cues.any(func(c: TimelineCue) -> bool:
			return c.kind in [&"prop", &"set", &"companion"] and c.scope == TimelineCue.Scope.MOVE):
		await _until(_tl.contact_frame)


## Waits for frame `frame` of the opening, counted from its start. Always from the start: waits that follow one
## another would each end a little late, and an opening of 40 cues would drift away from its clip and its camera.
## False when the battle restarted.
func _until(frame: int) -> bool:
	var gen := _gen
	while _clock() + LATE_BY < seconds(frame, _tl.fps):
		await get_tree().process_frame
		if gen != _b._generation or _tl == null:
			return false
	return true


## The event of the move that is playing or played last (its attacker and move), or null after a restart.
func action() -> BattleEvent:
	return _action


## Takes away what an earlier move left lying on the floor (a crater): a restart and the next wave start clean.
func sweep_floor() -> void:
	if schedule_player != null:
		schedule_player.sweep()
	_sweep_recipes()
	_recipe = null
	_recipes = null  # read again, so an edit shows after F9
	_picks = null


## Forgets the move (a restart, or a move without a timeline): the strip hides.
func clear() -> void:
	cut_world_stop()
	if schedule_player != null:
		schedule_player.stop()
	for extra in _extra_schedule_players:
		if is_instance_valid(extra):
			extra.stop()
			extra.queue_free()
	_extra_schedule_players.clear()
	_recipe = null
	_started_once.clear()
	_things.clear()
	settle_bodies()
	_tl = null
	active = null
	_action = null
	_last_on = {}
	_on_body = []
	_contacts = PackedFloat32Array()
	_stamps = PackedFloat32Array()
	_drawing_due = false
	_started_move = false
	_round = -1
	_first_blow = -1.0


## True when this DAMAGE_DEALT event is one blow of the move that is being played from a timeline.
func handles(ev: BattleEvent) -> bool:
	return _tl != null and _gen == _b._generation and ev.source != null and ev.target != null \
			and ev.source == _action.source and ev.move == _action.move \
			and _b.views.has(ev.source.key) and _b.views.has(ev.target.key)


## True when no later hit of this blow's move lands on anyone.
func is_last_blow(ev: BattleEvent) -> bool:
	return ev.hit_index >= (_last_landing if handles(ev) else ev.move.hit_count() - 1)


## True while the playing move still has damage to show, in `ev` or in an event after it. A `hits_in_turn` move plays
## one thing after another, so there nothing is ever left over.
func blows_left(ev: BattleEvent) -> bool:
	if _tl == null or _gen != _b._generation or _tl.hits_in_turn:
		return false
	var at := _expected.find(ev)
	for next in _expected.slice(at) if at >= 0 else []:
		if next.type == BattleEvent.Type.ACTION_USED:
			return false
		if next.type == BattleEvent.Type.DAMAGE_DEALT and next.source == _action.source and next.move == _action.move:
			return true
	return false


## Waits until this move has done everything it does to `unit`'s own body: the cues of its blows, and its path home.
func let_body_finish(unit: Combatant) -> void:
	var gen := _gen
	var body = _b.views.get(unit.key)
	while gen == _b._generation and is_instance_valid(body) and body.is_inside_tree() \
			and (body.is_on_any_path() or _on_body.any(func(work: Array) -> bool: return work[0] == unit)):
		await get_tree().process_frame


## The cues that start with this blow, hit `idx` of the move.
func _cues_of(ev: BattleEvent, idx: int, move_started: bool) -> Array[TimelineCue]:
	return cues_for_blow(_tl, idx, idx >= _last_on.get(ev.target, _last_landing), idx >= _last_landing, move_started)


## Where the strip's playhead is, in beat-sheet frames (-1 when no move is playing).
func playhead_frame() -> float:
	if _tl == null or _contacts.is_empty():
		return -1.0
	var fps := float(_tl.fps)
	if _stamps[0] >= 0.0:
		return float(_tl.contact_frame) + (_t - _stamps[0]) * fps
	var now := _clock()
	if is_inf(now):
		return float(_tl.contact_frame)
	return float(_tl.contact_frame) + (now - _contacts[0]) * fps


func _process(delta: float) -> void:
	_t += delta  # the engine already scales delta by the time scale
	if _speed_left > 0.0:
		_speed_left -= delta
		if _ultimate_skipped():  # skipping is about speed: no slow motion in it
			_end_speed()
	if _face_held_by != null and _ultimate_skipped():
		_release_face()
	for i in _stamps.size():
		if _stamps[i] < 0.0 and _clock() >= _contacts[i]:
			_stamps[i] = _t


## Seconds on the move clock: the attacker's clip position when the marks time the move, else
## game time since the move began. INF once the clip has ended.
func _clock() -> float:
	if not _use_clip:
		return _t - _t0
	var view = _b.views.get(_action.source.key)
	if view == null or not is_instance_valid(view):
		return INF
	return view.warp_time(_clip) if _warped else view.clip_position(_clip)


# --- Playing the hits -----------------------------------------------------------

## One blow of the move: starts every cue that belongs to it and returns when its contact is
## reached (the cues go on by themselves; the battle's `_drain_hits` waits for them).
func hit(ev: BattleEvent) -> void:
	if _tl.hits_in_turn:
		await _blow(ev)
		return
	var gen := _gen
	var idx := clampi(ev.hit_index, 0, _contacts.size() - 1)
	var cues := _cues_of(ev, idx, _started_move)
	_started_move = true
	var has_number := false
	for cue in cues:
		has_number = has_number or cue.kind == &"number"
		_run_cue(cue, ev, timed_by(cue, idx, _contacts.size()))
	while _stamps[idx] < 0.0:
		await get_tree().process_frame
		if gen != _b._generation or _tl == null:
			return
	_b._impact_frame(ev)
	_recipe_blow(ev, idx)
	if not _use_clip and idx > 0 and not _tl.one_clip:
		var actor: CombatantView = _b.views[ev.source.key]
		actor.play_attack(false, ev.move.id, idx, ev.move)  # the next shot of a multi-hit move without marks
	if not has_number:
		_show_damage(ev)  # a timeline without a number cue must still update the HP bars


## One blow of a `hits_in_turn` move, from its contact (now) until its last cue is over. A cue whose
## frame has passed while the one before was playing starts right after it.
func _blow(ev: BattleEvent) -> void:
	var gen := _gen
	var hits := maxi(ev.move.hit_count(), 1)
	var idx := clampi(ev.hit_index, 0, hits - 1)
	var together := _tl.hits_in_rounds
	if together and idx != _round:  # the first blow of a round: the gap since the round before
		var rest := 0.0 if _round < 0 else _round_at + seconds(_tl.fallback_hit_gap_frames, _tl.fps) - _t
		if rest > 0.0 and not _b.fx.fast:
			await get_tree().create_timer(rest, false).timeout
			if gen != _b._generation:
				return
		_round = idx
		_round_at = _t
	var contact := _t
	var landed := false
	var has_number := false
	if _first_blow < 0.0:
		_first_blow = contact
	_stamps[0] = contact  # the strip's playhead jumps back to the contact for every blow
	for cue in MoveTimeline.in_order(_cues_of(ev, idx, true)):  # true: the opening played the MOVE cues
		if together and cue.frame > 0:
			_fire_later(cue, ev, idx)  # it must not hold up the next target's blow
			continue
		var wait := contact + seconds(cue.frame, _tl.fps) - _t
		if cue.frame > 0 and wait > 0.0:
			await get_tree().create_timer(wait, false).timeout
			if gen != _b._generation:
				return
		var lands := cue.kind == &"vfx" and not landed
		if lands and not together:
			await _shoot(ev)
			if gen != _b._generation:
				return
		if together and cue.kind == &"flash":
			_fire(cue, ev, idx)
		else:
			await _fire(cue, ev, idx)
		if gen != _b._generation:
			return
		if lands:
			landed = true
			_b._impact_frame(ev)
			_recipe_blow(ev, idx)
		has_number = has_number or cue.kind == &"number"
	if not landed:
		_b._impact_frame(ev)
		_recipe_blow(ev, idx)
	if not has_number:
		_show_damage(ev)  # a timeline without a number cue must still update the HP bars


## A cue after the contact of a blow that lands with others: fires by itself, and `_drain_hits` waits for it.
func _fire_later(cue: TimelineCue, ev: BattleEvent, idx: int) -> void:
	var gen := _gen
	_b._pending_hits += 1
	var ends_the_stop := cue.kind == &"world_stop" and cue.name != TimelineCue.TIME_STOPS and not _more_blows_after(ev)
	if ends_the_stop:
		_stop_ends_in = gen
	await get_tree().create_timer(seconds(cue.frame, _tl.fps), false).timeout
	if gen == _b._generation:
		if ends_the_stop:
			_stop_ends_in = -1
		await _fire(cue, ev, idx)
	if gen == _b._generation:
		_b._pending_hits -= 1


## Right before a blow's effects: a later hit plays the attack again (not with `one_clip`), and a gun's first one
## waits until the aim pose has shown.
func _shoot(ev: BattleEvent) -> void:
	var style: EffectStyle = _b._style_for(ev.source, ev.move)
	if ev.hit_index > 0:
		if not _tl.one_clip:
			_b.views[ev.source.key].play_attack(ev.move.kind == MoveData.Kind.ULTIMATE, ev.move.id, ev.hit_index, ev.move)
	elif style != null and style.kind == EffectStyle.Kind.GUN:
		await _b._wait(_b.config.shot_windup)


func _run_cue(cue: TimelineCue, ev: BattleEvent, idx: int) -> void:
	var gen := _gen
	var ref := 0 if cue.scope == TimelineCue.Scope.MOVE else idx
	var work := [ev.target, cue, idx]
	if cue.is_of_the_blow() and cue.who == TimelineCue.Who.TARGET:
		_on_body.append(work)
	_b._pending_hits += 1
	if await _wait_for(ref, seconds(cue.frame, _tl.fps)):
		await _fire(cue, ev, idx)
	_on_body.erase(work)
	if gen == _b._generation:
		_b._pending_hits -= 1


## Waits until `offset` seconds from the contact of hit `ref`. False when the battle restarted.
func _wait_for(ref: int, offset: float) -> bool:
	var gen := _gen
	while gen == _b._generation and _tl != null:
		if _reached(ref, offset):
			return true
		await get_tree().process_frame
	return false


func _reached(ref: int, offset: float) -> bool:
	if offset <= 0.0:
		return _clock() >= _contacts[ref] + offset
	return _stamps[ref] >= 0.0 and _t >= _stamps[ref] + offset


## The battle music is away from here until `frames` later, on the hit when that is where they end. It also comes
## back when the move is skipped, broken off or over. The move is not over before it is back.
func _silence_music(cue: TimelineCue, idx: int) -> void:
	var hub: AudioHub = _b._hub
	if hub == null or _hurried() or not _first_time(cue, idx):
		return
	var gen := _gen
	var ref := 0 if cue.scope == TimelineCue.Scope.MOVE else idx
	var end := seconds(cue.frame + cue.frames, _tl.fps)
	var times := TimelineCue.music_times(cue.path)
	_music_ask += 1
	var mine := _music_ask
	hub.silence_music(times.x)
	_b._pending_hits += 1
	while gen == _b._generation and _tl != null and mine == _music_ask and not _hurried() and not _reached(ref, end):
		await get_tree().process_frame
	if mine == _music_ask:  # a later music cue, or the end of the move, has taken over otherwise
		hub.return_music(times.y)
	if gen == _b._generation:
		_b._pending_hits -= 1


func _return_music() -> void:
	_music_ask += 1
	if _b != null and _b.get("_lost_quiet") != true and _b.get("_hub") != null and is_instance_valid(_b._hub):
		_b._hub.return_music()


func _exit_tree() -> void:
	_return_music()  # the hub lives on across scenes


func _fire(cue: TimelineCue, ev: BattleEvent, idx: int) -> void:
	if cue.kind == &"impact":
		_drawing_due = false  # shown or not, nothing waits for it any more
	var actor = _b.views.get(ev.source.key)
	var aimed_at := _aimed_at(ev)
	var target = _b.views.get(aimed_at.key) if aimed_at != null else null
	if actor == null or not is_instance_valid(actor):
		return
	if target == null or not is_instance_valid(target):
		target = null
		if _needs_target(cue):
			return
	if target == actor and ev.target == null:  # a move only on the caster, and no blow
		if not _needs_target(cue):
			target = null  # what plays without a target stays as it was
		elif not _works_from_a_body(cue):
			return  # the rest reads the blow (ev.target), and there is none
	match cue.kind:
		&"charge", &"burst", &"overlay", &"banner", &"hud", &"duck", &"swing", &"takeover":
			_open(cue, ev, actor)
		&"tell":
			_tell(cue, actor)
		&"travel":
			await _travel(cue, ev, idx, actor, target)
		&"return":
			await _return(actor)
		&"hitstop":
			_b._hit_stop(ev, ev.move, _tier(cue, ev), seconds(cue.frames, _tl.fps), cue.amount)
		&"impact":
			if not _hurried() and _first_time(cue, idx):
				_b.show_impact_cue(ev, seconds(cue.frames, _tl.fps))
		&"shake":
			_shake(cue, ev, target.global_position - actor.global_position if target != null else Vector3.ZERO)
		&"vfx":
			await _vfx(cue, ev, actor, target)
		&"sfx":
			if cue.name.is_empty():
				_b._sfx_hit(ev, _b._style_for(ev.source, ev.move), ev.move, cue.muffled)
			else:
				_b._sfx(cue.name, cue.muffled)
		&"flash":
			var flash: Callable = target.flash.bind(AnimationResolver.event_context(ev), _b._hit_tier(ev, ev.move),
					_b._flash_share(ev.target) * (cue.amount if cue.amount > 0.0 else 1.0), _b._blow_dir(ev))
			if not world_stop.hold(&"flash", target, flash):
				await (flash.call() as Tween).finished
		&"number":
			_show_damage(ev, cue.name == &"one")
		&"camera_shot":
			_b._director.show_actor(ev.source, cue.name if not cue.name.is_empty() else &"attack_track", true, _action, ev.target if ev.target != ev.source else null)
		&"camera_move":
			_camera_move(cue, ev)
		&"trail_on":
			actor.set_trail(true)
		&"trail_off":
			actor.set_trail(false)
		&"clip":
			_clip_cue(cue, ev, actor)
		&"fx_schedule":
			_start_schedule(cue, ev, actor, target)  # not awaited: the timeline goes on beside it
		&"path":
			for body in _bodies(cue, ev, idx, actor, target):
				_send_along(cue, body, _way_to_other(body, ev, actor, target), body == actor,
						_front_extra(target) if body == actor else 0.0, body != actor and _is_huge(body))  # not awaited either
		&"hide", &"show":
			if cue.kind == &"show" or not _hurried():  # a show is never dropped
				for body in _bodies(cue, ev, idx, actor, target):
					body.set_cue_hidden(cue.kind == &"hide")
		&"speed":
			if not _hurried() and _first_time(cue, idx):
				_speed_left = seconds(cue.frames, _tl.fps)
				_speed_punch = _b._clock.punch(cue.amount, _speed_left)
		&"react":
			for body in _bodies(cue, ev, idx, actor, target):
				var react := _react.bind(cue, body, _way_to_other(body, ev, actor, target))
				if not world_stop.hold(&"react", body, react):
					react.call()
		&"light", &"dim":
			_light_stage(cue, ev, idx, actor, target)  # not awaited: the timeline goes on beside it
		&"gust":
			for body in _bodies(cue, ev, idx, actor, target):
				_blow_on(cue, body, _way_to_other(body, ev, actor, target))
		&"look":
			for body in _bodies(cue, ev, idx, actor, target):
				if not _hurried():
					body.notice(_seen_by.bind(cue.name, target if body == actor else actor), seconds(cue.frames, _tl.fps))
		&"wear":
			for body in _bodies(cue, ev, idx, actor, target):
				if not _hurried():
					var times := StageCueConfig.times_of(cue.path)
					if not body.wear(cue.name, Vector3(times) * seconds(1, _tl.fps)):
						_warn_once("wear %s %s" % [cue.name, body.holder_id()], "wear cue: %s has nothing to wear '%s' on, skipped. Its skin names the parts in soot_meshes and hat_bones" % [body.holder_id(), cue.name])
		&"blade":
			for body in _bodies(cue, ev, idx, actor, target):
				if not _hurried() and not body.play_blades(cue.name, seconds(cue.frames, _tl.fps) if cue.frames > 0 else 0.0):
					_warn_once("blade %s" % body.holder_id(), "blade cue: %s has no weapon to make for '%s', skipped. Its skin names the pair in traced_pair" % [body.holder_id(), cue.name])
		&"circuits":
			for body in _bodies(cue, ev, idx, actor, target):
				if not _hurried():
					body.flare_circuits(cue.amount, seconds(cue.frames, _tl.fps))
		&"steer":
			for body in _bodies(cue, ev, idx, actor, target):
				var steering := SteerPath.parse(cue.path)
				if not _hurried() and steering.problems.is_empty() and not body.steer_weapon(steering, _tl.fps):
					_warn_once("steer %s" % body.holder_id(), "steer cue: %s has no big weapon to steer, skipped. Its skin needs a weapon and weapon_holds" % body.holder_id())
		&"jolt":
			_jolt_arena(cue, idx)  # not awaited: the timeline goes on beside it
		&"music":
			_silence_music(cue, idx)  # not awaited: the timeline goes on beside it
		&"face":
			_hold_face(cue, actor, target)
		&"prop":
			_show_prop(cue, ev, idx, actor, target)  # not awaited: the timeline goes on beside it
		&"set":
			_show_set(cue, ev, idx, actor, target)  # not awaited: the timeline goes on beside it
		&"companion":
			_send_companion(cue, ev, idx, actor, target)  # not awaited either
		&"world_stop":
			if cue.name == TimelineCue.TIME_STOPS:
				if not _hurried():
					world_stop.start(actor, cue.holds_hits)
			elif not _more_blows_after(ev):
				world_stop.release()
		&"lights_up":
			if _first_time(cue, 0):
				_b.end_takeover_dark()
		&"finisher":
			pass  # not a moment of its own: the battle asks finisher() when the last blow lands
		_:
			if not _warned.has(cue.kind):
				_warned[cue.kind] = true
				push_warning("move timeline: unknown cue kind '%s', skipped" % cue.kind)


# --- Stopped time ---------------------------------------------------------------

## Keeps `show`, what a blow does to `unit`, until time runs on. False = time is not stopped for it: show it now.
func hold(kind: StringName, unit: Combatant, show: Callable) -> bool:
	return world_stop != null and world_stop.hold(kind, _b.views.get(unit.key), show)


## The same for a whole event that changes a number or a bar and that no blow of the playing move shows.
func hold_event(ev: BattleEvent) -> bool:
	if ev.target == null or not WorldStop.BAR_EVENTS.has(ev.type) or (ev.type == BattleEvent.Type.DAMAGE_DEALT and handles(ev)):
		return false
	return hold(&"event", ev.target, _present_late.bind(ev))


func _present_late(ev: BattleEvent) -> void:
	var gen: int = _b._generation
	_b._pending_hits += 1
	await _b._present(ev)
	if gen == _b._generation:
		_b._pending_hits -= 1


func _show_damage(ev: BattleEvent, as_one := false) -> void:
	if not hold(&"number", ev.target, _b._show_damage.bind(ev, as_one)):
		_b._show_damage(ev, as_one)


## Time runs on and what was held shows. Harmless when it was not stopped. A move whose own end cue is still on its
## way (`hits_in_rounds` lets the battle go on before it) keeps time stopped until that cue.
func end_world_stop() -> void:
	if world_stop != null and _stop_ends_in != _b._generation:
		world_stop.release()


## The same for a move that is broken off: only numbers and bars show, and the colour is back at once.
func cut_world_stop() -> void:
	if world_stop != null:
		world_stop.cut()


## True when the playing move still hits someone after `ev`. With several enemies each has its own last hit.
func _more_blows_after(ev: BattleEvent) -> bool:
	var at := _expected.find(ev)
	for next in _expected.slice(at + 1) if at >= 0 else []:
		if next.type == BattleEvent.Type.ACTION_USED:
			return false
		if next.type == BattleEvent.Type.DAMAGE_DEALT and next.source == ev.source and next.move == ev.move:
			return true
	return false


# --- Cues on a whole body -------------------------------------------------------

## True while nobody is watching closely: autoplaying fast, or after the skip button. Paths, blinks, reactions
## and speed changes are then left out, so there is nothing to put back.
func _hurried() -> bool:
	return _b.fx.fast or _ultimate_skipped()


## True the first time `cue` fires for hit `idx` of this move.
func _first_time(cue: TimelineCue, idx: int) -> bool:
	var key := [cue, idx]
	if _started_once.has(key):
		return false
	_started_once[key] = true
	return true


## Whose bodies a cue acts on: the attacker (once per hit, however many enemies it lands on), the blow's
## target, or with scope MOVE every enemy of the move.
func _bodies(cue: TimelineCue, ev: BattleEvent, idx: int, actor: CombatantView, target: CombatantView) -> Array[CombatantView]:
	var out: Array[CombatantView] = []
	if cue.who == TimelineCue.Who.ACTOR:
		if _first_time(cue, idx):
			out.append(actor)
	elif cue.allies:
		if cue.scope == TimelineCue.Scope.MOVE and _first_time(cue, idx):
			for unit: Combatant in _b.sim.party if ev.source.is_party() else _b.sim.enemies:
				var view := _b.views.get(unit.key) as CombatantView
				if view != null and is_instance_valid(view) and view != actor:
					out.append(view)
	elif cue.scope == TimelineCue.Scope.MOVE:
		for view in _enemy_views(ev):
			if not (view as CombatantView).is_defeated():  # one of them may have fallen in the middle of the move
				out.append(view as CombatantView)
	elif target != null and target != actor and (not cue.marked_only or ev.target == _aimed_at(_action if _action != null else ev)):
		out.append(target)
	return out


## The direction from a body's place to the other fighter's; zero (= where the body looks) when there is none.
func _way_to_other(body: CombatantView, ev: BattleEvent, actor: CombatantView, target: CombatantView) -> Vector3:
	if body != actor:
		return actor.home_position - body.home_position
	var aimed_at := _aimed_at(ev)
	if target == null or target == actor or aimed_at.is_party() == ev.source.is_party():
		return Vector3.ZERO
	return target.home_position - actor.home_position


## Moves one body along the cue's points. The move is not over before the body is home (`_drain_hits` waits),
## unless another path took it over. The attacker's own path with a `for` line is fitted to the real distance (`toward`).
func _send_along(cue: TimelineCue, body: CombatantView, toward: Vector3, attackers_own: bool, other_extra := 0.0, heavy_body := false) -> void:
	if _hurried():
		return
	var path := BodyPath.parse(cue.path)
	if not path.problems.is_empty():
		_warn_once("path %s" % "/".join(cue.path), "path cue skipped: %s" % path.problems[0])
		return
	if attackers_own:
		path = path.fitted(Vector2(toward.x, toward.z).length(), other_extra)
	var too_deep: bool = path.lies_down() and _b.config.body_cues != null and _front_extra(body) > _b.config.body_cues.lies_down_front_extra
	if (heavy_body or too_deep) and _b.config.body_cues != null:
		path = path.lifted(_b.config.body_cues.huge_lift_share)
	var gen := _gen
	var id := body.follow_path(path, toward, _tl.fps)
	_b._pending_hits += 1
	while gen == _b._generation and is_instance_valid(body) and body.is_inside_tree() and body.is_on_path(id):
		await get_tree().process_frame
	if gen == _b._generation:
		_b._pending_hits -= 1


## True for a fighter of size_class huge.
func _is_huge(body: CombatantView) -> bool:
	var unit: Combatant = _b._units_by_key.get(body.key)
	return unit != null and unit.size_class == &"huge"


## The metres an attacker stays further off `body` than off a human (SkinData.front_depth).
func _front_extra(body: CombatantView) -> float:
	if body == null or body._skin == null or _b.config.body_cues == null:
		return 0.0
	return body._skin.front_extra(_b.config.body_cues.human_front_depth)


## How one body takes the blow. A reaction that is already held also gets its get_up after a skip.
func _react(cue: TimelineCue, body: CombatantView, toward: Vector3) -> void:
	if _hurried() and not body.is_reaction_held():
		return
	var data: BodyCueConfig = _b.config.body_cues
	if data == null or not data.reaction_moments.has(cue.name):
		_warn_once("react %s" % cue.name, "react cue: unknown reaction '%s', skipped" % cue.name)
		return
	var reaction := cue.name
	if _is_huge(body):  # too heavy to be tossed: no launch, and so nothing to get up from
		if reaction == &"launch":
			reaction = &"heavy"
		elif reaction == &"get_up" and not body.is_reaction_held():
			return
	var again := body.is_reaction_held() and reaction in [&"light", &"heavy"]  # in the air: the launch clip once more
	var played := body.play_reaction(reaction, toward)
	var wanted := StringName(data.reaction_moments[reaction][0])
	if played != wanted and not again and body.has_clips():
		_warn_once("react %s %s" % [cue.name, body.holder_id()], "react cue: %s has no '%s' clip, plays %s instead. Its skin can name one under moments" % [
				body.holder_id(), wanted, "'%s'" % played if played != &"" else "its plain hit or idle clip"])


func _warn_once(key: String, text: String) -> void:
	if not _warned.has(key):
		_warned[key] = true
		push_warning("move timeline: %s" % text)


## The wind of a gust cue on one body's cloth and hair. `toward` = the way to the other fighter.
func _blow_on(cue: TimelineCue, body: CombatantView, toward: Vector3) -> void:
	var data: StageCueConfig = _b.config.stage_cues
	if _hurried() or data == null:
		return
	var way := Vector3(toward.x, 0.0, toward.z).normalized() * (-1.0 if cue.name == &"away" else 1.0)
	way = Vector3.UP if cue.name == &"up" else way + Vector3.UP * data.gust_lift
	body.gust(way * data.gust_force * cue.amount, seconds(cue.frames, _tl.fps), data.gust_rise_share)


## A light or dim cue. A light of the blow waits until the impact drawing is over, like the blow's effects. The move is
## not over before the stage is back to normal (`_drain_hits` waits). `fps`: what its lines count in, 0 = the sheet's.
func _light_stage(cue: TimelineCue, ev: BattleEvent, idx: int, actor: CombatantView, target: CombatantView, fps := 0.0) -> void:
	var data: StageCueConfig = _b.config.stage_cues
	if _hurried() or data == null or not _first_time(cue, idx):
		return
	var gen := _gen
	var spots := _spots(cue.place, ev, actor, target)
	var times := Vector3(StageCueConfig.times_of(cue.path)) / (fps if fps > 0.0 else float(_tl.fps))
	_b._pending_hits += 1
	while gen == _b._generation and _drawing_holds():
		await get_tree().process_frame
	if gen == _b._generation and not _hurried():
		var id := 0
		if cue.kind == &"dim":
			stage_player.lighting = _b.lighting
			id = stage_player.dim(data, cue.amount, times)
		else:
			var strength: float = 1.0 if SaveStore.flashes_on() else _b.fx._soft_strength()
			id = stage_player.light(data, StageCueConfig.light_color(cue.name), cue.amount * strength, spots, times, _b.views.values())
		while gen == _b._generation and stage_player.is_running(id):
			await get_tree().process_frame
	if gen == _b._generation:
		_b._pending_hits -= 1


## What a look cue's head follows: the camera, the thing called `thing`, or the other fighter's chest without a name.
func _seen_by(thing: StringName, other: CombatantView) -> Variant:
	if thing == TimelineCue.LOOK_AT_CAMERA:
		var camera := SceneFx.camera_of(self)
		return camera.global_position if camera != null else null
	if not thing.is_empty():
		return thing_spot(thing)
	return other.chest_position() if is_instance_valid(other) else null


## The arena and the camera shake, from the moment the impact drawing is over. The move is not over before the arena
## stands still (`_drain_hits` waits).
func _jolt_arena(cue: TimelineCue, idx: int) -> void:
	var data: StageCueConfig = _b.config.stage_cues
	if _hurried() or data == null or not _first_time(cue, idx):
		return
	var gen := _gen
	var length := seconds(cue.frames, _tl.fps)
	_b._pending_hits += 1
	while cue.frame >= 0 and gen == _b._generation and _drawing_holds():  # one before the hit does not wait for the hit's drawing
		await get_tree().process_frame
	if gen == _b._generation and not _hurried():
		var floors: Array[Node3D] = []
		var things: Array[Node3D] = []
		for node: Node in [_b.get_node_or_null("Floor")] + (_b._stage_root.get_children() if _b._stage_root != null else []):
			if node is MeshInstance3D:
				(floors if node.name == &"Floor" else things).append(node)
		arena_jolt.shake_camera = _b._director.keep_trauma
		arena_jolt.start(data, cue.amount, length, floors, things)
		while gen == _b._generation and arena_jolt.is_running():
			await get_tree().process_frame
	if gen == _b._generation:
		_b._pending_hits -= 1


## The points on the floor a cue's `place` means.
func _spots(place: TimelineCue.Place, ev: BattleEvent, actor: CombatantView, target: CombatantView) -> Array[Vector3]:
	var out: Array[Vector3] = []
	match place:
		TimelineCue.Place.ACTOR:
			out.append(actor.global_position)
		TimelineCue.Place.TARGET:
			if target != null:  # a dim cue asks for no spot and may come without one
				out.append(target.global_position)
		_:
			for view in _enemy_views(ev):
				out.append(view.global_position)
			if place == TimelineCue.Place.ENEMY_CENTRE and not out.is_empty():
				var middle := Vector3.ZERO
				for spot in out:
					middle += spot / out.size()
				out = [middle]
	return out


## A face cue is always the attacker's.
func _hold_face(cue: TimelineCue, actor: CombatantView, target: CombatantView) -> void:
	if _hurried():
		return
	actor.eyes_on(target)
	if actor.hold_face(cue.name, cue.cut, cue.strength, cue.look):
		_face_held_by = actor
	else:
		_warn_once("face %s %s" % [cue.name, actor.holder_id()], "face cue: %s has no expression '%s', the face stays as it is" % [actor.holder_id(), cue.name])


func _release_face() -> void:
	if is_instance_valid(_face_held_by):
		_face_held_by.release_face()
	_face_held_by = null


## Puts a prop cue's thing on the stage. The move is not over before the thing is gone (`_drain_hits` waits).
func _show_prop(cue: TimelineCue, ev: BattleEvent, idx: int, actor: CombatantView, target: CombatantView) -> void:
	var config: PropCueConfig = _b.config.prop_cues
	if _hurried() or config == null:
		return
	var path := PropPath.parse(cue.path)
	if not path.problems.is_empty():
		_warn_once("prop %s" % "/".join(cue.path), "prop cue '%s' skipped: %s" % [cue.name, path.problems[0]])
		return
	var file := PropCueConfig.scene_path(cue.name, actor.holder_id(), prop_dir)
	if file.is_empty():
		_warn_once("prop %s %s" % [cue.name, actor.holder_id()], "prop cue skipped: there is no scene %s/%s_%s.tscn or %s.tscn" % [prop_dir, actor.holder_id(), cue.name, cue.name])
		return
	var gen := _gen
	var landed := [-1.0]
	if _tl.hits_in_turn and cue.scope != TimelineCue.Scope.MOVE:
		landed[0] = _stamps[0]  # played from its blow on
	var ref := 0 if cue.scope == TimelineCue.Scope.MOVE else idx
	var clock := _prop_frame.bind(cue, ref, _t, landed, config.late_frames)
	var middle := _spots(TimelineCue.Place.ENEMY_CENTRE, ev, actor, target)
	var id := prop_player.launch(load(file), path, config, clock, actor, target, target.global_position if middle.is_empty() else middle[0])
	_things[cue.name] = id
	_b._pending_hits += 1
	while gen == _b._generation and prop_player.is_running(id):
		await get_tree().process_frame
	if gen == _b._generation:
		_b._pending_hits -= 1


## Where the thing `prop_name` of this move is now, for a camera or a head that follows it: a prop, else a part of the
## set that stands now. Null when it is not to be seen.
func thing_spot(prop_name: StringName) -> Variant:
	if prop_name == TimelineCue.COMPANION:
		var hero: CombatantView = _b.views.get(_action.source.key) as CombatantView if _action != null else null
		return hero.companion().middle() if hero != null and hero.companion() != null else null
	if prop_player != null and _things.has(prop_name):
		return prop_player.spot_of(_things[prop_name])
	return set_player.spot_of(prop_name) if set_player != null else null


## Sends the attacker's companion through the lines of a companion cue. The damage stays the hero's own move. The move is not
## over before it is home again (`_drain_hits` waits).
func _send_companion(cue: TimelineCue, ev: BattleEvent, idx: int, actor: CombatantView, target: CombatantView) -> void:
	if _hurried() or not _first_time(cue, idx):
		return
	var companion := actor.companion()
	if companion == null:
		_warn_once("companion %s" % actor.holder_id(), "companion cue skipped: the skin of %s has no companion" % actor.holder_id())
		return
	var path := CompanionPath.parse(cue.path)
	if not path.problems.is_empty():
		_warn_once("companion %s" % "/".join(cue.path), "companion cue skipped: %s" % path.problems[0])
		return
	var gen := _gen
	var middle := _spots(TimelineCue.Place.ENEMY_CENTRE, ev, actor, target)
	var clock := _prop_frame.bind(cue, 0, _t, [-1.0], _b.config.prop_cues.late_frames)
	var id := companion.perform(path, clock, target, target.global_position if middle.is_empty() else middle[0], _front_extra(target), _height_of(target))
	_b._pending_hits += 1
	while gen == _b._generation and is_instance_valid(companion) and companion.is_performing(id):
		await get_tree().process_frame
	if gen == _b._generation:
		_b._pending_hits -= 1


## Stands a set cue's scenery around the enemies. The move is not over before it is gone (`_drain_hits` waits).
func _show_set(cue: TimelineCue, ev: BattleEvent, idx: int, actor: CombatantView, target: CombatantView) -> void:
	if _hurried() or not _first_time(cue, idx):
		return
	var file := StageSet.scene_path(cue.name, actor.holder_id(), set_dir)
	if file.is_empty():
		_warn_once("set %s %s" % [cue.name, actor.holder_id()], "set cue skipped: there is no scene %s/%s_%s.tscn or %s.tscn" % [set_dir, actor.holder_id(), cue.name, cue.name])
		return
	var scene: PackedScene = load(file)
	var path := SetPath.parse(cue.path)
	var problems := path.problems + StageSet.problems_of(scene, path)
	if not problems.is_empty():
		_warn_once("set %s" % "/".join(cue.path), "set cue '%s' skipped: %s" % [cue.name, problems[0]])
		return
	var spots := _spots(TimelineCue.Place.EACH_ENEMY, ev, actor, target)
	if spots.is_empty():
		return
	var gen := _gen
	var landed := [-1.0]
	if _tl.hits_in_turn and cue.scope != TimelineCue.Scope.MOVE:
		landed[0] = _stamps[0]  # played from its blow on
	var ref := 0 if cue.scope == TimelineCue.Scope.MOVE else idx
	var middle: Vector3 = _spots(TimelineCue.Place.ENEMY_CENTRE, ev, actor, target)[0]
	var wide := 0.0
	for spot in spots:
		wide = maxf(wide, spot.distance_to(middle))
	var id := set_player.launch(scene, path, _prop_frame.bind(cue, ref, _t, landed, _b.config.prop_cues.late_frames),
			middle, actor.home_position, wide, [_b._stage_root, _b.get_node_or_null("Floor")] as Array[Node])
	_b._pending_hits += 1
	while gen == _b._generation and set_player.is_running(id):
		await get_tree().process_frame
	if gen == _b._generation:
		_b._pending_hits -= 1


## The frame it is now for a thing on the stage, counted from the contact of hit `ref`. Before the contact that is
## the move's own clock (a hit-stop of an earlier hit holds it, as it holds the blow), after it game time. It never
## reaches 0 before the blow has really landed. `landed` keeps the game time of that contact once it is known.
func _prop_frame(cue: TimelineCue, ref: int, began: float, landed: Array, late_frames: int) -> float:
	if _tl == null:
		return INF
	var fps := float(_tl.fps)
	if landed[0] < 0.0:
		var now := 0.0
		if _tl.hits_in_turn:
			now = cue.frame + (_t - began) * fps
			landed[0] = _first_blow if _first_blow >= 0.0 or now < late_frames else _t
		else:
			now = (_clock() - _contacts[ref]) * fps
			landed[0] = _stamps[ref]
		if landed[0] < 0.0:
			return minf(now, JUST_BEFORE)
	return (_t - landed[0]) * fps


## Ends the slow motion of a speed cue, never a newer one (a kill's).
func _end_speed() -> void:
	if _speed_left <= 0.0:
		return
	_speed_left = 0.0
	_b._clock.end_punch_of(_speed_punch)


## The move is over or broken off: every body at its place, visible, out of a held reaction and with its own face,
## the things gone, the world at its own speed.
func settle_bodies() -> void:
	_stop_ends_in = -1
	end_world_stop()
	_end_speed()
	_return_music()
	_face_held_by = null  # end_body_cues lets go of the face
	if prop_player != null:
		prop_player.stop()
	if stage_player != null:
		stage_player.stop()
	if arena_jolt != null:
		arena_jolt.stop()
	if set_player != null:
		set_player.stop()
	if _b == null or _b.get("views") == null:
		return
	for view in _b.views.values():
		if is_instance_valid(view) and view is CombatantView:
			view.end_body_cues()


## The finisher the playing timeline chose for the last hit of `ev`'s ultimate, empty = the usual impact frame.
func finisher(ev: BattleEvent) -> StringName:
	return _tl.finisher() if handles(ev) else &""


## True when the move `ev` belongs to says it has no impact drawing.
func no_drawing(ev: BattleEvent) -> bool:
	return handles(ev) and _tl.no_impact_drawing


## True when the move `ev` belongs to has its impact drawing in an `impact` cue.
func has_impact_cue(ev: BattleEvent) -> bool:
	return handles(ev) and _has_impact()


func _has_impact() -> bool:
	return _impact_hit() >= 0


## The hit the `impact` cue of the playing move belongs to, -1 = it has none.
func _impact_hit() -> int:
	for cue in _tl.cues if _tl != null else []:
		if cue != null and cue.kind == &"impact":
			return _last_landing if cue.scope == TimelineCue.Scope.LAST_HIT else 0
	return -1


## True while the effects of the blow wait for the impact drawing of an `impact` cue: until it is over, or refused.
## A drawing on a later hit holds nothing back before that hit.
func _drawing_holds() -> bool:
	var hit := _impact_hit()
	if hit < 0:
		return false
	var due := _drawing_due
	if due and _stamps[hit] >= 0.0:
		due = _t < _stamps[hit] + DRAWING_LATE
	elif due and hit > 0:
		due = _clock() >= _contacts[hit] - LATE_BY
	return due or _b.is_impact_showing()


func _new_schedule_player() -> FxSchedulePlayer:
	var player := FxSchedulePlayer.new()
	player.skipped = _ultimate_skipped
	player.height_of = _height_of
	player.flash_strength = func() -> float:
		return 1.0 if SaveStore.flashes_on() else _b.fx._soft_strength()
	player.thing_flights = _thing_flights
	player.thing_spot = func(from: Node3D, to: Node3D) -> Variant: return prop_player.flying(from, to)
	player.thing_held = _held_thing
	player.held = _drawing_holds
	player.world_stop = world_stop
	add_child(player)
	return player


## Where the thing in `who`'s hands is, null = none.
func _held_thing(who: Node3D) -> Variant:
	for prop in prop_player._live:
		if prop.actor == who and prop.line >= 0 and prop.path.in_hand(prop.line):
			return prop.node.global_transform
	return null


## When the things of this move's `prop` cues fly: start and end in seconds from the blow.
func _thing_flights() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var config: PropCueConfig = _b.config.prop_cues if _b.get("config") != null else null
	if _tl == null or config == null:
		return out
	for cue in _tl.cues:
		if cue.kind != &"prop":
			continue
		var path := PropPath.parse(cue.path)
		for i in path.frames.size() if path.problems.is_empty() else 0:
			if path.verbs[i] == PropPath.FLY:
				out.append(Vector2(path.frames[i], path.end_of(i, config.last_frames)) / float(_tl.fps))
	return out


func _height_of(who: Node3D) -> float:
	return BodyMeasure.height_of(who as CombatantView, _b.config, Content.registry) if who is CombatantView else 0.0


## Seconds from now until the blow `cue` is timed by (0 = now or past), for ready-made effects.
func _contact_in(cue: TimelineCue, ev: BattleEvent) -> float:
	if _contacts.is_empty() or _action == null:
		return 0.0
	var ref := 0 if cue.scope == TimelineCue.Scope.MOVE else clampi(ev.hit_index, 0, _contacts.size() - 1)
	var left := _contacts[ref] - _clock()
	return maxf(left, 0.0) if _stamps[ref] < 0.0 and not is_inf(left) else 0.0


## Starts the effect scenes of content/presentation/fx_schedules/<cue name>.tres. The move is not over
## before they are (`_drain_hits` waits). Nothing plays while autoplaying fast or after a skip.
func _start_schedule(cue: TimelineCue, ev: BattleEvent, actor: CombatantView, target: CombatantView) -> void:
	if schedule_player == null or _b.fx.fast or _ultimate_skipped() or _started_schedules.has(cue):
		return
	_started_schedules[cue] = true
	var path := FxSchedule.path_for(cue.name, schedule_dir)
	# Replaced in the cache each time, so an edit shows after F9.
	var schedule: FxSchedule = null
	if ResourceLoader.exists(path):
		schedule = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE) as FxSchedule
	if schedule == null:
		if not _warned.has(path):
			_warned[path] = true
			push_warning("move timeline: fx_schedule cue: no schedule at %s, skipped" % path)
		return
	if schedule.hide_arena or schedule.backdrop != null:
		_sweep_recipes()
	var gen := _gen
	var arena: Array[Node] = [_b.get_node_or_null("Floor"), _b._stage_root]
	if actor != null:  # the soft light behind a dark boss belongs to the arena he stands in
		arena.append_array(actor.find_children("BackGlow", "", true, false))
	var player := schedule_player
	if player.is_playing():  # another schedule of this move runs: this one gets its own player
		player = _new_schedule_player()
		_extra_schedule_players.append(player)
	player.thing_config = _b.config.prop_cues if _b.get("config") != null else null
	player.lighting = _b.get("lighting")
	player.play(schedule, actor, target, _enemy_views(ev), _b._camera, arena, _contact_in(cue, ev), _ally_views(ev))
	if not player.is_playing():
		return
	_b._pending_hits += 1
	await player.finished
	if gen == _b._generation:
		_b._pending_hits -= 1
	if player != schedule_player and is_instance_valid(player):
		_extra_schedule_players.erase(player)
		player.queue_free()


## A move on a shared sheet: its recipe in the attacker's colours, and the part before the first blow starts now.
func _begin_recipe(ev: BattleEvent) -> void:
	if not _tl.weight_recipe or _tl.has_schedule() or schedule_player == null or _hurried():
		return
	var enemies := _enemy_views(ev)
	if _recipes == null and ResourceLoader.exists(WeightRecipes.PATH):
		_recipes = load(WeightRecipes.PATH) as WeightRecipes
		_picks = load(FxPicks.PATH) as FxPicks
	var recipe := _recipes.recipe_for(_tl, ev.move) if _recipes != null else null
	if recipe == null or enemies.is_empty():
		return
	var left := maxf(_contacts[0] - _clock(), 0.0)
	_recipe = recipe.made_for(_recipes.palette_for(ev.source.skin, ev.move, ev.source.elements), left, _recipes.least_pace, _picks)
	_recipe_pace = _recipe.pace(left, _picks)
	_play_recipe(_recipe.windup, ev, enemies[0], left)
	for cue in _recipe.lights:
		if cue.scope == TimelineCue.Scope.MOVE:
			_light_windup(cue, ev, left + cue.frame / _picks.fps * _recipe_pace, _picks.fps / _recipe_pace)


## A glow of the recipe's wind-up, `wait` seconds from now.
func _light_windup(cue: TimelineCue, ev: BattleEvent, wait: float, fps: float) -> void:
	var gen := _gen
	var recipe := _recipe
	if wait > 0.0:
		await get_tree().create_timer(wait, false).timeout
	if gen == _b._generation and recipe == _recipe:  # else another move began, or the battle did
		_light_stage(cue, ev, 0, _b.views[ev.source.key], null, fps)


## The recipe's part of the blow that lands now, hit `idx`, on everyone it lands on.
func _recipe_blow(ev: BattleEvent, idx: int) -> void:
	if _recipe == null or _hurried():
		return
	var target: CombatantView = _b.views[ev.target.key]
	var last: bool = idx >= _last_on.get(ev.target, _last_landing)
	var entries := _recipe.each_hit.duplicate()
	if last:
		entries.append_array(_recipe.settle)
	_play_recipe(entries, ev, target, 0.0)
	for cue in due_cues(_recipe.lights, idx, last, idx >= _last_landing, true):
		_light_stage(cue, ev, idx, _b.views[ev.source.key], target, _picks.fps)


## Plays `entries` beside everything else; nothing waits for them.
func _play_recipe(entries: Array[FxScheduleEntry], ev: BattleEvent, target: Node3D, contact_in: float) -> void:
	if entries.is_empty():
		return
	var schedule := FxSchedule.new()
	schedule.entries = entries
	var player := _new_schedule_player()
	player.one_off = true
	player._warned = _recipe_warned
	player.windup_pace = _recipe_pace
	player.thing_config = _b.config.prop_cues if _b.get("config") != null else null
	_recipe_players = _recipe_players.filter(func(p) -> bool: return is_instance_valid(p))
	_recipe_players.append(player)
	player.play(schedule, _b.views[ev.source.key], target, _enemy_views(ev), _b._camera, [], contact_in)


## Takes away every effect a recipe still has on the stage.
func _sweep_recipes() -> void:
	for player in _recipe_players:
		if is_instance_valid(player):
			player.stop()
			player.sweep()
			player.queue_free()
	_recipe_players.clear()


## Of the cues that need a target, those that only ask where its body is, so they also work on the caster with no blow.
static func _works_from_a_body(cue: TimelineCue) -> bool:
	return cue.kind in [&"companion", &"prop", &"light"] or (cue.kind == &"vfx" and not cue.name.is_empty())


## True when the cue works from whoever is hit, so it is dropped when the move has nobody but the attacker (a move on all
## allies by a hero standing alone). Sounds, voices, camera and the rest still play.
static func _needs_target(cue: TimelineCue) -> bool:
	match cue.kind:
		&"travel", &"hitstop", &"impact", &"flash", &"number", &"prop", &"companion":
			return true
		&"vfx":  # a named effect can stand elsewhere (TimelineCue.Place)
			return cue.name.is_empty() or cue.place == TimelineCue.Place.TARGET
		&"light":
			return cue.place == TimelineCue.Place.TARGET
	return false


func _ultimate_skipped() -> bool:
	var pace = _b.get("_pace")
	return pace != null and pace.is_skipped()


## The views of the move's enemies (those of its ACTION_USED event).
func _enemy_views(ev: BattleEvent) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for unit: Combatant in (_action if _action != null else ev).targets:
		var view = _b.views.get(unit.key)
		if unit.is_party() != ev.source.is_party() and view != null and is_instance_valid(view):
			out.append(view)
	return out


## The fighters on the attacker's own side that the move reaches (himself too, if it does).
func _ally_views(ev: BattleEvent) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for unit: Combatant in (_action if _action != null else ev).targets:
		var view = _b.views.get(unit.key)
		if unit.is_party() == ev.source.is_party() and view != null and is_instance_valid(view):
			out.append(view)
	return out


## The wind-up warning on the attacker: the named effect's colour and size, gathering until the blow.
func _tell(cue: TimelineCue, actor: CombatantView) -> void:
	var vfx: VfxConfig = _b.config.vfx
	var style: EffectStyle = vfx.named_effects.get(cue.name)
	if style != null:
		_b.fx.windup_tell(style, actor.global_position, actor.chest_position(), seconds(-cue.frame, _tl.fps))


## Who a cue is aimed at: the target of a blow; for the opening, which has no blow yet, the move's first
## target that is not the attacker, else the attacker itself when the move is only on it. Null when there is none.
static func _aimed_at(ev: BattleEvent) -> Combatant:
	if ev.target != null:
		return ev.target
	for unit in ev.targets:
		if unit != ev.source:
			return unit
	return ev.source if ev.targets.has(ev.source) else null


## One piece of an ultimate's opening (most are EffectsPlayer's `ult_*`).
func _open(cue: TimelineCue, ev: BattleEvent, actor: CombatantView) -> void:
	var style: EffectStyle = _b._style_for(ev.source, ev.move)
	var fx: EffectsPlayer = _b.fx
	match cue.kind:
		&"charge":
			fx.ult_charge(style, actor.global_position, actor.chest_position())
		&"burst":
			fx.ult_burst(style, actor.global_position, actor.chest_position(), actor)
		&"overlay":
			if cue.name == &"in":
				fx.ult_overlay_in(style, actor.chest_position())
			else:
				fx.ult_overlay_out()
		&"banner":
			if cue.name == &"in":
				fx.ult_banner_in(style, SkinData.banner_name(ev.source.skin, ev.source.display_name))
			else:
				fx.ult_banner_out()
		&"hud":
			if cue.name == &"hide":
				_b.hide_hud()
			else:
				_b.show_hud()
		&"duck":
			_b._hub.set_ducked(cue.name == &"on")
		&"swing":
			_b._sfx_swing(ev)
		&"takeover":
			_b.begin_takeover(actor, ev.source.skin)


## Plays the attacker's clip `cue.name` now. When the skin links a recorded camera to it (SkinData.clip_cameras)
## the camera follows the clip frame by frame until it ends; otherwise the timeline's camera moves stay in charge.
func _clip_cue(cue: TimelineCue, ev: BattleEvent, actor: CombatantView) -> void:
	if not actor.play_now(cue.name, cue.amount):
		var warned_key := "clip %s" % cue.name
		if not _warned.has(warned_key):
			_warned[warned_key] = true
			push_warning("move timeline: clip cue names %s, which %s's model does not have, skipped" % [cue.name, ev.source.key])
		return
	var track: CameraTrack = ev.source.skin.clip_camera(cue.name) if ev.source.skin != null else null
	if track != null:
		var frame := actor.model_frame()
		var to_enemies := Vector3.ZERO
		var middle := _spots(TimelineCue.Place.ENEMY_CENTRE, ev, actor, null)
		if not middle.is_empty():
			to_enemies = frame.affine_inverse() * middle[0]
			to_enemies.y = 0.0  # the heights stay the hero's
		_b._director.play_track(track, frame, actor.clip_position.bind(cue.name), actor.set_clip_offset, to_enemies)
		if track.body_cuts:
			actor.cut_to_clip()


## Plays the rig's move `cue.name` on the camera, aimed like a camera_shot cue and stretched to the times the cue
## gives in `path` (CameraMove.timed). An unknown name warns once and is
## skipped. While a recorded camera plays the move waits for its end (the latest one wins), so a track that
## stops early (CameraTrack.end_frame) hands over to the timeline's own camera even when the clip runs late.
func _camera_move(cue: TimelineCue, ev: BattleEvent) -> void:
	if _b._director.is_tracking():
		_b._director.after_track(_camera_move.bind(cue, ev))
		return
	var rig: CameraRig = _b._director.rig
	var move: CameraMove = rig.move(cue.name) if rig != null else null
	if move == null:
		var warned_key := "camera_move %s" % cue.name
		if not _warned.has(warned_key):
			_warned[warned_key] = true
			push_warning("move timeline: camera_move cue names an unknown move '%s', skipped" % cue.name)
		return
	if move.heroes_only and not ev.source.is_party():
		return  # the camera stays on the enemy turn shot
	_b._director.play_move(move.timed(CameraMove.times_of(cue.path)), ev.source, _action, ev.target if ev.target != ev.source else null)


## The tier a hit-stop or shake cue uses: the cue's own, else the hit's.
func _tier(cue: TimelineCue, ev: BattleEvent) -> int:
	var named := FeedbackLibrary.tier_from_name(cue.tier)
	return named if named >= 0 else _b._hit_tier(ev, ev.move)


func _shake(cue: TimelineCue, ev: BattleEvent, world_dir: Vector3) -> void:
	var lib: FeedbackLibrary = _b.config.feedback
	if lib == null:
		return
	var tier := _tier(cue, ev) as FeedbackLibrary.Tier
	_b._director.shake_tier(lib, tier, world_dir.normalized(), cue.amount if cue.amount > 0.0 else 1.0)


## Dash toward the target so that the blow lands as the dash ends. The short pull-back before a dash
## (`CombatantView.move_to`) comes on top of that time. A blow of a `hits_in_turn` move waits for it; in
## the other timelines the dash ends that much after the blow.
func _travel(cue: TimelineCue, ev: BattleEvent, idx: int, actor: CombatantView, target: CombatantView) -> void:
	if ev.target == ev.source:
		return
	var style: EffectStyle = _b._style_for(ev.source, ev.move)
	var fraction := cue.distance
	if fraction <= 0.0:
		fraction = style.lunge_fraction if style != null and style.lunge_fraction >= 0.0 else _b.config.lunge_fraction
	if fraction <= 0.0:
		return
	var left := _contacts[idx] - _clock()
	if _tl.hits_in_turn:
		left = seconds(-cue.frame, _tl.fps)
	var duration := maxf(left if not is_inf(left) else 0.0, MIN_TRAVEL)
	_b._lunging = actor  # so a move that never reaches its return cue is still walked home
	var spot := actor.home_position.lerp(target.home_position, fraction)
	await actor.move_to(spot.move_toward(actor.home_position, _front_extra(target)), duration, cue.name).finished


## Walk home over the length of the "return" beat, then take the banner down.
func _return(actor: CombatantView) -> void:
	var gen := _gen
	_b._lunging = null
	actor.set_trail(false)  # a move cut short must not carry its ribbon home
	if not actor.position.is_equal_approx(actor.home_position):
		await actor.move_to(actor.home_position, _tl.beat_seconds(&"return", _b.config.lunge_return_duration)).finished
	if gen == _b._generation:
		_b._hide_banner()


func _vfx(cue: TimelineCue, ev: BattleEvent, actor: CombatantView, target: CombatantView) -> void:
	if not cue.name.is_empty():
		for at in _places(cue, ev, actor, target):
			_b.fx.play_named_effect(cue.name, at)
		return
	var style: EffectStyle = _b._style_for(ev.source, ev.move)
	if style == null:
		return
	var weight := EffectsPlayer.Weight.NORMAL
	if ev.move != null and ev.move.kind == MoveData.Kind.ULTIMATE:
		weight = EffectsPlayer.Weight.ULTIMATE
	elif ev.move != null and ev.move.kind == MoveData.Kind.HEAVY:
		weight = EffectsPlayer.Weight.HEAVY
	await _b.fx.hit(style, actor.muzzle_position(), target.chest_position(), target.global_position, weight, ev.is_crit, float(ev.amount) / maxf(float(ev.target.max_hp), 1.0), cue.own_shake, not (_b._wants_impact(ev) or (has_impact_cue(ev) and ev.hit_index == _impact_hit())), _b._hit_size(ev.target))


## Where a named effect plays (TimelineCue.Place). The move's enemies are those of its ACTION_USED event.
func _places(cue: TimelineCue, ev: BattleEvent, actor: CombatantView, target: CombatantView) -> Array[Vector3]:
	match cue.place:
		TimelineCue.Place.ACTOR:
			return [actor.global_position]
		TimelineCue.Place.ENEMY_CENTRE, TimelineCue.Place.EACH_ENEMY:
			var feet: Array[Vector3] = []
			var sum := Vector3.ZERO
			for view in _enemy_views(ev):
				feet.append(view.global_position)
				sum += view.global_position
			if cue.place == TimelineCue.Place.EACH_ENEMY or feet.is_empty():
				return feet
			return [sum / float(feet.size())]
	return [target.chest_position()]

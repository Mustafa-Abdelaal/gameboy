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
## Scopes: MOVE cues fire once, from the first hit; EACH_HIT cues at every hit; LAST_HIT cues
## only at the final hit. The cue actions only call code the battle already has; the timing
## maths is in the static functions at the top (tests/unit/battle/test_cue_player.gd).

## Shortest dash so a contact already close still shows some travel (seconds).
const MIN_TRAVEL := 0.05  # tune-ok

## The timeline of the move that is playing (the rehearsal strip draws it), or null.
var active: MoveTimeline

var _b  # the battle (Node3D); the player may use its members and its underscore helpers
var _tl: MoveTimeline
var _action: BattleEvent
var _clip: StringName
var _use_clip := false  # contact times come from the clip's marks (else from the frame numbers)
var _contacts := PackedFloat32Array()  # second of each hit's contact on the move clock
var _stamps := PackedFloat32Array()  # game time each contact was seen at, -1 = not yet
var _t := 0.0  # game seconds since this node started (frozen in pause, scaled in slow motion)
var _t0 := 0.0
var _gen := 0
var _started_move := false
var _warned := {}


func setup(battle) -> void:
	_b = battle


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
	var out: Array[TimelineCue] = []
	for cue in timeline.cues:
		if cue == null:
			continue
		match cue.scope:
			TimelineCue.Scope.MOVE:
				if not move_started:
					out.append(cue)
			TimelineCue.Scope.EACH_HIT:
				out.append(cue)
			TimelineCue.Scope.LAST_HIT:
				if hit_index == hit_count - 1:
					out.append(cue)
	return out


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


# --- Starting and stopping a move ----------------------------------------------

## The timeline this ACTION_USED event plays with, or null (then the old attack path runs).
## A party ultimate with its cinematic and moves of units without a model never get one.
func timeline_for(ev: BattleEvent) -> MoveTimeline:
	if ev.move == null or ev.source == null or not _b.views.has(ev.source.key):
		return null
	if ev.move.kind == MoveData.Kind.ULTIMATE and ev.source.is_party():
		return null
	return Content.registry.timeline_for(ev.source.skin, ev.move)


## Starts a move: the clip `clip` of the attacker has just started playing.
func begin(ev: BattleEvent, timeline: MoveTimeline, clip: StringName) -> void:
	clear()
	_tl = timeline
	active = timeline
	_action = ev
	_clip = clip
	_gen = _b._generation
	var view: CombatantView = _b.views[ev.source.key]
	var marks := PackedFloat32Array()
	var gap := 0.0
	if clip != &"":
		marks = Content.registry.clip_marks(view.holder_id(), clip)
		gap = Content.registry.clip_marks_gap(view.holder_id(), clip)
	_use_clip = not marks.is_empty()
	_contacts = contact_times(timeline, ev.move.hit_count(), marks, view.clip_length(clip), gap)
	_stamps = PackedFloat32Array()
	_stamps.resize(_contacts.size())
	_stamps.fill(-1.0)
	_t0 = _t


## The event of the move that is playing or played last (its attacker and move), or null after a restart.
func action() -> BattleEvent:
	return _action


## Forgets the move (a restart, or a move without a timeline): the strip hides.
func clear() -> void:
	_tl = null
	active = null
	_action = null
	_contacts = PackedFloat32Array()
	_stamps = PackedFloat32Array()
	_started_move = false


## True when this DAMAGE_DEALT event is one blow of the move that is being played from a timeline.
func handles(ev: BattleEvent) -> bool:
	return _tl != null and _gen == _b._generation and ev.source != null and ev.target != null \
			and ev.source == _action.source and ev.move == _action.move \
			and _b.views.has(ev.source.key) and _b.views.has(ev.target.key)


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
	return view.clip_position(_clip)


# --- Playing the hits -----------------------------------------------------------

## One blow of the move: starts every cue that belongs to it and returns when its contact is
## reached (the cues go on by themselves; the battle's `_drain_hits` waits for them).
func hit(ev: BattleEvent) -> void:
	var gen := _gen
	var idx := clampi(ev.hit_index, 0, _contacts.size() - 1)
	var cues := cues_for_hit(_tl, idx, _contacts.size(), _started_move)
	_started_move = true
	var has_number := false
	for cue in cues:
		has_number = has_number or cue.kind == &"number"
		_run_cue(cue, ev, idx)
	while _stamps[idx] < 0.0:
		await get_tree().process_frame
		if gen != _b._generation or _tl == null:
			return
	_b._impact_frame(ev)
	if not _use_clip and idx > 0:
		var actor: CombatantView = _b.views[ev.source.key]
		actor.play_attack(false, ev.move.id, idx, ev.move)  # the next shot of a multi-hit move without marks
	if not has_number:
		_b._show_damage(ev)  # a timeline without a number cue must still update the HP bars


func _run_cue(cue: TimelineCue, ev: BattleEvent, idx: int) -> void:
	var gen := _gen
	var ref := 0 if cue.scope == TimelineCue.Scope.MOVE else idx
	_b._pending_hits += 1
	if await _wait_for(ref, seconds(cue.frame, _tl.fps)):
		await _fire(cue, ev, idx)
	if gen == _b._generation:
		_b._pending_hits -= 1


## Waits until `offset` seconds from the contact of hit `ref`. False when the battle restarted.
func _wait_for(ref: int, offset: float) -> bool:
	var gen := _gen
	while gen == _b._generation and _tl != null:
		if offset <= 0.0:
			if _clock() >= _contacts[ref] + offset:
				return true
		elif _stamps[ref] >= 0.0 and _t >= _stamps[ref] + offset:
			return true
		await get_tree().process_frame
	return false


func _fire(cue: TimelineCue, ev: BattleEvent, idx: int) -> void:
	var actor = _b.views.get(ev.source.key)
	var target = _b.views.get(ev.target.key)
	if actor == null or target == null or not is_instance_valid(actor) or not is_instance_valid(target):
		return
	match cue.kind:
		&"travel":
			await _travel(cue, ev, idx, actor, target)
		&"return":
			await _return(actor)
		&"hitstop":
			_b._hit_stop(ev, ev.move, _tier(cue, ev))
		&"shake":
			_shake(cue, ev, target.global_position - actor.global_position)
		&"vfx":
			await _vfx(cue, ev, actor, target)
		&"sfx":
			if cue.name.is_empty():
				_b._sfx_hit(ev, _b._style_for(ev.source, ev.move), ev.move)
			else:
				_b._sfx(cue.name)
		&"flash":
			await target.flash(AnimationResolver.event_context(ev), _b._hit_tier(ev, ev.move)).finished
		&"number":
			_b._show_damage(ev)
		&"camera_shot":
			_b._director.show_actor(ev.source, cue.name if not cue.name.is_empty() else &"attack_track", true, _action, ev.target if ev.target != ev.source else null)
		&"camera_move":
			_camera_move(cue, ev)
		&"trail_on":
			actor.set_trail(true)
		&"trail_off":
			actor.set_trail(false)
		_:
			if not _warned.has(cue.kind):
				_warned[cue.kind] = true
				push_warning("move timeline: unknown cue kind '%s', skipped" % cue.kind)


## Plays the rig's move `cue.name` on the camera, aimed like a camera_shot cue. An unknown name warns once and is skipped.
func _camera_move(cue: TimelineCue, ev: BattleEvent) -> void:
	var rig: CameraRig = _b._director.rig
	var move: CameraMove = rig.move(cue.name) if rig != null else null
	if move == null:
		var warned_key := "camera_move %s" % cue.name
		if not _warned.has(warned_key):
			_warned[warned_key] = true
			push_warning("move timeline: camera_move cue names an unknown move '%s', skipped" % cue.name)
		return
	_b._director.play_move(move, ev.source, _action, ev.target if ev.target != ev.source else null)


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


## Dash toward the target so that the blow lands as the dash ends.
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
	var duration := maxf(left if not is_inf(left) else 0.0, MIN_TRAVEL)
	_b._lunging = actor  # so a move that never reaches its return cue is still walked home
	await actor.move_to(actor.home_position.lerp(target.home_position, fraction), duration, cue.name).finished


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
		_b.fx.play_named_effect(cue.name, target.chest_position())
		return
	var style: EffectStyle = _b._style_for(ev.source, ev.move)
	if style == null:
		return
	var weight := EffectsPlayer.Weight.NORMAL
	if ev.move != null and ev.move.kind == MoveData.Kind.ULTIMATE:
		weight = EffectsPlayer.Weight.ULTIMATE
	elif ev.move != null and ev.move.kind == MoveData.Kind.HEAVY:
		weight = EffectsPlayer.Weight.HEAVY
	await _b.fx.hit(style, actor.muzzle_position(), target.chest_position(), target.global_position, weight, ev.is_crit, float(ev.amount) / maxf(float(ev.target.max_hp), 1.0), false, not _b._wants_impact(ev))

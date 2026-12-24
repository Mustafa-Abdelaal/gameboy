class_name FacePlayer
extends Node
## Moves a fighter's face: a blink that runs by itself, and expressions that follow battle moments
## (hurt on a hit, shout on an ultimate, focused at rest, smile on victory). Which expression plays on
## which moment, and every time in seconds, is data: content/presentation/face_expressions.tres (FaceSet).
##
## The face is bones (brows, lids, lips). The fighter's body clips key those bones too, so the body
## player rewrites the face every frame; this node therefore has its own two AnimationPlayers and is
## ticked by the combatant view right AFTER the body clip advanced (see the hook lines in tick()):
##   expression layer: plays one expression clip, held (re-applied every tick) until the next moment
##   blink layer: only the eyelid bones; runs on top of the expression while a blink plays
## Both players are advanced by hand with the fighter's own step, so a hit-stop or slow-mo holds the
## face too. A fighter whose skin has no FaceSet gets no FacePlayer (create() returns null).

const DATA_PATH := "res://content/presentation/face_expressions.tres"
const EXPRESSION_PLAYER := "FaceExpressionPlayer"
const BLINK := &"blink"
const BLINK_PLAYER := "FaceBlinkPlayer"

var _set: FaceSet
var _expression: AnimationPlayer
var _blink: AnimationPlayer
var _current: StringName = &""
var _hold_left := -1.0   # seconds until the face returns to idle; below 0 = no limit
var _blink_left := 0.0   # seconds until the next blink
var _rng := RandomNumberGenerator.new()
var _held := false  # a `face` cue chose the expression: it stays until the next cue, release(), a hit or a defeat


## Builds the face player for `skin_id` on `model` (the character scene the view added), or returns
## null when the skin has no face data or the model has no body AnimationPlayer. The caller keeps the
## result and calls tick(); the node adds itself under the model.
static func create(model: Node3D, skin_id: StringName) -> FacePlayer:
	var data := load(DATA_PATH) as FaceExpressions
	if data == null or model == null:
		return null
	var face := data.set_for(skin_id)
	if face == null or face.library == null:
		return null
	var body := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if body == null:
		return null
	var fp := FacePlayer.new()
	fp.name = "FacePlayer"
	model.add_child(fp)
	fp._setup(face, body)
	return fp


func _setup(face: FaceSet, body: AnimationPlayer) -> void:
	_set = face
	_expression = _make_player(EXPRESSION_PLAYER, body)
	_blink = _make_player(BLINK_PLAYER, body)
	_rng.randomize()
	_current = &""
	set_expression(_set.idle, true)
	_blink_left = _next_blink_wait()


## A manual AnimationPlayer next to the body one, with the same root, holding the face library.
func _make_player(player_name: String, body: AnimationPlayer) -> AnimationPlayer:
	var p := AnimationPlayer.new()
	p.name = player_name
	body.get_parent().add_child(p)
	p.root_node = body.root_node
	p.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	p.playback_default_blend_time = _set.blend_seconds
	p.add_animation_library(&"", _set.library)
	return p


## A battle moment happened (one of FaceExpressions.MOMENTS). Moments the face set does not list change nothing.
func on_moment(moment: StringName) -> void:
	if _set == null:
		return
	if _held:
		if moment != &"hit" and moment != &"defeat":
			return
		_held = false
	if moment == &"idle":
		set_expression(_set.idle)
	elif _set.moments.has(moment):
		set_expression(StringName(_set.moments[moment]))


## A `face` cue: this expression (its own name or a word of FaceSet.words) from now on. False when the face
## has none for it; then nothing changes. BLINK is one slow blink, now, on top of the face that is there.
func hold(word: StringName) -> bool:
	if word == BLINK:
		return _blink_slowly()
	var id := _set.expression_for(word) if _set != null else &""
	if id == &"":
		return false
	set_expression(id)
	_held = true
	_blink_left = maxf(_blink_left, _set.blink_min_seconds)  # no chance blink into the first moment of a chosen face
	return true


func _blink_slowly() -> bool:
	if _set == null or _set.blink_clip == &"":
		return false
	_blink.stop()
	_blink.play(_set.blink_clip, -1, _set.library.get_animation(_set.blink_clip).length / _set.slow_blink_seconds)
	_blink.advance(0.0)
	_blink_left = maxf(_next_blink_wait(), _set.blink_min_seconds)
	return true


## The battle's own faces take over again. Does nothing when no cue holds the face.
func release() -> void:
	if not _held:
		return
	_held = false
	set_expression(_set.idle)


## Plays one expression now (`instant` skips the fade). It stays until the next moment, or for its
## hold_seconds when the face set gives it some, then the face returns to idle.
func set_expression(id: StringName, instant := false) -> void:
	if _set == null or not _set.library.has_animation(id):
		return
	if id == _current:
		_hold_left = float(_set.hold_seconds.get(id, -1.0))
		return
	_current = id
	_expression.playback_default_blend_time = 0.0 if instant else _set.blend_seconds
	_expression.play(id)
	_hold_left = float(_set.hold_seconds.get(id, -1.0))


## Word of a move form -> the expression that shows it on this face, for tools/anim/watch_move.py.
func words() -> Dictionary[StringName, StringName]:
	return _set.words


## The expression playing now.
func current_expression() -> StringName:
	return _current


## Advance the face by `dt` seconds of the fighter's own clock. Call it right after the body clip advanced
## and before the skeleton's own advance.
func tick(dt: float) -> void:
	if _set == null or dt <= 0.0:
		return
	if _hold_left >= 0.0 and not _held:
		_hold_left -= dt
		if _hold_left < 0.0 and _current != _set.idle:
			set_expression(_set.idle)
	_expression.advance(dt)
	if not _expression.is_playing():
		# A finished clip stops the player, and the body player rewrites the face every frame: put the last pose back.
		_expression.seek(_set.library.get_animation(_current).length, true)
		_expression.advance(0.0)
	_tick_blink(dt)


func _tick_blink(dt: float) -> void:
	if _set.blink_clip == &"":
		return
	if _blink.is_playing():
		_blink.advance(dt)
		return
	var may_blink := not _set.eyes_shut.has(_current) if _held else _set.blink_in.has(_current)
	if not may_blink:
		_blink_left = _next_blink_wait()
		return
	_blink_left -= dt
	if _blink_left <= 0.0:
		_blink.play(_set.blink_clip)
		_blink.advance(0.0)
		_blink_left = _next_blink_wait()


func _next_blink_wait() -> float:
	return _rng.randf_range(_set.blink_min_seconds, _set.blink_max_seconds)

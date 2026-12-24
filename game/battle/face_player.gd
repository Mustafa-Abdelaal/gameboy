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
##
## Speaking (FaceSet.mouth): while one of the hero's own voice files plays, the mouth opening is laid over the
## expression. It follows the sound's clock, not the fighter's, because a line runs on through a hit-stop.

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
## Who speaks now: a function that returns [voice file, seconds into it]. The tests put their own here.
var voice_now := _hub_voice
var _open := 0.0  # how far the mouth is open for the line, 0 to 1
var _speaks := 0.0  # 1 while a line of hers sounds: the expression's own mouth steps back, so the words can be seen
var _mouth_shapes: Array[Array] = []  # [mesh, shape index, strength at fully open]
var _expression_values := PackedFloat32Array()  # what the expression alone gives those shapes, from the last tick()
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
	_find_mouth_shapes(body.get_node(body.root_node))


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
	for i in _mouth_shapes.size():
		_expression_values[i] = (_mouth_shapes[i][0] as MeshInstance3D).get_blend_shape_value(_mouth_shapes[i][1])
	_show_mouth()


## The shapes that speaking touches: the ones that open the mouth, and the expression's own that step back for them.
func _find_mouth_shapes(root: Node) -> void:
	set_process(false)
	if _set.mouth == null or _set.mouth.timings == null:
		return
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.get_blend_shape_count():
			var shape := StringName(mesh.mesh.get_blend_shape_name(i))
			var strength: float = _set.mouth.open_shapes.get(shape, 0.0)
			if strength > 0.0 or shape.begins_with(_set.mouth.mouth_prefix):
				_mouth_shapes.append([mesh, i, strength])
	_expression_values.resize(_mouth_shapes.size())
	process_mode = Node.PROCESS_MODE_ALWAYS  # the sound does not stop in a pause either
	set_process(not _mouth_shapes.is_empty())


func _process(delta: float) -> void:
	speak(delta)


## Moves the mouth to where the voice line is now. A line that ended or was cut off closes it.
func speak(delta: float) -> void:
	var line: Array = voice_now.call()
	var before := [_open, _speaks]
	var step := delta / _set.mouth.close_seconds
	if _set.mouth.timings.sounds_at(line[0], line[1]):
		_open = _set.mouth.timings.open_at(line[0], line[1])
		_speaks = move_toward(_speaks, 1.0, step)
	else:
		_open = move_toward(_open, 0.0, step)
		_speaks = move_toward(_speaks, 0.0, step)
	if before != [_open, _speaks]:
		_show_mouth()


func _show_mouth() -> void:
	var share := lerpf(1.0, _set.mouth.keep_expression, _speaks) if _set.mouth != null else 1.0
	for i in _mouth_shapes.size():
		var value := _expression_values[i] * share + float(_mouth_shapes[i][2]) * _open  # tune-ok
		(_mouth_shapes[i][0] as MeshInstance3D).set_blend_shape_value(_mouth_shapes[i][1], clampf(value, -1.0, 1.0))


static func _hub_voice() -> Array:
	var hub := AudioHub.existing()
	return [hub.voice_path(), hub.voice_seconds()] if hub != null else ["", 0.0]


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

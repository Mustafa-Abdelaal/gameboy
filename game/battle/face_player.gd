class_name FacePlayer
extends Node
## Moves a fighter's face: a blink that runs by itself, and expressions that follow battle moments
## (hurt on a hit, shout on an ultimate, focused at rest, smile on victory). Which expression plays on
## which moment, and every time in seconds, is data: content/presentation/face_expressions.tres (FaceSet).
##
## A face is made of channels: one face shape, one face bone or one shader setting each. The player reads the
## expression clips itself and writes every channel every tick. On a new expression each channel goes from the
## value it shows now to the new clip on its own S curve, with the delay and travel time of its part of the
## face (lids, brows, mouth, gaze; FaceSet.parts and FacePace). A blink is laid over that and moves the lids only.
## Welt's face is bones that his body clips key too, so the body player rewrites them every frame: the combatant
## view ticks the face right AFTER the body clip advanced. The face runs on the fighter's own step, so a hit-stop
## or slow-mo holds it. A change with no travel time (pain) is written on the spot and does not wait for a tick.
## A fighter whose skin has no FaceSet gets no FacePlayer (create() returns null).
##
## Speaking (FaceSet.mouth): while one of the hero's own voice files plays, the mouth opening is laid over the
## expression. It follows the sound's clock, not the fighter's, because a line runs on through a hit-stop.

const DATA_PATH := "res://content/presentation/face_expressions.tres"
const BLINK := &"blink"
const FRAMES_PER_SECOND := 60.0  # tune-ok


## One face shape, face bone or shader setting.
class Channel:
	var node: Node3D
	var type: Animation.TrackType
	var key: StringName  # shape name, bone name or the property to set
	var index: int       # shape or bone index
	var part: StringName
	var tracks: Dictionary = {}  # expression id -> its track in that clip
	var from: Variant    # what showed when the last change began
	var shown: Variant   # what the expression gives now, before blink and speaking
	var blink_to: Variant = null  # where a blink takes it; null = the blink leaves it alone
	var base: Variant    # a bone's pose as the body gave it, before this face wrote over it
	var wrote: Variant   # what this face last put on the bone
	var mouth_open := 0.0  # strength when speaking with the mouth fully open
	var is_mouth := false  # the expression's own mouth: it steps back while a line sounds
	var follow := 0.0  # a lid that follows the gaze: added on top, never part of `shown`
	var follow_most := 0.0  # the follow may not raise it above this; 0 = no limit


var _set: FaceSet
var _channels: Array[Channel] = []
var _current: StringName = &""
var _pace: FacePace
var _since := 0.0        # seconds since the last change
var _strength := 1.0
var _look: StringName = &""
var _hold_left := -1.0   # seconds until the face returns to idle; below 0 = no limit
var _blink_left := 0.0   # seconds until the next blink
var _blink_at := -1.0    # seconds into the blink that runs; below 0 = none
var _blink_scale := 1.0  # a slow blink stretches the same blink
var _lids := 0.0         # how far the blink has the eyes shut now, 0 to 1
var _changes := 0  # counts the changes of expression
var _contacts: Array[float] = []  # seconds until each blow the fighter waits for (below 0: it has passed)
var _swinging := false
var _rng := RandomNumberGenerator.new()
## Who speaks now: a function that returns [voice file, seconds into it]. The tests put their own here.
var voice_now := _hub_voice
var _open := 0.0  # how far the mouth is open for the line, 0 to 1
var _speaks := 0.0  # 1 while a line of hers sounds: the expression's own mouth steps back, so the words can be seen
var _held := false  # a `face` cue chose the expression: it stays until the next cue, release(), a hit or a defeat


## Builds the face player for `skin_ids` (SkinData.lineage_ids()) on `model` (the character scene the view added), or returns
## null when the skin has no face data or the model has no body AnimationPlayer. The caller keeps the
## result and calls tick(); the node adds itself under the model.
static func create(model: Node3D, skin_ids: Array[StringName]) -> FacePlayer:
	var data := load(DATA_PATH) as FaceExpressions
	if data == null or model == null:
		return null
	var face := data.set_for_any(skin_ids)
	if face == null or face.library == null:
		return null
	var body := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if body == null:
		return null
	var fp := FacePlayer.new()
	fp.name = "FacePlayer"
	model.add_child(fp)
	fp._setup(face, body.get_node(body.root_node))
	return fp


func _setup(face: FaceSet, root: Node) -> void:
	_set = face
	_find_channels(root)
	_rng.randomize()
	_blink_left = _rng.randf_range(0.0, _set.blink_max_seconds)  # every fighter starts at its own point
	set_expression(_set.idle, true)
	set_process(false)
	if _set.mouth != null and _set.mouth.timings != null:
		process_mode = Node.PROCESS_MODE_ALWAYS  # the sound does not stop in a pause either
		set_process(_channels.any(func(c: Channel) -> bool: return c.is_mouth or c.mouth_open > 0.0))


## Every channel any expression keys, found once.
func _find_channels(root: Node) -> void:
	var found := {}  # track path and type -> Channel, or null when the model has no such thing
	for id in _set.library.get_animation_list():
		var anim := _set.library.get_animation(id)
		for t in anim.get_track_count():
			var path := anim.track_get_path(t)
			var key := [path, anim.track_get_type(t)]
			if not found.has(key):
				found[key] = _make_channel(root, path, anim.track_get_type(t))
				if found[key] != null:
					_channels.append(found[key])
			if found[key] != null:
				(found[key] as Channel).tracks[id] = t
	if _set.blink_clip != &"" and _set.library.has_animation(_set.blink_clip):
		_find_blink()


func _make_channel(root: Node, path: NodePath, type: Animation.TrackType) -> Channel:
	var node := root.get_node_or_null(NodePath(String(path.get_concatenated_names()))) as Node3D
	if node == null:
		return null
	var c := Channel.new()
	c.node = node
	c.type = type
	c.key = StringName(path.get_concatenated_subnames())
	var name_of := FaceSet.channel_of(path)
	c.part = _set.part_of(name_of)
	match type:
		Animation.TYPE_BLEND_SHAPE:
			c.index = (node as MeshInstance3D).find_blend_shape_by_name(c.key)
			if _set.mouth != null:
				c.mouth_open = _set.mouth.open_shapes.get(c.key, 0.0)
				c.is_mouth = String(c.key).begins_with(_set.mouth.mouth_prefix)
		Animation.TYPE_VALUE:
			c.index = 0
		_:
			c.index = (node as Skeleton3D).find_bone(c.key)
	if c.index < 0:
		return null
	c.shown = _rest_of(c)
	c.from = c.shown
	return c


## Where the blink takes each channel: its own lids to the blink clip's most shut moment, the other lid
## shapes to nothing. Bones the blink clip leaves out stay as the expression has them.
func _find_blink() -> void:
	var anim := _set.library.get_animation(_set.blink_clip)
	var times := {}
	for t in anim.get_track_count():
		for k in anim.track_get_key_count(t):
			times[anim.track_get_key_time(t, k)] = true
	var shut_time := 0.0
	var most := 0.0
	for time: float in times:
		var moved := 0.0
		for c in _channels:
			if c.tracks.has(_set.blink_clip):
				moved += _distance(_sample(anim, c, _set.blink_clip, time), _sample(anim, c, _set.blink_clip, 0.0))
		if moved > most:
			most = moved
			shut_time = time
	for c in _channels:
		var shape := c.type == Animation.TYPE_BLEND_SHAPE or c.type == Animation.TYPE_VALUE
		if c.tracks.has(_set.blink_clip):
			var shut: Variant = _sample(anim, c, _set.blink_clip, shut_time)
			if not shape or not is_zero_approx(shut):
				c.blink_to = shut
				continue
		if shape and c.part == &"lids":
			c.blink_to = 0.0


static func _distance(a: Variant, b: Variant) -> float:
	match typeof(a):
		TYPE_VECTOR3: return (a as Vector3).distance_to(b)
		TYPE_QUATERNION: return (a as Quaternion).angle_to(b)
	return absf(float(a) - float(b))


static func _sample(anim: Animation, c: Channel, id: StringName, time: float) -> Variant:
	var t: int = c.tracks[id]
	match c.type:
		Animation.TYPE_BLEND_SHAPE: return anim.blend_shape_track_interpolate(t, time)
		Animation.TYPE_POSITION_3D: return anim.position_track_interpolate(t, time)
		Animation.TYPE_ROTATION_3D: return anim.rotation_track_interpolate(t, time)
		Animation.TYPE_SCALE_3D: return anim.scale_track_interpolate(t, time)
	return float(anim.value_track_interpolate(t, time))


## What a channel shows when nothing keys it: no shape, or the bone as the body has it. A body that did not
## move since the last write (a hit-stop) still shows this face's own pose, so the body's last one is kept.
func _rest_of(c: Channel) -> Variant:
	var pose: Variant
	match c.type:
		Animation.TYPE_POSITION_3D: pose = (c.node as Skeleton3D).get_bone_pose_position(c.index)
		Animation.TYPE_ROTATION_3D: pose = (c.node as Skeleton3D).get_bone_pose_rotation(c.index)
		Animation.TYPE_SCALE_3D: pose = (c.node as Skeleton3D).get_bone_pose_scale(c.index)
		_: return 0.0
	if c.wrote == null or pose != c.wrote:  # exact: the body may move a bone by almost nothing
		c.base = pose
	return c.base


## What the current expression wants of a channel now, at the cue's strength.
func _target(c: Channel) -> Variant:
	var value: Variant
	if c.tracks.has(_current):
		var anim := _set.library.get_animation(_current)
		value = _sample(anim, c, _current, minf(_since, anim.length))
	else:
		value = _rest_of(c)
	if _strength >= 1.0:
		return value
	var rest: Variant = _sample(_set.library.get_animation(_set.rest_clip), c, _set.rest_clip, 0.0) if c.tracks.has(_set.rest_clip) else _rest_of(c)
	return _mix(rest, value, _strength)


static func _mix(a: Variant, b: Variant, w: float) -> Variant:
	match typeof(a):
		TYPE_VECTOR3: return (a as Vector3).lerp(b, w)
		TYPE_QUATERNION: return (a as Quaternion).slerp(b, w)
	return lerpf(a, b, w)


## Moves every channel to where the change is `_since` seconds after it began, and writes it.
func _apply() -> void:
	for c in _channels:
		var wait := 0.0
		var travel := 0.0
		if _pace != null:
			wait = _pace.delay_of(c.part) / FRAMES_PER_SECOND
			travel = _pace.travel_of(c.part) / FRAMES_PER_SECOND
		if travel <= 0.0 and _since >= wait:
			c.shown = _target(c)
		else:
			var x := clampf((_since - wait) / travel, 0.0, 1.0) if travel > 0.0 else 0.0
			var w := smoothstep(0.0, 1.0, x)  # x*x*(3-2*x)
			c.shown = _mix(c.from, _target(c), w) if w > 0.0 else c.from
		_write(c)


## Puts a channel on the model: the expression, then the blink, then speaking.
func _write(c: Channel) -> void:
	var value: Variant = c.shown
	if _lids > 0.0 and c.blink_to != null:
		value = _mix(value, c.blink_to, _lids)
	if c.follow != 0.0:
		var followed := float(value) + c.follow * (1.0 - _lids)
		if c.follow_most > 0.0 and c.follow > 0.0:
			followed = minf(followed, maxf(float(value), c.follow_most))
		value = followed
	_rest_of(c)  # notes the body's pose of a bone before it is written over
	c.wrote = value
	match c.type:
		Animation.TYPE_BLEND_SHAPE:
			if _set.mouth != null and (c.is_mouth or c.mouth_open > 0.0):
				var share := lerpf(1.0, _set.mouth.keep_expression, _speaks)
				value = clampf(float(value) * share + c.mouth_open * _open, -1.0, 1.0)  # tune-ok
			(c.node as MeshInstance3D).set_blend_shape_value(c.index, value)
		Animation.TYPE_VALUE:
			# on or off: the eye is shut, or it is not
			c.node.set(c.key, 1.0 if float(value) >= _set.eye_shut_from else 0.0)
		Animation.TYPE_POSITION_3D:
			(c.node as Skeleton3D).set_bone_pose_position(c.index, value)
		Animation.TYPE_ROTATION_3D:
			(c.node as Skeleton3D).set_bone_pose_rotation(c.index, value)
		Animation.TYPE_SCALE_3D:
			(c.node as Skeleton3D).set_bone_pose_scale(c.index, value)


## A battle moment happened (one of FaceExpressions.MOMENTS). Moments the face set does not list change nothing.
func on_moment(moment: StringName) -> void:
	if _set == null:
		return
	if moment == &"hit_heavy" and not _set.moments.has(moment):
		moment = &"hit"
	if _held:
		if moment != &"hit" and moment != &"hit_heavy" and moment != &"defeat":
			return
		_held = false
		_look = &""
	if moment == &"idle":
		set_expression(_set.idle)
	elif _set.moments.has(moment):
		set_expression(StringName(_set.moments[moment]))


## A `face` cue: this expression (its own name or a word of FaceSet.words) from now on. False when the face
## has none for it; then nothing changes. BLINK is one slow blink, now, on top of the face that is there.
## `cut`: there at once, for a camera cut. `strength`: how much of the expression, FaceSet.min_strength to 1.
## `look`: where the eyes should go (one of TimelineCue.LOOKS), for the gaze layer.
func hold(word: StringName, cut := false, strength := 1.0, look: StringName = &"") -> bool:
	if word == BLINK:
		return _blink_slowly()
	var id := _set.expression_for(word) if _set != null else &""
	if id == &"":
		return false
	set_expression(id, cut, clampf(strength, _set.min_strength, 1.0))
	_held = true
	_look = look
	_blink_left = maxf(_blink_left, _set.blink_min_seconds)  # no chance blink into the first moment of a chosen face
	return true


func _blink_slowly() -> bool:
	if _set == null or _set.blink_clip == &"":
		return false
	_blink_scale = _set.slow_blink_seconds / _blink_length()
	_blink_at = 0.0
	_blink_left = maxf(_next_blink_wait(), _set.blink_min_seconds)
	return true


## The battle's own faces take over again. Does nothing when no cue holds the face.
func release() -> void:
	if not _held:
		return
	_held = false
	_look = &""
	set_expression(_set.idle)


## Changes to one expression (`instant`: at once, else at its pace). It stays until the next moment, or for its
## hold_seconds when the face set gives it some, then the face returns to idle. Asking for the face that is on
## changes nothing, unless it is one that snaps in: a second hit starts the pain again.
func set_expression(id: StringName, instant := false, strength := 1.0) -> void:
	if _set == null or not _set.library.has_animation(id):
		return
	var next := _set.pace_between(_current, id)
	var cut := instant or next == null or next.is_cut()
	_hold_left = float(_set.hold_seconds.get(id, -1.0))
	if id == _current and is_equal_approx(strength, _strength) and not cut:
		return
	for c in _channels:
		c.from = c.shown
	_current = id
	_changes += 1
	_strength = strength
	_pace = null if cut else next
	_since = 0.0
	if cut:
		_blink_at = -1.0
		_lids = 0.0
		_apply()


## Word of a move form -> the expression that shows it on this face, for tools/anim/watch_move.py.
func words() -> Dictionary[StringName, StringName]:
	return _set.words


## The expression playing now.
func current_expression() -> StringName:
	return _current


## Seconds of the fighter's clock since the face last changed.
func since_change() -> float:
	return _since


## True while a `face` cue holds the face.
func is_held() -> bool:
	return _held


## Where the holding cue wants the eyes, empty when it says nothing.
func look_wanted() -> StringName:
	return _look


## True while a blink moves the lids.
func is_blinking() -> bool:
	return _blink_at >= 0.0


## The face data this player runs on.
func face_set() -> FaceSet:
	return _set


## Goes up with every change of expression.
func change_count() -> int:
	return _changes


## How much of the last change's expression was asked for, 0 to 1.
func strength() -> float:
	return _strength


## True when the last change was there at once (a cut, or pain).
func was_cut() -> bool:
	return _pace == null


## How far one part (FaceSet.PARTS) has travelled into the current expression, 0 to 1 on its S curve.
func part_weight(part: StringName) -> float:
	if _pace == null:
		return 1.0
	var wait := _pace.delay_of(part) / FRAMES_PER_SECOND
	var travel := _pace.travel_of(part) / FRAMES_PER_SECOND
	if travel <= 0.0:
		return 1.0 if _since >= wait else 0.0
	return smoothstep(0.0, 1.0, (_since - wait) / travel)


## Starts a blink now, when one is allowed here. False when none is.
func blink_now() -> bool:
	if _blink_at >= 0.0:
		return true
	if _set == null or _set.blink_clip == &"" or not _may_blink() or _swinging or near_contact(_blink_length()):
		return false
	_blink_at = 0.0
	_blink_scale = 1.0
	_blink_left = _next_blink_wait()
	return true


func is_swinging() -> bool:
	return _swinging


## Lays the lid follow of a gaze `pitch_degrees` up (below 0: down) over the lid shapes of `rules`
## (FaceGaze.lid_follow). The expression under it is not changed.
func follow_lids(pitch_degrees: float, rules: Dictionary[StringName, Vector3]) -> void:
	for c in _channels:
		if c.type != Animation.TYPE_BLEND_SHAPE or not rules.has(c.key):
			continue
		var rule := rules[c.key]
		var add := rule.x * maxf(-pitch_degrees, 0.0) + rule.y * maxf(pitch_degrees, 0.0)
		if add == c.follow:
			continue
		c.follow = add
		c.follow_most = rule.z
		_write(c)


## Blinks come from this seed on, for tests.
func seed_blinks(value: int) -> void:
	_rng.seed = value
	_blink_at = -1.0
	_lids = 0.0
	_blink_left = _rng.randf_range(0.0, _set.blink_max_seconds)


## Blows are coming in so many seconds of the fighter's clock: no blink around them.
func expect_contacts(seconds_until: PackedFloat32Array) -> void:
	_contacts.assign(Array(seconds_until))


## While an attack swings, no blink starts.
func set_swinging(on: bool) -> void:
	_swinging = on


## Advance the face by `dt` seconds of the fighter's own clock. Call it right after the body clip advanced
## and before the skeleton's own advance.
func tick(dt: float) -> void:
	if _set == null or dt <= 0.0:
		return
	_since += dt
	if _hold_left >= 0.0 and not _held:
		_hold_left -= dt
		if _hold_left < 0.0 and _current != _set.idle:
			set_expression(_set.idle)
	_tick_blink(dt)
	_apply()


func _process(delta: float) -> void:
	speak(delta)


## Moves the mouth to where the voice line is now. A line that ended or was cut off closes it.
func speak(delta: float) -> void:
	var line: Array = voice_now.call()
	var open_before := _open
	var speaks_before := _speaks
	var step := delta / _set.mouth.close_seconds
	if _set.mouth.timings.sounds_at(line[0], line[1]):
		_open = _set.mouth.timings.open_at(line[0], line[1])
		_speaks = move_toward(_speaks, 1.0, step)
	else:
		_open = move_toward(_open, 0.0, step)
		_speaks = move_toward(_speaks, 0.0, step)
	if open_before != _open or speaks_before != _speaks:
		for c in _channels:
			if c.is_mouth or c.mouth_open > 0.0:
				_write(c)


static func _hub_voice() -> Array:
	var hub := AudioHub.existing()
	return [hub.voice_path(), hub.voice_seconds()] if hub != null else ["", 0.0]


func _blink_length() -> float:
	return (_set.blink_close_frames + _set.blink_shut_frames + _set.blink_open_frames) / FRAMES_PER_SECOND


## True when something `length` seconds long that starts now would reach into the quiet frames around a blow.
func near_contact(length: float) -> bool:
	var before := _set.blink_frames_before_contact / FRAMES_PER_SECOND + length
	var after := _set.blink_frames_after_contact / FRAMES_PER_SECOND
	for left in _contacts:
		if left <= before and left >= -after:
			return true
	return false


func _tick_blink(dt: float) -> void:
	for i in _contacts.size():
		_contacts[i] -= dt
	if _set.blink_clip == &"":
		return
	if _blink_at >= 0.0:
		_blink_at += dt
		var close := _set.blink_close_frames / FRAMES_PER_SECOND * _blink_scale
		var shut := _set.blink_shut_frames / FRAMES_PER_SECOND * _blink_scale
		var open := _set.blink_open_frames / FRAMES_PER_SECOND * _blink_scale
		if _blink_at >= close + shut + open:
			_blink_at = -1.0
			_lids = 0.0
		elif _blink_at < close:
			_lids = smoothstep(0.0, 1.0, _blink_at / close)
		else:
			_lids = 1.0 - smoothstep(0.0, 1.0, maxf(_blink_at - close - shut, 0.0) / open)
		return
	if not _may_blink():
		_blink_left = _next_blink_wait()
		return
	_blink_left -= dt
	if _blink_left <= 0.0 and not _swinging and not near_contact(_blink_length()):  # held back: it comes right after
		_blink_at = 0.0
		_blink_scale = 1.0
		_blink_left = _next_blink_wait()


func _may_blink() -> bool:
	return not _set.eyes_shut.has(_current) if _held else _set.blink_in.has(_current)


func _next_blink_wait() -> float:
	return _rng.randf_range(_set.blink_min_seconds, _set.blink_max_seconds)

class_name CompanionView
extends Node3D
## The companion of a skin (SkinData.companion): the figure that stands beside or behind its hero through the whole fight,
## or only while a move uses it (CompanionLook.only_in_moves).
## A child of the hero's CombatantView, so it walks, turns, hides and pops in with them, and it lives on their clock: a
## hit-stop or a slow cue on the hero holds the companion too. It comes the first time its hero is on the stage, flinches
## when they are hurt, leaves when they fall and comes back when they stand up again. It has no collision: a click goes
## to the fighters behind it.

enum State { AWAY, COMING, HERE, LEAVING }

var look: CompanionLook
var config: CompanionConfig
var body: CompanionBody
var state := State.COMING

var _hero: CombatantView
var _only_in_moves := false
var _gone := 1.0  # its coming and leaving: 0 here .. 1 away
var _veil := 0.0  # the same, for being in a camera's way
var _in_the_way := false
var _hurt_left := 0.0  # seconds of the hurt clip still to play
var _hover := 0.0
# What a `companion` cue lets it do now (perform):
var _path: CompanionPath  # null = nothing, it stands at its hero's side
var _performance := 0
var _clock := Callable()
var _target: CombatantView
var _middle_of_all: Vector3
var _extra := 0.0
var _tall := 0.0
var _blink := 0.0  # 1 = gone, while it changes its place out of sight
var _frame := 0.0
var _clip_line := -1
var _held := 0.0  # frames a hit-stop took from the clip of that line: it goes on where it was held


static func create(hero: CombatantView, from: CompanionLook, shared: CompanionConfig) -> CompanionView:
	var view := CompanionView.new()
	view.name = "Companion"
	view.look = from
	view.config = shared
	view._hero = hero
	view.body = CompanionBody.create(from)
	view.add_child(view.body)
	view.body.set_gone(1.0)
	view._only_in_moves = from.only_in_moves
	if from.only_in_moves:
		view.state = State.AWAY
	view._stand()
	return view


## One frame on the hero's clock (CombatantView.tick, which does not call it while a hit-stop holds them).
func tick(delta: float) -> void:
	if state == State.AWAY:
		return
	if not is_visible_in_tree():
		if _only_in_moves and _path == null:  # nobody sees it leave: no rest of it when its hero shows again
			_gone = 1.0
			state = State.AWAY
			body.set_gone(1.0)
		return
	match state:
		State.COMING:
			_gone = maxf(_gone - delta / look.appear_seconds, 0.0)
			if _gone <= 0.0:
				state = State.HERE
		State.LEAVING:
			_gone = minf(_gone + delta / look.leave_seconds, 1.0)
			if _gone >= 1.0:
				state = State.AWAY
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	_hover += delta
	if _path != null and is_performing(_performance):
		_veil = move_toward(_veil, 0.0, delta / config.veil_seconds)  # what it does is what the cameras are here for
		_perform(delta)
		body.set_gone(maxf(maxf(_gone, _blink), _veil))
		return
	_stand()
	_look_out(delta)
	body.set_gone(maxf(_gone, _veil))
	body.show_clip(_clip(), delta, config.clip_blend)


## The clip of what it does now.
func _clip() -> StringName:
	var clip := look.idle_clip
	if state == State.LEAVING:
		clip = look.leave_clip
	elif _hurt_left > 0.0:
		clip = look.hurt_clip
	elif state == State.COMING:
		clip = look.appear_clip
	return clip if not clip.is_empty() else look.idle_clip


## At its place at the hero's side. The hero looks along -Z, a model along +Z.
func _stand() -> void:
	position = _home()
	rotation = _home_turn()


func _home() -> Vector3:
	var up := sin(_hover / look.hover_seconds * TAU) * look.hover_height if look.hover_height > 0.0 else 0.0
	return look.place + Vector3.UP * up + _hero.path_offset_local()


func _home_turn() -> Vector3:
	return Vector3(0.0, PI + deg_to_rad(look.turn_degrees), 0.0)


## Dissolves while it stands between the camera and its hero, or right before the camera.
func _look_out(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var far := config.clear_again if _in_the_way else 1.0
		_in_the_way = blocks(camera.global_position, _hero.chest_position(), middle(), config.clear_distance * far, config.camera_distance * far)
	_veil = move_toward(_veil, 1.0 if _in_the_way else 0.0, delta / config.veil_seconds)


## True when something at `at` is nearer than `clear` to the line from `eye` to `hero`, in front of the hero, or nearer than `near` to `eye`.
static func blocks(eye: Vector3, hero: Vector3, at: Vector3, clear: float, near: float) -> bool:
	if at.distance_to(eye) < near:
		return true
	var line := hero - eye
	var share := (at - eye).dot(line) / maxf(line.length_squared(), near * near)
	return share > 0.0 and share < 1.0 and at.distance_to(eye + line * share) < clear


## Its chest, in the world: as high above its feet as the hero's is above theirs.
func middle() -> Vector3:
	return global_position + Vector3.UP * (_hero.chest_position().y - _hero.global_position.y) * look.scale


## The hero was hurt.
func hurt() -> void:
	if state in [State.AWAY, State.LEAVING] or _path != null or look.hurt_clip.is_empty() or body.anim == null:
		return
	_hurt_left = body.length_of(look.hurt_clip)
	body.start_over(look.hurt_clip)


## The hero fell. One who never came (a fallen hero at the start of a wave) stays away.
func leave() -> void:
	stop()
	_hurt_left = 0.0
	state = State.AWAY if _gone >= 1.0 else State.LEAVING


## A menu shows its hero with it, also one that only comes in moves.
func stay_shown() -> void:
	_only_in_moves = false
	come_back()


## The hero stands again. One that only comes in moves waits for the next.
func come_back() -> void:
	if not _only_in_moves and state in [State.AWAY, State.LEAVING]:
		state = State.COMING


## Lets it do what a `companion` cue's lines say. `clock` gives the frame it is now, counted from the hit. `extra` is how much
## further off than a human the enemy's front is, `tall` its height, `middle` the middle of all the move's enemies.
## Returns the number to ask `is_performing` with. A performance that still runs is dropped.
func perform(path: CompanionPath, clock: Callable, target: CombatantView, middle_of_all: Vector3, extra: float, tall: float) -> int:
	_path = path
	_clock = clock
	_target = target
	_middle_of_all = middle_of_all
	_extra = extra
	_tall = tall
	_hurt_left = 0.0
	_clip_line = -1
	_performance += 1
	if _only_in_moves and state in [State.AWAY, State.LEAVING]:
		state = State.COMING
	return _performance


## True until the last line is over. Asked by the battle, which waits for it, also while nobody ticks the companion.
func is_performing(id: int) -> bool:
	if _path == null or id != _performance:
		return false
	if is_instance_valid(_target) and float(_clock.call()) < _path.last_end:
		return true
	stop()
	return false


## Back at the hero's side at once: the move is over or was broken off. One that only comes in moves then leaves.
func stop() -> void:
	if _path != null:
		_path = null
		_blink = 0.0
		_stand()
	if _only_in_moves and state in [State.COMING, State.HERE]:
		state = State.LEAVING


func _perform(delta: float) -> void:
	var frame := clampf(_clock.call(), _path.frames[0], _path.last_end)
	var i := _path.line_at(frame)
	var share := clampf((frame - _path.frames[i]) / (_path.end_of(i) - _path.frames[i]), 0.0, 1.0)
	var way := 1.0
	var up := 0.0
	_blink = 0.0
	match _path.verbs[i]:
		&"go":
			way = smoothstep(0.0, 1.0, share)
		&"rush":
			way = pow(share, config.rush_power)
		&"leap":
			way = share
			up = sin(share * PI) * config.leap_height
		&"blink":
			way = roundf(share)
			_blink = sin(share * PI)  # gone in the middle, when it changes its place
	var from := _place_of(_path.place_before(i), _path.metres[i - 1] if i > 0 else -1.0)
	var to := _place_of(_path.places[i], _path.metres[i])
	global_position = from.origin.lerp(to.origin, way) + Vector3.UP * up
	global_rotation = Vector3(0.0, lerp_angle(from.basis.get_euler().y, to.basis.get_euler().y, way), 0.0)
	var line := _path.clip_line_at(frame)
	if line != _clip_line:
		_clip_line = line
		_held = 0.0
	elif frame > 0.0 and _frame >= 0.0:
		_held = maxf(_held + frame - _frame - delta * ClipWords.FPS, 0.0)
	_frame = frame
	var clip := look.idle_clip
	var at := -1.0
	if line >= 0 and not body.clip_named(_path.clips[line].name).is_empty():
		var words := _path.clips[line]
		var length := body.length_of(words.name)
		var second := words.second_at(frame - _held, _path.frames[line], length, body.loops(words.name))
		if body.loops(words.name) or second < length:  # one that has run out makes room for the idle clip
			clip = words.name
			at = second
	body.show_clip(clip, delta, config.clip_blend, at)


## Where a place of a line is now, and which way it looks there: at the enemy, at home the hero's way.
func _place_of(place: StringName, metres: float) -> Transform3D:
	var home := _hero.global_transform * Transform3D(Basis.from_euler(_home_turn()), _home())
	if place == CompanionPath.HOME:
		return home
	var enemy := _target.home_position
	var hero := _hero.global_position + _hero.path_offset()
	# A fighter looks along its -Z.
	var ahead := ahead_of(_hero.home_position, enemy, -_hero.global_basis.z, _target == _hero, place)
	var spot := enemy
	var facing := ahead
	match place:
		&"front_of_target":
			spot -= ahead * (_or(metres, config.strike_distance) + _extra)
		&"behind_target":
			spot += ahead * (_or(metres, config.strike_distance) + _extra)
			facing = -ahead
		&"above_target":
			spot += Vector3.UP * (_tall + _or(metres, config.above_height))
		&"between_enemies":
			spot = _middle_of_all
		&"front_of_hero":
			spot = hero + ahead * _or(metres, config.beside_distance)
		&"beside_hero":
			var right := ahead.cross(Vector3.UP)
			spot = hero + right * _or(metres, config.beside_distance) * (-1.0 if look.place.x < 0.0 else 1.0)
	return Transform3D(Basis.from_euler(Vector3(0.0, atan2(facing.x, facing.z), 0.0)), spot)


## The flat direction the places are measured along: from the hero to the target. A move on the hero himself has no
## such line, so his own `forward` is used, turned about for the target places: the companion stands before him, facing him.
static func ahead_of(from: Vector3, to: Vector3, forward: Vector3, on_himself: bool, place: StringName) -> Vector3:
	var flat := Vector3(1.0, 0.0, 1.0)
	if not on_himself:
		return ((to - from) * flat).normalized()
	var ahead := (forward * flat).normalized()
	return -ahead if place in [&"front_of_target", &"behind_target"] else ahead


static func _or(metres: float, usual: float) -> float:
	return metres if metres >= 0.0 else usual

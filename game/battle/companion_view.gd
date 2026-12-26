class_name CompanionView
extends Node3D
## The companion of a skin (SkinData.companion): the figure that stands beside or behind its hero through the whole fight.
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
var _gone := 1.0  # its coming and leaving: 0 here .. 1 away
var _veil := 0.0  # the same, for being in a camera's way
var _in_the_way := false
var _hurt_left := 0.0  # seconds of the hurt clip still to play
var _hover := 0.0


static func create(hero: CombatantView, from: CompanionLook, shared: CompanionConfig) -> CompanionView:
	var view := CompanionView.new()
	view.name = "Companion"
	view.look = from
	view.config = shared
	view._hero = hero
	view.body = CompanionBody.create(from)
	view.add_child(view.body)
	view.body.set_gone(1.0)
	view._stand()
	return view


## One frame on the hero's clock (CombatantView.tick, which does not call it while a hit-stop holds them).
func tick(delta: float) -> void:
	if state == State.AWAY or not is_visible_in_tree():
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
	var up := sin(_hover / look.hover_seconds * TAU) * look.hover_height if look.hover_height > 0.0 else 0.0
	position = look.place + Vector3.UP * up + _hero.path_offset_local()
	rotation = Vector3(0.0, PI + deg_to_rad(look.turn_degrees), 0.0)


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
	if state in [State.AWAY, State.LEAVING] or look.hurt_clip.is_empty() or body.anim == null:
		return
	_hurt_left = body.length_of(look.hurt_clip)
	body.start_over(look.hurt_clip)


## The hero fell. One who never came (a fallen hero at the start of a wave) stays away.
func leave() -> void:
	_hurt_left = 0.0
	state = State.AWAY if _gone >= 1.0 else State.LEAVING


## The hero stands again.
func come_back() -> void:
	if state in [State.AWAY, State.LEAVING]:
		state = State.COMING

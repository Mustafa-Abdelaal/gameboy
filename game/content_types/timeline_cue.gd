class_name TimelineCue
extends Resource
## One thing that fires during a move (spec 07 job 3): a dash, a hit-stop, a shake, a sound...
## `frame` counts from the contact of the hit the scope picks (negative = before the blow), at
## the timeline's fps. What `kind` does is in CuePlayer; the params below are shared by all kinds
## and each kind reads only the ones it needs.

enum Scope {
	MOVE,      ## once per move, timed from the first hit's contact
	EACH_HIT,  ## at every hit's contact
	LAST_HIT,  ## what the blow itself does (BLOW_KINDS): at the last hit that really lands on that target; the rest: once, at the move's planned final contact
	FIRST_HIT, ## only at the first hit's contact (a `hits_in_turn` move's cues between its two rounds of blows)
}

## The name of a music cue.
const MUSIC_OUT: StringName = &"out"

## The kinds CuePlayer can run. Anything else is skipped with one warning (validator: a warning too).
const KINDS: Array[StringName] = [&"travel", &"return", &"hitstop", &"shake", &"vfx", &"sfx", &"flash", &"number", &"camera_shot", &"camera_move", &"trail_on", &"trail_off", &"tell",
		&"charge", &"burst", &"overlay", &"banner", &"hud", &"duck", &"swing", &"takeover", &"clip", &"fx_schedule",
		&"path", &"speed", &"hide", &"show", &"react", &"finisher",
		&"face", &"prop", &"impact", &"light", &"dim", &"gust", &"set", &"lights_up", &"look", &"jolt", &"wear", &"blade", &"steer", &"companion", &"music", &"circuits", &"world_stop"]

## The kinds that make up an ultimate's opening. They need no target, and only the opening of a timeline
## with `hits_in_turn` plays them.
const OPENING_KINDS: Array[StringName] = [&"charge", &"burst", &"overlay", &"banner", &"hud", &"duck", &"swing", &"takeover", &"clip"]

## Where a `face` cue may send the eyes (the gaze layer reads it).
const LOOKS: Array[StringName] = [&"target", &"camera", &"away", &"down", &"ahead"]

## The names a kind accepts, as a pair where the second undoes the first. Any other kind takes any name.
const PAIRS := {
	&"overlay": [&"in", &"out"],
	&"banner": [&"in", &"out"],
	&"hud": [&"hide", &"show"],
	&"duck": [&"on", &"off"],
}

## The name of a look cue whose head turns to the player: to the camera, wherever it stands.
const LOOK_AT_CAMERA: StringName = &"camera"

## The kind that sends the companion of the attacker's skin (CompanionPath), and what a camera or a head calls it to follow it.
const COMPANION: StringName = &"companion"

## The kinds that act on one body, chosen by `who`.
const BODY_KINDS: Array[StringName] = [&"path", &"hide", &"show", &"gust", &"look", &"wear", &"blade", &"steer", &"circuits"]

## What a wear cue can put on a fighter for a moment (WornLook).
const WORN: Array[StringName] = [&"soot", &"crooked_hat"]

## What a blade cue does with the weapons a fighter makes by magic (TracedWeapons.VERBS): both hands, or the named one. `bare`: the
## weapon of his own is put away until `leave` or the end of the move.
const BLADE_VERBS: Array[StringName] = [&"trace", &"trace_left", &"trace_right", &"shatter", &"shatter_left", &"shatter_right", &"leave", &"bare"]

## With scope LAST_HIT: what belongs to the blow, and so to the last one that really lands on each target. A body cue
## (BODY_KINDS) counts as one when `who` is TARGET.
const BLOW_KINDS: Array[StringName] = [&"hitstop", &"shake", &"vfx", &"sfx", &"flash", &"number", &"react"]

## With scope LAST_HIT: there is one stage and one screen, so these belong to the last blow of the move that really lands.
const STAGE_KINDS: Array[StringName] = [&"impact", &"finisher", &"speed", &"jolt", &"light", &"dim", &"fx_schedule", &"music", &"world_stop"]

## The names of a world_stop cue: time stops, and runs on.
const TIME_STOPS: StringName = &"start"
const TIME_RUNS: StringName = &"end"

## The kinds that read `frames`.
const LASTING_KINDS: Array[StringName] = [&"speed", &"gust", &"impact", &"hitstop", &"look", &"jolt", &"blade", &"music", &"circuits"]

## What an ultimate's last hit flashes with: the black and white drawing, or a white-gold screen.
const FINISHERS: Array[StringName] = [&"impact", &"white_gold"]

## Where the wind of a gust cue blows, seen from the body: away from the other fighter, toward it, or up.
const GUSTS: Array[StringName] = [&"away", &"toward", &"up"]

## Whose body a path, hide, show or gust cue acts on. TARGET = whoever this blow hits; with scope MOVE all enemies of the move.
enum Who { TARGET, ACTOR }

## Where a named effect (vfx) plays: the target's chest, the attacker's feet, the floor in the middle of
## the move's enemies, or once at the feet of each of those enemies.
enum Place { TARGET, ACTOR, ENEMY_CENTRE, EACH_ENEMY }

@export var frame: int
@export var kind: StringName
@export var scope: Scope = Scope.EACH_HIT
## A name the kind understands: the shot (camera_shot) or the move (camera_move) of the CameraRig, a named effect (vfx; empty = the style's
## own hit effect), a sound key (sfx; empty = the style's hit sound), the named effect whose colour and size the wind-up glow takes (tell), the ease (travel: out, in,
## in_out, linear; empty = out). Overlay (the dim and lines), banner (the hero's name), hud and duck (quieter
## music) take one of the names in `PAIRS`; charge, burst and swing (the attacker's swing sound) take none,
## nor does takeover (dark stage, spotlight, wipe, no HUD, quieter music): the battle ends it when the move is over.
## Clip: the attacker's clip to play now (`library/clip`, e.g. the ultimate's wind-up, then its body clip); when
## the skin links a recorded camera to that clip (SkinData.clip_cameras) the camera follows it frame by frame and
## the camera_move cues wait until it is over.
## React: how the target takes the blow, one of BodyCueConfig.REACTIONS. Finisher: one of FINISHERS.
## Face: the attacker's expression from now on, one of its own or a word of the move forms (FaceSet.words).
## Prop: the thing to show, a scene in PropCueConfig.SCENES named <character>_<name>.tscn or <name>.tscn.
## Set: the scenery that stands around the enemies, a scene in StageSet.SCENES named the same way.
## Lights_up takes no name: the dark of the `takeover` cue ends here instead of when the move is over; the bars stay
## hidden until then. Scope MOVE or FIRST_HIT.
## Light: the colour, a palette of FxPicks (crimson, fire, light...). Gust: one of GUSTS.
## Look: what the head turns to and keeps following: a thing of a `prop` cue, or LOOK_AT_CAMERA. Empty = the other fighter.
## Wear: what the fighter has on for a moment, one of WORN.
## Music: `out` (MUSIC_OUT), the battle music fades to silence here and comes back after `frames`.
## World_stop: `start` (in the opening) and `end` (after the last hit), see WorldStop.
@export var name: StringName
## A feedback tier (light, heavy, crit, kill, ultimate) for hitstop and shake. Empty = the tier
## of the hit itself, so a crit hits harder than a plain blow.
@export var tier: StringName
## Travel: fraction of the way to the target (0 = the effect style's own lunge fraction).
@export var distance: float
## Flash: how much of the tier's white (0 = all of it); under 1 the body stays readable.
## Shake: multiplies the tier's strength (0 = 1). Speed: the world's speed (1 = normal, 0.2 = a fifth).
## Light: how strong (1 = StageCueConfig's own). Dim: the share of the arena's light it takes away. Gust: how strong (1 = StageCueConfig's own).
## Jolt: how hard the arena and the camera shake (1 = StageCueConfig's own).
## Clip: its pace (0 = its own); a second cue for the clip that is playing changes only the pace, without a restart.
## Hitstop: the share of its own pace the attacker keeps while the target stands still (0 = it stands still too).
@export var amount: float
## Vfx with a name: where the named effect plays. Light: where the light stands.
@export var place: Place = Place.TARGET
## Vfx: the effect style's own camera shake plays with it. For a timeline without a `shake` cue.
@export var own_shake: bool
## Path, hide, show, gust, look, wear, blade, steer: whose body.
@export var who: Who = Who.TARGET
## Path, hide, show, gust, look, wear, blade, react on a TARGET: only when this blow hits the one the move was aimed at.
## For a blast that throws the marked hero and only pushes the others.
@export var marked_only: bool
## Hide, show with scope MOVE on a TARGET: the actor's own side without the actor, instead of the enemies (an ultimate
## that wants its hero alone in the picture).
@export var allies: bool
## Path: the points, one line each, see BodyPath, e.g. "6 up 1.1 away 0.4 rise" and last "40 home". An attacker's path may
## begin with "for 11.5", the distance it was planned for; the battle then fits it to the real distance.
## Prop: what the thing does, one line each, see PropPath, e.g. "-11.5 appear R_hand 0.03 0.12". Its frames count from the hit.
## Set: its states, one line each, see SetPath, e.g. "-71>-50 unfold". Its frames count from the hit too.
## Camera_move: when the move's marked moments happen, in frames after this cue, e.g. "release 14", "hit 21", see CameraMove.timed.
## Steer: where the big weapon in the right hand is held, one line each, see SteerPath, e.g. "52 bash in" and last "70 free".
## Light, dim, wear: how many frames it takes to come, stays and takes to go: "in 1", "hold 3", "out 12", see StageCueConfig.times_of.
@export var path: PackedStringArray
## Blade: how many frames the making or breaking takes (0 = the look's own time). Speed, gust, look, jolt, impact (the black and white drawing on a normal move's main hit): how many frames it lasts.
## Music: how long it stays away. Hitstop: how many frames instead of the tier's own (0 = the tier's).
@export var frames: int
## Face: there at once instead of travelling to it, for a cue on a camera cut.
@export var cut: bool
## Face: how much of the expression, 1 = all of it. The weakest allowed is the face's FaceSet.min_strength.
@export var strength: float = 1.0
## Face: where the eyes go, one of LOOKS. Empty = the game decides.
@export var look: StringName
## Sfx: the sound plays as if heard through a wall (AudioMap.muffled_cutoff_hz), the other sounds stay clear.
@export var muffled: bool
## World_stop `start`: the numbers and health bars of the hits wait for the end too. Off = they show at each hit.
@export var holds_hits: bool


## The `path` of a music cue: "fade <seconds>" (into the silence) and "back <seconds>" (out of it), each optional.
## -> (fade, back); -1 = not said, AudioMap's own.
static func music_times(lines: PackedStringArray, problems := PackedStringArray()) -> Vector2:
	var out := {"fade": -1.0, "back": -1.0}
	for line in lines:
		var words := line.split(" ", false)
		if words.size() == 2 and out.has(words[0]) and words[1].is_valid_float() and words[1].to_float() >= 0.0:  # tune-ok
			out[words[0]] = words[1].to_float()
		else:
			problems.append("'%s' is not \"fade <seconds>\" or \"back <seconds>\"" % line)
	return Vector2(out["fade"], out["back"])


## True when a LAST_HIT cue belongs to the last blow on each target (see BLOW_KINDS).
func is_of_the_blow() -> bool:
	return BLOW_KINDS.has(kind) or (BODY_KINDS.has(kind) and who == Who.TARGET)


func is_known_kind() -> bool:
	return KINDS.has(kind)


func is_opening_kind() -> bool:
	return OPENING_KINDS.has(kind)

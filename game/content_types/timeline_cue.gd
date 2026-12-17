class_name TimelineCue
extends Resource
## One thing that fires during a move (spec 07 job 3): a dash, a hit-stop, a shake, a sound...
## `frame` counts from the contact of the hit the scope picks (negative = before the blow), at
## the timeline's fps. What `kind` does is in CuePlayer; the params below are shared by all kinds
## and each kind reads only the ones it needs.

enum Scope {
	MOVE,      ## once per move, timed from the first hit's contact
	EACH_HIT,  ## at every hit's contact
	LAST_HIT,  ## only at the final hit's contact
}

## The kinds CuePlayer can run. Anything else is skipped with one warning (validator: a warning too).
const KINDS: Array[StringName] = [&"travel", &"return", &"hitstop", &"shake", &"vfx", &"sfx", &"flash", &"number", &"camera_shot", &"camera_move", &"trail_on", &"trail_off"]

@export var frame: int
@export var kind: StringName
@export var scope: Scope = Scope.EACH_HIT
## A name the kind understands: the shot (camera_shot) or the move (camera_move) of the CameraRig, a named effect (vfx; empty = the style's
## own hit effect), a sound key (sfx; empty = the style's hit sound), the ease (travel: out, in,
## in_out, linear; empty = out).
@export var name: StringName
## A feedback tier (light, heavy, crit, kill, ultimate) for hitstop and shake. Empty = the tier
## of the hit itself, so a crit hits harder than a plain blow.
@export var tier: StringName
## Travel: fraction of the way to the target (0 = the effect style's own lunge fraction).
@export var distance: float
## Shake: multiplies the tier's strength (0 = 1).
@export var amount: float


func is_known_kind() -> bool:
	return KINDS.has(kind)

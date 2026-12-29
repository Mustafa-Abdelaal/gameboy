class_name FxScheduleEntry
extends Resource
## One effect scene of an FxSchedule: when it starts, where it sits and how long it stays.

## Where the scene sits. It follows that point every frame. ACTOR, TARGET and EACH_ENEMY are the
## fighters' feet and STAGE_CENTRE the world origin (offset in world axes); BONE is a bone of the
## attacker's skeleton and CAMERA the battle camera (offset and turn are the bone's or camera's own,
## so in front of the camera is -Z). ENEMY_CENTRE is the floor in the middle of the move's enemies
## (offset in world axes). WEAPON is the weapon the attacker holds in the right hand: offset and turn are
## the weapon's own, so effects lie along the blade whatever the hand bone or skin offset. MOUTH is the attacker's mouth
## (FxPicks.mouth_spots): its axes turn with the head, +Z out of the face, so `offset` is measured from the lips.
## EACH_ALLY is the feet of every fighter on the attacker's own side that the move reaches, the attacker too if it does.
enum Attach { ACTOR, TARGET, EACH_ENEMY, STAGE_CENTRE, BONE, CAMERA, ENEMY_CENTRE, WEAPON, MOUTH, EACH_ALLY }

@export var scene: PackedScene
## Seconds after the schedule starts (game time).
@export var start: float
## Seconds the scene stays before it is removed (game time).
@export var seconds: float
@export var attach: Attach = Attach.ACTOR
## Attach BONE: the bone's name in the attacker's skeleton.
@export var bone: StringName
@export var offset: Vector3
## Attach EACH_ALLY: seconds later for every metre between that fighter and the attacker, so a wave that runs over the
## floor reaches them one after another. 0 = all at the same moment.
@export var delay_per_metre: float
@export var scale: float = 1.0  # tune-ok
## BONE and ACTOR: follow the point only, standing upright and turned the way the attacker faces
## (+Z ahead), so the bone's own tilt does not tip the scene over.
@export var upright: bool
## Turn the scene so its +Z points from where it sits to the middle of the move's enemies (on the floor).
@export var face_enemies: bool
## Above 0: a projectile. The scene starts where its attach point is at that moment and flies to the
## target in this many seconds (+Z along the way), then stays there.
@export var fly_seconds: float
## Projectile: the point it flies to, from the target's feet in world axes.
@export var fly_to: Vector3
## A beam: from where it sits (following its attach point) the scene's +Z turns to the point `fly_to`
## above the target's feet and its length (local Z, authored 1 m) stretches to the distance between them.
@export var stretch_to_target: bool
@export_group("Ready-made effect")
## Name of an FxPreset (content/presentation/fx_presets). Set it instead of `scene`: then only the picks below count
## (and `bone`, to name the hand it starts from); start, time, place and size are worked out from them. The words
## are listed in content/presentation/fx_picks.tres.
@export var preset: StringName
@export var palette: StringName = &"light"
@export var size: StringName = &"M"
## `auto` = the way the hit goes.
@export var direction: StringName = &"auto"
## `contact` (a wind-up or flight starts early enough by itself), or the start in frames: `contact-24`, `contact+6`.
@export var at: String = "contact"
@export var weight: StringName = &"light"
## Another place than the preset's own: a word of FxPreset.PLACES (empty = its own). `offset` moves it from there, in
## metres: x to the side, y up, z on along the hit.
@export var on: StringName
## Above 0: the effect is taken away after this many frames, however long it could go on. For an effect whose shot ends
## with a cut: nobody sees it go, and the move does not wait for its last smoke.
@export var most_frames: int

## Set by FxSchedulePlayer on its own copy of a preset entry (never saved): the effect to build.
var made: Dictionary = {}
## Set by FxSchedulePlayer on its own copy of an EACH_ALLY entry (never saved): the fighter this copy stands at.
var ally: Node3D

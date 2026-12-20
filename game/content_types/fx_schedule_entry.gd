class_name FxScheduleEntry
extends Resource
## One effect scene of an FxSchedule: when it starts, where it sits and how long it stays.

## Where the scene sits. It follows that point every frame. ACTOR, TARGET and EACH_ENEMY are the
## fighters' feet and STAGE_CENTRE the world origin (offset in world axes); BONE is a bone of the
## attacker's skeleton and CAMERA the battle camera (offset and turn are the bone's or camera's own,
## so in front of the camera is -Z). ENEMY_CENTRE is the floor in the middle of the move's enemies
## (offset in world axes). WEAPON is the weapon the attacker holds in the right hand: offset and turn are
## the weapon's own, so effects lie along the blade whatever the hand bone or skin offset.
enum Attach { ACTOR, TARGET, EACH_ENEMY, STAGE_CENTRE, BONE, CAMERA, ENEMY_CENTRE, WEAPON }

@export var scene: PackedScene
## Seconds after the schedule starts (game time).
@export var start: float
## Seconds the scene stays before it is removed (game time).
@export var seconds: float
@export var attach: Attach = Attach.ACTOR
## Attach BONE: the bone's name in the attacker's skeleton.
@export var bone: StringName
@export var offset: Vector3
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

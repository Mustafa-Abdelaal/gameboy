class_name FxScheduleEntry
extends Resource
## One effect scene of an FxSchedule: when it starts, where it sits and how long it stays.

## Where the scene sits. It follows that point every frame. ACTOR, TARGET and EACH_ENEMY are the
## fighters' feet and STAGE_CENTRE the world origin (offset in world axes); BONE is a bone of the
## attacker's skeleton and CAMERA the battle camera (offset and turn are the bone's or camera's own,
## so in front of the camera is -Z). ENEMY_CENTRE is the floor in the middle of the move's enemies
## (offset in world axes).
enum Attach { ACTOR, TARGET, EACH_ENEMY, STAGE_CENTRE, BONE, CAMERA, ENEMY_CENTRE }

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

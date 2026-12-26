class_name VoiceMomentRule
extends Resource
## How often one battle moment is spoken and what it beats. A row of VoiceRules.

@export var moment: StringName  # one of VoiceRules.MOMENTS
## Chance (0..1) that the moment is spoken at all.
@export_range(0.0, 1.0) var chance: float = 1.0  # tune-ok
## Seconds after this moment spoke before it may speak again.
@export var cooldown: float = 0.0  # tune-ok
## Which moment wins when two want to speak: the higher number.
@export var rank: int = 0  # tune-ok
## Seconds the line may wait for another line to finish. After that it is dropped.
@export var wait: float = 0.0  # tune-ok
## It cuts off a moment line of lower rank instead of waiting for it. It never cuts a move's or a hurt line.
@export var cuts: bool = false

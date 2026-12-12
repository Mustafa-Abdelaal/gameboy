class_name AudioEntry
extends Resource
## One sound or music track: a key the code asks for, the file, how loud, how much the pitch wobbles.

@export var key: StringName  # tune-ok
@export_file("*.wav", "*.ogg", "*.mp3") var path: String  # tune-ok
@export var volume_db: float = 0.0  # tune-ok
## Each play picks a pitch within 1 +/- this (0 = always the same pitch).
@export_range(0.0, 0.5) var pitch_random: float = 0.0  # tune-ok
## More files of the same sound: each play picks one of path + these at random (no same pick twice in a row).
@export_file("*.wav", "*.ogg", "*.mp3") var variants: Array[String] = []  # tune-ok
## Other keys that play at the same moment (layers: a thump under a crack, a shimmer over a chime).
## A layer's own layers are ignored.
@export var layers: Array[StringName] = []  # tune-ok
## Each play is quieter by a random 0..this many dB.
@export var volume_random_db: float = 0.0  # tune-ok
## Seconds before this sound may play again (so fast multi-hit combos do not stack into noise). 0 = no limit.
@export var cooldown: float = 0.0  # tune-ok
## Bus it plays on: "SFX" or "UI".
@export var bus: StringName = &"SFX"  # tune-ok
## The music bus ducks (gets quieter, see AudioMap.duck_db) for this many seconds when it plays. 0 = no ducking.
@export var duck_seconds: float = 0.0  # tune-ok

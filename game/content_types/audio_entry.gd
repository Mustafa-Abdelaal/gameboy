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
## Chance (0..1) that a play is heard at all (voice barks should not fire every time).
@export_range(0.0, 1.0) var chance: float = 1.0  # tune-ok
## Seconds after the call before it plays (a layer can land later than the sound it belongs to).
@export var delay: float = 0.0  # tune-ok
## Voice bus only (one line at a time): a line is skipped while one of higher priority is playing,
## otherwise it replaces the playing one.
@export var priority: int = 0  # tune-ok
## Bus it plays on: "SFX", "UI" or "Voice".
@export var bus: StringName = &"SFX"  # tune-ok
## The music bus ducks (gets quieter, see AudioMap.duck_db) for this many seconds when it plays. 0 = no ducking.
@export var duck_seconds: float = 0.0  # tune-ok
## Music only. Seconds per beat of this track: a change away from it waits for the next beat. 0 = change at once.
@export var beat_seconds: float = 0.0  # tune-ok
## Music only, WAV. What comes before this many seconds plays once (a lead-in); the loop comes back to here.
@export var loop_from_seconds: float = 0.0  # tune-ok
## Music only. Seconds this track takes to fade in, starting at once while the old one fades out.
## Below 0: it waits for the old one to fade out, then takes AudioMap.music_fade_time.
@export var fade_in_seconds: float = -1.0  # tune-ok

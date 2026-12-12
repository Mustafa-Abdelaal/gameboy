class_name AudioEntry
extends Resource
## One sound or music track: a key the code asks for, the file, how loud, how much the pitch wobbles.

@export var key: StringName  # tune-ok
@export_file("*.wav", "*.ogg", "*.mp3") var path: String  # tune-ok
@export var volume_db: float = 0.0  # tune-ok
## Each play picks a pitch within 1 +/- this (0 = always the same pitch).
@export_range(0.0, 0.5) var pitch_random: float = 0.0  # tune-ok

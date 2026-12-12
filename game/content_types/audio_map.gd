class_name AudioMap
extends Resource
## Every sound the game plays. One file: content/audio/audio.tres.
## To add a sound: put the file in assets/audio/, add an AudioEntry row here, call
## AudioHub.play(&"key") from the code that should trigger it.

@export var id: StringName
@export var sounds: Array[AudioEntry] = []
## EffectStyle.Kind name (GUN, SLASH, BITE, SLAM, STOMP, SPIT) -> sound key played per hit of that attack style.
@export var kind_sounds: Dictionary = {}
## Scene file path -> music key playing while that scene is the current one.
@export var scene_music: Dictionary = {}
## Buttons with these node names make the "back" click sound instead of the normal click.
@export var back_button_names: Array[String] = []
## Seconds to crossfade between two music tracks.
@export var music_fade_time: float = 1.0  # tune-ok
## Music bus is this many dB quieter on the end screen.
@export var duck_db: float = -12.0  # tune-ok
## How many sound effects can play at the same moment.
@export var pool_size: int = 12  # tune-ok
## Seconds before the same hover sound may repeat (stops buzzing when sweeping the mouse).
@export var hover_cooldown: float = 0.05  # tune-ok


func entry(key: StringName) -> AudioEntry:
	for e in sounds:
		if e != null and e.key == key:
			return e
	return null

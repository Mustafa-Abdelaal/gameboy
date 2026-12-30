class_name AudioMap
extends Resource
## Every sound the game plays. A hero's sounds (keys starting "<hero>_") are in content/audio/sounds/<hero>.tres,
## all other sounds and every setting in content/audio/audio.tres; the game joins them (ContentRegistry.audio()).
## To add a sound: put the file in assets/audio/, add an AudioEntry row to the right file, call
## AudioHub.play(&"key") from the code that should trigger it.

const SHARED_PATH := "res://content/audio/audio.tres"
## One file per hero, named after the hero's id.
const HERO_DIR := "res://content/audio/sounds"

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
## Music bus is this many dB quieter on the end screen and under sounds with duck_seconds.
@export var duck_db: float = -12.0  # tune-ok
## How fast (seconds) the music goes down into a duck.
@export var duck_attack: float = 0.15  # tune-ok
## How many sound effects can play at the same moment.
@export var pool_size: int = 12  # tune-ok
## Seconds before the same hover sound may repeat (stops buzzing when sweeping the mouse).
@export var hover_cooldown: float = 0.05  # tune-ok
## Fixed level of each bus in dB, added under the player's volume sliders (Music and SFX sliders; UI follows SFX).
@export var music_bus_db: float = -6.0  # tune-ok
@export var sfx_bus_db: float = 0.0  # tune-ok
@export var ui_bus_db: float = -4.0  # tune-ok
## The Voice bus level in dB, under the SFX slider.
@export var voice_bus_db: float = 0.0  # tune-ok
## Music bus is this many dB quieter while a voice line of at least voice_duck_min_priority plays.
@export var voice_duck_db: float = -8.0  # tune-ok
## Voice lines below this priority (grunts) do not duck the music.
@export var voice_duck_min_priority: int = 1  # tune-ok
## How fast (seconds) the music comes back after a duck.
## How fast (seconds) the music comes back, and clears, when the pause menu closes.
@export var pause_release: float = 0.4  # tune-ok
@export var duck_release: float = 0.6  # tune-ok
## A music cue (`music out`) that names no times of its own: seconds into the silence, and seconds back.
@export var music_out_fade: float = 0.6  # tune-ok
@export var music_out_back: float = 0.15  # tune-ok
## A hero's theme: seconds to fade in (the battle music goes out in the same time) and to fade out.
@export var hero_theme_fade_in: float = 1.0  # tune-ok
@export var hero_theme_fade_out: float = 1.0  # tune-ok
## A muffled sound cue keeps only what is below this pitch (Hz), as if heard through a wall.
@export var muffled_cutoff_hz: float = 700.0  # tune-ok
## A hurried or skipped ultimate ends before its sounds do: those of its timeline longer than this many seconds
## fade out, over `cut_sound_fade` seconds.
@export var cut_sound_seconds: float = 3.0  # tune-ok
@export var cut_sound_fade: float = 0.25  # tune-ok
## Safety limiter on the Master bus: no sample leaves above this level, so loud pile-ups cannot clip.
@export var limiter_ceiling_db: float = -1.0  # tune-ok
## Seconds the limiter takes to let go after a loud moment.
@export var limiter_release: float = 0.1  # tune-ok


## The shared file and every hero file as one list.
static func load_all() -> AudioMap:
	return ContentRegistry.joined_files(SHARED_PATH, HERO_DIR, &"sounds") as AudioMap


func entry(key: StringName) -> AudioEntry:
	for e in sounds:
		if e != null and e.key == key:
			return e
	return null

## The music steps down while a menu screen changes: how far (dB), how fast, and how long back.
@export var screen_dip_db: float = -6.0  # tune-ok
@export var screen_dip_in: float = 0.1  # tune-ok
@export var screen_dip_out: float = 0.6  # tune-ok

class_name OptionsConfig
extends Resource
## What the Options screen offers. One file: content/options/options.tres.

@export var id: StringName
## The window sizes in the size picker.
@export var window_sizes: Array[Vector2i] = []
## Starting volumes (0..1) until the player moves a slider.
@export_range(0.0, 1.0) var default_master_volume: float = 1.0  # tune-ok
@export_range(0.0, 1.0) var default_music_volume: float = 0.6  # tune-ok
@export_range(0.0, 1.0) var default_sfx_volume: float = 0.8  # tune-ok

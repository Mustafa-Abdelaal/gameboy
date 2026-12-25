class_name StageAmbience
extends Resource
## What moves in the background of a stage while nobody does anything: drifting motes (small floating specks),
## a sky that turns slowly and light shafts (wide faint beams of light). StageAmbienceView draws it.
## It never covers a fighter, and it goes dark together with the arena. Presentation only. Sub-resource of StageData.

## Each kind of floating speck. Empty = none.
@export var motes: Array[StageMotes] = []
## Beams of light around the arena, slanted like the stage's sun. Empty = none.
@export var shafts: StageShafts
## How fast the clouds of the sky pass, degrees per second (0 = still). Works with sky_painted and sky_void.
@export var sky_turn_degrees_per_second: float = 0.0

@export_group("Goes dark with the arena")
## Share of the stage's own sky light at which the ambience is gone (an ultimate or a dim cue takes that light away),
@export_range(0.0, 1.0, 0.01) var hidden_at_light: float = 0.3  # tune-ok
## and the share from which on it shows in full.
@export_range(0.0, 1.0, 0.01) var full_at_light: float = 0.95  # tune-ok

class_name ThrownBladesLook
extends Resource
## Thrown swords (ThrownBlades): each is the real weapon model with the afterimage its own blade draws. The sky they
## fly in is the schedule's backdrop (MoveBackdrop). Files live beside the move's effects. Presentation only.

@export var blades: Array[ThrownBlade] = []
## A FxPreset look with BLADE layers; its layers run as long as the sword flies.
@export var afterimage: SceneFxLook
@export var palette: SceneFxPalette
## Longer (above 1) or shorter trail than the afterimage's own.
@export var trail_scale: float = 1.0  # tune-ok

class_name CompanionLook
extends Resource
## A second model that fights at a hero's side: a stand behind them (SkinData.companion), or a creature that comes for one
## move (CreatureProp). How it looks, where it stands and how it comes and goes. Look only: the rules never see it.

@export var model_scene: PackedScene
## Times the size the model was made in: 1 = as it is.
@export var scale: float
## Turn of the model around its own axis. 0 = its front is +Z, as in the characters' own model scenes.
@export var yaw_degrees: float
@export var toon_preset: ToonPreset

@export_group("Place")
## Where it stands beside its hero, in metres: x to the hero's right (below 0 = left), y up, z behind the hero's back. The
## cameras of a turn stand behind the hero's right shoulder, so left (x below 0) keeps it out of the way.
@export var place: Vector3
## Turned this much from the hero's own direction.
@export var turn_degrees: float
## It floats up and down this many metres, once in so many seconds. 0 = it stands still.
@export var hover_height: float
@export var hover_seconds: float

@export_group("Clips")
## Clip names of the model. The folder may be left out: Ani_StandBy finds imported/Ani_StandBy.
@export var idle_clip: StringName
## When its hero is hurt. Empty = it goes on standing there.
@export var hurt_clip: StringName
## While it comes and while it leaves. Empty = the idle clip.
@export var appear_clip: StringName
@export var leave_clip: StringName

@export_group("Coming and going")
## Not there while its hero waits: a `companion` cue brings it in and it leaves when the cue's lines are over or the move is
## broken off. Off = it stands at its hero's side the whole fight. Menus show it either way.
@export var only_in_moves := false
@export var appear_seconds: float
@export var leave_seconds: float
## It comes and goes in noise with a glowing edge: the edge's colour, its share of the noise, and the size of a blob in metres.
@export var edge_color: Color
@export var edge_width: float
@export var edge_cell: float

@export_group("Glow")
## A stand's glow around its outline. Strength 0 = none. A higher narrowness keeps it closer to the outline.
@export var glow_color: Color
@export var glow_strength: float
@export var glow_narrowness: float


## The clip names of the model, empty without an AnimationPlayer. Builds the model once, so it is for checks.
func clip_names() -> Array:
	if model_scene == null:
		return []
	var model := model_scene.instantiate()
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var names := Array(player.get_animation_list()) if player != null else []
	model.free()
	return names


## Errors, one sentence each.
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if model_scene == null:
		out.append("companion: model_scene is missing")
		return out
	if scale <= 0.0:
		out.append("companion: scale must be above 0")
	if appear_seconds <= 0.0 or leave_seconds <= 0.0:
		out.append("companion: appear_seconds and leave_seconds must be above 0")
	if edge_width <= 0.0 or edge_width > 1.0 or edge_cell <= 0.0:
		out.append("companion: edge_width must be above 0 and at most 1, edge_cell above 0")
	if hover_height < 0.0 or (hover_height > 0.0 and hover_seconds <= 0.0):
		out.append("companion: hover_height must not be negative, and needs hover_seconds above 0")
	if glow_strength < 0.0 or (glow_strength > 0.0 and glow_narrowness <= 0.0):
		out.append("companion: glow_strength must not be negative, and needs a glow_narrowness above 0")
	if idle_clip.is_empty():
		out.append("companion: idle_clip is missing")
	var known := clip_names()
	for clip: StringName in [idle_clip, hurt_clip, appear_clip, leave_clip]:
		if not clip.is_empty() and ClipWords.full_name(clip, known).is_empty():
			out.append("companion: %s has no clip '%s'. It has: %s" % [model_scene.resource_path, clip, ", ".join(known)])
	return out

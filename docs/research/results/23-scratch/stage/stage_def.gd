class_name StageDef
extends Resource
## Proposed shape of StageData for brief 23 (scratch only). A stage = a look file that
## points at scenes and materials. Swapping a stage never needs code: only this file.
@export var id: StringName
@export var display_name := ""
## Scene with the platform the units stand on. Built around (0,0,0) = the middle of the
## battle; the loader moves it to the formation's centre. Its top must be at y = 0.
@export var arena: PackedScene
## Everything far away: walls, pillars, silhouettes, rings. Never inside battle_radius.
@export var backdrop: PackedScene
## Optional extra scene for things that move (particles, drifting rings).
@export var ambience: PackedScene
## Sky: a ShaderMaterial (shader_type sky), PanoramaSkyMaterial (HDRI) or ProceduralSkyMaterial.
@export var sky_material: Material
## Material for the node called "Floor" inside the arena scene (lets one arena serve many stages).
@export var floor_material: Material
@export var lighting: LightingPreset
@export var music: AudioStream
## Shot overrides by name (for example a wider overview for a big arena). Empty = the rig's own.
@export var camera_overrides: Dictionary = {}
## Radius around the battle centre that props must keep clear (checked by the validator).
@export var battle_radius := 10.0

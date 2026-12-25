class_name StageData
extends Resource
## A battle environment: sky, light, fog, floor, placeholder props and drifting particles.
## Built into 3D nodes by StageBuilder. Files live in content/stages/. Presentation only.

@export var id: StringName
@export var display_name: String = ""

@export_group("Sky")
@export var sky_top_color: Color = Color(0.1, 0.12, 0.2)  # tune-ok
@export var sky_horizon_color: Color = Color(0.2, 0.22, 0.3)  # tune-ok

## Optional sky shader (game/battle/sky_void.gdshader). Empty keeps the two-colour sky above.
@export var sky_material: Material

@export_group("Light")
## Ambient, sun, rim light, exposure, glow and the rest of the light (content/lighting/<stage>.tres).
@export var lighting: LightingPreset

@export_group("Tonemap")
## How bright colours are squeezed into the screen range. AgX keeps bright spots coloured
## instead of flat white; Linear clips them. Order matches Environment.ToneMapper.
@export_enum("Linear", "Reinhard", "Filmic", "ACES", "AgX") var tonemap_mode: int = 4  # tune-ok

@export_group("Fog")
@export var fog_enabled: bool = false
@export var fog_color: Color = Color(0.5, 0.5, 0.5)  # tune-ok
@export var fog_density: float = 0.02  # tune-ok

@export_group("Floor")
@export var floor_color: Color = Color(0.25, 0.27, 0.32)  # tune-ok
## Second color of a checker floor. Alpha 0 = a plain floor.
@export var floor_pattern_color: Color = Color(0, 0, 0, 0)
## Size of one checker square in meters.
@export var floor_pattern_size: float = 2.0  # tune-ok
## Optional floor material (a ShaderMaterial such as game/battle/arena_floor.gdshader). Empty keeps the plain or checker floor.
@export var floor_material: Material
## Optional ground with shape (hills, far cliffs) in place of the flat plane. Flat and at height 0 where fighters stand.
@export var floor_mesh: Mesh
## Height of the ground plane. Below 0 only for a raised platform prop that carries the units.
@export var ground_height: float = 0.0

@export_group("Props and particles")
@export var props: Array[StageProp] = []
## Drifting specks (fireflies, dust, embers). 0 = none.
@export var particle_amount: int = 0
@export var particle_color: Color = Color.WHITE
## How fast they rise (negative: they fall), meters per second.
@export var particle_speed: float = 0.3  # tune-ok
@export var particle_size: float = 0.05  # tune-ok
## Size of the box they spawn in, and its center.
@export var particle_area: Vector3 = Vector3(18, 4, 12)  # tune-ok
@export var particle_center: Vector3 = Vector3(0, 2, -1)  # tune-ok
@export var particle_lifetime: float = 6.0  # tune-ok

@export_group("Ambience")
## What moves in the background: drifting motes, passing clouds, light shafts. Empty = the arena stands still.
@export var ambience: StageAmbience

@export_group("Surroundings")
## Rings of shapes around the arena (edge ring, pylons, far prisms, floating rings). Empty = none.
@export var rings: Array[StageRing] = []
## Clear circle around the arena centre where fighters stand. Nothing in `rings` or `props` may reach into it.
@export var battle_radius: float = 0.0
## More clear circles, each (x, z, radius): room for the bodies that fly around the enemies. No prop may stand in them.
@export var clear_circles: Array[Vector3] = []
## Small things strewn over the ground (stones, grass), each kind drawn in one go. Empty = none.
@export var scatter: Array[StageScatter] = []
## The tallest a strewn thing may be inside the battle circle, meters: feet and thrown bodies pass over it.
@export var scatter_low_height: float = 0.3  # tune-ok

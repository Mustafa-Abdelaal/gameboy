class_name StageData
extends Resource
## A battle environment: sky, light, fog, floor, placeholder props and drifting particles.
## Built into 3D nodes by StageBuilder. Files live in content/stages/. Presentation only.

@export var id: StringName
@export var display_name: String = ""

@export_group("Sky")
@export var sky_top_color: Color = Color(0.1, 0.12, 0.2)  # tune-ok
@export var sky_horizon_color: Color = Color(0.2, 0.22, 0.3)  # tune-ok

@export_group("Light")
@export var ambient_color: Color = Color(0.6, 0.6, 0.7)  # tune-ok
@export var ambient_energy: float = 0.5  # tune-ok
@export var sun_color: Color = Color.WHITE
@export var sun_energy: float = 1.0
## Sun direction as a turn in degrees: x = how steeply it points down (negative), y = around.
@export var sun_angle_degrees: Vector2 = Vector2(-50, -30)  # tune-ok
## A second light from the far side that outlines characters against the floor (energy 0 = none).
@export var rim_color: Color = Color(0.5, 0.8, 0.9)  # tune-ok
@export var rim_energy: float = 0.0
@export var rim_angle_degrees: Vector2 = Vector2(-25, 160)  # tune-ok
## Glow strength on bright and glowing things (0 = off).
@export var glow: float = 0.0
## Shine of the rim light. 0 = none, so the floor gets no white streak. Higher adds a highlight.
@export var rim_specular: float = 0.0

@export_group("Tonemap")
## How bright colours are squeezed into the screen range. AgX keeps bright spots coloured
## instead of flat white; Linear clips them. Order matches Environment.ToneMapper.
@export_enum("Linear", "Reinhard", "Filmic", "ACES", "AgX") var tonemap_mode: int = 4  # tune-ok
## Overall brightness before the tonemap (1 = unchanged).
@export var tonemap_exposure: float = 1.0
## AgX only: the brightness that maps to pure white (higher keeps more bright detail).
@export var tonemap_agx_white: float = 16.29  # tune-ok
## AgX only: punch of the mid tones (1 = flat, higher = more contrast).
@export var tonemap_agx_contrast: float = 1.25  # tune-ok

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

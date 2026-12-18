class_name StageProp
extends Resource
## One placeholder shape in a battle stage (a reed, a pillar, a crystal).
## Presentation only. Sub-resource of StageData.

enum Shape { BOX, CYLINDER, SPHERE, CONE, TORUS }

@export var shape: Shape = Shape.BOX
## Center of the shape. The floor is at y = 0.
@export var position: Vector3 = Vector3.ZERO
## Box: width, height, depth. Cylinder and cone: x = diameter, y = height. Sphere: x = diameter, y = height.
@export var size: Vector3 = Vector3.ONE
## Turn around each axis, in degrees (a z or x tilt makes a leaning or fallen pillar).
@export var rotation_degrees: Vector3 = Vector3.ZERO
@export var color: Color = Color.WHITE
## 0 = not glowing. Above 0 the shape lights itself in its own color.
@export var emission_energy: float = 0.0

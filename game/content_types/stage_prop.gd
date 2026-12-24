class_name StageProp
extends Resource
## One placeholder shape in a battle stage (a reed, a pillar, a crystal).
## Or a finished mesh: then `mesh` and `material` replace the shape. Presentation only. Sub-resource of StageData.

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

@export_group("Mesh")
## A finished mesh in place of the shape. Its origin belongs at its foot: `position` puts it there, `size` scales it.
@export var mesh: Mesh
## The look of `mesh`. Empty keeps the mesh's own.
@export var material: Material

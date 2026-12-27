class_name WeaponHold
extends Resource
## One way to hold a big weapon during a move, asked for by name in a `steer` cue (WeaponHolds.holds): where the fist on
## the grip is and which way the weapon's face looks. Both are seen from the fighter who looks at the enemy, whatever
## the clip does with the body.

## Where the grip is, in metres: x to the fighter's right, y up, z toward the enemy. Measured from the middle
## between the shoulders, so it follows a crouch and a lean. With `stands`: from the fighter's spot on the floor, y is not read.
@export var place: Vector3
## Which way the face looks: 0 = at the enemy, 90 = to the fighter's right, -90 = left, 180 = behind.
@export_range(-180.0, 180.0) var yaw: float  # tune-ok
## The face tips: 90 = straight up, -90 = straight down (the weapon lies face down on the enemy).
@export_range(-90.0, 90.0) var tilt: float  # tune-ok
## The weapon turns like a wheel round its own face: 0 = its long end down, 90 = the long end to the fighter's right
## when the face looks at the enemy, 180 = the long end up.
@export_range(-360.0, 360.0) var roll: float  # tune-ok
## The weapon stands on the floor: its lowest edge touches it exactly.
@export var stands: bool
## The fist lets go: the weapon stays at its place by itself and the right arm does what the clip says (both hands free).
@export var let_go: bool
@export_group("In the fist")
## The arm stays with the clip and the weapon only turns in the fist (a twirl). `place`, `stands`, `let_go` and `left_hand` are not read.
@export var in_fist: bool
## With `in_fist`: how far the fist has moved along the weapon, metres from the grip toward the long end.
@export var slide: float
@export_group("Left hand")
## The left hand lies on the inside of the weapon, at `left_at`: metres on the weapon itself, x to the right and y up as
## the holder sees it with the long end down. Off = the clip moves the left arm.
@export var left_hand: bool
@export var left_at: Vector2

@tool
class_name MeteorClouds
extends Node3D
## The cloud that one of Madara's meteors comes through (assets/effects/madara/meteor/meteor_clouds.tscn). Its middle is where the rock
## breaks through. Every value below can be a track of an AnimationPlayer.

const OPEN := &"open"
const FADE := &"fade"
const GLOOM := &"gloom"

## How large the rock is that comes through, in metres.
@export var radius := 1.0:
	set(value):
		radius = value
		_show()
## 0 = closed cloud, 1 = pushed aside in a ring a little wider than the rock. For a rock whose middle is `h` radii above the cloud
## that fits when open is the root of (1 - h * h), and 1 from h = 0 on.
@export_range(0.0, 1.0, 0.01, "or_greater") var open := 0.0:
	set(value):
		open = value
		_show()
@export_range(0.0, 1.0) var fade := 1.0:
	set(value):
		fade = value
		_show()
## 1 = the light is taken away by what comes down.
@export_range(0.0, 1.0) var gloom := 0.0:
	set(value):
		gloom = value
		_show()


func _ready() -> void:
	_show()


func _show() -> void:
	if not is_node_ready():
		return
	$Body.scale = Vector3.ONE * radius
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.set_instance_shader_parameter(OPEN, open)
		part.set_instance_shader_parameter(FADE, fade)
		part.set_instance_shader_parameter(GLOOM, gloom)

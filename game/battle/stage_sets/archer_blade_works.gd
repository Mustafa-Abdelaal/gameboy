class_name ArcherBladeWorks
extends StageSet
## Archer's Unlimited Blade Works, after his Star Rail ultimate: a blue dome bursts from him and behind its edge stand
## storm clouds, dim gears and a field of near-black planted swords. All colours and sizes are in the scene
## (archer_unlimited_blade_works.tscn); this script plants the swords and shards and hands every part the dome.
## States: `open` (0 to 1: the dome grows past the picture), `idle` and `field` (it all stands), `sky` (the same with the
## floor far below, for the shot up among the clouds), `close` (the dome draws back in).

## 0 = nothing there yet, 1 = it all stands. The clips move it.
@export_range(0.0, 1.0) var opened := 1.0:
	set(value):
		opened = value
		_hand(&"opened", value)
## How far the ground with its swords and shards lies below its place. The recorded camera of the sky shot flies high up and
## Star Rail puts Archer this far down for it. The clips move it.
@export var floor_drop := 0.0:
	set(value):
		floor_drop = value
		for part in get_children():
			if part is GeometryInstance3D and not (part.name in STAYS_UP):
				(part as GeometryInstance3D).position.y = -value
			elif part.name == &"Gears":
				(part as GeometryInstance3D).visible = value <= 0.0  # Star Rail's sky shot has no gears
## Where the dome bursts from: Archer, this far out on +Z and this high.
@export var hero_metres: float
@export var burst_height: float
@export_group("Swords")
## The kinds of sword that stand in the ground, blade along +Y from the grip. Swap freely.
@export var sword_meshes: Array[Mesh]
@export var sword_material: Material
@export var placing_seed: int
## One entry per belt of swords: x = from, y = to (metres from the middle), z = how many, w = how large.
@export var belts: Array[Vector4]
@export var size_spread: float
@export var lean_degrees: float
@export var buried_share: float
## Kept free of swords: this far from the line between Archer and the enemies.
@export var clear_metres: float
## Also kept free, so that no sword stands right before the lens: x and y = where (x and z in the set), z = metres round it.
@export var clear_spots: Array[Vector3]
@export_group("Gears")
@export var gear_mesh: Mesh
@export var gear_material: Material
## One per gear: x, y, z = where its middle stands, w = how large. Each faces the middle of the set.
@export var gear_spots: Array[Vector4]
## One per gear: x = turns a minute, y = how much of it is lost in the clouds (0 to 1).
@export var gear_turns: Array[Vector2]
@export_group("Shards")
@export var shard_count: int
@export var shard_size: Vector2
@export var shard_material: Material
## x = how far from the middle at most, y = lowest, z = highest.
@export var shard_room: Vector3

## The parts that `floor_drop` leaves where they are.
const STAYS_UP: Array[StringName] = [&"Sky", &"Dome", &"Gears"]

## Where each planted sword stands (without a window Godot keeps no MultiMesh numbers).
var sword_spots := PackedVector3Array()


func _ready() -> void:
	_plant()
	_scatter()
	_hang_gears()
	_hand(&"opened", opened)
	for part in get_children():
		if part is GeometryInstance3D:
			(part as GeometryInstance3D).layers = ToonLook.layer_mask()
			(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	_hand(&"burst_at", global_transform * Vector3(0.0, burst_height, hero_metres))


func _hand(parameter: StringName, value: Variant) -> void:
	for part in get_children():
		if part is GeometryInstance3D:
			(part as GeometryInstance3D).set_instance_shader_parameter(parameter, value)


func _hang_gears() -> void:
	var gears := MultiMesh.new()
	gears.transform_format = MultiMesh.TRANSFORM_3D
	gears.use_custom_data = true
	gears.mesh = gear_mesh
	gears.instance_count = gear_spots.size()
	for i in gear_spots.size():
		var spot := gear_spots[i]
		var at := Vector3(spot.x, spot.y, spot.z)
		var facing := Basis.looking_at(at, Vector3.UP).scaled(Vector3.ONE * spot.w)
		gears.set_instance_transform(i, Transform3D(facing, at))
		gears.set_instance_custom_data(i, Color(gear_turns[i].x, gear_turns[i].y, 0.0))
	var hung := MultiMeshInstance3D.new()
	hung.name = "Gears"
	hung.multimesh = gears
	hung.material_override = gear_material
	add_child(hung)


func _plant() -> void:
	if sword_meshes.is_empty():
		return
	var random := RandomNumberGenerator.new()
	random.seed = placing_seed
	var places: Array = sword_meshes.map(func(_mesh: Mesh) -> Array: return [])
	var next := 0
	for belt in belts:
		var placed := 0
		while placed < int(belt.z):
			var angle := random.randf() * TAU
			var far := sqrt(lerpf(belt.x * belt.x, belt.y * belt.y, random.randf()))
			var at := Vector3(sin(angle) * far, 0.0, cos(angle) * far)
			if Vector2(at.x, at.z - clampf(at.z, 0.0, hero_metres)).length() <= clear_metres:
				continue
			var kind := next % sword_meshes.size()
			var box := sword_meshes[kind].get_aabb()
			var size := belt.w * (1.0 + random.randf_range(-size_spread, size_spread))
			var lean := Basis(Vector3(random.randf_range(-1.0, 1.0), 0.0, random.randf_range(-1.0, 1.0)).normalized(),
					deg_to_rad(random.randf() * lean_degrees))
			var turned := lean * Basis(Vector3.UP, random.randf() * TAU) * Basis(Vector3.RIGHT, PI)  # point down  # tune-ok
			placed += 1
			next += 1
			if clear_spots.any(func(spot: Vector3) -> bool: return Vector2(at.x - spot.x, at.z - spot.y).length() <= spot.z):
				continue
			at.y = (box.end.y - box.size.y * buried_share) * size
			(places[kind] as Array).append(Transform3D(turned.scaled(Vector3.ONE * size), at))
			sword_spots.append(at)
	for kind in sword_meshes.size():
		_add_copies("Swords%d" % kind, sword_meshes[kind], places[kind], sword_material, random)


func _scatter() -> void:
	if shard_count <= 0:
		return
	var random := RandomNumberGenerator.new()
	random.seed = placing_seed + 1
	var quad := QuadMesh.new()
	quad.size = shard_size
	var places: Array = []
	for i in shard_count:
		var angle := random.randf() * TAU
		var far := sqrt(random.randf()) * shard_room.x
		places.append(Transform3D(Basis(), Vector3(sin(angle) * far, random.randf_range(shard_room.y, shard_room.z), cos(angle) * far)))
	_add_copies("Shards", quad, places, shard_material, random)


func _add_copies(part_name: String, mesh: Mesh, places: Array, material: Material, random: RandomNumberGenerator) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_custom_data(i, Color(random.randf(), random.randf(), random.randf(), random.randf()))
	var part := MultiMeshInstance3D.new()
	part.name = part_name
	part.multimesh = many
	part.material_override = material
	part.extra_cull_margin = shard_room.x
	add_child(part)

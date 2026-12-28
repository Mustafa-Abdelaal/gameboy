extends SceneTree
## Builds the shapes of the sword wasteland (Unlimited Blade Works) in assets/props/blade_works/: the ground with its
## mounds, one gear and where the gears hang, the swords of each kind and where they stand, embers, smoke columns, and the
## tube of the fire ring. Always the same field: the dice start from a fixed number.
## Run after a change: tools/godot.sh headless -s res://tools/fx/make_blade_works.gd   (`-- swords`: only the swords)
##
## Metres; the middle is the middle of the enemies, +Z the way to the hero (StageSet).

const OUT := "res://assets/props/blade_works/"
const WEAPONS := "res://assets/weapons/"
## Kind -> [mesh file, how often, size].
## The field swords of Star Rail's Archer: straight long blades with a cross guard, the nearest there is to the anime's field.
## The wavy one (06) and the one with the round tip (04) stand in Archer's own field only.
const KINDS := {
	"field1": ["archer_field_swords/archer_field_sword_01.glb", 2, 0.85],
	"field2": ["archer_field_swords/archer_field_sword_02.glb", 2, 0.85],
	"field3": ["archer_field_swords/archer_field_sword_03.glb", 4, 0.9],
	"field5": ["archer_field_swords/archer_field_sword_05.glb", 4, 0.88],
	"field4": ["archer_field_swords/archer_field_sword_04.glb", 0, 0.85],
	"field6": ["archer_field_swords/archer_field_sword_06.glb", 0, 0.85],
}
const SEED := 72
const NEAR_COUNT := 210   # inside NEAR metres: these throw shadows
const FAR_COUNT := 850
const NEAR := 22.0
const REACH := 66.0
const GROUND := 70.0
const ABOVE := 0.012      # over the floor of the arena while both are there
# Kept free: the line from the enemies to the hero, and the row of enemies.
const LINE_FROM := -1.0
const LINE_TO := 12.5
const LINE_WIDE := 3.4
const ROW_WIDE := 7.0
const ROW_DEEP := 3.2

var _rng := RandomNumberGenerator.new()
var _st: SurfaceTool


func _initialize() -> void:
	_rng.seed = SEED
	DirAccess.make_dir_recursive_absolute(OUT)
	if OS.get_cmdline_user_args().has("swords"):
		_swords()
		quit(0)
		return
	_save(_ground(), "ground")
	_save(_gear(), "gear_shape")
	_save(_tube(), "tube")
	_gears()
	_swords()
	_embers()
	_smoke()
	quit(0)


func _save(what: Resource, name: String) -> void:
	var failed := ResourceSaver.save(what, OUT + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print("make_blade_works: %s %s" % [name, "FAILED %d" % failed if failed != OK else "ok"])


## The height of the ground: flat where the fight is, soft mounds beyond.
func _height(x: float, z: float) -> float:
	var out := maxf(Vector2(x, z - 5.0).length() - 14.0, 0.0)  # the fight is between z = 0 and 11
	var mounds := sin(x * 0.17 + 1.3) * cos(z * 0.13) + 0.6 * sin(x * 0.07 - z * 0.11 + 2.0) + 0.3 * sin(x * 0.41) * sin(z * 0.37)
	return ABOVE + smoothstep(0.0, 26.0, out) * (mounds * 1.5 + 1.0)


func _ground() -> ArrayMesh:
	var rings: Array[float] = [0.0]
	while rings[-1] < GROUND:
		rings.append(minf(rings[-1] + (3.0 if rings[-1] < 12.0 else 1.9), GROUND))
	var sides := 112
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings:
		for i in sides:
			var a := TAU * i / sides
			var x := sin(a) * r
			var z := cos(a) * r
			var step := 0.3
			_st.set_normal(Vector3(_height(x - step, z) - _height(x + step, z), 2.0 * step, _height(x, z - step) - _height(x, z + step)).normalized())
			_st.add_vertex(Vector3(x, _height(x, z), z))
	for k in rings.size() - 1:
		for i in sides:
			var j := (i + 1) % sides
			var a := k * sides + i
			var b := k * sides + j
			var c := (k + 1) * sides + i
			var d := (k + 1) * sides + j
			if k > 0:
				for v: int in [a, b, d]:
					_st.add_index(v)
			for v: int in [a, d, c]:
				_st.add_index(v)
	return _st.commit()


## A gear of radius 1 that looks along Z: teeth, a rim, six spokes and a hub, all with a thickness.
func _gear() -> ArrayMesh:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var teeth := 28
	var outer := PackedVector2Array()
	for i in teeth:
		for point: Array in [[0.0, 0.89], [0.5, 0.89], [0.58, 1.0], [0.92, 1.0]]:
			outer.append(Vector2.from_angle(TAU * (i + point[0]) / teeth) * point[1])
	var hole := PackedVector2Array()
	for p in outer:
		hole.append(p.normalized() * 0.7)
	_band(outer, hole, 0.05)
	var inner := PackedVector2Array()
	var hub := PackedVector2Array()
	for i in 36:
		inner.append(Vector2.from_angle(TAU * i / 36) * 0.24)
		hub.append(Vector2.from_angle(TAU * i / 36) * 0.09)
	_band(inner, hub, 0.075)
	for i in 6:
		var way := Vector2.from_angle(TAU * i / 6)
		var across := way.orthogonal()
		_plate([way * 0.2 + across * 0.06, way * 0.74 + across * 0.035, way * 0.74 - across * 0.035, way * 0.2 - across * 0.06], 0.035)
	return _st.commit()


## A flat ring between two outlines with as many corners, `thick` to both sides of the middle.
func _band(outer: PackedVector2Array, inner: PackedVector2Array, thick: float) -> void:
	for i in outer.size():
		var j := (i + 1) % outer.size()
		_flat([outer[i], outer[j], inner[j], inner[i]], thick)
		_wall(outer[i], outer[j], thick)
		_wall(inner[j], inner[i], thick)


func _plate(p: Array[Vector2], thick: float) -> void:
	_flat(p, thick)
	for i in p.size():
		_wall(p[i], p[(i + 1) % p.size()], thick)


func _flat(p: Array[Vector2], thick: float) -> void:
	for face: float in [1.0, -1.0]:
		var order := [0, 1, 2, 0, 2, 3]
		# Clockwise is the front: which way round the corners go is measured, not assumed.
		if ((p[1] - p[0]).cross(p[2] - p[0]) > 0.0) == (face > 0.0):
			order.reverse()
		for i: int in order:
			_st.set_normal(Vector3(0, 0, face))
			_st.add_vertex(Vector3(p[i].x, p[i].y, face * thick))


## The side between two corners of an outline, facing away from its shape (the outline runs anticlockwise).
func _wall(a: Vector2, b: Vector2, thick: float) -> void:
	var out := Vector3((b - a).y, -(b - a).x, 0.0).normalized()
	var four := [Vector3(a.x, a.y, -thick), Vector3(a.x, a.y, thick), Vector3(b.x, b.y, thick), Vector3(b.x, b.y, -thick)]
	var order := [0, 1, 2, 0, 2, 3]
	if (four[1] - four[0]).cross(four[2] - four[0]).dot(out) > 0.0:
		order.reverse()
	for i: int in order:
		_st.set_normal(out)
		_st.add_vertex(four[i])


func _tube() -> ArrayMesh:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 128
	for i in sides:
		for corner: Array in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
			var share := float(i + corner[0]) / sides
			_st.set_uv(Vector2(share, 1.0 - corner[1]))
			_st.set_normal(Vector3(sin(share * TAU), 0, cos(share * TAU)))
			_st.add_vertex(Vector3(sin(share * TAU), corner[1], cos(share * TAU)))
	var mesh := _st.commit()
	mesh.custom_aabb = AABB(Vector3(-80, 0, -80), Vector3(160, 8, 160))
	return mesh


## Many copies of the mesh in `mesh_file`, one draw call; a row = [place, four numbers of its own]. Written as text: without a
## window Godot keeps no MultiMesh numbers, so it cannot save them itself.
func _save_many(name: String, mesh_file: String, rows: Array, bounds := AABB()) -> void:
	var numbers := PackedStringArray()
	for row: Array in rows:
		var t: Transform3D = row[0]
		var own: Color = row[1]
		for i in 3:
			for value: float in [t.basis.x[i], t.basis.y[i], t.basis.z[i], t.origin[i]]:
				numbers.append(String.num(value, 4))
		for i in 4:
			numbers.append(String.num(own[i], 4))
	var lines := PackedStringArray(['[gd_resource type="MultiMesh" format=3]', "", '[ext_resource type="Mesh" path="%s%s.res" id="1"]' % [OUT, mesh_file], "",
			"[resource]", "transform_format = 1", "use_custom_data = true"])
	if bounds.has_volume():
		lines.append("custom_aabb = AABB(%s)" % ", ".join([bounds.position.x, bounds.position.y, bounds.position.z, bounds.size.x, bounds.size.y, bounds.size.z]))
	lines.append_array(["instance_count = %d" % rows.size(), 'mesh = ExtResource("1")', "buffer = PackedFloat32Array(%s)" % ", ".join(numbers), ""])
	FileAccess.open(OUT + name + ".tres", FileAccess.WRITE).store_string("\n".join(lines))
	print("make_blade_works: %s, %d copies" % [name, rows.size()])


func _gears() -> void:
	# [degrees round from -Z, metres off, radius, height of its hub, tilt, turns a minute, lost in the haze]
	var hung := [[-24.0, 92.0, 30.0, 25.0, 8.0, 0.35, 0.3], [21.0, 100.0, 21.0, 44.0, -12.0, -0.5, 0.42], [56.0, 88.0, 25.0, 17.0, 5.0, 0.4, 0.34],
			[-72.0, 98.0, 20.0, 40.0, 14.0, -0.55, 0.44], [118.0, 94.0, 27.0, 26.0, -6.0, 0.4, 0.34], [172.0, 98.0, 31.0, 30.0, 9.0, -0.32, 0.38],
			[-138.0, 90.0, 22.0, 36.0, -10.0, 0.5, 0.36]]
	var rows := []
	for g: Array in hung:
		var a := deg_to_rad(g[0])
		var at := Vector3(sin(a) * g[1], g[3], -cos(a) * g[1])
		var look := Basis.looking_at(-Vector3(at.x, 0, at.z), Vector3.UP, true) * Basis.from_euler(Vector3(deg_to_rad(g[4]), deg_to_rad(g[4] * 1.8), 0))
		rows.append([Transform3D(look.scaled_local(Vector3.ONE * g[2]), at), Color(g[5], g[6], 0, 0)])
	_save_many("gears", "gear_shape", rows)


## Metres from `p` to the ground that stays free (0 = on it).
func _from_free(p: Vector2) -> float:
	var line := Vector2(p.x, p.y - clampf(p.y, LINE_FROM, LINE_TO)).length() - LINE_WIDE
	var row := Vector2(maxf(absf(p.x) - ROW_WIDE, 0.0), maxf(absf(p.y) - ROW_DEEP, 0.0))
	return maxf(minf(line, row.length() if row != Vector2.ZERO else 0.0), 0.0)


func _swords() -> void:
	var bag: Array[String] = []
	for kind: String in KINDS:
		for i: int in KINDS[kind][1]:
			bag.append(kind)
	var stand := {}
	var taken: Array[Vector2] = []
	for zone: Array in [["near", 0.0, NEAR, NEAR_COUNT], ["far", NEAR, REACH, FAR_COUNT]]:
		var placed := 0
		var tries := 0
		while placed < zone[3] and tries < 20000:
			tries += 1
			var r := sqrt(_rng.randf_range(pow(zone[1], 2.0), pow(zone[2], 2.0)))
			var p := Vector2.from_angle(_rng.randf() * TAU) * r
			var apart := 0.9 + r * 0.018
			if _from_free(p) <= 0.3 or taken.any(func(q: Vector2) -> bool: return q.distance_to(p) < apart):
				continue
			taken.append(p)
			placed += 1
			var kind: String = bag[_rng.randi() % bag.size()]
			_stand(stand, zone[0], kind, p)
		print("make_blade_works: %d swords stand %s" % [placed, zone[0]])
	for kind: String in KINDS:
		_save(_sword_mesh(kind), "sword_" + kind)
	for key: String in stand:
		_save_many("swords_" + key, "sword_" + key.get_slice("_", 0), stand[key])


func _sword_mesh(kind: String) -> Mesh:
	var scene: Node = (load(WEAPONS + KINDS[kind][0]) as PackedScene).instantiate()
	var part := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var arrays := part.mesh.surface_get_arrays(0)
	scene.free()
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## One sword, point down, its lower part in the ground, leaning a little.
func _stand(stand: Dictionary, zone: String, kind: String, p: Vector2) -> void:
	var size: float = KINDS[kind][2] * _rng.randf_range(0.88, 1.2)
	var length: float = _sword_mesh(kind).get_aabb().end.y * size
	var lean := absf(_rng.randfn(0.0, 13.0))
	var turn := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, deg_to_rad(minf(lean, 34.0))) * Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, _rng.randf() * TAU)
	var seen := length * _rng.randf_range(0.62, 0.84)
	var at := Vector3(p.x, _height(p.x, p.y), p.y) - (turn * Vector3.UP) * seen
	var key := kind + "_" + zone
	if not stand.has(key):
		stand[key] = []
	stand[key].append([Transform3D(turn.scaled_local(Vector3.ONE * size), at), Color(p.length(), _rng.randf(), 0, 0)])


func _card() -> QuadMesh:
	var card := QuadMesh.new()
	card.size = Vector2(2, 2)
	return card


func _embers() -> void:
	_save(_card(), "card")
	var rows := []
	for i in 220:
		var p := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 34.0
		rows.append([Transform3D(Basis.IDENTITY, Vector3(p.x, 0.1, p.y)), Color(_rng.randf(), _rng.randf_range(3.0, 11.0), _rng.randf_range(4.0, 9.0), _rng.randf_range(0.012, 0.035))])
	_save_many("embers", "card", rows, AABB(Vector3(-45, 0, -45), Vector3(90, 14, 90)))


func _smoke() -> void:
	var rows := []
	var count := 13
	for i in count:
		var p := Vector2.from_angle(TAU * (i + _rng.randf_range(0.1, 0.9)) / count) * _rng.randf_range(42.0, 66.0)
		rows.append([Transform3D(Basis.IDENTITY, Vector3(p.x, 0.0, p.y)), Color(_rng.randf(), _rng.randf_range(7.0, 13.0), _rng.randf_range(26.0, 46.0), 0)])
	_save_many("smoke", "card", rows, AABB(Vector3(-85, 0, -85), Vector3(170, 50, 170)))

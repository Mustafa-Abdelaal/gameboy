extends SceneTree
## Phase E style swap test: every StageDef .tres in res://stages/ must build with the
## same loader and keep the battle circle clear. Adding a stage = adding files only.
## Run: godot --path . --script res://tests/stage_swap_test.gd  (not --headless: see note)

const STAGE_DIR := "res://stages/"
const CENTER := Vector3(1.65, 0, -3.25)   # midpoint of party_center and enemy_center
const CLEAR_HEIGHT := 3.0                 # units are about 2 m tall
const FLOOR_OK := ["Floor", "Plinth", "Step0", "Step1", "EdgeGlow", "Water", "Lava"]  # flat or ring parts; a ring's box covers the centre

var failures := 0

func _initialize() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		# The dummy renderer keeps no MultiMesh data, so the checks would lie.
		push_error("run with a renderer (xvfb-run on Linux), not --headless")
		quit(2)
		return
	var env := WorldEnvironment.new()
	var key := DirectionalLight3D.new()
	var rim := DirectionalLight3D.new()
	var root3d := Node3D.new()
	for n in [env, key, rim, root3d]:
		get_root().add_child(n)
	var ids := {}
	var count := 0
	for f in DirAccess.get_files_at(STAGE_DIR):
		if not f.ends_with(".tres"):
			continue
		var res := load(STAGE_DIR + f)
		if not (res is StageDef):
			continue
		var def := res as StageDef
		count += 1
		_check(def.id != "" and not ids.has(def.id), f, "id missing or duplicate")
		ids[def.id] = true
		_check(def.arena != null, f, "no arena scene")
		_check(def.sky_material != null, f, "no sky material")
		_check(def.lighting != null, f, "no lighting preset")
		var t0 := Time.get_ticks_usec()
		StageLoader.build(def, root3d, CENTER, env, key, rim)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		_check(root3d.find_child("Floor", true, false) != null, f, "arena has no node named Floor")
		var hits := _intrusions(root3d, def.battle_radius)
		_check(hits.is_empty(), f, "geometry inside battle circle: %s" % ", ".join(hits))
		print("STAGE %s checked build_ms=%.1f nodes=%d" % [def.id, ms, _count(root3d)])
	_check(count >= 3, "folder", "expected at least 3 stages, found %d" % count)
	print("RESULT %s stages=%d failures=%d" % ["PASS" if failures == 0 else "FAIL", count, failures])
	quit(1 if failures > 0 else 0)


func _check(ok: bool, where: String, msg: String) -> void:
	if not ok:
		failures += 1
		push_error("%s: %s" % [where, msg])


func _intrusions(root: Node3D, radius: float) -> PackedStringArray:
	var out := PackedStringArray()
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g.name in FLOOR_OK or g is GPUParticles3D or g is CPUParticles3D:
			continue
		var boxes: Array[AABB] = []
		if g is MultiMeshInstance3D:
			var mm := (g as MultiMeshInstance3D).multimesh
			if mm.instance_count > 0 and mm.get_buffer().is_empty():
				out.append("%s (MultiMesh saved empty)" % g.name)
				continue
			var local := mm.mesh.get_aabb()
			for i in mm.instance_count:
				boxes.append(g.global_transform * mm.get_instance_transform(i) * local)
		elif g is VisualInstance3D:
			boxes.append(g.global_transform * g.get_aabb())
		for b in boxes:
			if _hits_cylinder(b, root.global_position, radius):
				out.append(String(g.name))
				break
	return out


func _hits_cylinder(b: AABB, c: Vector3, r: float) -> bool:
	if b.end.y < c.y + 0.05 or b.position.y > c.y + CLEAR_HEIGHT:
		return false
	var nx := clampf(c.x, b.position.x, b.end.x)
	var nz := clampf(c.z, b.position.z, b.end.z)
	return Vector2(nx - c.x, nz - c.z).length() < r


func _count(n: Node) -> int:
	var k := 1
	for c in n.get_children():
		k += _count(c)
	return k

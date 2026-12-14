extends SceneTree
# Scratch measurement for report 27: cost of skin techniques on 4 characters.
const SH := "shader_type spatial;\ninstance uniform vec4 tint : source_color = vec4(1.0);\nuniform vec4 base : source_color = vec4(1.0);\nvoid fragment(){ ALBEDO = base.rgb * tint.rgb; }\n"
var chars: Array[Node3D] = []
func _init():
	process_frame.connect(_run, CONNECT_ONE_SHOT)
func meshes(n: Node) -> Array:
	return n.find_children("*", "MeshInstance3D", true, false)
func measure(label: String) -> void:
	for i in 3: await process_frame
	var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var ob := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	var vm := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	print("%-44s draw_calls=%4d objects=%3d video_mem=%.1fMB" % [label, dc, ob, vm])
func _run():
	var ps: PackedScene = load("res://models/vroid.glb")
	for i in 4:
		var n: Node3D = ps.instantiate(); root.add_child(n); n.position.x = i * 0.9 - 1.35; chars.append(n)
	var cam := Camera3D.new(); root.add_child(cam); cam.position = Vector3(0, 1.0, 4.5); cam.look_at(Vector3(0, 0.9, 0)); cam.current = true
	var sun := DirectionalLight3D.new(); root.add_child(sun)
	var m0: Array = meshes(chars[0])
	var surf := 0
	for m in m0: surf += (m as MeshInstance3D).mesh.get_surface_count()
	print("per character: meshes=%d surfaces=%d" % [m0.size(), surf])
	await measure("A base, 4 characters")
	# B: two extra outfit meshes per character, hidden (copies of the largest mesh)
	var outfits: Array = []
	for c in chars:
		var big: MeshInstance3D = meshes(c)[0]
		for m in meshes(c): if (m as MeshInstance3D).mesh.get_surface_count() > big.mesh.get_surface_count(): big = m
		for k in 2:
			var o := big.duplicate() as MeshInstance3D; big.get_parent().add_child(o); o.visible = false; outfits.append(o)
	await measure("B +2 hidden outfit meshes each")
	var t := Time.get_ticks_usec()
	for o in outfits: o.visible = true
	print("   toggle 8 outfit meshes visible: %d us" % (Time.get_ticks_usec() - t))
	await measure("C outfits shown (worst case, all on)")
	for o in outfits: o.visible = false
	# D: per-character duplicated StandardMaterial3D overrides (colour variant)
	t = Time.get_ticks_usec()
	for c in chars:
		for m in meshes(c):
			var mi := m as MeshInstance3D
			for s in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(s)
				if mat == null: continue
				var d := mat.duplicate() as Material
				if d is BaseMaterial3D: (d as BaseMaterial3D).albedo_color = Color(randf(), randf(), randf())
				mi.set_surface_override_material(s, d)
	print("   duplicate+override all surfaces x4: %d us" % (Time.get_ticks_usec() - t))
	await measure("D duplicated material per character")
	# E: one shared ShaderMaterial with an instance uniform tint
	var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = SH; sm.shader = sh
	for c in chars:
		for m in meshes(c):
			var mi := m as MeshInstance3D
			for s in mi.mesh.get_surface_count(): mi.set_surface_override_material(s, sm)
	await measure("E shared shader, no tint set")
	t = Time.get_ticks_usec()
	for c in chars:
		var col := Color(randf(), randf(), randf())
		for m in meshes(c): (m as MeshInstance3D).set_instance_shader_parameter("tint", col)
	print("   set instance tint on 4 characters: %d us" % (Time.get_ticks_usec() - t))
	await measure("E shared shader + instance uniform tint")
	root.get_texture().get_image().save_png("user://shot_skins.png")
	quit()

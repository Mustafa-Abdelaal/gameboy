extends Node3D
## Scratch capture: --stage=<res path> --shot=battle|wide|hidden --out=<png> [--frames=N]
## Units are grey capsules at the game's real formation (battle_presentation.tres values).

const PARTY_CENTER := Vector3(-3.3, 0, -0.3)
const ENEMY_CENTER := Vector3(6.6, 0, -6.2)
const SLOT := Vector3(1.5, 0, 1.5)

var args := {}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var env := WorldEnvironment.new(); add_child(env)
	var key := DirectionalLight3D.new(); key.name = "Key"; key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_max_distance = 30.0
	add_child(key)
	var rim := DirectionalLight3D.new(); rim.name = "Rim"; add_child(rim)
	var stage_root := Node3D.new(); stage_root.name = "Stage"; add_child(stage_root)
	var center := (PARTY_CENTER + ENEMY_CENTER) * 0.5
	var def := load(args.get("stage", "res://stages/obsidian_duel.tres")) as StageDef
	var t0 := Time.get_ticks_usec()
	StageLoader.build(def, stage_root, center, env, key, rim)
	var build_ms := (Time.get_ticks_usec() - t0) / 1000.0
	_units()
	var cam := Camera3D.new(); add_child(cam); cam.current = true
	match args.get("shot", "battle"):
		"wide":
			cam.fov = 50.0
			cam.look_at_from_position(center + Vector3(-16, 10, 13), center + Vector3(0, -1, -3))
		"enemy":
			cam.fov = 40.0
			cam.look_at_from_position(PARTY_CENTER + Vector3(-2.5, 2.0, 2.6), ENEMY_CENTER + Vector3(0, 1.2, 0))
		"hidden":  # brief 12's ultimate step: stage hidden, plain backdrop colour
			stage_root.visible = false
			env.environment.background_mode = Environment.BG_COLOR
			env.environment.background_color = Color(0.0, 0.0, 0.01)
			cam.fov = 44.0
			cam.look_at_from_position(PARTY_CENTER + Vector3(-4.8, 3.2, 3.4), center + Vector3(0, 0.6, -1))
		_:
			cam.fov = 44.0
			cam.look_at_from_position(PARTY_CENTER + Vector3(-4.8, 3.2, 3.4), center + Vector3(0, 0.6, -1))
	var frames := int(args.get("frames", "8"))
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(args.get("out", "/tmp/out.png"))
	print("STAGE %s build_ms=%.1f draw_calls=%d primitives=%d objects=%d nodes=%d vram_mb=%.0f" % [def.id, build_ms,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		_count(stage_root), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	get_tree().quit()

func _count(n: Node) -> int:
	var c := 1
	for k in n.get_children():
		c += _count(k)
	return c

func _units() -> void:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.75, 0.74, 0.72); m.roughness = 0.6
	var e := StandardMaterial3D.new(); e.albedo_color = Color(0.55, 0.2, 0.22); e.roughness = 0.6
	var cap := CapsuleMesh.new(); cap.radius = 0.32; cap.height = 1.7
	for i in 4:
		var mi := MeshInstance3D.new(); mi.mesh = cap; mi.material_override = m
		mi.position = PARTY_CENTER + SLOT * (i - 1.5) + Vector3(0, 0.85, 0); add_child(mi)
	for i in 3:
		var mi := MeshInstance3D.new(); mi.mesh = cap; mi.material_override = e
		mi.scale = Vector3.ONE * 1.25
		mi.position = ENEMY_CENTER + SLOT * (i - 1.0) + Vector3(0, 1.05, 0); add_child(mi)

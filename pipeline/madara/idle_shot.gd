extends SceneTree
## Stills of one idle variation on the real CombatantView. Args: --v=<index> --times=a,b --out=png [--offset=x,y,z --rot=x,y,z]

const CELL := Vector2i(360, 560)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var p := a.substr(2).split("=", true, 1)
		args[p[0]] = p[1] if p.size() > 1 else ""
	root.disable_3d = true  # only the small picture is drawn
	var stage := load("res://content/stages/dirt_duel.tres") as StageData
	var sheets: Array[Image] = []
	var times := String(args["times"]).split(",")
	var yaws := String(args.get("yaws", "0,40,160")).split_floats(",")
	var near := float(args.get("near", "4.2"))
	var vp := SubViewport.new()
	vp.size = CELL
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var world := Node3D.new()
	var we := WorldEnvironment.new()
	var light := DirectionalLight3D.new()
	vp.add_child(world)
	vp.add_child(we)
	vp.add_child(light)
	StageBuilder.build(stage, world, we, light)
	light.rotation_degrees = Vector3(stage.lighting.key_angle_degrees.x, 35.0, 0.0)
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.3, 0.33, 0.4)
	world.visible = false
	var unit := Combatant.new()
	var skin := (load("res://content/skins/madara_default.tres") as SkinData).duplicate(true) as SkinData
	unit.skin = skin
	var view: Node3D = (load("res://game/battle/combatant_view.tscn") as PackedScene).instantiate()
	view.auto_tick = false
	vp.add_child(view)
	view.setup(unit, load("res://content/presentation/battle_presentation.tres"))
	var v: Resource = view._skin.idle_variations[int(args["v"])]
	for key in ["offset", "rot"]:
		if args.has(key):
			var n := String(args[key]).split_floats(",")
			v.set("weapon_offset" if key == "offset" else "weapon_rotation_degrees", Vector3(n[0], n[1], n[2]))
	var camera := Camera3D.new()
	camera.fov = 28.0
	vp.add_child(camera)
	view.tick(0.05)
	print("started ", view.play_idle_variation(v))
	var now := 0.0
	var sheet := Image.create(CELL.x * times.size(), CELL.y * yaws.size(), false, Image.FORMAT_RGBA8)
	for col in times.size():
		printerr("idle_shot: ", times[col])
		while now < float(times[col]):
			view.tick(1.0 / 30.0)
			now += 1.0 / 30.0
		for row in yaws.size():
			var front: Vector3 = view.global_transform.basis.z.rotated(Vector3.UP, deg_to_rad(yaws[row]))
			camera.position = view.global_position + front * near + Vector3(0, 1.35, 0)
			camera.look_at(view.global_position + Vector3(0, 1.0 if near > 3.0 else 1.2, 0))
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var shot := vp.get_texture().get_image()
			shot.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(col * CELL.x, row * CELL.y))
	sheet.save_png(String(args["out"]))
	quit()

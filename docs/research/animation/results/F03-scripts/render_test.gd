extends SceneTree
# F03 G1: camera cheats in Godot 4.8, rendered for real (Xvfb, Compatibility renderer).
var cam: Camera3D
var saber: Node3D
var sk: Skeleton3D
var dummy: Node3D
var sword: Node3D
var att: BoneAttachment3D

func _initialize():
	root.size = Vector2i(960, 1080)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.85, 0.9, 1.0)
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, 30, 0); root.add_child(sun)
	saber = load("res://models/saber.glb").instantiate(); root.add_child(saber)
	sk = saber.find_children("*", "Skeleton3D", true, false)[0]
	dummy = load("res://models/Mannequin_F.glb").instantiate(); root.add_child(dummy)
	dummy.position = Vector3(1.2, 0, -1.5)
	att = BoneAttachment3D.new(); att.bone_name = "Wrist_R"; sk.add_child(att)
	sword = load("res://models/saber_sword.glb").instantiate(); att.add_child(sword)
	cam = Camera3D.new(); cam.fov = 37.5; root.add_child(cam)
	cam.look_at_from_position(Vector3(0.6, 1.2, 3.4), Vector3(0.3, 0.9, 0))
	run.call_deferred()

func shot(name: String) -> Image:
	for i in 4: await process_frame
	var img := root.get_texture().get_image(); img.save_png("res://out/%s.png" % name); return img

func px(bone: String) -> Vector2:
	var p := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin
	return cam.unproject_position(p)

func hand_len() -> float: return px("Wrist_R").distance_to(px("MiddleFinger3_R"))

func count_diff(a: Image, b: Image) -> int:
	var n := 0
	for y in range(0, a.get_height(), 2):
		for x in range(0, a.get_width(), 2):
			var ca := a.get_pixel(x, y); var cb := b.get_pixel(x, y)
			if absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) > 0.15: n += 1
	return n * 4

func run():
	var w := sk.find_bone("Wrist_R")
	var base := await shot("g1_base")
	var h0 := hand_len()
	print("G1a hand length px base ", h0, " sword basis scale ", att.global_transform.basis.get_scale())
	sk.set_bone_pose_scale(w, Vector3.ONE * 1.4)
	await shot("g1_hand14")
	print("G1a hand length px at wrist scale 1.4 ", hand_len(), " ratio ", hand_len() / h0, " finger bone scale ", sk.get_bone_global_pose(sk.find_bone("IndexFinger3_R")).basis.get_scale(), " sword basis scale ", att.global_transform.basis.get_scale())
	# G1b: hide by scale
	sk.set_bone_pose_scale(w, Vector3.ONE * 0.001)
	var hid := await shot("g1_hide_0001")
	print("G1b wrist 0.001: sword scale ", att.global_transform.basis.get_scale(), " pixels changed vs base ", count_diff(base, hid))
	print("G1b --- now scale exactly 0 (watch for errors below) ---")
	sk.set_bone_pose_scale(w, Vector3.ZERO)
	var z := await shot("g1_hide_0")
	print("G1b wrist 0: sword basis ", att.global_transform.basis, " pixels changed vs base ", count_diff(base, z))
	print("G1b --- end scale 0 ---")
	sk.set_bone_pose_scale(w, Vector3.ONE)
	var back := await shot("g1_back")
	print("G1b restored: pixels changed vs base ", count_diff(base, back))
	# G1c: per-camera hiding with layers and cull_mask
	for m in dummy.find_children("*", "VisualInstance3D", true, false): m.layers = 2
	cam.cull_mask = 1
	var culled := await shot("g1_cull")
	print("G1c dummy on layer 2, camera cull_mask 1: pixels changed vs base ", count_diff(base, culled))
	cam.cull_mask = 0xFFFFF
	# G1d: shrink the second figure to half
	dummy.scale = Vector3.ONE * 0.5
	await shot("g1_dummy_half")
	dummy.scale = Vector3.ONE
	# G1e: whole-character visibility off under a cut
	saber.visible = false
	var gone := await shot("g1_saber_hidden")
	print("G1e saber.visible=false: pixels changed vs base ", count_diff(base, gone))
	quit()

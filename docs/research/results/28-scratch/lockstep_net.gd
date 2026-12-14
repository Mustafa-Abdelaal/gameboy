extends SceneTree
## Scratch (brief 28): starts one side of the ENet lockstep test.
## godot --headless --path . -s res://scratch_net/lockstep_net.gd -- --host [--bind=IP] | --client [--addr=HOST_IP] [--desync] [--cheat] [--other-content]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var reg := ContentRegistry.new()
	reg.load_all()
	var node: Node = load("res://scratch_net/net_node.gd").new()
	node.name = "Net"
	root.add_child(node)
	node.call_deferred("setup", "host" if "--host" in args else "client", reg, args)  # multiplayer exists once the node is in the tree

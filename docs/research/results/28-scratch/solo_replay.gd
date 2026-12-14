extends SceneTree
## Scratch (brief 28): plays the real sandbox battle with a fixed "player" and prints
## one checksum per step. Run it in two processes and diff the output.
## Args after --: [seed] [style]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seed_value := int(args[0]) if args.size() > 0 else 12345
	var style := args[1] if args.size() > 1 else "first"
	var reg := ContentRegistry.new()
	reg.load_all()
	var sb := reg.sandbox()
	var sim := BattleSim.new(sb.party, sb.encounter.enemies, reg.balance(), seed_value, sb.back_row, sb.support)
	sim.start()
	var steps := 0
	var inputs: Array = []
	while not sim.is_over() and steps < 2000:
		LockstepCore.run_auto(sim)
		if sim.is_over():
			break
		var batch: Array
		if sim.needs_replacement():
			batch = [LockstepCore.act("replace", sim.replacement_choices()[0])]
		else:
			batch = LockstepCore.choose(sim, style)
		inputs.append(batch)
		if not LockstepCore.apply(sim, batch):
			print("REFUSED ", batch)
			break
		steps += 1
		print("step %d %s" % [steps, LockstepCore.checksum(sim)])
	var log_bytes := var_to_bytes(inputs).size()
	print("END outcome=%d steps=%d turn=%d final=%s input_log_bytes=%d" % [sim.outcome, steps, sim.turn_number, LockstepCore.checksum(sim), log_bytes])
	print("hash_probe ", hash([12345, "run"]), " ", hash("a"))
	quit()

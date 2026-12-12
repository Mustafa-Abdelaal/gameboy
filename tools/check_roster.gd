extends SceneTree
## Headless check that every character in content/ can fight: for each one, a squad with it in the
## front row against the sandbox encounter, played to the end by a bot; and, when it has an assist
## or a support skill, the same fight with it in the back row or the support zone.
## Run: tools/godot.sh headless --script res://tools/check_roster.gd (tools/verify.sh does it).

const MAX_STEPS := 5000  # safety stop per battle, not a gameplay number

var registry := ContentRegistry.new()
var problems := PackedStringArray()


func _init() -> void:
	registry.load_all()
	var sandbox := registry.sandbox()
	var checked := 0
	for res in registry.all_of(&"CharacterData"):
		var c := res as CharacterData
		var others: Array = sandbox.party.filter(func(p): return p.id != c.id)
		_fight("%s front" % c.id, [c] + others.slice(0, sandbox.party.size() - 1), [], [], sandbox)
		if c.assist != null:
			_fight("%s back row" % c.id, others, [c], [], sandbox)
		if c.can_be_support():
			_fight("%s support" % c.id, others, [], [c], sandbox)
		checked += 1
	for p in problems:
		printerr("check_roster: PROBLEM: %s" % p)
	print("check_roster: %d characters fought, %d problems" % [checked, problems.size()])
	quit(1 if not problems.is_empty() else 0)


func _fight(label: String, party: Array, back: Array, support: Array, sandbox: SandboxConfig) -> void:
	var sim := BattleSim.new(party, sandbox.encounter.enemies, registry.balance(), sandbox.rng_seed, back, support)
	var steps := 0
	while not sim.is_over() and steps < MAX_STEPS:
		steps += 1
		if sim.needs_replacement():
			sim.queue_replacement(sim.replacement_choices()[0])
			sim.resolve_all()
		elif sim.has_queued_actions():
			sim.resolve_next()
		elif sim.is_player_turn():
			var usable := sim.usable_actions()
			if usable.is_empty():
				sim.skip_turn()
			else:
				sim.perform(usable[0], sim.valid_targets(usable[0])[0])
		else:
			sim.run_enemy_turn()
	if not sim.is_over():
		problems.append("%s: the battle did not finish in %d steps" % [label, MAX_STEPS])

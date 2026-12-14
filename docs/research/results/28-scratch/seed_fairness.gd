extends SceneTree
## Scratch (brief 28): does a shared seed give two players the same enemies
## when they make different non-battle choices? Checks EndlessRun and RunState.

func _names(sim: BattleSim) -> String:
	var out: PackedStringArray = []
	for u in sim.enemies + sim.enemy_queue:
		out.append(str(u.data.id))
	return ",".join(out) + " seed_state=" + str(sim.rng.state)


func _initialize() -> void:
	var reg := ContentRegistry.new()
	reg.load_all()
	# --- Endless: player A ends wave 1 with everyone alive, player B with one hero down.
	for wave_cleared in [1]:
		var a := EndlessRun.new(reg.endless(), reg.balance(), reg.upgrades(), 777)
		var b := EndlessRun.new(reg.endless(), reg.balance(), reg.upgrades(), 777)
		var sa := a.start_wave()
		var sb := b.start_wave()
		print("endless wave1 A: ", _names(sa))
		print("endless wave1 B: ", _names(sb))
		b.squad[0].hp = 0  # B lost two heroes in wave 1 (one fallen hero draws randi_range(0,0), which uses no random number)
		b.squad[1].hp = 0
		var ca := a.make_rewards()
		var cb := b.make_rewards()
		print("squad size ", b.squad.size(), " B hero0 hp ", b.squad[0].hp, " cards A ", ca.map(func(c): return c.title), " cards B ", cb.map(func(c): return c.title))
		print("endless wave2 A: ", _names(a.start_wave()))
		print("endless wave2 B: ", _names(b.start_wave()))
	# --- Node-map run: player B pays for one shop refresh before the first fight.
	var ra := RunState.new(reg.run_config(), reg.balance(), [], [], &"normal", 777)
	var rb := RunState.new(reg.run_config(), reg.balance(), [], [], &"normal", 777)
	rb.gold += 10
	print("run B refreshed shop: ", rb.refresh_shop())
	var na := ra.available_nodes()[0].id
	ra.choose_node(na)
	rb.choose_node(na)
	print("run fight1 A: ", _names(ra.start_battle()))
	print("run fight1 B: ", _names(rb.start_battle()))
	quit()

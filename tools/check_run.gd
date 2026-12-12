extends SceneTree
## Tiny headless check of the node-map run: maps for every difficulty, a duplicate buy, a fight.
## Run: tools/godot.sh headless --script res://tools/check_run.gd   (tools/verify.sh does it)

func _init() -> void:
	var registry := ContentRegistry.new()
	registry.load_all()
	var config := registry.run_config()
	var problems := PackedStringArray()
	var roster: Array = config.roster.duplicate()
	for d in config.difficulties:
		var map := RunMap.generate(config, d.node_count, 7)
		if map.nodes.size() != d.node_count:
			problems.append("%s: %d nodes, wanted %d" % [d.id, map.nodes.size(), d.node_count])
		if map.boss_node().kind != RunNode.Kind.BOSS or map.layers[map.layers.size() - 1].size() != 1:
			problems.append("%s: boss is not alone in the last layer" % d.id)
		if not map.is_reachable_all():
			problems.append("%s: a node is unreachable" % d.id)
	var run := RunState.new(config, registry.balance(), roster, registry.upgrades(), &"short", 3)
	run.gold = 1000
	var item := ShopItem.new()
	item.kind = ShopItem.Kind.CHARACTER
	item.character = run.owned[0].data
	item.price = config.character_price
	if not run.buy(item) or run.owned[0].star != 2:
		problems.append("buying a duplicate did not raise the star")
	run.choose_node(run.available_nodes()[0].id)
	var sim := run.start_battle()
	if sim.enemies.is_empty() or sim.party.is_empty():
		problems.append("battle has no enemies or no party")
	_check_save(registry, problems)
	for p in problems:
		printerr(p)
	print("check_run: %s" % ("OK" if problems.is_empty() else "FAILED"))
	quit(1 if not problems.is_empty() else 0)


## Save and resume: advance a run, buy, round trip through JSON, compare.
func _check_save(registry: ContentRegistry, problems: PackedStringArray) -> void:
	var config := registry.run_config()
	var a := RunState.new(config, registry.balance(), config.roster.duplicate(), registry.upgrades(), &"normal", 11)
	a.gold = 1000
	for i in 3:
		a.choose_node(a.available_nodes()[0].id)
		if a.current().kind == RunNode.Kind.SHOP:
			for item in a.shop_stock():
				a.buy(item)
		a.finish_node()
	a.upgrades_taken.append(registry.upgrades()[0])
	var text := JSON.stringify(a.to_dict())
	var b := RunState.from_dict(JSON.parse_string(text), registry)
	if b == null:
		problems.append("save: from_dict returned null")
		return
	var ids_a := a.available_nodes().map(func(n: RunNode) -> int: return n.id)
	var ids_b := b.available_nodes().map(func(n: RunNode) -> int: return n.id)
	if ids_a != ids_b or a.gold != b.gold or a.nodes_cleared != b.nodes_cleared or a.upgrades_taken != b.upgrades_taken:
		problems.append("save: nodes, gold, cleared count or upgrades differ after restore")
	var tag := func(h: OwnedHero) -> String: return "%s%d" % [h.data.id, h.star]
	if a.owned.map(tag) != b.owned.map(tag):
		problems.append("save: heroes or stars differ after restore")
	a.choose_node(ids_a[0])
	b.choose_node(ids_b[0])
	if a.current().is_fight():
		var sa := a.start_battle()
		var sb := b.start_battle()
		var names_a := sa.enemies.map(func(u: Combatant) -> String: return "%s:%d" % [u.data.id, u.max_hp])
		var names_b := sb.enemies.map(func(u: Combatant) -> String: return "%s:%d" % [u.data.id, u.max_hp])
		if names_a != names_b:
			problems.append("save: next fight differs after restore")
	else:
		var sa := a.shop_stock().map(func(i: ShopItem) -> String: return "%d%s" % [i.kind, i.character.id if i.character else ""])
		var sb := b.shop_stock().map(func(i: ShopItem) -> String: return "%d%s" % [i.kind, i.character.id if i.character else ""])
		if sa != sb:
			problems.append("save: shop differs after restore")
	# an open shop keeps its stock and sold flags
	var c := RunState.new(config, registry.balance(), config.roster.duplicate(), registry.upgrades(), &"normal", 5)
	c.gold = 1000
	c._node_open = true
	c.current_node = c.map.layers[0][0]
	c.map.nodes[c.current_node].kind = RunNode.Kind.SHOP
	c.buy(c.shop_stock()[0])
	var d := RunState.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())), registry)
	if d == null or not d.is_open() or not d.shop_stock()[0].sold or d.gold != c.gold:
		problems.append("save: open shop not restored")
	# a missing character id drops the save
	var bad := a.to_dict()
	bad["owned"][0]["id"] = "no_such_hero"
	if RunState.from_dict(bad, registry) != null:
		problems.append("save: unknown id did not discard the save")
	# file round trip in a temp path
	SaveStore.path_override = "user://check_run_tmp.cfg"
	SaveStore.save_run(a.to_dict())
	if not SaveStore.has_run() or SaveStore.load_run().is_empty():
		problems.append("save: file round trip failed")
	SaveStore.delete_run()
	if SaveStore.has_run():
		problems.append("save: delete_run kept the file")
	SaveStore.path_override = ""

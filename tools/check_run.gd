extends SceneTree
## Tiny headless check of the node-map run: maps for every difficulty, the pool and shop, a buy and a
## merge, a reward node, a fight, and the save round trip.
## Run: tools/godot.sh headless --script res://tools/check_run.gd   (tools/verify.sh does it)

func _init() -> void:
	var registry := ContentRegistry.new()
	registry.load_all()
	var config := registry.run_config()
	var problems := PackedStringArray()
	for d in config.difficulties:
		var map := RunMap.generate(config, d.node_count, 7)
		if map.nodes.size() != d.node_count:
			problems.append("%s: %d nodes, wanted %d" % [d.id, map.nodes.size(), d.node_count])
		if map.boss_node().kind != RunNode.Kind.BOSS or map.layers[map.layers.size() - 1].size() != 1:
			problems.append("%s: boss is not alone in the last layer" % d.id)
		if not map.is_reachable_all():
			problems.append("%s: a node is unreachable" % d.id)
	var run := RunState.new(config, registry.balance(), [], [], &"short", 3)
	if run.owned.size() != config.starting_squad_size or run.gold != config.gold_start:
		problems.append("start: wrong squad size or gold")
	if run.pool.total() != config.pool_copies * config.characters.size() - config.starting_squad_size:
		problems.append("start: the starting squad did not come out of the pool")
	run.gold = 100
	var slot := run.shop_offers().find_custom(func(o: CharacterData) -> bool: return o != null)
	var bought_id := run.shop_offers()[slot].id
	var before := run.pool.count(bought_id)
	if not run.buy_offer(slot) or run.pool.count(bought_id) != before - 1:
		problems.append("shop: buying did not take a copy from the pool")
	if run.team.bench.heroes().size() != 1:
		problems.append("shop: bought copy is not on the bench")
	run.choose_node(run.available_nodes()[0].id)
	var sim := run.start_battle()
	if sim.enemies.is_empty() or sim.party.is_empty():
		problems.append("battle has no enemies or no party")
	_check_save(registry, problems)
	_check_weapons(registry, problems)
	for p in problems:
		printerr(p)
	print("check_run: %s" % ("OK" if problems.is_empty() else "FAILED"))
	quit(1 if not problems.is_empty() else 0)


## Weapons: every character has one signature weapon, buying and equipping work, a fight gives the
## owner the signature move, and weapons survive the save round trip.
func _check_weapons(registry: ContentRegistry, problems: PackedStringArray) -> void:
	var config := registry.run_config()
	for row in config.characters:
		var signatures := config.weapons.filter(func(w: WeaponData) -> bool: return w.signature_owner == row.character.id)
		if signatures.size() != 1:
			problems.append("weapons: %s has %d signature weapons, wanted 1" % [row.character.id, signatures.size()])
	var run := RunState.new(config, registry.balance(), [], [], &"short", 3)
	run.enter_item_shop()
	run.gold = 1000
	if not run.buy_weapon_offer(0) or run.bag.items.size() != 1:
		problems.append("weapons: buying an offer did not put a weapon in the bag")
	var hero := run.team.board.heroes()[0]
	var own := config.weapon_for(StringName("%s_weapon" % hero.data.id))
	if own == null:
		problems.append("weapons: no signature weapon named %s_weapon" % hero.data.id)
		return
	run.bag.add(OwnedWeapon.make(own))
	if not run.equip_weapon(run.bag.items.size() - 1, RunTeam.Place.BOARD, run.team.board.slots.find(hero)):
		problems.append("weapons: equip failed")
	run.choose_node(run.available_nodes()[0].id)
	if run.current().kind == RunNode.Kind.REWARD:
		run.open_reward()
		run.choose_node(run.available_nodes()[0].id)
	var sim := run.start_battle()
	var has_signature := false
	for unit in sim.party + sim.back_row:
		if unit.data == hero.data:
			has_signature = unit.moves.has(own.signature_move)
	if not has_signature and run.team.board.heroes_in(Board.Zone.FRONT).has(hero):
		problems.append("weapons: the owner's battle moves lack the signature move")
	var b := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), registry)
	if b == null or b.bag.items.size() != run.bag.items.size() or b.weapon_shop.to_array() != run.weapon_shop.to_array():
		problems.append("weapons: bag or item shop differ after the save round trip")


## Save and resume: advance a run, buy, round trip through JSON, compare.
func _check_save(registry: ContentRegistry, problems: PackedStringArray) -> void:
	var config := registry.run_config()
	var a := RunState.new(config, registry.balance(), [], [], &"normal", 11)
	a.gold = 1000
	for i in 3:
		a.choose_node(a.available_nodes()[0].id)
		if a.current().kind == RunNode.Kind.REWARD:
			a.open_reward()
		else:
			a.finish_node()
		for s in config.shop_size:
			a.buy_offer(s)
	var text := JSON.stringify(a.to_dict())
	var b := RunState.from_dict(JSON.parse_string(text), registry)
	if b == null:
		problems.append("save: from_dict returned null")
		return
	var ids_a := a.available_nodes().map(func(n: RunNode) -> int: return n.id)
	var ids_b := b.available_nodes().map(func(n: RunNode) -> int: return n.id)
	if ids_a != ids_b or a.gold != b.gold or a.nodes_cleared != b.nodes_cleared or not is_equal_approx(a.rarity_boost, b.rarity_boost):
		problems.append("save: nodes, gold, cleared count or boost differ after restore")
	var tag := func(h: OwnedHero) -> String: return "%s%d" % [h.data.id, h.rank]
	if a.owned.map(tag) != b.owned.map(tag) or a.pool.to_dict() != b.pool.to_dict():
		problems.append("save: heroes, ranks or pool differ after restore")
	if a.shop.to_array() != b.shop.to_array():
		problems.append("save: shop offers differ after restore")
	a.choose_node(ids_a[0])
	b.choose_node(ids_b[0])
	if a.current().is_fight():
		var sa := a.start_battle()
		var sb := b.start_battle()
		var names_a := sa.enemies.map(func(u: Combatant) -> String: return "%s:%d" % [u.data.id, u.max_hp])
		var names_b := sb.enemies.map(func(u: Combatant) -> String: return "%s:%d" % [u.data.id, u.max_hp])
		if names_a != names_b:
			problems.append("save: next fight differs after restore")
	# an open reward node is saved as open and pays when reopened
	var c := RunState.new(config, registry.balance(), [], [], &"normal", 5)
	c._node_open = true
	for n in c.map.nodes:
		if n.kind == RunNode.Kind.REWARD:
			c.current_node = n.id
	var d := RunState.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())), registry)
	if d == null or not d.is_open() or d.open_reward() != config.reward_gold:
		problems.append("save: open reward node not restored")
	# an old save format or a missing character id drops the save
	var old := a.to_dict()
	old["version"] = 1
	if RunState.from_dict(old, registry) != null:
		problems.append("save: an old-format save was not discarded")
	var bad := a.to_dict()
	for i in bad["board"].size():
		if bad["board"][i] != null:
			bad["board"][i]["id"] = "no_such_hero"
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

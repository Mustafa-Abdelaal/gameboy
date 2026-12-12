extends SceneTree
## Headless check of the account progression (spec 03): profile round trip, earning Shards, buying and
## selling characters, slot and buff effects on a RunState, difficulty unlock after a win.
## Run: tools/godot.sh headless --script res://tools/check_meta.gd   (tools/verify.sh does it)

func _init() -> void:
	SaveStore.path_override = "user://check_meta_tmp.cfg"  # never touch the owner's profile
	SaveStore.delete_profile()
	var registry := ContentRegistry.new()
	registry.load_all()
	var meta := registry.meta()
	var config := registry.run_config()
	var problems := PackedStringArray()
	var p := MetaProfile.create(meta)
	if p.owned.size() != meta.starting_roster.size() or p.shards != meta.start_shards:
		problems.append("new profile: wrong start")
	# earning
	var win := MetaProfile.reward_for(meta, 12, true)
	var loss := MetaProfile.reward_for(meta, 12, false)
	if win != 12 * meta.shards_per_node + meta.shards_boss_bonus or loss <= 0 or loss >= win:
		problems.append("earning: win %d / defeat %d are wrong" % [win, loss])
	# buying and selling
	p.shards = 1000
	var newcomer: CharacterData = null
	for c in config.roster:
		if not p.owns(c):
			newcomer = c
	if newcomer == null or not p.buy_character(meta, newcomer) or p.star_of(newcomer) != 1:
		problems.append("buy: a new character was not added")
	var price := p.price_of(meta, newcomer)
	if p.shards != 1000 - price or not p.buy_character(meta, newcomer) or p.star_of(newcomer) != 2:
		problems.append("buy: a duplicate did not raise the permanent star or the price was wrong")
	var before := p.shards
	if not p.sell_character(meta, newcomer) or p.owns(newcomer) or p.shards != before + floori(price * 2 * meta.sell_refund_share):
		problems.append("sell: refund or removal wrong")
	while p.owned.size() > meta.min_owned:
		p.sell_character(meta, registry.character(StringName(p.owned.keys()[0])))
	if p.sell_character(meta, registry.character(StringName(p.owned.keys()[0]))) or p.owned.size() != meta.min_owned:
		problems.append("sell: sold below the minimum")
	p.shards = 0
	if p.buy_character(meta, newcomer) or p.buy_squad_slot(meta) or p.buy_buff(meta.buffs[0]):
		problems.append("buy: bought without Shards")
	# slots and buffs reach the RunState
	p.shards = 100000
	p.buy_squad_slot(meta)
	p.buy_back_slot(meta)
	for b in meta.buffs:
		p.buy_buff(b)
	var bonus := p.bonus(meta)
	var run := RunState.new(config, registry.balance(), config.roster.duplicate(), registry.upgrades(), &"short", 5, bonus)
	if run.owned.size() != config.starting_squad_size + 1 or run.gold <= config.gold_start:
		problems.append("bonus: squad size or starting gold not raised")
	var plain := RunState.new(config, registry.balance(), config.roster.duplicate(), registry.upgrades(), &"short", 5)
	var hero := run.owned[0]
	if run.make_combatant(hero, 0, Board.Zone.FRONT).max_hp <= plain.make_combatant(plain.owned[0], 0, Board.Zone.FRONT).max_hp and run.owned[0].data == plain.owned[0].data:
		problems.append("bonus: max HP not raised")
	run.shop.offers[0] = registry.character(&"kiana")
	if run.offer_price(0) > config.row_for(&"kiana").price:
		problems.append("bonus: shop discount missing")
	var restored := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), registry)
	if restored == null or restored.bonus.squad_slots != 1 or restored.bonus.gold != bonus.gold:
		problems.append("bonus: not kept in the run save")
	for i in 100:  # buffs stop at their cap
		for b in meta.buffs:
			p.buy_buff(b)
	if p.buff_level(meta.buffs[0]) != meta.buffs[0].cap:
		problems.append("buff: cap not respected")
	# a chosen squad
	var pick: Array = [p.owned.keys()[0], p.owned.keys()[1]]
	var chosen := RunState.new(config, registry.balance(), config.roster.duplicate(), registry.upgrades(), &"short", 5, bonus, pick.map(func(id: String) -> CharacterData: return registry.character(StringName(id))))
	if chosen.owned.size() != 2 or str(chosen.owned[0].data.id) != pick[0]:
		problems.append("squad pick: chosen heroes not used")
	# stock: same until a run ends, rotates after
	var s1 := p.stock(meta, config.roster).map(func(c: CharacterData) -> String: return str(c.id))
	var s2 := p.stock(meta, config.roster).map(func(c: CharacterData) -> String: return str(c.id))
	if s1 != s2 or s1.size() != meta.stock_size:
		problems.append("stock: not stable between visits")
	# unlocks
	var normal := config.difficulty(&"normal")
	var long_d := config.difficulty(&"long")
	var q := MetaProfile.create(meta)
	if not q.difficulty_unlocked(config.difficulty(&"short")) or q.difficulty_unlocked(normal) or q.difficulty_unlocked(long_d):
		problems.append("unlock: wrong start state")
	var money := q.shards
	var earned := q.finish_run(meta, &"short", 12, true)
	if q.shards != money + earned or not q.difficulty_unlocked(normal) or q.difficulty_unlocked(long_d) or q.stock_round != 1:
		problems.append("unlock: a Short win did not open Normal only")
	q.finish_run(meta, &"normal", 5, false)
	if q.difficulty_unlocked(long_d):
		problems.append("unlock: a defeat opened Long")
	q.finish_run(meta, &"normal", 20, true)
	if not q.difficulty_unlocked(long_d):
		problems.append("unlock: a Normal win did not open Long")
	# file round trip
	SaveStore.save_profile(p.to_dict())
	var loaded := MetaProfile.from_dict(SaveStore.load_profile(), meta, registry)
	if loaded.to_dict() != p.to_dict():
		problems.append("profile: file round trip differs")
	if MetaProfile.from_dict({"owned": "junk"}, meta, registry).owned.size() != meta.starting_roster.size():
		problems.append("profile: damaged data did not give a new profile")
	SaveStore.delete_profile()
	SaveStore.path_override = ""
	for pr in problems:
		printerr(pr)
	print("check_meta: %s" % ("OK" if problems.is_empty() else "FAILED"))
	quit(1 if not problems.is_empty() else 0)

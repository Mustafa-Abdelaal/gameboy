extends SceneTree
## Brief 20 lab: prints every hero's stats and moves (total damage multiplier, SP, energy) as CSV,
## plus every enemy. Read-only. Run: tools/godot.sh headless --script res://tools/_scratch/b20_dump.gd


func _init() -> void:
	var reg := ContentRegistry.new()
	reg.load_all()
	print("HEROES")
	print("id,hp,atk,def,spd,energy_max,crit_c,crit_d,move_kind,move_id,sp,energy_gain,energy_cost,dmg_mult_single,dmg_mult_aoe,hits,heal_mult,other_effects")
	var chars := reg.all_of(&"CharacterData")
	chars.sort_custom(func(a, b): return String(a.id) < String(b.id))
	for res in chars:
		var c := res as CharacterData
		for m in c.all_moves():
			print(_row(c, m))
		if c.support_skill != null:
			print(_row(c, c.support_skill))
	print("ENEMIES")
	print("id,hp,atk,def,spd,flat_cut,layers,phases,moves(weight:mult:target)")
	for res in reg.all_of(&"EnemyData"):
		var e := res as EnemyData
		var mv := []
		for entry in e.moves:
			var s := 0.0
			var aoe := 0.0
			for ef in entry.move.effects:
				if ef is DamageEffect:
					if ef.target == EffectData.Target.ALL_ENEMIES:
						aoe += ef.multiplier
					else:
						s += ef.multiplier
			mv.append("%s w%.1f s%.2f a%.2f%s" % [entry.move.id, entry.weight, s, aoe, " TELEGRAPH" if entry.telegraphed else ""])
		print("%s,%d,%d,%d,%d,%d,%d,%d,%s" % [e.id, e.max_hp, e.attack, e.defense, e.speed, e.flat_damage_cut, e.shield_layers, e.phases.size(), " | ".join(mv)])
	var bal := reg.balance()
	print("BALANCE defense_constant=%s crit=%s x%s" % [bal.defense_constant, bal.base_crit_chance, bal.base_crit_multiplier])
	quit(0)


func _row(c: CharacterData, m: MoveData) -> String:
	var single := 0.0
	var aoe := 0.0
	var hits := 0
	var heal := 0.0
	var other := []
	for ef in m.effects:
		if ef is DamageEffect:
			hits += ef.hits
			if ef.target == EffectData.Target.ALL_ENEMIES:
				aoe += ef.multiplier
			else:
				single += ef.multiplier
		elif ef is HealEffect:
			heal += ef.multiplier
		elif ef != null:
			other.append(ef.get_script().get_global_name())
	return "%s,%d,%d,%d,%d,%d,%.2f,%.2f,%s,%s,%d,%d,%d,%.2f,%.2f,%d,%.2f,%s" % [c.id, c.max_hp, c.attack, c.defense, c.speed, c.max_energy, c.crit_chance, c.crit_damage, MoveData.Kind.keys()[m.kind], m.id, m.skill_point_change, m.energy_gain, m.energy_cost, single, aoe, hits, heal, "+".join(other)]

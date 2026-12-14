extends SceneTree
## Brief 20 lab (scratch only, not part of the game). Compares battle bots, builds a per-hero
## win-rate table and shows paired seeds (common random numbers). Uses BattleSim only.
## Run from a scratch copy of the repo:
##   tools/godot.sh headless --script res://tools/_scratch/b20_lab.gd -- --exp=bots --seeds=200
##   ... --exp=heroes --seeds=6 --scenario=hard
##   ... --exp=crn --seeds=400
## Every battle is rebuilt from (scenario, squad, seed), so a "copy" of a battle is a replay of the
## recorded decisions; rollouts then re-seed the battle's random generator so a bot cannot see
## future crits or enemy picks.

const MAX_STEPS := 20000
const HEAL_BELOW := 0.5
const BUFF_COOLDOWN := 3
const SP_LOW := 1

var reg := ContentRegistry.new()
var args := {}
var bal: BalanceConfig
var run_cfg: RunConfig

# Per-battle bot state
var _buff_wait := {}
var _bot_rng := RandomNumberGenerator.new()
var decisions_made := 0
var decision_usec := 0


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var s: String = a.trim_prefix("--")
		var parts := s.split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else "true"
	reg.load_all()
	bal = reg.balance()
	run_cfg = reg.run_config()
	if args.has("fix-outliers"):  # in memory only: undo the two values that look like test leftovers
		_char(&"kiana").attack = 110
		for e in _char(&"ashbrand").basic.effects:
			if e is DamageEffect:
				e.multiplier = 1.0
	if args.has("defense-constant"):
		bal.defense_constant = float(args["defense-constant"])
	match String(args.get("exp", "bots")):
		"bots":
			_exp_bots()
		"heroes":
			_exp_heroes()
		"crn":
			_exp_crn()
		"speed":
			_exp_speed()
		"clonecheck":
			_exp_clonecheck()
	quit(0)


# --- Scenarios --------------------------------------------------------------------------------

func _char(id: StringName) -> CharacterData:
	for r in reg.all_of(&"CharacterData"):
		if r.id == id:
			return r
	push_error("no character %s" % id)
	return null


func _enemy(id: StringName) -> EnemyData:
	for r in reg.all_of(&"EnemyData"):
		if r.id == id:
			return r
	push_error("no enemy %s" % id)
	return null


## Enemies and their HP / attack multipliers for a scenario name.
func _scenario(name: String) -> Dictionary:
	match name:
		"sandbox":
			return {"enemies": [_enemy(&"mire_gnawer"), _enemy(&"hollow_sentinel")], "hp": 1.0, "atk": 1.0, "boss_hp": 1.0, "boss_atk": 1.0}
		"hard":  # a run hard fight at depth 5 (growth^4 times the hard multipliers in run.tres)
			var g_hp := pow(run_cfg.hp_growth, 4) * run_cfg.hard_hp_mult
			var g_atk := pow(run_cfg.attack_growth, 4) * run_cfg.hard_attack_mult
			return {"enemies": [_enemy(&"mire_gnawer"), _enemy(&"hollow_sentinel"), _enemy(&"marsh_brute")], "hp": g_hp, "atk": g_atk, "boss_hp": 1.0, "boss_atk": 1.0}
		"boss":  # the Hollow Tyrant at depth 6, with the run's boss multipliers scaled by --boss-scale
			var k := float(args.get("boss-scale", "0.5"))
			return {"enemies": [_enemy(&"hollow_tyrant")], "hp": pow(run_cfg.hp_growth, 5), "atk": pow(run_cfg.attack_growth, 5), "boss_hp": run_cfg.boss_hp_mult * k, "boss_atk": run_cfg.boss_attack_mult * k}
	push_error("unknown scenario %s" % name)
	return {}


func _make_sim(scn: Dictionary, squad: Array, seed_value: int) -> BattleSim:
	var sim := BattleSim.new(squad, scn["enemies"], bal, seed_value)
	var hp_f: float = scn["hp"]
	var atk_f: float = scn["atk"]
	sim.summon_scaler = func(unit: Combatant) -> void:
		unit.max_hp = maxi(roundi(unit.max_hp * hp_f), 1)
		unit.hp = unit.max_hp
		unit.attack = maxi(roundi(unit.attack * atk_f), 1)
	var all: Array[Combatant] = sim.enemies.duplicate()
	all.append_array(sim.enemy_queue)
	for i in all.size():
		var u := all[i]
		var hm := hp_f
		var am := atk_f
		if (u.data as EnemyData).phases.size() > 0:
			hm *= float(scn["boss_hp"])
			am *= float(scn["boss_atk"])
		u.max_hp = maxi(roundi(u.max_hp * hm), 1)
		u.hp = u.max_hp
		u.attack = maxi(roundi(u.attack * am), 1)
	return sim


# --- Driving a battle with recorded decisions (so it can be replayed) ---------------------------

## Runs the steps that need no decision. Stops at a hero decision, a replacement, or the end.
func _advance(sim: BattleSim) -> void:
	var steps := 0
	while not sim.is_over() and steps < MAX_STEPS:
		steps += 1
		if sim.needs_replacement():
			return
		elif sim.has_queued_actions():
			sim.resolve_next()
		elif sim.is_player_turn():
			return
		else:
			sim.run_enemy_turn()


func _unit(sim: BattleSim, key: String) -> Combatant:
	if key == "":
		return null
	for u in sim.all_units():
		if u.key == key:
			return u
	for u in sim.enemy_queue:
		if u.key == key:
			return u
	return null


func _move_by_id(unit: Combatant, id: StringName) -> MoveData:
	for m in unit.moves:
		if m.id == id:
			return m
	return null


## Applies one decision. Kinds: ult (unit, target), move (id, target), skip, repl (unit).
func _apply(sim: BattleSim, d: Array) -> void:
	match d[0]:
		"ult":
			if sim.queue_ultimate(_unit(sim, d[1]), _unit(sim, d[2])):
				sim.resolve_all()
		"move":
			var actor := sim.current_actor()
			sim.perform(_move_by_id(actor, d[1]), _unit(sim, d[2]))
		"skip":
			sim.skip_turn()
		"repl":
			sim.queue_replacement(_unit(sim, d[1]))
			sim.resolve_all()


## Rebuilds the battle and replays the decisions: a full copy of the battle at that point.
func _replay(scn: Dictionary, squad: Array, seed_value: int, decisions: Array) -> BattleSim:
	var sim := _make_sim(scn, squad, seed_value)
	_advance(sim)
	for d in decisions:
		_apply(sim, d)
		_advance(sim)
	return sim



# --- A lab-only deep copy of a battle (BattleSim has no clone; this copies its fields) ----------

const SIM_FIELDS := ["skill_points", "outcome", "turn_number", "_end_deferred", "_deferred_multiplier", "_move_depth", "_follow_ups_left", "_follow_chain", "_in_follow_up", "summon_scaler", "hit_bands", "balance"]
const UNIT_SKIP := ["statuses", "charge_marked", "script", "Script Variables", "RefCounted", "combatant.gd"]


func _clone(src: BattleSim) -> BattleSim:
	var map := {}
	var dst: BattleSim = BattleSim.new([], [], src.balance, 0)
	for f in SIM_FIELDS:
		dst.set(f, src.get(f))
	dst.rng.seed = src.rng.seed
	dst.rng.state = src.rng.state
	var lists := ["party", "back_row", "support", "enemies", "enemy_queue"]
	for l in lists:
		var out: Array[Combatant] = []
		for u in src.get(l):
			out.append(_copy_unit(u, map))
		dst.set(l, out)
	for l in lists:
		for u in src.get(l):
			var c: Combatant = map[u]
			c.charge_marked = map.get(u.charge_marked) if u.charge_marked != null else null
			c.statuses = []
			for st in u.statuses:
				var ns := ActiveStatus.new(st.effect, map.get(st.caster, st.caster), st.applied_turn)
				ns.stacks = st.stacks
				ns.turns_left = st.turns_left
				ns.amount = st.amount
				ns.permanent = st.permanent
				c.statuses.append(ns)
	dst.set("_current", map.get(src.get("_current")))
	dst.set("_last_attacked", map.get(src.get("_last_attacked")))
	dst.set("_turn_mover", map.get(src.get("_turn_mover")))
	var refilled := {}
	for k in src.get("_refilled"):
		refilled[map.get(k, k)] = true
	dst.set("_refilled", refilled)
	var queue: Array[QueuedAction] = []
	for a in src.action_queue:
		queue.append(QueuedAction.new(a.kind, map.get(a.actor, a.actor), a.move, map.get(a.target, a.target)))
	dst.action_queue = queue
	return dst


func _copy_unit(u: Combatant, map: Dictionary) -> Combatant:
	var c := Combatant.new()
	for p in u.get_property_list():
		if not (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var n: String = p["name"]
		if n in UNIT_SKIP:
			continue
		var v = u.get(n)
		if v is Array:
			v = v.duplicate()
		c.set(n, v)
	map[u] = c
	return c


# --- Bots: each returns the decisions for the current point (ultimates first, then one move) ---

## The decisions a bot takes at this point. Ultimates do not end the turn, so a bot returns
## them one at a time; the driver asks again after each one.
func _decide(bot: String, sim: BattleSim, ctx: Dictionary) -> Array:
	if sim.needs_replacement():
		return ["repl", sim.replacement_choices()[0].key]
	match bot:
		"first":
			var usable := sim.usable_actions()
			if usable.is_empty():
				return ["skip"]
			var t := sim.valid_targets(usable[0])
			return ["move", usable[0].id, t[0].key if not t.is_empty() and usable[0].pick != MoveData.Pick.NONE else ""]
		"random":
			return _random_decision(sim)
		"greedy":
			return _greedy_decision(sim)
		_:
			if bot.begins_with("mc"):
				return _mc_decision(sim, ctx, int(bot.substr(2)))
	push_error("unknown bot %s" % bot)
	return ["skip"]


func _random_decision(sim: BattleSim) -> Array:
	for unit in sim.party:
		if sim.can_ultimate(unit) and _bot_rng.randf() < 0.5:
			var ult := sim.ultimate_of(unit)
			var t: Combatant = null
			if ult.pick != MoveData.Pick.NONE:
				var pool := sim.valid_targets_for(unit, ult)
				t = pool[_bot_rng.randi_range(0, pool.size() - 1)]
			return ["ult", unit.key, t.key if t != null else ""]
	var usable := sim.usable_actions()
	if usable.is_empty():
		return ["skip"]
	var m: MoveData = usable[_bot_rng.randi_range(0, usable.size() - 1)]
	var key := ""
	if m.pick != MoveData.Pick.NONE:
		var pool := sim.valid_targets(m)
		key = pool[_bot_rng.randi_range(0, pool.size() - 1)].key
	return ["move", m.id, key]


## The repo's "smart" battle bot (tools/balance_sim.gd _smart_turn, _choose_move, _pick_target), unchanged in spirit.
func _greedy_decision(sim: BattleSim) -> Array:
	for unit in sim.party:
		if sim.can_ultimate(unit):
			var ult := sim.ultimate_of(unit)
			var t: Combatant = null
			if ult.pick != MoveData.Pick.NONE:
				t = _pick_target(sim, unit, ult)
			return ["ult", unit.key, t.key if t != null else ""]
	var actor := sim.current_actor()
	var usable := sim.usable_actions()
	if usable.is_empty():
		return ["skip"]
	var move := _choose_move(sim, actor, usable)
	var target: Combatant = _pick_target(sim, actor, move) if move.pick != MoveData.Pick.NONE else null
	return ["move", move.id, target.key if target != null else ""]


func _choose_move(sim: BattleSim, actor: Combatant, usable: Array[MoveData]) -> MoveData:
	var wait: int = int(_buff_wait.get(actor.key, 0))
	_buff_wait[actor.key] = maxi(wait - 1, 0)
	var hurt := _lowest_hp_ally(sim, actor)
	var hurt_share := float(hurt.hp) / hurt.max_hp if hurt != null else 1.0
	var best_damage: MoveData = null
	var best_value := -1.0
	var gainer: MoveData = null
	var gainer_value := -1.0
	var buff: MoveData = null
	for m in usable:
		if _has_effect(m, HealEffect):
			if hurt_share < HEAL_BELOW:
				return m
			continue
		var value := _move_damage(sim, actor, m)
		if value <= 0.0:
			if wait == 0 and buff == null:
				buff = m
			continue
		if m.skill_point_change > 0 and value > gainer_value:
			gainer = m
			gainer_value = value
		if value > best_value:
			best_value = value
			best_damage = m
	if buff != null:
		_buff_wait[actor.key] = BUFF_COOLDOWN
		return buff
	if best_damage == null:
		return usable[0]
	if sim.skill_points <= SP_LOW and gainer != null:
		return gainer
	return best_damage


func _has_effect(m: MoveData, type: Variant) -> bool:
	for e in m.effects:
		if e != null and is_instance_of(e, type):
			return true
	return false


func _move_damage(sim: BattleSim, actor: Combatant, m: MoveData) -> float:
	var total := 0.0
	var enemies := sim.living(sim.opponents_of(actor))
	for e in m.effects:
		if e is DamageEffect:
			var n := 1
			if e.target == EffectData.Target.ALL_ENEMIES:
				n = enemies.size()
			total += e.multiplier * n
	return total * actor.effective_attack()


func _lowest_hp_ally(sim: BattleSim, actor: Combatant) -> Combatant:
	var best: Combatant = null
	for u in sim.living(sim.allies_of(actor)):
		if best == null or float(u.hp) / u.max_hp < float(best.hp) / best.max_hp:
			best = u
	return best


func _pick_target(sim: BattleSim, actor: Combatant, m: MoveData) -> Combatant:
	var targets := sim.valid_targets_for(actor, m)
	if m.pick == MoveData.Pick.ALLY:
		return _lowest_hp_ally(sim, actor)
	var dmg := 0.0
	for e in m.effects:
		if e is DamageEffect and e.target == EffectData.Target.PICKED:
			dmg += e.multiplier
	dmg *= actor.effective_attack()
	var kill: Combatant = null
	var threat: Combatant = null
	for t in targets:
		var after := EffectContext.mitigate(dmg, t.effective_defense(), bal) - t.flat_damage_cut
		if after >= t.hp + t.shield_pool() and (kill == null or t.hp < kill.hp):
			kill = t
		if threat == null or t.effective_attack() > threat.effective_attack() \
				or (t.effective_attack() == threat.effective_attack() and t.hp < threat.hp):
			threat = t
	return kill if kill != null else threat


## Flat Monte Carlo: every (move, target) pair is tried n times; each try copies the battle
## (replay), re-seeds its random generator, plays the candidate, then plays on with the greedy
## bot to the end. The candidate with the best average score wins. Ultimates: greedy (fire when ready).
func _mc_decision(sim: BattleSim, ctx: Dictionary, n: int) -> Array:
	var g := _greedy_decision(sim)
	if g[0] != "move":
		return g
	var candidates: Array = []
	for m in sim.usable_actions():
		if m.pick == MoveData.Pick.NONE:
			candidates.append(["move", m.id, ""])
		else:
			for t in sim.valid_targets(m):
				candidates.append(["move", m.id, t.key])
	if candidates.size() <= 1:
		return g
	var best: Array = g
	var best_score := -INF
	var saved_wait := _buff_wait.duplicate()
	for c in candidates:
		var total := 0.0
		for i in n:
			var copy: BattleSim = _clone(sim) if args.has("clone") else _replay(ctx["scn"], ctx["squad"], ctx["seed"], ctx["decisions"])
			copy.rng.seed = hash([ctx["seed"], ctx["decisions"].size(), i, 7919])
			_apply(copy, c)
			_advance(copy)
			_buff_wait = saved_wait.duplicate()
			_rollout(copy)
			total += _score(copy)
		if total > best_score:
			best_score = total
			best = c
	_buff_wait = saved_wait
	return best


func _rollout(sim: BattleSim) -> void:
	var steps := 0
	while not sim.is_over() and steps < MAX_STEPS:
		steps += 1
		_apply(sim, _greedy_decision(sim) if not sim.needs_replacement() else ["repl", sim.replacement_choices()[0].key])
		_advance(sim)


func _share(units: Array[Combatant]) -> float:
	var hp := 0.0
	var mx := 0.0
	for u in units:
		hp += u.hp
		mx += u.max_hp
	return hp / maxf(mx, 1.0)


func _score(sim: BattleSim) -> float:
	var enemies: Array[Combatant] = sim.enemies.duplicate()
	enemies.append_array(sim.enemy_queue)
	var s := 0.5 * _share(sim.party) - 0.5 * _share(enemies)
	if sim.outcome == BattleSim.Outcome.VICTORY:
		s += 1.0
	return s


## Plays one battle with a bot. Returns {win, hp_left, turns, usec, decisions}.
func _play(bot: String, scn: Dictionary, squad: Array, seed_value: int) -> Dictionary:
	_buff_wait = {}
	_bot_rng.seed = hash([seed_value, "bot"])
	var sim := _make_sim(scn, squad, seed_value)
	_advance(sim)
	var decisions: Array = []
	var ctx := {"scn": scn, "squad": squad, "seed": seed_value, "decisions": decisions}
	var usec := 0
	var hero_turns := 0
	var guard := 0
	while not sim.is_over() and guard < MAX_STEPS:
		guard += 1
		var t0 := Time.get_ticks_usec()
		var d := _decide(bot, sim, ctx)
		usec += Time.get_ticks_usec() - t0
		if d[0] == "move" or d[0] == "skip":
			hero_turns += 1
		_apply(sim, d)
		decisions.append(d)
		_advance(sim)
	return {"win": sim.outcome == BattleSim.Outcome.VICTORY, "hp_left": _share(sim.party), "turns": hero_turns, "usec": usec, "n_dec": decisions.size()}


# --- Statistics -------------------------------------------------------------------------------

## Wilson score interval for k wins in n tries, 95% (z = 1.96).
static func wilson(k: int, n: int) -> Vector2:
	if n == 0:
		return Vector2(0, 1)
	var z := 1.96
	var p := float(k) / n
	var denom := 1.0 + z * z / n
	var centre := (p + z * z / (2.0 * n)) / denom
	var half := z * sqrt(p * (1.0 - p) / n + z * z / (4.0 * n * n)) / denom
	return Vector2(centre - half, centre + half)


# --- Experiments --------------------------------------------------------------------------------

func _sandbox_squad() -> Array:
	return reg.sandbox().party.duplicate()


func _exp_bots() -> void:
	var seeds := int(args.get("seeds", "100"))
	var bots: PackedStringArray = String(args.get("bots", "first,random,greedy,mc4")).split(",")
	var scenarios: PackedStringArray = String(args.get("scenarios", "hard,boss")).split(",")
	var squad: Array = _sandbox_squad()
	if args.has("squad"):
		squad = []
		for id in String(args["squad"]).split(","):
			squad.append(_char(StringName(id)))
	print("squad: ", squad.map(func(c): return c.id))
	print("scenario | bot | battles | win % | 95% CI | party HP left | hero turns | ms per decision | ms per battle")
	for sname in scenarios:
		var scn := _scenario(sname)
		for bot in bots:
			var n := seeds if not bot.begins_with("mc") else int(args.get("mc-seeds", str(seeds)))
			var wins := 0
			var hp := 0.0
			var turns := 0
			var usec := 0
			var ndec := 0
			var t0 := Time.get_ticks_msec()
			for s in n:
				var r := _play(bot, scn, squad, 1000 + s)
				wins += 1 if r["win"] else 0
				hp += r["hp_left"]
				turns += r["turns"]
				usec += r["usec"]
				ndec += r["n_dec"]
			var ci := wilson(wins, n)
			print("%s | %s | %d | %.0f | %.0f-%.0f | %.0f%% | %.1f | %.2f | %.0f" % [sname, bot, n, 100.0 * wins / n, 100 * ci.x, 100 * ci.y, 100.0 * hp / n, float(turns) / n, usec / 1000.0 / maxi(ndec, 1), float(Time.get_ticks_msec() - t0) / n])


## Every 4-hero squad from the roster against one scenario; per-hero marginal win rate.
func _exp_heroes() -> void:
	var seeds := int(args.get("seeds", "4"))
	var bot := String(args.get("bot", "greedy"))
	var sname := String(args.get("scenario", "hard"))
	var scn := _scenario(sname)
	var ids: PackedStringArray
	if args.has("roster"):
		ids = String(args["roster"]).split(",")
	else:
		for r in reg.all_of(&"CharacterData"):
			ids.append(String(r.id))
		ids.sort()
	var heroes: Array = []
	for id in ids:
		heroes.append(_char(StringName(id)))
	var stats := {}  # id -> [battles, wins, hp_sum]
	for h in heroes:
		stats[h.id] = [0, 0, 0.0]
	var total := [0, 0, 0.0]
	var t0 := Time.get_ticks_msec()
	var squads := 0
	var nh := heroes.size()
	if args.has("always"):  # every squad = this hero + 3 others (removes a "must-have" hero's shadow)
		var fixed := _char(StringName(args["always"]))
		heroes.erase(fixed)
		nh = heroes.size()
		for a in nh:
			for b in range(a + 1, nh):
				for c in range(b + 1, nh):
					var squad3 := [fixed, heroes[a], heroes[b], heroes[c]]
					squads += 1
					for s in seeds:
						var r := _play(bot, scn, squad3, 5000 + s)
						var w := 1 if r["win"] else 0
						total[0] += 1
						total[1] += w
						total[2] += r["hp_left"]
						for h in squad3:
							if h == fixed:
								continue
							stats[h.id][0] += 1
							stats[h.id][1] += w
							stats[h.id][2] += r["hp_left"]
		stats.erase(fixed.id)
		nh = 0
	for a in nh:
		for b in range(a + 1, nh):
			for c in range(b + 1, nh):
				for d in range(c + 1, nh):
					var squad := [heroes[a], heroes[b], heroes[c], heroes[d]]
					squads += 1
					for s in seeds:
						var r := _play(bot, scn, squad, 5000 + s)
						var w := 1 if r["win"] else 0
						total[0] += 1
						total[1] += w
						total[2] += r["hp_left"]
						for h in squad:
							stats[h.id][0] += 1
							stats[h.id][1] += w
							stats[h.id][2] += r["hp_left"]
	var p_all: float = float(total[1]) / total[0]
	print("heroes exp: scenario=%s bot=%s squads=%d seeds=%d battles=%d time=%.1fs overall win %.1f%%" % [sname, bot, squads, seeds, total[0], (Time.get_ticks_msec() - t0) / 1000.0, 100 * p_all])
	print("hero | battles | win % with | 95% CI | win % without | gap (pts) | HP left with | flag")
	var rows: Array = []
	for h in heroes:
		if not stats.has(h.id):
			continue
		var st: Array = stats[h.id]
		var p_with: float = float(st[1]) / st[0]
		var n_without: int = total[0] - st[0]
		var p_without: float = float(total[1] - st[1]) / maxi(n_without, 1)
		rows.append([h.id, st[0], p_with, wilson(st[1], st[0]), p_without, (p_with - p_without) * 100.0, st[2] / st[0]])
	rows.sort_custom(func(x, y): return x[5] > y[5])
	for r in rows:
		var ci: Vector2 = r[3]
		var flag := ""
		if ci.x > r[4]:
			flag = "HIGH"
		elif ci.y < r[4]:
			flag = "LOW"
		print("%s | %d | %.1f | %.1f-%.1f | %.1f | %+.1f | %.0f%% | %s" % [r[0], r[1], 100 * r[2], 100 * ci.x, 100 * ci.y, 100 * r[4], r[5], 100 * r[6], flag])


## Paired seeds vs fresh seeds: how many battles it takes to see a small change.
## Change: --change-attack=<hero>:<factor> (default ashbrand:1.10). Repeats the comparison many times.
func _exp_crn() -> void:
	var seeds := int(args.get("seeds", "200"))
	var reps := int(args.get("reps", "20"))
	var sname := String(args.get("scenario", "hard"))
	var scn := _scenario(sname)
	var squad: Array = _sandbox_squad()
	var change: PackedStringArray = String(args.get("change-attack", "brann:1.10")).split(":")
	var target: CharacterData = _char(StringName(change[0]))
	var base_atk := target.attack
	var diffs_paired: Array[float] = []
	var diffs_fresh: Array[float] = []
	for rep in reps:
		var a_paired := 0
		var b_paired := 0
		var b_fresh := 0
		for s in seeds:
			var seed_a := 100000 * (rep + 1) + s
			target.attack = base_atk
			a_paired += 1 if _play("greedy", scn, squad, seed_a)["win"] else 0
			target.attack = roundi(base_atk * float(change[1]))
			b_paired += 1 if _play("greedy", scn, squad, seed_a)["win"] else 0
			b_fresh += 1 if _play("greedy", scn, squad, seed_a + 50000)["win"] else 0
		target.attack = base_atk
		diffs_paired.append(float(b_paired - a_paired) / seeds)
		diffs_fresh.append(float(b_fresh - a_paired) / seeds)
	print("crn exp: scenario=%s change=%s seeds per side=%d repeats=%d" % [sname, change, seeds, reps])
	print("  paired seeds: mean change %.1f pts, spread (sd) %.1f pts" % [100 * _mean(diffs_paired), 100 * _sd(diffs_paired)])
	print("  fresh seeds:  mean change %.1f pts, spread (sd) %.1f pts" % [100 * _mean(diffs_fresh), 100 * _sd(diffs_fresh)])


func _exp_speed() -> void:
	var n := int(args.get("seeds", "200"))
	var scn := _scenario("hard")
	var squad := _sandbox_squad()
	var t0 := Time.get_ticks_usec()
	for s in n:
		_replay(scn, squad, s, [])
	var t1 := Time.get_ticks_usec()
	print("building a battle: %.3f ms each" % ((t1 - t0) / 1000.0 / n))


func _mean(v: Array[float]) -> float:
	var t := 0.0
	for x in v:
		t += x
	return t / maxi(v.size(), 1)


func _sd(v: Array[float]) -> float:
	var m := _mean(v)
	var t := 0.0
	for x in v:
		t += (x - m) * (x - m)
	return sqrt(t / maxi(v.size() - 1, 1))


## Copies battles at many points and plays the copy and the original on with the same bot and
## the same random state: both must end the same way. Also times a copy.
func _exp_clonecheck() -> void:
	var n := int(args.get("seeds", "50"))
	var scn := _scenario(String(args.get("scenario", "hard")))
	var squad := _sandbox_squad()
	var same := 0
	var checks := 0
	var clone_usec := 0
	var clones := 0
	for s in n:
		var sim := _make_sim(scn, squad, s)
		_advance(sim)
		_buff_wait = {}
		var step := 0
		var copies: Array = []
		while not sim.is_over():
			step += 1
			if step % 5 == 0:
				var t0 := Time.get_ticks_usec()
				copies.append([_clone(sim), _buff_wait.duplicate()])
				clone_usec += Time.get_ticks_usec() - t0
				clones += 1
			_apply(sim, _greedy_decision(sim) if not sim.needs_replacement() else ["repl", sim.replacement_choices()[0].key])
			_advance(sim)
		for pair in copies:
			var copy: BattleSim = pair[0]
			_buff_wait = pair[1]
			_rollout(copy)
			checks += 1
			if copy.outcome == sim.outcome and _share(copy.party) == _share(sim.party) and copy.turn_number == sim.turn_number:
				same += 1
	print("clonecheck: %d of %d mid-battle copies, played on, ended exactly like the original; a copy takes %.3f ms" % [same, checks, clone_usec / 1000.0 / maxi(clones, 1)])
	# Determinism of copy vs original: play the original on and a copy made at the start.
	var agree := 0
	for s in n:
		var orig := _make_sim(scn, squad, s)
		_advance(orig)
		var cp := _clone(orig)
		_buff_wait = {}
		_rollout(orig)
		_buff_wait = {}
		_rollout(cp)
		if orig.outcome == cp.outcome and _share(orig.party) == _share(cp.party) and orig.turn_number == cp.turn_number:
			agree += 1
	print("clonecheck: copy at start vs original: %d of %d identical" % [agree, n])

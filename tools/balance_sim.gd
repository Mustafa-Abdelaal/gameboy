extends SceneTree
## Headless balance simulator: plays many full battles with BattleSim only (no scenes) and a
## bot. --bot=smart (default): fires every front-row ultimate as soon as it is ready (back-row ones fire by
## the game's own rules). In a run it also picks the map path and plays a simple hub (buys the cheapest
## offers, always merges, arranges the board by strength). On its own turns, in run and endless mode it uses
## the first usable move on the first valid target; in encounter mode it takes the strongest affordable
## attack (basic attack when skill points are low), kills the weakest killable enemy else the most
## dangerous and heals low allies. --bot=simple: first usable move on the first valid target, no front-row
## ultimates, no hub.
## Run mode: --weapons=off makes the bot ignore weapons (default on: it buys and equips them).
## Run mode: --back=N (a measuring aid, not a game rule) puts exactly N heroes in the back row of every fight: the
## bot's own back-row heroes first, then free rank-1 heroes; the team limit is ignored. The shop and board are untouched.
## Run: tools/balance_sim.sh --mode=endless --runs=20 --seed=1 [--max-waves=30]
##      tools/balance_sim.sh --mode=run --runs=20 --seed=1 --difficulty=short|normal|long [--boss=each|<boss id>]
##      tools/balance_sim.sh --mode=encounter --encounter=golden --runs=200 --seed=1
## Not part of tools/verify.sh. Tunables come from content/ or from these arguments.

const MAX_STEPS_DEFAULT := 20000  # safety stop per battle, not a gameplay number
var _args := {}
var _turns := 0  # bot turns in the current run
var _front_ults := 0  # front-row ultimates fired, over all runs
var _back_ults := 0  # back-row ultimates fired, over all runs
var _smart := true
var _weapons := true  # --weapons=off: the bot ignores weapons (they still drop)
static var _balance: BalanceConfig
var _buff_wait := {}  # hero Combatant -> own turns left before it may buff again
const HEAL_BELOW := 0.5  # bot logic: heal an ally under this HP share
const BUFF_COOLDOWN := 3  # bot logic: own turns between support/buff casts
const HUB_ROUNDS := 4  # bot logic: shop visits (buy, refresh) per hub stop
const REFRESH_RESERVE := 2  # bot logic: gold kept back after a refresh
const SP_LOW := 1  # bot logic: at or under this many skill points, prefer a point-gaining move


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var s: String = a.trim_prefix("--")
		var parts := s.split("=", true, 1)
		_args[parts[0]] = parts[1] if parts.size() > 1 else "true"
	var mode: String = _args.get("mode", "endless")
	var runs := int(_args.get("runs", "20"))
	var seed_value := int(_args.get("seed", "1"))
	var registry := ContentRegistry.new()
	registry.load_all()
	_balance = registry.balance()
	_smart = String(_args.get("bot", "smart")) != "simple"
	_weapons = String(_args.get("weapons", "on")) != "off"
	print("balance_sim args: ", _args)
	match mode:
		"endless":
			_endless(registry, runs, seed_value, int(_args.get("max-waves", "30")))
		"run":
			var difficulty := StringName(_args.get("difficulty", "short"))
			var only := String(_args.get("boss", ""))  # "each" or one boss id
			if only.is_empty():
				_run_mode(registry, runs, seed_value, difficulty)
			else:  # the same maps once per boss, so one boss can't hide behind the average
				var config := registry.run_config()
				var all := config.bosses.duplicate()
				for boss: EnemyData in all:
					if only != "each" and only != String(boss.id):
						continue
					config.bosses = [boss] as Array[EnemyData]
					print("")
					print("BOSS %s" % boss.id)
					_run_mode(registry, runs, seed_value, difficulty)
				config.bosses = all
		"encounter":
			var fixed := registry.encounter(StringName(_args.get("encounter", "golden")))
			if fixed == null:
				printerr("unknown --encounter")
				quit(1)
				return
			_encounter_mode(registry, fixed, runs, seed_value)
		_:
			printerr("unknown --mode=%s (endless, run or encounter)" % mode)
			quit(1)
			return
	quit(0)


## The first fighter's start-of-turn effects (damage and healing over time), as the battle screen does
## (battle.gd calls sim.start() once per wave). Without it the first turn's effects are lost.
func _start(sim: BattleSim) -> void:
	_count_ultimates(sim.start())


## Adds the heroes' ultimates in these events to the front-row and back-row totals.
func _count_ultimates(events: Array[BattleEvent]) -> void:
	for e in events:
		if e.type == BattleEvent.Type.ACTION_USED and e.move.kind == MoveData.Kind.ULTIMATE and e.source.is_party():
			if e.source.in_back_row:
				_back_ults += 1
			else:
				_front_ults += 1


## Run and endless modes: fires the first front-row ultimate that is ready, on the enemy the bot would
## attack (the first valid one), or on the ally with the lowest HP share. False if none was fired.
func _fire_ultimate(sim: BattleSim) -> bool:
	for unit in sim.party:
		if not sim.can_ultimate(unit):
			continue
		var ult := sim.ultimate_of(unit)
		var target: Combatant = null
		if ult.pick == MoveData.Pick.ALLY:
			target = _lowest_hp_ally(sim, unit)
		elif ult.pick != MoveData.Pick.NONE:
			target = sim.valid_targets_for(unit, ult)[0]
		if sim.queue_ultimate(unit, target):
			_count_ultimates(sim.resolve_all())
			return true
	return false


## Plays the battle to its end with the bot, or only `limit` steps of it. Adds the bot turns to _turns.
func _play(sim: BattleSim, limit: int = 0) -> void:
	var steps := 0
	var max_steps := limit if limit > 0 else int(_args.get("max-steps", str(MAX_STEPS_DEFAULT)))
	while not sim.is_over() and steps < max_steps:
		steps += 1
		if sim.needs_replacement():
			sim.queue_replacement(sim.replacement_choices()[0])
			_count_ultimates(sim.resolve_all())
		elif sim.has_queued_actions():
			_count_ultimates(sim.resolve_next())
		elif _smart and _args.get("mode", "") != "encounter" and _fire_ultimate(sim):
			continue
		elif sim.is_player_turn():
			_turns += 1
			if _smart and _args.get("mode", "") == "encounter":  # the other modes keep their old bot
				_smart_turn(sim)
				continue
			var usable := sim.usable_actions()
			if usable.is_empty():
				_count_ultimates(sim.skip_turn())
			else:
				var skill: MoveData = usable[0]
				_count_ultimates(sim.perform(skill, sim.valid_targets(skill)[0]))
		else:
			_count_ultimates(sim.run_enemy_turn())
	if not sim.is_over() and limit == 0:
		printerr("battle did not finish in %d steps" % max_steps)


# --- The smart bot ---------------------------------------------------------------------------

func _smart_turn(sim: BattleSim) -> void:
	# 1. Fire every ready ultimate (it does not use up the turn).
	for unit in sim.party.duplicate():
		if sim.can_ultimate(unit):
			var ult := sim.ultimate_of(unit)
			var target: Combatant = null
			if ult.pick != MoveData.Pick.NONE:
				target = _pick_target(sim, unit, ult)
			if sim.queue_ultimate(unit, target):
				_count_ultimates(sim.resolve_all())
				if sim.is_over():
					return
	if not sim.is_player_turn():
		return
	var actor := sim.current_actor()
	var usable := sim.usable_actions()
	if usable.is_empty():
		_count_ultimates(sim.skip_turn())
		return
	var move := _choose_move(sim, actor, usable)
	_count_ultimates(sim.perform(move, _pick_target(sim, actor, move) if move.pick != MoveData.Pick.NONE else null))


func _choose_move(sim: BattleSim, actor: Combatant, usable: Array[MoveData]) -> MoveData:
	var wait: int = int(_buff_wait.get(actor, 0))
	_buff_wait[actor] = maxi(wait - 1, 0)
	var hurt := _lowest_hp_ally(sim, actor)
	var hurt_share := float(hurt.hp) / hurt.max_hp if hurt != null else 1.0
	var best_damage: MoveData = null
	var best_value := -1.0
	var gainer: MoveData = null  # strongest damaging move that gives skill points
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
		_buff_wait[actor] = BUFF_COOLDOWN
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


## The multiplier of `d` as if it grew from attack: a part that grows from the actor's health or defense counts
## for what it really does.
static func _attack_multiplier(actor: Combatant, d: DamageEffect) -> float:
	return d.multiplier * (HealEffect.base_of(d.scale_with, actor, actor) / actor.effective_attack())


## Rough damage a move does against the current enemies (total multiplier, times targets for area moves),
## with the actor's "deals more" statuses and each enemy's "takes more". A move on one enemy counts the one _pick_target() aims it at.
static func _move_damage(sim: BattleSim, actor: Combatant, m: MoveData) -> float:
	var total := 0.0
	var everyone := 0.0
	var one := 0.0
	for enemy in sim.living(sim.opponents_of(actor)):
		var taken := enemy.damage_taken_multiplier()
		everyone += taken
		one = maxf(one, taken)
	if m.pick == MoveData.Pick.OPPONENT:
		var aimed := _pick_target(sim, actor, m)
		if aimed != null:
			one = aimed.damage_taken_multiplier()
	for e in m.effects:
		if e is DamageEffect:
			var d: DamageEffect = e
			total += _attack_multiplier(actor, d) * (everyone if d.target == EffectData.Target.ALL_ENEMIES else one)
	return total * actor.effective_attack() * actor.damage_dealt_multiplier()


static func _lowest_hp_ally(sim: BattleSim, actor: Combatant) -> Combatant:
	var best: Combatant = null
	for u in sim.living(sim.allies_of(actor)):
		if best == null or float(u.hp) / u.max_hp < float(best.hp) / best.max_hp:
			best = u
	return best


## Opponent: the lowest-HP enemy this move can kill, else the most dangerous (highest attack).
## Ally: the lowest HP share.
static func _pick_target(sim: BattleSim, actor: Combatant, m: MoveData) -> Combatant:
	var targets := sim.valid_targets_for(actor, m)
	if m.pick == MoveData.Pick.ALLY:
		return _lowest_hp_ally(sim, actor)
	var dmg := 0.0
	for e in m.effects:
		if e is DamageEffect and e.target == EffectData.Target.PICKED:
			dmg += _attack_multiplier(actor, e)
	dmg *= actor.effective_attack()
	var dealt := actor.damage_dealt_multiplier()
	var kill: Combatant = null
	var threat: Combatant = null
	for t in targets:
		var after := (EffectContext.mitigate(dmg, t.effective_defense(), _balance) - t.flat_damage_cut) * dealt * t.damage_taken_multiplier()
		if after >= t.hp + t.shield_pool() and (kill == null or t.hp < kill.hp):
			kill = t
		if threat == null or t.effective_attack() > threat.effective_attack() \
				or (t.effective_attack() == threat.effective_attack() and t.hp < threat.hp):
			threat = t
	return kill if kill != null else threat


func _squad_share(run: RunState) -> float:
	var total := 0.0
	var heroes := run.team.board.heroes()
	for h in heroes:
		total += h.hp_share
	return total / maxi(heroes.size(), 1)


func _smart_node(run: RunState, avail: Array[RunNode]) -> RunNode:
	var share := _squad_share(run)
	var best: RunNode = avail[0]
	var best_score := -999.0
	for n in avail:
		var score := 0.0
		match n.kind:
			RunNode.Kind.REWARD:
				score = 4.0
			RunNode.Kind.EASY_FIGHT:
				score = 3.0
			RunNode.Kind.HARD_FIGHT:
				score = 2.0 if share > 0.6 else 0.0
			RunNode.Kind.BOSS:
				score = 10.0
		if score > best_score:
			best_score = score
			best = n
	return best


## Bot hub visit: buy the cheapest offers it can afford (copies it already owns first on a tie),
## buy XP once it owns more heroes than the team may hold, refresh while it has gold to spare, then arrange the board. Merging is automatic. Returns gold spent.
func _hub(run: RunState) -> int:
	var spent := 0
	for round_index in HUB_ROUNDS:
		var bought := true
		while bought:
			bought = false
			var pick := -1
			var pick_key := 999999.0
			for slot in run.shop_offers().size():
				if not run.can_buy_offer(slot):
					continue
				var owned_bonus := 0.0 if run.team.count_of(run.shop_offers()[slot].id, 1) > 0 else 0.5
				var key := run.offer_price(slot) + owned_bonus
				if key < pick_key:
					pick_key = key
					pick = slot
			if run.all_heroes().size() >= run.team_limit() and run.buy_xp():
				spent += run.config.xp_buy_cost
				bought = true
			if pick >= 0:
				var price := run.offer_price(pick)
				if run.buy_offer(pick):
					spent += price
					bought = true
		if run.gold > run.config.refresh_cost + REFRESH_RESERVE and not run.team.bench.is_full():
			run.refresh_shop()
			spent += run.config.refresh_cost
		else:
			break
	_arrange(run)
	if _weapons:
		_equip_weapons(run)
	return spent


## Bot item shop: while standing in one (reward node with a shop), buys the weapons it can afford (cheapest first), refreshing while gold is spare.
func _weapon_hub(run: RunState) -> int:
	var spent := 0
	if not run.item_shop_here():
		return 0
	for round_index in HUB_ROUNDS:
		var bought := true
		while bought:
			bought = false
			var pick := -1
			var pick_price := 999999
			for slot in run.weapon_offers().size():
				if run.can_buy_weapon_offer(slot) and run.weapon_offer_price(slot) < pick_price:
					pick = slot
					pick_price = run.weapon_offer_price(slot)
			if pick >= 0 and run.buy_weapon_offer(pick):
				spent += pick_price
				bought = true
		if run.gold > run.config.item_shop_refresh_cost + REFRESH_RESERVE:
			run.refresh_weapon_shop()
			spent += run.config.item_shop_refresh_cost
		else:
			break
	return spent


## Gives bag weapons to the board heroes: each hero's own signature weapon first, then the strongest
## weapon left (most stat points, a matching class counts extra) for heroes that have none.
func _equip_weapons(run: RunState) -> void:
	var place := RunTeam.Place.BOARD
	for slot in run.team.board.slots.size():
		var hero := run.team.board.slots[slot]
		if hero == null:
			continue
		for i in run.bag.items.size():
			if run.bag.items[i].data.signature_owner == hero.data.id:
				if hero.weapon == null or hero.weapon.data.signature_owner != hero.data.id or hero.weapon.rank < run.bag.items[i].rank:
					run.equip_weapon(i, place, slot)
				break
	for slot in run.team.board.slots.size():
		var hero := run.team.board.slots[slot]
		if hero == null or hero.weapon != null:
			continue
		var best := -1
		var best_score := -1.0
		for i in run.bag.items.size():
			var w := run.bag.items[i]
			var score := (w.data.max_hp / 10.0 + w.data.attack + w.data.defense + w.data.speed) * run.weapon_rank_factor(w.rank)
			if w.data.weapon_class == hero.data.weapon_class:
				score *= 1.5  # bot logic: the normal effect is worth about half again
			if score > best_score:
				best_score = score
				best = i
		if best >= 0:
			run.equip_weapon(best, place, slot)


func _power(run: RunState, hero: OwnedHero) -> float:
	var row := run.config.row_for(hero.data.id)
	return float(row.max_hp) * row.attack * run.rank_stat_factor(hero.rank) * run.rank_stat_factor(hero.rank)


## Strongest heroes in front, the best support-skill hero in support, the next strongest in the back row.
func _arrange(run: RunState) -> void:
	var board := run.team.board
	var heroes := run.team.all_heroes()
	heroes.sort_custom(func(a: OwnedHero, b: OwnedHero) -> bool: return _power(run, a) > _power(run, b))
	for i in board.slots.size():
		board.slots[i] = null
	for i in run.team.bench.slots.size():
		run.team.bench.slots[i] = null
	for zone in [Board.Zone.FRONT, Board.Zone.SUPPORT, Board.Zone.BACK]:
		for i in board.slots.size():
			if board.zone_of(i) != zone or board.slots[i] != null or run.team.is_full():
				continue
			for h in heroes:
				if board.can_place(h.data, i):
					board.slots[i] = h
					heroes.erase(h)
					break
	for h in heroes:
		run.team.add_to_bench(h)


func _has_kiana(run: RunState) -> bool:
	for h in run.team.board.heroes():
		if h.data.id == &"kiana":
			return true
	return false


func _endless(registry: ContentRegistry, runs: int, seed_value: int, max_waves: int) -> void:
	var cleared: Array[int] = []
	var turns: Array[int] = []
	for r in runs:
		_turns = 0
		var run := EndlessRun.new(registry.endless(), registry.balance(), registry.upgrades(), seed_value + r)
		while run.waves_cleared < max_waves:
			var sim := run.start_wave()
			_start(sim)
			_play(sim)
			run.record_wave_result()
			if sim.outcome != BattleSim.Outcome.VICTORY:
				break
			if run.reward_due():
				run.apply_card(run.make_rewards()[0])
		cleared.append(run.waves_cleared)
		turns.append(_turns)
	print("")
	print("run | waves cleared | bot turns")
	for r in runs:
		print("%3d | %13d | %9d" % [r + 1, cleared[r], turns[r]])
	var sorted := cleared.duplicate()
	sorted.sort()
	var median: float = float(sorted[runs / 2]) if runs % 2 == 1 else (sorted[runs / 2 - 1] + sorted[runs / 2]) / 2.0
	print("")
	print("ENDLESS  runs=%d  seed=%d  max-waves=%d" % [runs, seed_value, max_waves])
	print("  average waves cleared: %.2f   median: %.1f   min: %d   max: %d" % [_avg(cleared), median, sorted[0], sorted[runs - 1]])
	print("  average bot turns per run: %.1f" % _avg(turns))
	_print_ultimates(runs)


func _print_ultimates(runs: int) -> void:
	print("  ultimates fired per run: front row %.1f, back row %.1f" % [float(_front_ults) / maxi(runs, 1), float(_back_ults) / maxi(runs, 1)])


func _run_mode(registry: ContentRegistry, runs: int, seed_value: int, difficulty: StringName) -> void:
	var config := registry.run_config()
	var wins := 0
	var deaths := {}  # "layer N kind" -> count
	var turns: Array[int] = []
	var nodes: Array[int] = []
	var fights := {}  # kind label -> {n, won, lost_share (sum of party HP share lost)}
	var hub_visits := 0
	var gold_spent := 0
	var rewards := 0
	var bosses_killed := 0
	var boss_reached := 0
	var kiana_runs := 0
	var kiana_wins := 0
	var gold_left := 0
	for r in runs:
		_turns = 0
		var run := RunState.new(config, registry.balance(), [], [], difficulty, seed_value + r)
		var kiana := false
		var spares := _spare_heroes(config, seed_value + r)
		while not run.is_finished():
			var avail := run.available_nodes()
			if avail.is_empty():
				break
			if _smart:
				hub_visits += 1
				gold_spent += _hub(run)
			kiana = kiana or _has_kiana(run)
			var pick: RunNode = _smart_node(run, avail) if _smart else avail[0]
			run.choose_node(pick.id)
			var node := run.current()
			match node.kind:
				RunNode.Kind.REWARD:
					rewards += 1
					run.open_reward()
					if _weapons and run.item_shop_here():  # the special item shop of this reward node
						gold_spent += _weapon_hub(run)
					run.leave_item_shop()
				_:
					var sim := _start_run_battle(run, spares)
					var hp_before := _party_hp(sim)
					_start(sim)
					_play(sim)
					var won_fight := sim.outcome == BattleSim.Outcome.VICTORY
					var lost := 1.0 if not won_fight else clampf(1.0 - _party_hp(sim) / maxf(hp_before, 1.0), 0.0, 1.0)
					run.finish_battle(sim)
					var label := node.kind_label()
					var f: Dictionary = fights.get(label, {"n": 0, "won": 0, "lost": 0.0})
					f["n"] += 1
					f["won"] += 1 if won_fight else 0
					f["lost"] += lost
					fights[label] = f
					if node.kind == RunNode.Kind.BOSS:
						boss_reached += 1
						if won_fight:
							bosses_killed += 1
		if kiana:
			kiana_runs += 1
		if run.won:
			wins += 1
			if kiana:
				kiana_wins += 1
		else:
			var node := run.current()
			var key := "layer %d, %s" % [node.layer + 1, node.kind_label()]
			deaths[key] = int(deaths.get(key, 0)) + 1
		gold_left += run.gold
		turns.append(_turns)
		nodes.append(run.nodes_cleared)
	print("")
	print("RUN  bot=%s  difficulty=%s  runs=%d  seed=%d" % ["smart" if _smart else "simple", difficulty, runs, seed_value])
	print("  wins: %d / %d (%.0f%%)" % [wins, runs, 100.0 * wins / maxi(runs, 1)])
	print("  boss reached: %d, boss killed: %d (%.0f%% of those who reached it)" % [boss_reached, bosses_killed, 100.0 * bosses_killed / maxi(boss_reached, 1)])
	print("  average nodes cleared: %.2f   average bot turns: %.1f" % [_avg(nodes), _avg(turns)])
	print("  per node kind (fights: win rate, average party HP lost per fight, share of max):")
	for label in ["Easy fight", "Hard fight", "Boss"]:
		if fights.has(label):
			var f: Dictionary = fights[label]
			print("    %-11s fights=%3d  win %3.0f%%  HP lost %3.0f%%" % [label, f["n"], 100.0 * f["won"] / f["n"], 100.0 * f["lost"] / f["n"]])
	print("    Hub stops   visits=%3d  average gold spent %.1f" % [hub_visits, float(gold_spent) / maxi(hub_visits, 1)])
	print("    Reward      visits=%3d" % rewards)
	_print_ultimates(runs)
	_front_ults = 0  # --boss=each calls this once per boss
	_back_ults = 0
	print("  runs with Kiana on the board at some point: %d, of those won: %d (%.0f%%); without Kiana: %d runs, %d won" % [kiana_runs, kiana_wins, 100.0 * kiana_wins / maxi(kiana_runs, 1), runs - kiana_runs, wins - kiana_wins])
	print("  average gold unspent at the end of a run: %.1f" % (float(gold_left) / maxi(runs, 1)))
	if not deaths.is_empty():
		print("  lost runs died on:")
		var keys := deaths.keys()
		keys.sort()
		for k in keys:
			print("    %-24s %d" % [k, deaths[k]])


## One rank-1 copy of every hero in a fixed shuffled order, so --back=3 is a part of --back=10.
func _spare_heroes(config: RunConfig, seed_value: int) -> Array[OwnedHero]:
	var result: Array[OwnedHero] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "spare back row"])
	var left := config.characters.duplicate()
	while not left.is_empty():
		result.append(OwnedHero.make(left.pop_at(rng.randi_range(0, left.size() - 1)).character))
	return result


## run.start_battle(), with the back row forced to --back heroes for this fight only.
func _start_run_battle(run: RunState, spares: Array[OwnedHero]) -> BattleSim:
	if not _args.has("back"):
		return run.start_battle()
	var board := run.team.board
	var saved := board.slots.duplicate()
	var back: Array[OwnedHero] = board.heroes_in(Board.Zone.BACK)
	var used := {}
	for h in board.heroes():
		used[h.data.id] = true
	for h in spares:
		if not used.has(h.data.id):
			back.append(h)
	var wanted := mini(int(_args["back"]), mini(board.back_size, back.size()))
	for i in board.back_size:
		board.slots[board.front_size + i] = back[i] if i < wanted else null
	var sim := run.start_battle()
	board.slots.assign(saved)
	if sim.back_row.size() != int(_args["back"]):
		printerr("--back=%s: the fight got %d back-row heroes" % [_args["back"], sim.back_row.size()])
	return sim


## One fixed fight, played `runs` times. Boss rounds = hero turns in the last wave / 4.
func _encounter_mode(registry: ContentRegistry, fixed: EncounterData, runs: int, seed_value: int) -> void:
	var wins := 0
	var rounds: Array[float] = []
	var telegraphs := 0
	var breaks := 0
	print("")
	print("run | result | boss rounds | heroes down | telegraphs | broken | boss HP left")
	for r in runs:
		_turns = 0
		_buff_wait.clear()
		var run := EndlessRun.new(registry.endless(), registry.balance(), registry.upgrades(), seed_value + r, fixed)
		var started := 0
		var broken := 0
		var before := 0
		var sim: BattleSim
		while not run.is_over():
			sim = run.start_wave()
			before = _turns
			_start(sim)
			var counted := _play_counting(sim)
			started += counted.x
			broken += counted.y
			run.record_wave_result()
			if not sim.is_over():
				break
		var won := sim.outcome == BattleSim.Outcome.VICTORY and run.is_final_wave()
		var boss_rounds := (_turns - before) / 4.0 if run.is_final_wave() else 0.0
		var down := 0
		for unit in run.squad:
			if not unit.is_alive():
				down += 1
		var boss_hp := 0
		if not won and run.is_final_wave():
			for unit in sim.enemies:
				boss_hp += unit.hp
		wins += 1 if won else 0
		if run.is_final_wave():
			rounds.append(boss_rounds)
		telegraphs += started
		breaks += broken
		print("%3d | %6s | %11.2f | %11d | %10d | %6d | %12d" % [r + 1, "won" if won else "lost", boss_rounds, down, started, broken, boss_hp])
	rounds.sort()
	var median := 0.0
	if not rounds.is_empty():
		median = (rounds[(rounds.size() - 1) / 2] + rounds[rounds.size() / 2]) / 2.0
	print("")
	print("ENCOUNTER %s  bot=%s  runs=%d  seed=%d" % [fixed.id, "smart" if _smart else "simple", runs, seed_value])
	print("  wins: %d / %d (%.0f%%)   median boss-wave rounds: %.2f   reached the last wave: %d" % [wins, runs, 100.0 * wins / maxi(runs, 1), median, rounds.size()])
	print("  telegraphs per run: %.2f   broken per run: %.2f" % [float(telegraphs) / maxi(runs, 1), float(breaks) / maxi(runs, 1)])


## _play one step at a time, watching the enemies' charges. Returns (telegraphs started, broken).
func _play_counting(sim: BattleSim) -> Vector2i:
	var counts := Vector2i.ZERO
	var charging := {}
	var was_broken := {}
	var max_steps := int(_args.get("max-steps", str(MAX_STEPS_DEFAULT)))
	var steps := 0
	while not sim.is_over() and steps < max_steps:
		steps += 1
		_play(sim, 1)
		for unit in sim.enemies:
			if unit.is_charging() and not charging.get(unit, false):
				counts.x += 1
			if unit.charge_broken and not was_broken.get(unit, false):
				counts.y += 1
			charging[unit] = unit.is_charging()
			was_broken[unit] = unit.charge_broken
	if not sim.is_over():
		printerr("battle did not finish in %d steps" % max_steps)
	return counts


func _party_hp(sim: BattleSim) -> float:
	var total := 0.0
	for u in sim.party:
		total += u.hp
	for u in sim.back_row:
		total += u.hp
	return total


func _avg(values: Array[int]) -> float:
	var total := 0
	for v in values:
		total += v
	return float(total) / maxi(values.size(), 1)

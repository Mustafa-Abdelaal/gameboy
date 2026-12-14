# 20 · Balance workflow: simulation, formulas and tuning by data

> **Read this first**
> **Answer:** our balance numbers come from a bot that, in battle, always uses its first move on the first target and never fires an ultimate. The "smart" battle bot is written in `tools/balance_sim.gd` but never called. Wire it in, then measure every fight with 200+ seeded battles, a confidence range and a per-hero table, and run that as one nightly report script. Keep the damage formula as it is. Edit numbers through a CSV tool that patches only the changed lines.
> **Confidence:** high on what the code does and on the bot, CSV and paired-seed results (all run in a Godot 4.8 scratch copy). Medium on the targets I suggest (win-rate bands, thresholds): those are judgement, backed by first-party talks and papers.
> **Next step (about 30 minutes, `tools/` only, after phase E opens or whenever the owner wants real numbers):** call `_smart_turn(sim)` from `_play()` when `--bot=smart`, then rerun `tools/balance_sim.sh --mode=run --runs=100`.

Research for brief [`20-balance-and-simulation.md`](../20-balance-and-simulation.md). Written 2026-12-14 against repo `main` at `18e9dd7`. The lab ran on `5069d6d`. Between the two, the only change in `tools/`, `game/combat/`, `game/run/` and the hero, move, enemy, balance and run content is 10 added lines in `tools/validate_content.gd`, so every result here still applies. Engine: Godot **4.8-stable** (`4.8.stable.official.6b1d9928d`, official Linux build, headless). I did not run the Windows `Godot.exe`, so Windows speed is untested.

**Nothing in the game, its tools or its content was changed.** All tests ran in a scratch copy of the repo outside this checkout (`~/scratch/gameboy` on a cloud Linux machine). The four scripts I wrote are committed next to this report in [`20-balance-lab/`](20-balance-lab/). That folder has a `.gdignore` file, so Godot never imports or loads them. Its README says how to rerun them. No game assets and nothing extracted from other games are in this commit. Everything named here is free unless a price is given.

Every claim carries a mark and a source number [S#] from the list at the end. Everything was read or run on **2026-12-14**.

- **verified**: I read it in the primary source (our repo, the paper, the official docs, the developers' own words) or ran it myself.
- **reported**: a secondary source (fan wiki, guide site, community post) says so.
- **guess**: my own judgement, with the reason.

Reports 15 (enemy design), 17 (power and skill design), 19 (run and economy) and 30 (dev tools for tuning) touch this brief. I build on them and say where I differ (section 0.4).

## Words used here

- **Bot:** a script that plays the battle for the heroes. The enemy AI is already in `BattleSim`.
- **Seed:** the number that fixes every random roll. Same seed, same battle.
- **Win rate:** the share of battles the heroes win.
- **Confidence interval (CI), Wilson 95%:** the range the true win rate most likely sits in, given how many battles you ran. Wilson's method stays correct near 0% and 100%, where the simple formula breaks. With 200 battles at 50%, the range is about ±7 points; with 30 battles, about ±17.
- **Band:** the target range a win rate should land in, such as "hard fights 85 to 95%".
- **Power curve:** how fast the player's power and the enemies' power grow over a run. Our run grows enemy HP by ×1.035 and attack by ×1.025 per step of depth [S6] **verified**.
- **Outlier:** a hero, move or enemy whose numbers sit far from the rest, so it decides fights on its own.
- **Greedy bot:** picks the move that looks best right now, by a fixed rule. It does not look ahead.
- **Monte Carlo (MC) bot:** for each move it could make, plays the rest of the battle a few times with a simple bot, then picks the move whose playouts ended best. "mc1" means one playout per move and target, "mc4" four.
- **Rollout or playout:** one quick play to the end of the battle from a copy of the current battle.
- **MCTS (Monte Carlo tree search):** a smarter Monte Carlo that builds a tree of moves and spends more playouts on the promising ones.
- **Effective HP (EHP):** how much raw damage a unit can take before it dies, once defense is counted.
- **Paired seeds (common random numbers):** testing a change and the original on the same seeds, so luck cancels out in the difference.
- **Round trip:** export data to a file, edit it, import it back, and get exactly the files you expect.

---

## 0. What the brief gets wrong or already has

### 0.1 The bot is simpler than the brief thinks: the smart battle bot is never called

- `tools/balance_sim.gd` documents `--bot=smart` as "ultimates when ready, strongest affordable attack" [S1] **verified**.
- But `_play()`, the loop that plays every battle, always does `usable[0]` on `valid_targets(skill)[0]`: the first usable move (the Basic) on the first valid target [S1, lines 51 to 72] **verified**.
- `_smart_turn()` (line 78), with its ultimate firing, move choice and target choice, is defined and **never called**. This has been true since the file was created (commit `dd5215e`, 2026-12-12; I read its history) [S1] **verified**.
- So `--bot=smart` changes only the hub choices (shop, node, weapon, arrangement). In battle, every run plays Basic attacks on the first target and never uses an ultimate [S1] **verified**.
- Effect: the 47% boss win rate in `docs/STATE.md` [S9] measures that first-move bot. My 20-run repeat gave the same picture (easy fights 100% won with 7% HP lost, hard fights 100% with 12%, boss 50% with 87%; `--mode=run --runs=20 --seed=1 --difficulty=short`) [S10] **verified**. `--bot=simple` gave a similar table [S10] **verified**.

How much it matters (section 2 has the full table, 200 seeds each, the outliers below fixed in memory) [S10] **verified**:

| Fight (lab stand-in) | First move (today's bot) | Random | Greedy (`_smart_turn`) |
|---|---|---|---|
| Hard fight | 0% | 100% | 100% |
| Boss at ×0.75 | 0% | 60% | 72% |

Report 19 found the same kind of problem in the shop half of this bot and said "fix the bot first" [S13] **verified**. This is the battle half of that advice.

### 0.2 Two numbers in the content look like test leftovers

Both came in with commit `1f3f14e` (2026-12-14, "Sync all pending work") [S7] **verified**:

- `content/characters/kiana.tres`: attack **1100** (was 110). Other heroes are 90 to 175. Her own description says "Placeholder stats and moves: not designed yet."
- `content/moves/ashbrand_basic.tres`: multiplier **3.25** (was 1.0). Every other Basic is 0.9 to 1.08. This Basic also *gives* a skill point and beats Ashbrand's own Heavy (1.6 × 2 hits = 3.2, which *costs* a skill point).

Report 17 found both too and calls the 3.25 a bug [S12] **verified**. Two points it did not cover:
- The run does not use `kiana.tres`'s attack. Its hero row in `content/run/run.tres` has its own stats (Kiana 1600 HP, 220 attack) [S6] **verified**. So the 1100 affects the sandbox, `check_roster` and any tool that builds heroes from `content/characters/`. The 3.25 affects everything, because moves are shared.
- In my per-hero table with the content as it is on `main`, Kiana raised the boss win rate by 72 points just by being in the squad (95.5% with her, 23.7% without) [S10] **verified**. One leftover number can hide every other balance signal.

I treated both as leftovers and set them back to 110 and 1.0 **in memory only** (`--fix-outliers` in my lab). The owner should confirm. A cheap static check would have caught both (section 1.4).

### 0.3 With the outliers fixed, the boss is a healer check

Over all 1,001 four-hero squads from the 14 heroes (greedy bot, boss at ×0.75 strength, 4 seeds each), squads **with Liora** won 63.0% and squads **without her** won 0.2% [S10] **verified**. Liora is the only hero with a group heal. Whether "bring the healer" is the intended lesson of the boss is a design question for the owner **guess**. Either way, the balance report has to show it, and it is invisible today.

### 0.4 Where I differ from earlier reports

- **Report 15** says its "naive" bot "plays like the repo's `balance_sim` bot (ultimate when ready; biggest total-multiplier move...)" [S11] **verified**. The repo's battle bot does none of that (section 0.1). Report 15's own lab numbers are fine as its own bot's numbers. Its 20-run check ("boss won 50%") is the first-move bot. Its conclusion that normal fights are no threat still holds, and more strongly: the greedy bot won my hard stand-in 200 of 200 times with 8% HP lost [S10] **verified**.
- **Report 17**'s formula section already compares ours with Honkai: Star Rail's (HSR's) and matches it (defense constant 200 = HSR at level 0) [S12] **verified**. I do not repeat it. Section 3 adds what it did not test: ratio against subtraction, the flat damage cut, and the zero minimum damage.
- **Report 30** found that the F10 panel's Save (which uses `ResourceSaver`) renames ids, reorders lines and drops fields equal to their defaults [S14] **verified**. My CSV test saw the same noise across the whole content folder (section 4). I agree with its advice not to adopt an addon for tuning feel. For numbers in bulk I still recommend a small tool of our own over the table plugin, for the same reason.

---

## 1. Balance workflows: what professionals measure

### 1.1 What first-party sources say

- **Slay the Spire (Mega Crit).** The developers collected run data from players and watched, per card, the *pick rate* (how often it is taken when offered) and how often it appears in *winning* decks; per enemy, the *damage taken* from it; per boss, how many runs it ends. They started with three graphs and grew to about 90. Cards nobody picked were reworked or cut (Dual Wield is their example), and the Awakened One boss was tuned after the data showed it ended too many runs. Player feedback on Discord sat beside the numbers [S15] **verified** (the developers' own words in the interview). The GDC 2019 talk "Slay the Spire: Metrics Driven Design and Balance" covers the same method [S16] **reported** (I read only the listing, not the talk).
- **Jaffe et al., AIIDE 2012, "Evaluating Competitive Game Balance with Restricted Play".** Measure balance by limiting a player in one way ("may never use X", "always uses X") and seeing how win rate changes against an unrestricted player. A big drop when X is removed means X is a must-have. A big gain from "always use X" means X dominates [S17] **verified** (abstract and authors). My per-hero table (section 1.3) is this idea for one-player PvE.
- **Zook, Harrison and Riedl, "Monte-Carlo Tree Search for Simulation-based Strategy Analysis".** They run the same game with simulated players of several skill levels (MCTS with more or fewer rollouts) and read balance from how results change with skill. Their examples are Scrabble and a card game [S18] **verified** (abstract and paper). For us: run a weak bot and a strong bot. If a fight is easy for both, it is too easy; if only the strong bot wins, skill matters there.
- **Holmgård, Green, Liapis and Togelius, "Automated Playtesting with Procedural Personas through MCTS with Evolved Heuristics".** Bots with different goals ("treasure collector", "monster killer", "survivor") play a dungeon game, to test levels for different kinds of players [S19] **verified** (abstract). For us: a "healer-first" and an "all-out damage" bot would show whether a fight has more than one way to win.
- **Schreiber and Romero, *Game Balance* (CRC Press, 2021).** A textbook with chapters on transitive mechanics and **cost curves** (pricing every effect in one currency), statistics, analytics, and progression in PvE games [S20] **verified** (table of contents; I did not read the chapters). Report 17's "basic attack equivalents" price list is a cost curve [S12] **verified**.

### 1.2 What to measure for this game

All **guess** (my selection, drawn from the sources above), except where a test is cited:

| Measure | Per | Why | We have it? |
|---|---|---|---|
| Win rate with a 95% CI | encounter, run length | the headline | Run mode prints a rate, no CI [S1] **verified** |
| HP lost (share of the squad's max HP) | encounter | a 100% win can still be a near loss; StS watched damage taken per enemy [S15] | Yes, run mode [S1] **verified** |
| Hero turns per battle | encounter | long fights feel slow; HSR-like fights should be short | No |
| Win rate *with* vs *without* each hero | hero | must-haves and dead weight (Jaffe's idea) | No (lab only) |
| Damage share per hero and per move | hero, move | "never used" moves to cut, as StS did; report 17 found Light gives about 5% of damage [S12] | No |
| Move usage counts | move | same | No |
| Where runs end (node kind, enemy) | run | "what kills players" | Yes, death locations [S1] **verified** |
| Floor and ceiling: random bot vs best bot | encounter | how much skill matters there (Zook) | No |
| Static outliers: stat or multiplier more than about 2× the median of its kind | hero, move, enemy | catches typos before any battle | No |

### 1.3 Per-hero tables: watch for the "must-have shadow"

The simple way to rate heroes is: win rate of all squads with the hero minus win rate of all squads without. I ran all 1,001 four-hero squads [S10] **verified**:

- On `main` content: overall 44.2%. Kiana +71.9 points, Liora +46.0, Ashbrand −2.7, Zephyra −17.5.
- With the outliers fixed: overall 18.2%. Liora +62.8. **Every other hero looks weak**, only because most squads without Liora lose anyway.
- Fixed, and every squad is Liora plus three others (286 squads × 8 seeds = 2,288 battles, 72 s): overall 63.6%. Best: Welt 83.1% (+25.4), Brann 71.0, Archer 69.7. Worst: Kiana 52.5, Tamsin 50.0, Zephyra 46.0 (−22.8). The fast, fragile heroes rank lowest.

Lesson **verified** for this data: when one hero is a must-have, the plain with/without number says nothing about anyone else. The fix is to **condition on the must-have** (fix it in every squad, as above), or to use a swap test: take a fixed good squad and swap one hero at a time.

### 1.4 Bands and outlier rules I would start with

All **guess**, to be changed by the owner after playing:

- **Easy fight:** win 98 to 100% with the greedy bot, HP lost 5 to 20%.
- **Hard fight:** win 85 to 100%, HP lost 25 to 50%. Today's hard stand-in costs the greedy bot only 8% [S10] **verified**, so hard fights are too soft once the bot plays properly.
- **Boss:** report 19 already proposes run-level bands (Short 65 to 75%, Normal 45 to 55%, Long 30 to 40%) [S13] **verified**. Per fight, I would want the boss to be lost by the random bot most of the time and won by the greedy bot about half the time. That gap is the "skill matters here" signal.
- **Hero outlier:** with/without gap above 15 points, *after* conditioning on any must-have, with CIs that do not overlap.
- **Static lint (no battles):** a Basic with a higher multiplier than its hero's Heavy; any stat above 2× or below 0.5× the median of all heroes; any enemy that takes 0 damage from a whole hero's move. Kiana's 1100 (7× the median) and Ashbrand's 3.25 would both have been flagged **verified** (arithmetic on [S7]).

---

## 2. Better bots, and what they cost in GDScript

### 2.1 What I built and ran

All in the lab script `b20_lab.gd` on `BattleSim`, squad Ashbrand, Liora, Tamsin, Brann (the sandbox squad) [S10] **verified**:

- **first:** today's in-battle bot.
- **random:** a random usable move on a random valid target; ultimates when ready.
- **greedy:** a port of the repo's unused `_smart_turn` (fire ultimates when ready, heal below a threshold, use a buff now and then, otherwise the strongest affordable attack, a skill-point gainer when skill points run low, the repo's target rule).
- **mc1 / mc4:** flat Monte Carlo. Candidates are every usable move on every valid target. Each candidate gets 1 or 4 playouts with the greedy bot. Ultimates stay greedy.

Scenarios (lab stand-ins built from the content and the run's scaling rules in `run_state.gd` [S6]):
- **sandbox:** the sandbox battle (bog_ambush, Gnawer and Sentinel).
- **hard:** Gnawer, Sentinel and Brute at depth 4 with the run's hard-fight multipliers (×1.9 HP, ×1.5 attack).
- **boss:** Hollow Tyrant at depth 5 with the run's boss multipliers (×5.2 HP, ×2.6 attack), then scaled by 0.75 or 1.0. Heroes use their base stats from `content/characters/` with no weapons or ranks, so these fights are harder than in a real run **guess**. A full-strength boss beats every bot (row "×1.0").

### 2.2 Results

Outliers fixed in memory. 200 seeds per row, 30 for the Monte Carlo rows [S10] **verified**:

| Fight | Bot | Win % (95% CI) | Party HP left | Hero turns | ms per decision | ms per battle |
|---|---|---|---|---|---|---|
| Hard | first | 0 (0 to 2) | 0% | 27.8 | 0.03 | 6 |
| Hard | random | 100 (98 to 100) | 97% | 52.7 | 0.04 | 12 |
| Hard | greedy | 100 (98 to 100) | 92% | 40.0 | 0.06 | 11 |
| Hard | mc1 | 100 (89 to 100) | 99% | 50.9 | 37 | 2,210 |
| Hard | mc4 | 100 (89 to 100) | 100% | 49.9 | 158 | 9,255 |
| Boss ×0.75 | first | 0 (0 to 2) | 0% | 64.6 | 0.03 | 10 |
| Boss ×0.75 | random | 60 (53 to 66) | 31% | 133.1 | 0.04 | 31 |
| Boss ×0.75 | greedy | 72 (65 to 78) | 40% | 111.5 | 0.06 | 31 |
| Boss ×0.75 | mc1 | 83 (66 to 93) | 55% | 136.1 | 45 | 7,622 |
| Boss ×0.75 | mc4 | 77 (59 to 88) | 60% | 136.5 | 170 | 28,517 |
| Boss ×1.0 | first | 0 (0 to 2) | 0% | 52.3 | 0.03 | 8 |
| Boss ×1.0 | random | 1 (0 to 4) | 0% | 130.6 | 0.04 | 30 |
| Boss ×1.0 | greedy | 4 (2 to 8) | 1% | 115.3 | 0.06 | 32 |
| Boss ×1.0 | mc1 | 3 (1 to 17) | 2% | 145.4 | 48 | 8,639 |
| Boss ×1.0 | mc4 | 3 (1 to 17) | 2% | 133.0 | 183 | 29,820 |

On the sandbox battle every bot won 100% [S10] **verified**. On `main` content (outliers in), the first-move bot won the hard stand-in 58% of the time, and random and greedy won 100% [S10] **verified**: the 3.25 Basic hides how weak the first-move bot is.

What this shows:
- **The bot choice changes the answer from "impossible" to "easy".** First-move is not a lower bound of a player; it is a broken player **verified** (table).
- **Greedy is nearly free** (0.06 ms per decision, about 30 ms per boss battle) and clearly better than random on the boss. Its HP left on the boss (40%) is a useful "how close was it" number **verified**.
- **Monte Carlo helps a little and costs about 750 times more time.** mc1 beat greedy on boss ×0.75 (83% against 72%), but with 30 battles the ranges overlap (66 to 93 against 65 to 78), so this is not proven **verified**. On boss ×1.0 it did not help. mc4 (four playouts) did no better than mc1 anywhere: 77% on boss ×0.75 at four times the cost. More playouts per move are not where the gain is **verified** (table).
- Hero turns: greedy ends fights in fewer turns than random or Monte Carlo. The MC bots play safe (more HP left) and slow **verified** (table).

### 2.3 What Monte Carlo needs: a copy of the battle

A playout needs a copy of the battle at the current moment. `BattleSim` has no copy method [S3] **verified**. Two ways, both tested [S10] **verified**:

- **Replay:** build a fresh battle from the same seed and replay every decision so far. Needs no engine change, but it is slow: about 106 ms per decision for mc1 on the boss, 6.4 s per battle, and it gets slower as the battle goes on.
- **Deep copy:** a lab-only function that copies the sim's fields, the random generator's seed *and state*, every combatant, and remaps statuses, the turn queue and the "current actor" links to the copies. About 0.7 ms per copy. I checked it: 281 of 281 mid-battle copies on the hard fight, and 806 of 806 on the boss, played on to exactly the same end as the original [S10] **verified**.

Pitfall **verified** in the lab: a playout that keeps the original random state "knows" every future crit and enemy choice (it cheats). Each playout must re-seed its copy's random generator (I used `hash([seed, decision count, playout index, 7919])`).

If MC moves into `tools/`, a `BattleSim.duplicate_state()` of roughly 60 lines is the clean way **guess** (size from my lab version). It must be kept in step whenever someone adds a field to `BattleSim` or `Combatant`, so it needs a test that copies mid-battle and compares the ends, like my `clonecheck` **guess**.

### 2.4 Options

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| A. **Wire `_smart_turn` into `_play`** (greedy) | Win rates a player would recognise; 0.06 ms per decision | About 30 min (5 lines plus a rerun) | Low. Hand-tuned rules have blind spots |
| B. Add a **random** bot as a floor | A lower bound; with A, a "does skill matter here" gap | About 30 min | Low |
| C. **Flat Monte Carlo** as a slow, optional bot | A stronger player for the boss and new content | Half a day to a day: a copy method, a test, the bot | Medium: 750× slower; copy method must track new fields |
| D. **MCTS** or deeper search | Strongest bot | Days | High cost; flat MC did not beat greedy clearly, so deeper search is unlikely to pay off at this branching size **guess** |
| E. **Persona bots** (healer-first, all-out damage) | Shows if a fight has more than one way to win (Holmgård) | An hour each on top of A | Low |

**Recommendation: A now, B with it, C later (weekly, boss only).** Reason: A turns the current numbers from meaningless into usable for 30 minutes of work, and the code already exists. C only matters once the boss and the squads are close to final.

The change for A, in `tools/balance_sim.gd` `_play()`:

```gdscript
		elif sim.is_player_turn():
			_turns += 1
			if _smart:
				_smart_turn(sim)
			else:
				var usable := sim.usable_actions()
				if usable.is_empty():
					sim.skip_turn()
				else:
					var skill: MoveData = usable[0]
					sim.perform(skill, sim.valid_targets(skill)[0])
```

**guess** that this is all it needs: my lab bot is a port of the same logic and ran cleanly, but I did not patch and run `balance_sim.gd` itself.

### 2.5 How many battles, and do paired seeds help?

- **Count:** with 200 battles the 95% range is at most about ±7 points; with 30, about ±17 **verified** (Wilson arithmetic). 200 greedy battles cost about 6 s on the boss on this machine [S10] **verified**. So use 200+ per fight, and stop quoting results from 20 or 30 runs.
- **Paired seeds** (test a change on the same seeds as the original): I raised Ashbrand's attack by ×1.15 on the boss, 200 seeds a side, 10 repeats. Paired: +4.5 points, spread 6.5. Fresh seeds: +5.4 points, spread 5.6. **No gain.** For a tiny change (×1.01, 8 repeats) pairing did help: spread 2.0 against 8.2 [S10] **verified**.
- **Why, strong guess:** `BattleSim` uses one shared random generator for crits, enemy move picks and retargets [S3] **verified**. Once one hit kills earlier, every later roll goes to a different use, and the two battles stop being alike. The fix is a separate random stream per purpose (or per unit). That would change the result of every existing seed, so any test that expects an exact seeded outcome would need new expected values **guess**. Worth doing only when someone needs to measure small changes.

---

## 3. Damage formula

Ours, per hit, from `EffectContext.deal_damage` [S4] **verified**: attack × multiplier × hit share, ×crit multiplier on a crit (rolled per hit), × (1 − DEF/(DEF + K)) with K = `defense_constant` = 200, minus `flat_damage_cut`, ×0.7 while shield layers stand, ×1.4 while broken, rounded, at least `minimum_damage` (0) [S5] **verified**. Report 17 shows this matches HSR's shape [S12].

### 3.1 Ratio against subtraction

- **Ratio (ours):** damage taken = 1 − DEF/(DEF + 200). EHP = HP × (1 + DEF/200), so **every point of defense adds the same EHP**, and there is no point where defense makes a unit immune **verified** (algebra). LoL's armor works the same way (EHP = HP × (1 + armor/100)) [S22] **reported**.
- **Subtraction:** damage = attack × multiplier − DEF. Simple, but low-attack units do nothing to high-defense units.

From our content, `b20_formula.py` [S10] **verified**:

| Case | Ratio, K = 200 | Subtraction |
|---|---|---|
| Zephyra (DEF 30) takes | 87% | — |
| Brann (DEF 120) takes | 62.5%, EHP 2,400 | — |
| Hollow Sentinel (DEF 80) takes | 71.4% | — |
| Gnawer (attack 90) Basic on Brann | 56 damage | 0 damage |

Path of Exile uses a hit-size-dependent mix: armour reduces a hit by Armour / (Armour + 10 × raw damage), so armour is strong against small hits and weak against big ones [S23] **reported** (a 2015-era community forum post; current values may differ).

### 3.2 The flat cut and minimum damage 0

Against the Sentinel's cut of 25 (after its defense, average hit, layers not counted) [S10] **verified**:
- Tamsin's Light (7 hits) and Zephyra's Light (8 hits) do **0 in total**.
- Dax's Light keeps 27% of its damage, Ashbrand's Light 42%, Brann's Heavy 76%, Dax's Heavy 88%.

So the cut is not "many hits lose some", it is "many hits lose all", because `minimum_damage` is 0 [S5] **verified**. Report 15 wants this as a clear counter (plate → use Heavy) [S11]. That works if the player can see it. If a total of 0 feels like a bug, set `minimum_damage` to 1 or cap the cut at a share of the hit **guess**.

### 3.3 Crit and scaling

- Expected crit value = 1 + chance × (multiplier − 1): ×1.05 at our base (10%, ×1.5), ×1.42 for Dax, ×1.5 at HSR-like 50%/×2.0 **verified** (arithmetic). Report 17 already showed hit count does not change the expected value, only the spread [S12].
- Keep crit low by default and make it a hero's identity (Dax), so the expected value stays predictable for balancing **guess**.
- Scale enemies by HP and attack (as the run does), not by defense. With the ratio formula, extra defense is just extra HP in a form that is harder to read, and it hits low-attack heroes harder **guess** (follows from 3.1).

### 3.4 Options

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| A. **Keep the ratio, K = 200** | Proven shape (HSR, LoL); linear EHP | None | None |
| B. Subtraction | Easy mental maths | Retune everything | Low-attack heroes and enemies do 0 |
| C. Hit-size armour (PoE-like) | Another many-vs-few-hits axis | Retune; one more formula | We already have the flat cut for that axis |
| D. Keep A, and set `minimum_damage` = 1 or cap the cut | No more "0 total" multi-hit moves | One number | Weakens the plate counter a little |

**Recommendation: A.** Decide D by playing the Sentinel once with Tamsin. It is one number in `balance.tres`.

---

## 4. Editing the data in bulk

### 4.1 What I tested

`b20_csv.gd` exports a CSV of 275 rows (`file, field, value, note`): hero stats plus each move's damage multipliers, skill point change and energy gain. It imports a CSV back two ways [S10] **verified**:

| Test | ResourceSaver (resave the whole file) | Text patch (change only the `key = value` line) |
|---|---|---|
| Import an **unchanged** CSV | **83 files rewritten** (143 lines added, 304 removed): blank lines and order of external resources, order of properties. Values and sub-resource ids kept | **0 files** |
| A second resave after the first | 0 changes (stable once normalized) | 0 |
| Real edit: Brann attack 120 → 130, `brann_heavy` multiplier 2.4 → 2.6 | not tested | **exactly 2 one-line diffs** |

Report 30 saw the saver also rename ids and drop default-valued fields in a timeline file [S14] **verified**. Either way, a saver round trip turns a 2-number change into an 80-file commit.

**Pitfall, verified:** I put a test CSV inside the project (`res://balance_csvtest/stats.csv`). Godot's CSV translation importer took it and wrote 3 `.translation` files [S10] **verified**. That importer is Godot's default for `.csv` files [S26] **verified** (class reference). So a balance CSV must live outside `res://`, or in a folder with a `.gdignore` file, which makes Godot skip the folder [S27] **reported** (docs page found; I did not read that section, but the repo already relies on it in `addons/` and in reports 16 and 23).

### 4.2 The table plugin

"Edit Resources as Table 2" by don-tnowe [S28] **verified** (repo read):
- MIT licence, free. Table view of all resources in a folder, multi-cell edits, CSV import and export, undo.
- Asset library entry targets Godot 4.0; last repo commit 2026-11-22 ("Fix direct CSV editing"); `plugin.cfg` says 2.7.
- It saves with `ResourceSaver.save` (in `edit_tres.gd` and `spreadsheet_import.gd`) **verified** (code read), so it will make the same noisy diffs as above **guess**.
- **Not tested in Godot 4.8**: I did not run it, because running downloaded third-party code needs the owner's yes.
- Our move multipliers sit inside each move's `effects` sub-resources. A table of one folder shows top-level fields best, so editing those would be harder **guess**.

### 4.3 Options

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| A. **`tools/balance_csv.gd`, text patch** (export, edit in any spreadsheet, import changed lines only) | Clean diffs; works with Excel, LibreOffice or Google Sheets; matches ADR 002 ("an import tool that writes .tres files") [S8] | About half a day (my lab version is 127 lines) | Line-based: a hand-formatted `.tres` could confuse it. Validate after import with `validate_content.gd` |
| B. Same tool with ResourceSaver | Simpler code | Same | 80-file diffs; drops defaults (report 30) |
| C. Table plugin | Edit in the Godot editor | Free; an hour to try | Not tested in 4.8; saver noise; third-party code |
| D. Read CSV at runtime | One source of truth in a sheet | Code change | Breaks the "numbers in `content/*.tres`" rule and ADR 002 |

**Recommendation: A.** Keep the CSV in a git-ignored folder outside `res://` (for example `tools/out/`), run `validate_content.gd` after every import, and let the git diff be the review.

### 4.4 A minimal dashboard

Not a web app **guess**. The nightly script (section 5) writes one Markdown file of tables plus a CSV of the raw numbers, and a "change since last report" column. Markdown shows nicely on GitHub and in any editor. A chart is one spreadsheet import away from the CSV.

---

## 5. A nightly balance report

### 5.1 What it runs, and how long that takes

Times are from my Linux runs [S10] **verified**; the total is my sum:

1. **Static lint** (section 1.4): under a second.
2. **Every encounter**, greedy and random bots, 200 seeds each: about 6 s per encounter for both.
3. **Per-hero table**, conditioned on any must-have hero, 4 to 8 seeds per squad: 70 to 80 s.
4. **Run mode**, `--runs=100` per length: about 25 s per 100 Short runs (20 took 5 s).
5. **Weekly only:** mc1 on the boss, 30 battles: about 4 min.

Nightly total: about 3 minutes on this machine. Windows speed untested.

Output: `tools/out/balance/<date>.md` and `.csv` (git-ignored), and a short summary of anything outside its band. Exit code 1 when a band breaks, so it can stop a workflow.

Pitfall **verified**: my lab script ended with Godot's "ObjectDB instances were leaked" and "ERROR: 3 resources still in use at exit". `tools/balance_sim.sh` fails a run whose log contains `ERROR:` [S2], so the nightly script must free its sims or the wrapper must ignore that exit message.

### 5.2 Where it runs

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| A. **Windows Task Scheduler** calls WSL, `tools/balance_report.sh` | Uses the owner's `Godot.exe`; private; no setup outside the PC | Free; 30 min | Runs only when the PC is on |
| B. WSL `cron` | Same | Free | WSL must be running; easy to forget |
| C. **GitHub Actions** `schedule` | Runs with the PC off; report as a build artifact | Free on a public repo. Private on GitHub Free: about 2,000 Linux minutes a month included ($12 of usage at $0.006 a minute; my arithmetic from GitHub's prices) [S25] **verified** | Scheduled runs use UTC, run only on the default branch, can be delayed at busy times, and on a public repo are switched off after 60 days without activity [S24] **verified**. Downloads Linux Godot each run |

**Recommendation: A first, C if the repo stays public.** Reason: it uses the setup the owner already has, and the repo's public/private question is open. The report costs about 3 minutes of CPU, so either is free in practice.

A sketch for option C, **for the report only (not committed; adding a workflow is the owner's call)**:

```yaml
name: nightly-balance
on:
  schedule: [{cron: "0 1 * * *"}]   # 01:00 UTC = 03:00 Cairo
  workflow_dispatch: {}
jobs:
  balance:
    runs-on: ubuntu-latest
    timeout-minutes: 20
    steps:
      - uses: actions/checkout@v4
      - name: Get Godot 4.8
        run: |
          curl -sSLo g.zip https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip
          unzip -q g.zip && echo "GODOT_BIN=$PWD/Godot_v4.8-stable_linux.x86_64" >> $GITHUB_ENV
      - run: tools/godot.sh headless --import
      - run: tools/balance_report.sh   # to write: section 5.1
      - uses: actions/upload-artifact@v4
        with: {name: balance-report, path: tools/out/balance/}
```

**guess**: the Godot download address follows the official builds repository's naming; check it, and its checksum, before use.

---

## 6. Recommendation and plan

**Fix the bot, then measure properly, then automate.** In order:

| # | Step | Effort | Depends on |
|---|---|---|---|
| 1 | Owner confirms Kiana's 1100 and Ashbrand Basic's 3.25 are leftovers; set them back (report 17 says the same) | Minutes | — |
| 2 | Wire `_smart_turn` into `_play` (section 2.4) | 30 min | — |
| 3 | Print Wilson 95% ranges, HP lost and hero turns per encounter; default to 200 seeds | 1 to 2 h | 2 |
| 4 | Static lint (section 1.4) inside `validate_content.gd` or its own tool | 1 to 2 h | — |
| 5 | Random bot as a floor; per-hero table conditioned on must-haves | Half a day | 2 |
| 6 | `tools/balance_csv.gd` (text patch) | Half a day | — |
| 7 | `tools/balance_report.sh` and a Task Scheduler entry | Half a day | 3 to 5 |
| 8 | Later: `BattleSim.duplicate_state()`, a weekly MC bot, separate random streams | 1 to 2 days | 7 |

The run and balance are frozen until phase E [S9] **verified**. Steps 2 to 7 touch only `tools/`, so they do not break the freeze, but the owner decides when **guess**. The design question in 0.3 (is the boss meant to need the healer?) is the owner's.

## 7. What I could not check

- The Windows `Godot.exe` and its speed. All runs were Linux headless.
- `balance_sim.gd` with `_smart_turn` actually wired in: I ran my port of it, not the patched file.
- Monte Carlo on more than 30 battles per fight.
- The table plugin in Godot 4.8 (not run, see 4.2).
- How a person plays. Every number here is a bot. The owner judges feel by playing.
- The GDC 2019 Slay the Spire talk itself (I read the interview, not the talk) and the chapters of *Game Balance*.
- The `.gdignore` section of the Godot docs page (the behaviour is used in this repo already).

---

## Sources

All read on 2026-12-14.

- [S1] `tools/balance_sim.gd` (`_play` lines 51 to 72, `_smart_turn` line 78, `_choose_move`, `_pick_target`, run mode) and its git history (created in `dd5215e`). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/tools/balance_sim.gd — verified
- [S2] `tools/balance_sim.sh` (timeout, fails on `ERROR:` in the log). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/tools/balance_sim.sh — verified
- [S3] `game/combat/battle_sim.gd`, `combatant.gd`, `active_status.gd`, `queued_action.gd` (API, enemy AI, one shared `RandomNumberGenerator`, no copy method). https://github.com/Mustafa-Abdelaal/gameboy/tree/main/game/combat — verified
- [S4] `game/combat/effect_context.gd` (`mitigate`, `deal_damage`). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/game/combat/effect_context.gd — verified
- [S5] `content/balance/balance.tres` and `game/content_types/balance_config.gd`. https://github.com/Mustafa-Abdelaal/gameboy/tree/main/content/balance — verified
- [S6] `game/run/run_state.gd` (`start_battle`, lines 572 to 617) and `content/run/run.tres` (growth, hard and boss multipliers, run hero rows). https://github.com/Mustafa-Abdelaal/gameboy/blob/main/game/run/run_state.gd — verified
- [S7] `content/characters/kiana.tres`, `content/moves/ashbrand_basic.tres`, commit `1f3f14e` ("Sync all pending work", 2026-12-14). https://github.com/Mustafa-Abdelaal/gameboy/tree/main/content — verified
- [S8] `docs/decisions/002-data-in-resources.md`. https://github.com/Mustafa-Abdelaal/gameboy/blob/main/docs/decisions/002-data-in-resources.md — verified
- [S9] `docs/STATE.md` and `docs/testing.md` (47% boss, freeze until phase E, balance log). https://github.com/Mustafa-Abdelaal/gameboy/tree/main/docs — verified
- [S10] My own runs, Godot 4.8-stable Linux headless, scratch copy of the repo at `5069d6d`: `tools/balance_sim.sh --mode=run --runs=20 --seed=1 --difficulty=short` (both bots) and the lab scripts in [`20-balance-lab/`](20-balance-lab/) (`b20_lab.gd` experiments bots, heroes, crn, clonecheck; `b20_csv.gd`; `b20_dump.gd`; `b20_formula.py`). — verified
- [S11] Report 15, enemy design. [`15-enemy-design.md`](15-enemy-design.md) — verified
- [S12] Report 17, power and skill design. [`17-power-and-skill-design.md`](17-power-and-skill-design.md) — verified
- [S13] Report 19, run and economy. [`19-roguelike-run-and-economy.md`](19-roguelike-run-and-economy.md) — verified
- [S14] Report 30, dev tools for tuning. [`30-dev-tools-for-tuning.md`](30-dev-tools-for-tuning.md) — verified
- [S15] Game Developer, "How *Slay the Spire*'s devs use data to balance their roguelike deck-builder" (2018-02-27, interview with the developers). https://gamedeveloper.com/design/how-i-slay-the-spire-i-s-devs-use-data-to-balance-their-roguelike-deck-builder — verified (developers' own words)
- [S16] GDC 2019, "Slay the Spire: Metrics Driven Design and Balance" https://gdcvault.com/play/1025731/ — reported (listing only)
- [S17] Jaffe, Miller, Andersen, Liu, Karlin, Popović, "Evaluating Competitive Game Balance with Restricted Play", AIIDE 2012. https://researchr.org/publication/JaffeMALKP12 (paper page: https://ojs.aaai.org/index.php/AIIDE/article/view/12513, which blocked my fetch) — verified (abstract)
- [S18] Zook, Harrison, Riedl, "Monte-Carlo Tree Search for Simulation-based Strategy Analysis" (FDG 2015). https://arxiv.org/abs/1908.01423 — verified
- [S19] Holmgård, Green, Liapis, Togelius, "Automated Playtesting with Procedural Personas through MCTS with Evolved Heuristics". https://arxiv.org/abs/1802.06881 — verified (abstract)
- [S20] Schreiber and Romero, *Game Balance*, CRC Press 2021, ISBN 9781498799577. — verified (table of contents only)
- [S21] Prydwen, Honkai: Star Rail damage formula (DEF multiplier 1 − DEF/(DEF + 200 + 10 × attacker level)). https://www.prydwen.gg/star-rail/guides/damage-formula — reported
- [S22] League of Legends wiki, Health (effective health with armor). https://wiki.leagueoflegends.com/en-us/Health — reported
- [S23] Path of Exile forum, thread 1468738 (armour formula). https://www.pathofexile.com/forum/view-thread/1468738 — reported
- [S24] GitHub Docs, "Events that trigger workflows", `schedule`. https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows — verified
- [S25] GitHub Docs, "How use of GitHub Actions is measured" and Actions billing. https://docs.github.com/en/billing/concepts/product-billing/github-actions — verified
- [S26] Godot docs (latest, covers 4.8), `ResourceImporterCSVTranslation`. https://docs.godotengine.org/en/latest/classes/class_resourceimportercsvtranslation.html — verified (class description), behaviour verified in [S10]
- [S27] Godot docs (latest), Project organization, "Ignoring specific folders". https://docs.godotengine.org/en/latest/tutorials/best_practices/project_organization.html — reported (section not read; behaviour used in this repo)
- [S28] don-tnowe, "Edit Resources as Table 2": repo https://github.com/don-tnowe/godot-resources-as-sheets-plugin (cloned and read, last commit `d89acd4` 2026-11-22) and asset library https://godotengine.org/asset-library/asset/1479 — verified (code and listing), not run

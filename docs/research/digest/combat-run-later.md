# Digest: combat depth, skills, the run, balance tools and the friend trial

> **Read this first**
> This page boils down results 15, 17, 18, 19, 20 and 28, checked against the code on 2026-12-17. Almost all of it is for later (phase E and after); the golden battle needs only a few small data fixes, and one gap: the planned battle has no break moment at all.
> Next step: decide the "break moment" question below (item G1), then fix Ashbrand's basic attack and Kiana's attack (item G2).

Terms. **Layers**: the shield counter some enemies carry; every hit removes one; at zero the enemy is **broken** (it loses its next turn and takes x1.4 damage). **Freeze**: the rule that no new gameplay systems are built until the golden battle is done. **Bot**: a script that plays battles so we can count wins. **Seed**: the number that fixes every random roll. Item codes `B..` and `D..` are in `docs/research/BUILD-ORDER.md`; `G1` to `G6` are defined on this page only.

## 1. What the golden battle needs from these

The golden battle is today's sandbox fight `bog_ambush`: one Mire Gnawer and one Hollow Sentinel. I checked the files. The Gnawer has no layers and one move (gnaw). The Sentinel has 3 layers today, but build item `D11` takes them away (it becomes "plated": a flat damage cut of 30). So after `D11` nobody in the battle can be broken, and the break moment (a thing Star Rail fights are built around) never happens on screen. The break presentation already exists: a "BROKEN!" pop, the `boss_break` effect and sound, the layers counter on the nameplate, and the enemy losing its turn.

| # | Item | Plain meaning | Files | Size (agent hours) | Done when | Owner approval? |
|---|---|---|---|---|---|---|
| G1 | A break moment in the golden battle | Keep layers on one enemy that stays in the fight (for example give the Gnawer 2 layers, or swap in the Marsh Brute, which has 2). Then polish the existing break presentation (stagger, slow-motion beat, sound) as one more effect item | `content/enemies/*.tres`, `content/encounters/bog_ambush.tres`, `game/battle/battle.gd` (the `LAYERS_BROKEN` case) | 1 for data, 3 to 4 for the polish | A capture strip of a hero breaking an enemy, and the enemy skipping its turn | **Yes, a small one.** No rule changes, but it overrides the settled `D11` pick that the Sentinel has no layers. Decide which enemy carries layers |
| G2 | Fix two leftover numbers | `ashbrand_basic.tres` multiplier is 3.25 (every other basic is about 1.0, and Ashbrand's own heavy is 1.6). Kiana's attack is 1100 (others 90 to 175). I confirmed both are still in the files | `content/moves/ashbrand_basic.tres`, `content/characters/kiana.tres` | 0.5 | Basic is about 1.0; `tools/verify.sh` green | **Confirm** (results 17 and 20 both call them leftovers from the "Sync all pending work" commit; if 3.25 is on purpose to make kills quick, say so) |
| G3 | A visible answer to a 0-damage hit | With the plated Sentinel (cut 30), a many-hit light move can deal 0 in total, because `minimum_damage` is 0. Show a "Blocked" pop, or set `minimum_damage` to 1 | `content/balance/balance.tres`, `game/battle/battle.gd` | 1 | Light attack on the Sentinel shows something other than a bare 0 | Yes if you change `minimum_damage` (a combat rule, one number); no for a pop only |
| G4 | Second enemy move and a telegraph | The Gnawer has one move, so enemy turns repeat. A charge with a warning (the boss telegraph already exists) on one enemy makes enemy turns an event. Today the charge aura and marker are built only when a boss exists, so it must be opened to any enemy | `game/battle/battle.gd` (`_setup_boss`, `_present_telegraph`), one enemy `.tres` | 6 to 8 | A capture of the warning and of a break cancelling it | **Yes.** Build order freezes "telegraphs for any enemy" |
| G5 | Start with some energy | Energy starts at 0, so in a short fight the ultimate may never come. A balance field for starting energy (30 to 50 percent, as Arknights does) shows it by turn 2 | `game/combat/combatant.gd` (line 89 sets 0), `balance_config.gd`, `balance.tres` | 1.5 | Ultimate available by the second hero turn | **Yes** (new rule, tiny). Or use the rehearsal tools to give energy and skip this |
| G6 | Weakness by weapon class plus "one more on break" (optional) | Only heroes of the right weapon class remove layers; breaking on your own turn gives that hero an extra turn. Result 18's lab built both behind off-by-default switches | see section 2 | 6 to 8 | Owner plays three fights with the switch on and off | **Yes, core rules.** I recommend not doing it for the golden battle |

I would do G1, G2 and G3 now (about 6 hours of agent time with the polish). G4 and G5 are the two that make one fight feel like a Star Rail fight rather than a tech demo; they are your call. Everything else in these results is for later.

## 2. Ready for later

### Combat depth (result 18, with 15)

Route: weakness by weapon class, then one more on break, then turn shift. Build order:
1. Weakness: `EnemyData.weaknesses`, switch `weakness_layers_only` (off by default), a `LAYER_RESISTED` event, two tests. 1 session. Then data for the layered enemies (1 hour) and icons plus a "Resist" pop next to the role badge (`D12`), 1 session.
2. One more on break (8 lines, reuses the follow-up turn): the turn-order strip must learn about pending follow-up turns first, or it shows the wrong next turn in 45 percent of checks.
3. Turn shift (advance or delay a unit's turn). Use result 18's version (it handles a hero advancing their own turn).
4. A test that hashes 20 seeded battles and compares to a saved file, so new systems cannot silently change old battles.

Key numbers (bots, so direction only): with weakness on, a bot that ignores weaknesses wins 17.5 percent (easy set) or 1 percent (hard set), while the bot that uses them wins 100 percent. Weakness plus one more on break: 100 percent wins with 4.3 percent HP lost for the knowing bot, 76.5 percent wins with 65.5 percent lost for the other. None of it fixes the stun-lock (breaking again and again so enemies rarely act): that still needs result 15's fix, fewer layers.
Result 15 stays as planned: enemies one-sided (plated or layered, not both), four more enemies and "heal only if an ally is hurt" after the freeze, show the boss on the map.

### Skills and kits (result 17)

1. Kit sheet: one line per hero (role, signature mechanic, resource loop, what it never does). 2 hours, no code. About half of the roster uses the same template moves (1.56 single-target light and heavy, 108 energy ultimate), so this sheet is where hero identity comes from.
2. `TurnShiftEffect` from result 18's patch (about 2 hours), `ConditionalDamageEffect` for marks then cash-in (about 2 hours plus a validator line).
3. Passive triggers (follow-ups, counters): 1 to 1.5 days. This is where kit identity and power come from: taking triggers out of a test squad dropped wins from 299 to 255 of 300. Start follow-ups at 0.3 of an attack (0.6 made one hero 42 to 58 percent of squad damage), once per round, and give follow-ups their own move kind so they do not charge "basic used" supports.
4. Re-run the lab on all 14 heroes before tuning by hand.

Numbers: one skill point is worth about 0.3 of a basic attack today (HSR about 0.5). AoE ultimates are too strong against five enemies (Archer's hits five enemies for 11.7 basics; Dax's single-target ultimate does 3.0). Ultimates are 37 to 43 percent of damage, so the `D07` plan (full takeover the first time, short after) matches result 17's advice.

### The run and economy (result 19)

1. Make the balance bot play like a person (start from the 4-hero roster, buy only its own heroes, reroll, sell singletons). Half a day, `tools/` only.
2. Economy "P3": start 3 gold, easy 5, hard 6, reward 5, boss 10, reroll 2, interest 1 per 10 (max 2), hero prices 1 and 3. Needs a small interest rule. 2 to 4 hours with the next item.
3. Stronger ranks: a per-rank list of about [1.0, 1.6, 2.6, 4.1] so a merge keeps about 85 percent of three copies (it keeps about 50 percent today, so three copies are worth more unmerged).
4. Carry HP between fights (`restore_hp_after_fight = false`, flag exists) plus a heal at reward nodes, so hard fights cost something. 2 hours.
5. Doors on the map always differ in kind and the boss shows on the map (now only 34 to 38 percent of steps are a real choice).
Targets: win rate Short 65 to 75, Normal 45 to 55, Long 30 to 40 percent; gold left before the boss under about 5; 1 to 3 rerolls per shop stop.

### Balance tools (result 20)

1. Wire the unused smart bot into the battle loop (5 lines, 30 minutes). Today `_play()` always takes the first move on the first target and never fires an ultimate; `_smart_turn()` exists and nothing calls it (I confirmed).
2. Print win rate with a 95 percent range, HP lost and hero turns; default 200 seeds (30 runs gives about plus or minus 17 points).
3. Static lint in `validate_content.gd`: a basic stronger than its hero's heavy, any stat over 2x the median. It would have caught both G2 bugs.
4. Random bot as a floor; per-hero win table (fix the healer in every squad, or every other hero looks weak).
5. `tools/balance_csv.gd` that patches only changed lines (a normal resave rewrote 83 files; the text patch changed 0). Keep the CSV outside `res://`.
6. Nightly report script (about 3 minutes), then separate random streams per purpose and a battle-copy function for a Monte Carlo bot (weekly, boss only).
Keep the damage formula as it is.

### Friend trial (result 28)

Two-player co-op battle: each player controls two heroes; only the players' choices travel (about 2 KB a battle) over Godot's built-in ENet, played over Tailscale first; a join code through the noray relay later, only if wanted. Order: (0) one-hour owner test over Tailscale on two machines, one Windows; (1) one input object replacing about 15 call sites in `battle.gd`, 1 day; (2) the net session with a host as the clock, build check and two-way checksums, 1 to 2 days; (3) host and join screen, half to 1 day; (4) optional join code; (5) optional async seed challenge, about 1 day after splitting the run's random streams. About 3 to 5 days in total, after phase E.

## 3. Out of date since 14 December, and contradictions

**Still valid today** (I checked the code): Ashbrand 3.25 and Kiana 1100; `_smart_turn` never called; Sentinel still has 3 layers and a cut of 25; Gnawer has one move; energy starts at 0; no turn shift, trigger or weakness code exists; `run.tres` still has `restore_hp_after_fight = true`, `stat_bonus_per_rank = 0.3` and no interest.
**Lab patches:** `git apply --check` passes for both `17-lab.patch` and `18-lab.patch` against today's tree. They are lab scripts and prototype code, so apply them only in a scratch copy.
**Already done and not in these results:** the feel and look items `B18` to `B25` and `D01` (camera moves, effect shapes, impact frame, lighting presets). They do not change anything above.
**Not rechecked:** result 18's claim that the follow-up notice shows only when a boss bar exists (the handler is now at `battle.gd` line 1233); line numbers in all results have moved.

Contradictions:
1. **`D11` against the break moment** (new, section 1). Plating the Sentinel removes the only layers in the golden encounter. Result 18 even notes weakness will ignore a plated Sentinel and calls it fine, but it did not notice the battle then has no break.
2. **Results 15 and 19 trusted a bot that does not exist.** Result 15 says the repo bot "plays like" an ultimate-firing, biggest-move bot; result 20 shows it plays the first move on the first target. So the 47 percent (and 50 percent) boss win rates, and "normal fights are no threat", were measured with a broken player. The conclusion that only the boss matters still holds, more strongly.
3. **Result 19 also fixes the shop half; result 20 fixes the fight half.** Do both bot fixes before any run tuning.
4. **Order of later work.** Result 17 puts follow-ups after result 18's three steps; result 18 puts turn shift last. Both say use 18's turn shift. BUILD-ORDER lists none of weakness, triggers or turn shift (only "telegraphs for any enemy" frozen), so this page is where they enter the plan.
5. **Friend trial naming.** The roadmap calls phase 7 "friend trial by code"; result 28 recommends typing a Tailscale address first and a code only later.
6. **Random streams serve three results.** Results 20 (paired seeds), 28 (fair seed challenge) and 18 (own stream for intents) all want separate random streams. One change fixes all, but it changes every existing seeded outcome, so exact-value tests need new numbers and the hash test from step 4 above must be recorded after it.
7. **Result 17's `Trail3D` claim** was already marked wrong in BUILD-ORDER.
8. **Kiana's 1100 matters less than 20's first table suggests:** the run uses its own Kiana row (attack 220), so 1100 hits the sandbox and tools only.

## 4. What was tested and what was guessed

| Result | Tested (run in a Godot 4.8 scratch copy or a model) | Guessed |
|---|---|---|
| 17 | Four new effect types load and run; 6 sample kits over 300 fights each; crit spread; the lab squads | Starting numbers, effort in hours, the "price in basic attacks" curve; the bot undersells support heroes |
| 18 | Three systems built behind switches; same seed gives the same battle in 100 of 100 runs; with switches off, old battles are identical | Depth numbers come from one-step bots on one squad with lab-tuned HP (x2.4); intents did worse with the bot, which is probably the bot |
| 19 | A Python model of the run's rules (no combat, no Godot) | Everything about real win rates; run length in minutes; the "focused player" |
| 20 | Bots (first, random, greedy, Monte Carlo), 200 seeds, a battle-copy function, the CSV round trip, a full 1,001-squad table | Win-rate bands; that the smart bot wires in with only 5 lines (not run in the real file) |
| 28 | Two Godot processes over ENet on one machine: matching checksums, injected desync caught at the exact step, cheat and wrong build refused; 10,000 challenge codes | Anything on a real network, Windows against Linux, exported builds, effort days, fun |
| 15 | Enemy types and Sentinel variants in a lab | Sentinel cut of 30 (0 and 40 were run), looks (never put on screen) |

## 5. What to drop, one line each

- Summoners on the hero side: a new unit kind, UI and animation for one hero type.
- Unreal-style effect system: weeks of work; our effect classes cover 14 heroes.
- Monte Carlo tree search and deeper bots: flat Monte Carlo barely beat the greedy bot at 750 times the time.
- Boost points (Octopath) and back-row assist on break: overlap skill points; the back row is frozen.
- Elemental and hidden weaknesses: weapon class needs no new hero data and visible weaknesses read better.
- Showing every enemy's intent with no answers: the bot did worse with it; needs block or taunt first.
- Subtraction or hit-size armour formulas: the ratio formula already matches Star Rail.
- The "Edit Resources as Table" plugin and runtime CSV: saver noise, untested on 4.8, and runtime CSV breaks the numbers-in-`.tres` rule.
- WebRTC, Steam, Epic, Nakama, Colyseus, Photon, PlayFab: servers, accounts or preview software for two players. Versus mode: weeks of new rules.
- Shard-style stat upgrades between runs: you already cut global progression.

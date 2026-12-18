# Result 31: the boss's kit (slice G31, design half)

> **Read this first**
> **Answer:** the boss of the golden battle (folder `flame_reaver`) gets four moves on four of his clips, one of them a telegraphed jump attack, and a second phase at half HP that makes him faster, stronger and adds a move. Every piece is data the combat sim already understands: weighted move lists, target rules, telegraphs with a break limit, phases with stat changes, shield layers and a damage-over-time status.
> **Next step:** a Sonnet session turns the data sheet in section 5 into `.tres` edits, then adds the small balance tool in section 6 and tunes with it.
> **Confidence:** high that it needs no new rules (checked against `game/combat/battle_sim.gd` and `effect_context.gd`). The numbers are first guesses worked out by hand, not measured.

Written 2026-12-18 against `main` at `26cf041`. Nothing in the game was changed.

## 1. What the fight should feel like

A hooded reaper with a staff floats in after the two silver fighters fall. In the first half he trades blows: a reaching staff strike on one hero, now and then a fire chant that burns the whole squad. Every few turns he raises his staff and holds it up, and a red mark lands on one hero: "hit me hard enough before my next turn or that hero eats a jump attack". At half HP he reels (the phase-change clip), comes back faster and angrier, adds a sweep that hunts the weakest hero, and raises his staff more often.

The player's choices that matter: when to spend ultimates (to break the charged attack, or to finish him), and how to use skill points so the damage lands before the jump.

## 2. What the sim already offers (and what it doesn't)

All checked in code, so the data person does not need to re-check:

| Mechanic | Where | Notes that matter for this kit |
|---|---|---|
| Weighted random move pick | `EnemyMoveEntry.weight`, `_resolve_enemy_turn` | The chance of a move is its weight divided by the sum of the weights in the current list |
| Target rule | `EnemyMoveEntry.target_rule` | `RANDOM_HERO` (0) or `LOWEST_HP_HERO` (1, lowest HP in points, not share). Taunt overrides both |
| Telegraphed move | `telegraphed`, `break_threshold`, `delay_turns` | On the pick the boss does no damage, marks a **random** front-row hero (the target rule is ignored), and fires on his next own turn. If the squad deals `break_threshold` times his max HP before that, the charge breaks: he loses that turn, and the hero whose own move made the breaking hit gets one extra turn. The move must have `pick = OPPONENT` |
| Phases | `BossPhase` | At an HP percent: a new move list, attack, speed and defense multipliers, an optional heal and shield, optional summons. Once each |
| Shield layers | `EnemyData.shield_layers`, `balance.tres` | Each hit takes one layer; while any are left he takes 0.7 times damage. The last one breaks him: he loses his next turn, takes 1.4 times damage until then, and the layers refill after |
| Damage over time | `DamageOverTimeEffect` status | Ticks at the start of the holder's own turn, ignores defense |
| Several effects on one move | `MoveData.effects` | A move can hit the picked hero and splash the rest in one go |

Not available, so not used: enemy energy or enemy ultimates (an enemy's move kind is only a label for animation), counters, follow-ups by enemies, a charge that targets the lowest-HP hero, a move that only exists in the telegraph turn, a hide or teleport, per-phase shield layers.

## 3. The four moves

Clip names and hit marks are from `docs/research/results/29-flame-reaver/README.md` (slice P14 already wired these clips to the move files, so the clip column needs no new work). I kept the placeholder move names P14 made up (they are our own, not the source game's) and the existing move files, so nothing is renamed.

| Move (file) | Clip | What it does | Target | Phase 1 chance | Phase 2 chance |
|---|---|---|---|---|---|
| **Reaping Swing** (`flame_reaver_basic`) | `Ani_Skill01` (reaching strike, hits at 1.95 s and 2.93 s) | 2.2 times attack on one hero, 2 hits | random hero | 3 of 6 (50%) | 2 of 9 (22%) |
| **Ember Call** (`flame_reaver_special`) | `Ani_Skill03` (staff overhead, casting pose, hits at 0.98 s and 2.2 s) | 1.0 times attack to every hero, 2 hits, then **Scorch** on each hero it hurt | all heroes | 2 of 6 (33%) | 2.5 of 9 (28%) |
| **Cloak Sweep** (`flame_reaver_light`) | `Ani_Skill02` (big swing, hits at 1.9 s and 2.12 s) | 2.0 times attack on one hero, 2 hits | **lowest-HP hero** | not used | 2 of 9 (22%) |
| **Falling Crescent** (`flame_reaver_heavy`), the telegraphed big move | wind-up: `Ani_Skill04` into `Ani_Skill04_Loop` (staff raised, cloak blowing, held while charging); strike: `Ani_Skill08` (jump and landing, hit at 1.5 s) | 4.0 times attack on the marked hero, plus 0.5 times attack splash on every hero, 1 hit | the marked hero (random front-row hero) | 1 of 6 (17%), breaks at 15% of max HP | 2.5 of 9 (28%), breaks at 20% of max HP |

Phase change at 50% HP plays `Ani_ChangePhase` (4.4 s: reels, cloak whips up). That is presentation work for slice G34 (boss turns), listed here so it is not forgotten.

**Scorch** is a new status file with an existing type (`DamageOverTimeEffect`, like `placeholder_bleed.tres`): 0.15 times the caster's attack per tick, 2 turns, up to 2 stacks, bad, needs damage, fires once per move, short label "BURN".

The fifth file, `flame_reaver_ultimate` ("Pyre Rite", clip `Ani_Skill04`), leaves the move list: its clip becomes the wind-up of Falling Crescent. Keep the file; G34 can use it or move it to `trash/` with `tools/cleanup.sh`.

### Why these choices

- **Why the jump is the big move.** `Skill08` is the most readable clip (he rises, swings and lands in a crouch on one spot), and `Skill04` with its loop is the only clip made to be held, which is exactly what a charge turn needs. The other candidates don't work yet: `Skill05_Pre` and `Skill05_Attack` sink him under the floor (needs a hide effect we don't have), and `Skill06A/B/C` are 8 seconds long and off screen half the time.
- **Why the big move hits one hero plus a splash.** The sim always marks one random front-row hero. A splash makes the whole squad feel it even when the mark lands on the healthiest hero.
- **Why the big move is already in phase 1.** At weight 1 the player usually sees it once before half HP and learns to break it at an easier limit (15%). Phase 2 makes it more frequent and harder to break (20%). Breaking it is the main skill test of the fight.
- **Why Cloak Sweep only in phase 2 and on the lowest-HP hero.** It is the "he goes for the kill" move, and it is what turns a bad fight into a loss: without it the boss spreads damage and rarely wipes the squad, so the win rate would sit near 100%.
- **Why Ember Call burns.** Damage to all four heroes is what actually threatens a loss (it is the only way to hurt 3,640 total HP fast), and the burn keeps pressure up on the turns he is broken.

## 4. Starting stats and phases

| Field | Now (placeholder) | New | Why |
|---|---|---|---|
| `display_name` | Flame Reaver | **Flame Reaver** (kept; see decision 1) | |
| `max_hp` | 900 | **4000** | about 6 rounds of the squad's damage (worked example below) |
| `attack` | 110 | **160** | enough for a loss to be possible (worked example below) |
| `defense` | 80 | **60** | heroes keep about 77% of their damage |
| `speed` | 80 | **95** | a little slower than the heroes (100) in phase 1 |
| `flat_damage_cut` | 25 | **10** | 25 punishes three-hit moves (Welt's light, Mydei's heavy) too hard for a boss everyone must hit for 6 rounds |
| `shield_layers` | 3 | **24** | with 3 the squad breaks him every turn and he never acts (see below) |
| `poise` | 0 | **30** | same as Time Eater; light hits make him flinch less |
| `size_class` | huge | huge | |

Phase 2, **"Veil Ablaze"**, at `hp_threshold = 50`: `attack_mult = 1.2` (attack 192), `speed_mult = 1.15` (speed about 109, faster than the heroes), `defense_mult = 1.0`, no heal, no shield, no summons, move list as in section 3.

### Worked example: why 24 layers and 4,000 HP

The four heroes land about 9 hits per round (most moves are 1 to 3 hits, plus about one ultimate per round). One round here means every hero acts once.

- With 3 layers (today) he breaks every round, loses every turn and never attacks.
- With 24: round 1 takes him to 15 layers and he attacks, round 2 to 6 and he attacks, round 3 breaks him and he loses that turn. So he acts about 2 turns in 3, and the squad's damage averages about 0.78 times full (most hits at 0.7, a few at 1.4).
- One hero turn does about 213 damage on average after his defense and flat cut (mix of basic 1.0, light and heavy 1.56, attack about 150, ultimates 2.34 about every 3.5 turns). Times 4 heroes times 0.78 is about 665 per round, so 4,000 HP lasts about 6 rounds, the middle of the 4 to 8 target.

### Worked example: why attack 160

A loss means all four heroes down: 3,640 HP in total, with about 4 to 5 boss actions in 6 rounds. Heroes keep 78% of damage after their defense of 55.

- Ember Call: 1.0 times 160 is about 130 per hero after defense, plus 48 of burn, so about 720 across the squad.
- Reaping Swing: about 290 on one hero. Cloak Sweep in phase 2: about 315 on the weakest.
- Falling Crescent in phase 2: about 630 on the marked hero (a crit makes it about 940, a kill), plus about 80 on each of the others.

Expected about 450 per action in phase 1 and about 600 in phase 2, so about 2,300 over the fight, plus what the two silver fighters did in wave 1. That leaves the squad hurt, usually with a hero or two down, and a wipe when the big move lands unbroken on a hurt hero after a burn. That should be a win rate in the 60% to 85% band, but this is arithmetic, not a measurement.

**Tuning order if the measurement is off:** first `attack` (win rate), then `max_hp` (length), then the two `break_threshold` values (how often the big move lands), last `shield_layers` (how often he loses a turn).

## 5. Data sheet for the data session

All under `content/`; no code. Check with `tools/verify.sh` (the content validator covers phases and telegraphs).

1. `enemies/flame_reaver.tres`: stats from section 4. Phase 1 move list: basic weight 3 rule 0; special weight 2 rule 0; heavy weight 1 rule 0, `telegraphed = true`, `break_threshold = 0.15`, `delay_turns = 1`. One phase (`BossPhase`): `display_name = "Veil Ablaze"`, `hp_threshold = 50.0`, `attack_mult = 1.2`, `speed_mult = 1.15`, moves: basic 2 rule 0; light 2 rule 1 (`LOWEST_HP_HERO`); special 2.5 rule 0; heavy 2.5 rule 0, telegraphed, `break_threshold = 0.2`, `delay_turns = 1`. Remove the ultimate row. Pattern: `enemies/time_eater.tres`.
2. `moves/flame_reaver_basic.tres`: damage 2.2, 2 hits, `pick = 1`.
3. `moves/flame_reaver_light.tres`: damage 2.0, 2 hits, `pick = 1`.
4. `moves/flame_reaver_special.tres`: damage 1.0, 2 hits, target all heroes (`target = 1`), `pick = 0`; second effect: the Scorch status.
5. `moves/flame_reaver_heavy.tres`: damage 4.0, 1 hit, target picked; second damage effect 0.5, 1 hit, `target = 1` (all heroes); `pick = 1`; `impact = 60`.
6. New `statuses/flame_reaver_scorch.tres`: `DamageOverTimeEffect`, `multiplier = 0.15`, `duration = 2`, `max_stacks = 2`, `good = false`, `needs_damage = true`, `timing = 1`, `target = 1`, labels "Scorch" / "BURN" / "Burn".
7. Update the `description` lines (drop "PLACEHOLDER", keep the clip name).
8. Not in this slice: putting him in `encounters/golden.tres` wave 2 (the swap is slice G32), the wind-up clip and phase-change clip on screen (slice G34).

One thing to watch: `Ani_Skill04` as the wind-up needs G34, because today the telegraph turn plays no clip of its own.

## 6. How to check the balance target

**What exists:** `tools/balance_sim.sh` plays whole runs (`--mode=run`) or endless (`--mode=endless`) with a bot. The default `--bot=smart` fires every ready ultimate, then uses the strongest affordable move. Neither mode plays one fixed encounter, so today it cannot measure this fight. In run mode the boss is still Hollow Tyrant until G32, and the squad is a run squad, not Welt, Saber, Archer and Mydei.

**What to add (tool code only, about 30 lines, no game rule):** a `--mode=encounter --encounter=golden` branch in `tools/balance_sim.gd`. `EndlessRun` already takes a fixed encounter (`game/run/endless_run.gd`, the `fixed` argument; `_start_encounter_wave` already gives the 70% starting energy and keeps statuses across waves), so the branch is: build an `EndlessRun` with `registry.encounter(&"golden")` as the fixed encounter, loop `start_wave()`, `_play(sim)`, `record_wave_result()` until it is over, and count. Print per run: won or lost, boss-wave rounds (hero turns in wave 2 divided by 4), heroes down, telegraphs started and broken, and the boss's HP left on a loss.

**Then run:** `tools/balance_sim.sh --mode=encounter --encounter=golden --runs=200 --seed=1`, once with `--bot=smart` (the target: 60% to 85% wins, median 4 to 8 boss rounds) and once with `--bot=simple` (should lose most fights; if it wins, the boss is too soft). Repeat with `--seed=2` to see it is not luck.

**What the sim can't measure:**
- How it feels and reads: whether the big move is clear in under a second, whether the phase change looks different. The owner judges that by playing.
- A thinking player: the bot never saves an ultimate to break a charge, never swaps a marked hero out (which makes the charged attack miss), never taunts on purpose. A real player will win more often than the bot; the 60% to 85% band leaves room for that.
- Time on screen: clips here are 3.7 to 5.4 s and the phase change 4.4 s, so a 6-round boss wave is a few minutes. The sim counts turns, not seconds.
- Whether the owner sees the big move at all in a short fight: count it in the tool's output (telegraphs started per run should average 2 or more).

## 7. Decisions the owner might want to change

1. **The boss name.** Kept "Flame Reaver" (P14's placeholder). The plan says it was "matched from memory" to the source game; if that makes it the source game's name, pick another (my suggestion: "Ashveil Reaper"). Phase 2's name "Veil Ablaze" is mine.
2. **Four moves, not five.** The fifth clip candidates need things we don't have (a hide effect for `Skill05`, an 8-second off-screen cinematic for `Skill06`). `Skill04` became the big move's wind-up instead of its own move.
3. **The big move appears in phase 1 too** (rarely, easier to break). Without it, a fast fight might never show it.
4. **Two phases at 50%** (Time Eater uses three at 66% and 33%). No summons, heal or shield in phase 2.
5. **24 shield layers.** Unusually high, but needed so he acts at all against four heroes.
6. **Balance target counted for the boss wave only** (rounds of wave 2), not both waves.
7. **A small tool change** (section 6) is needed before the "done when" of G31 can be checked.

## 9. Measured (2026-12-18)

`tools/balance_sim.sh --mode=encounter --encounter=golden --runs=200`, squad Welt, Saber, Archer, Mydei. One change from section 4: the boss's `attack` went from 160 to **230** (phase 2: 276). At 160 the smart bot won every fight.

| `attack` | Bot | Seed | Wins | Median boss rounds | Telegraphs / broken per run |
|---|---|---|---|---|---|
| 160 | smart | 1 and 2 | 100% | 6.50 | 0.91 / 0.25 |
| 160 | simple | 1 and 2 | 0% | 8.50 | 1.76 / 0.08 |
| **230** | smart | 1 | **76%** | **6.50** | 1.09 / 0.24 |
| **230** | smart | 2 | **75%** | **6.50** | 1.10 / 0.24 |
| **230** | smart | 1001 | **77%** | **6.25** | 1.04 / 0.22 |
| 230 | simple | 1, 2 and 1001 | 0% | 5.75 | 1.18 to 1.28 / 0.02 to 0.03 |

- Both targets are met: the smart bot wins 60% to 85%, and the boss wave is 4 to 8 rounds.
- The big jump attack shows up less than section 6 hoped: about 1.1 times per fight, not 2 or more. To see it more, raise the `weight` of Falling Crescent and lower `attack` to compensate.
- Seeds 1 and 2 are nearly the same test (the tool uses seed, seed + 1, and so on), so seed 1001 is the independent check.

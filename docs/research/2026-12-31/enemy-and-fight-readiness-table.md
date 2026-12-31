# How ready every enemy and fight is

> **Read this first.** A run can use 13 enemies (10 ordinary, 3 bosses). All 13 have a real 3D model, their own movements and a small picture.
> No missing files or move names were found. The weak spots are balance: Flame Reaver is far bigger than the other two bosses,
> the big enemies hardly ever show up, and Cocolia and the Overlord gain no new move halfway through.

This comes from reading the project's files on 31 December 2026 (main folder only). Nothing was run or filmed.

## Words used here

- **Enemy file**: one file in `content/enemies/` that holds an enemy's numbers and move list.
- **Model**: the 3D figure you see in a fight.
- **Clip**: one recorded body movement, such as standing still, attacking, being hit or falling.
- **Own / borrowed**: the clip or sound was made for this enemy, or it is another enemy's.
- **Placeholder**: a made-up stand-in, built from simple shapes, waiting to be removed or replaced.
- **Encounter**: a hand-written fight file in `content/encounters/` (who stands in it).
- **Pool**: the list the run draws random enemies from (`content/run/run.tres`).
- **Stop** and **depth**: a stop is one point on the run's map. Depth is how many layers into the map it is (first layer = 1).
- **Phase**: a stage of a boss fight with its own moves, entered when health drops under a line.
- **Charged attack**: the boss marks a hero, waits one turn, then hits. Enough damage in between cancels it.
- **Shield layers**: a second bar. While any are left, the enemy takes only 70% damage. Hits of the right element remove them.
- **HSR**: Honkai: Star Rail, the game the real enemy models come from.

## Table 1: the enemies

"Clips" means idle (standing), attack, hit and defeat (falling). "Text ok" asks whether each move's description matches its numbers.
Ordinary moves and two bosses' moves have a **developer note** as their description ("PLACEHOLDER enemy move... Plays the clip Ani_SkillXX"),
so it does not describe anything. "Note" below means that. The Source column says HSR for the real ones.

| Enemy (id) | Source | Model | Clips | Moves, text ok | Sounds | Picture | Used by | Broken / odd |
|---|---|---|---|---|---|---|---|---|
| Voidranger: Reaver (`aml_minion02`) | HSR | yes | own | 3, note | own | yes | run pool, golden, five_enemies, icon_check | nothing |
| Voidranger: Distorter (`aml_minion03`) | HSR | yes | own | 3, note | own | yes | run pool, golden, five_enemies, icon_check | nothing |
| Silvermane Soldier (`silvermane_soldier`) | HSR | yes | own | 3, note | borrows Reaver's | yes | run pool, bog_ambush, five_enemies | "Rallying Charge" rallies nobody |
| Silvermane Cannoneer (`silvermane_gunner`) | HSR | yes, the Lieutenant's body | own | 3, note | borrows | yes | run pool | wrong body for the name |
| Borisin Hunter (`lycan`) | HSR | yes | own | 2, note | borrows | yes | run pool | only 2 moves |
| Dreamland Figure (`dream_figure`) | HSR | yes | own | 3, note | borrows | yes | run pool | nothing |
| Claymore Guard (`claymore`) | HSR | yes | own | 3, note | borrows | yes | run pool, bog_ambush, five_enemies | nothing |
| Automaton Grizzly (`automaton_grizzly`) | HSR | yes | own | 3, note | borrows | yes | run pool | nothing |
| Voidranger: Trampler (`aml_elite01`) | HSR | yes | own | 3, note | borrows | yes | run pool | nothing |
| Borisin Chieftain (`lycan_king`) | HSR | yes | own | 3, note | borrows | yes | run pool | "Blood Howl" is only a plain hit |
| **Boss** Cocolia (`cocolia`) | HSR | yes | own, no entrance | 3, note | borrows | yes | run boss | "Eternal Winter" hits one hero |
| **Boss** Voidranger: Overlord (`aml_boss`) | HSR | yes | own, no entrance; plain hits play the "shield broken" clip | 3, note | borrows | yes | run boss | see hit clip |
| **Boss** Flame Reaver (`flame_reaver`) | HSR | yes | own | 3, then 5; one wrong | own, with voice | yes | run boss, golden, icon_check, loss_check | Ashen Sweep text is wrong |
| Training dummy (`training_dummy`) | a practice target, borrows the Distorter's look | borrowed | borrowed | 1, no clip for it | borrowed | borrowed look | rehearsal (practice room) | meant to do almost nothing |
| Time Eater (`time_eater`) | a Sonic Generations model, unfinished | yes, frozen | none | 3, names say "(placeholder)" | none | none | **nothing** | unused |
| Bog Spitter (`bog_spitter`) | placeholder | shapes | none | 1 | none | none | nothing in a run | remove |
| Hollow Sentinel (`hollow_sentinel`) | placeholder | shapes | none | 2 | none | none | nothing in a run | remove |
| Marsh Brute (`marsh_brute`) | placeholder | shapes | none | 2 | none | none | nothing in a run | remove |
| Mire Gnawer (`mire_gnawer`) | placeholder | shapes | none | 1 | none | none | only summoned by Hollow Tyrant | remove |
| Hollow Tyrant (`hollow_tyrant`) | placeholder | shapes (Marsh Brute's) | none | 3, 3 phases | none | none | only a test and a checking script | remove |

The seven rows from the training dummy down are never met in a run. Another helper's work (the list row "R11", removing placeholders)
was still unjoined when this was read.

Besides idle, attack, hit and defeat, only Reaver, Distorter and Flame Reaver have separate left, right and back hit clips and fight effects.

## Table 2: the fights

The run has **no list of fights**. Each fight stop is filled at random from the pool (the same enemy can appear twice).
Normal fights take 2 enemies, hard fights 3 (with 1.9 times health and 1.5 times attack), the boss comes alone.
Health and attack grow a little with depth. The totals below are the weakest to the strongest possible draw.

Which enemies the pool offers:

- **Depth 1-2 (4 kinds):** Reaver, Distorter (900 health, 110 attack), Cannoneer, Borisin Hunter (350, 80).
- **Depth 3-4 (6 kinds):** plus Silvermane Soldier (900, 110) and Dreamland Figure (350, 80).
- **Depth 5 and deeper (10 kinds):** plus Claymore, Grizzly, Trampler, Chieftain (1400, 140).

Run lengths: Short has its boss at depth 5-6, Normal at 8-10, Long at 11-15. Normal opens after winning Short, Long after Normal.

| Fight stop | Where | Enemies | Total health | Total attack | Reachable | By simple sums |
|---|---|---|---|---|---|---|
| Fight | depth 1-2 | 2 | 700 - 1,860 | 160 - 225 | yes | easy |
| Fight | depth 3-4 | 2 | 750 - 2,000 | 170 - 235 | yes | easy |
| Fight | depth 5+ | 2 | 800 - 3,200 (Short) | 175 - 310 (Short) | yes | fine |
| Hard fight | depth 1-2 | 3 | 2,000 - 5,300 | 360 - 505 | yes | fine to tough, big swing by draw |
| Hard fight | depth 3-4 | 3 | 2,100 - 5,700 | 380 - 535 | yes | fine |
| Hard fight | depth 5+ | 3 | 2,300 - 9,200 (Short) | 395 - 695 (Short) | yes | can be tough |
| Boss: Cocolia | last stop, 1 in 3 | 1 | 24,000 S / 27,000 N / 29,000 - 34,000 L | 290 / 320 / 330 - 370 | yes | long fight, survivable |
| Boss: Overlord | last stop, 1 in 3 | 1 | same as Cocolia | same | yes | long fight, survivable |
| Boss: Flame Reaver | last stop, 1 in 3 | 1 | 39,000 S / 45,000 N / 48,000 - 55,000 L | 465 / 510 / 530 - 590 | yes | much harder than the other two |

(S, N, L = Short, Normal, Long.)

Hand-written fight files. **The run never picks any of them.**

| Encounter file | Enemies | Total health / attack (before any growth) | Can a player reach it? |
|---|---|---|---|
| `golden` | Reaver + Distorter, then Flame Reaver | 8,300 / 380 | yes, from the menu ("Golden" battle) |
| `rehearsal` | Training dummy | huge / 1 | yes, the practice room |
| `bog_ambush` | Silvermane Soldier + Claymore | 2,300 / 250 | **no** |
| `five_enemies` | 5 pool enemies | 5,000 / 580 | no (screen-layout test) |
| `icon_check` | Reaver, Distorter, Flame Reaver | 8,300 / 380 | no (developer check) |
| `loss_check` | 3 Flame Reavers | 19,500 / 480 | no (developer check) |

The endless mode (not the run) draws from the same pool and boss list.

**What I assumed for "easy / tough".** A team of 3 to 5 heroes, rank 1, no weapons, about 900 health, 150 attack, 55 defense each,
health refilled after every fight. A hero deals about 200 damage per turn to a light enemy and about 110 to 120 to a shielded one.
I ignored ultimates (the big charged move), weapons, lucky extra-damage hits and element bonuses, so real fights go faster.
The project's own automatic player, which never uses ultimates, won 10 Short runs in 20 earlier today and 4 in 20 once hero levels
were added (`docs/research/2026-12-31/review-boss-balance-before-join.md`). So runs can be won; the boss verdicts are about how they compare.

## The bosses

| Boss | Phases | Charged attack | What stops the charged attack |
|---|---|---|---|
| Flame Reaver | 2. Second ("Veil Ablaze") at half health: attack x1.2, speed x1.15, two new moves (Dirge of Embers burns everyone, Sunken Star) | yes, "Falling Pyre" | damage after the mark reaching 15% of its full health (20% in phase 2), about 5,800 then 7,800 in Short. The hero whose own turn breaks it acts again |
| Cocolia | 2. At half health: attack x1.2, speed x1.15, **same three moves** | none | - |
| Voidranger: Overlord | 2. "Unbound", same as Cocolia, **same three moves** | none | - |

Burn and other damage over time does not count toward cancelling the charge today; another helper is changing that (list row "BR1").
Flame Reaver also has 24 shield layers (weak to cosmic, arcane, wind, ice). The other two have none
(Cocolia is weak to fire, lightning, wind; the Overlord to light, arcane, ice).

Unused: Hollow Tyrant and Time Eater each have 3 phases and a charged attack, and no stop can pick them.

## Problems, worst first

1. **Flame Reaver is far bigger than the other two bosses.** One run in three gets it: about 1.6 times the health and attack, plus the shield
   layers and the charged attack. In Short its main single-hero hit does about 790 to a 900-health hero, and its charged hit about 1,440,
   which kills outright. In phase 2 even the main hit kills (about 950). `content/run/run.tres:398-400`,
   `content/enemies/flame_reaver.tres:25-31`, `:67-73`, `:83`.
2. **The number of enemies never grows.** The rule adds one enemy every 15 layers, and even the Long map stops at 15, so it never happens:
   always 2, 3 or 1. `content/run/run.tres:394`, `game/run/run_state.gd:694`.
3. **The four big enemies hardly appear in a Short run.** They start at depth 5, so only the last layer before the boss can have them,
   and only on a map that is 5 layers long. `content/run/run.tres:322-344`.
4. **Early fights repeat.** At depth 1 and 2 there are only 4 kinds of enemy, two of them weak (350 health). Expect to see the same pairs again.
   `content/run/run.tres:286-320`.
5. **Two of the three bosses fight like big ordinary enemies.** No new move, no charged attack, the small Voidranger's sounds and no entrance.
   `content/enemies/cocolia.tres:31-34`, `content/enemies/aml_boss.tres:31-34`.
6. **Ten of the thirteen enemies use the same borrowed sounds**, so most fights sound alike.
7. **Move descriptions are developer notes** on every ordinary enemy and on two bosses (for example `content/moves/cocolia_basic.tres:16`).
   I did not check whether the game ever shows an enemy's move description to the player.
8. **Ashen Sweep says the wrong thing.** It reads "A wide sweep at the weakest hero", but it hits one hero, and in phase 1 a random one.
   `content/moves/flame_reaver_light.tres:16`, `content/enemies/flame_reaver.tres:23`.
9. **The Overlord's ordinary hit plays its "shield broken" clip.** `content/skins/aml_boss_default.tres:16-20`.
10. **Unused leftovers:** Time Eater, `bog_ambush` (a fight nobody can reach), and spare skin entries for moves enemies do not have (harmless).

The levels and rewards in `content/run/run.tres` were being retuned in another helper's folder (rows "R19", reachable levels, and boss balance),
so check problem 1 again after that joins.

## Ready rows for the work list

"Model" is which Claude model should do it (Haiku is the cheapest, Opus the strongest).

| Item | Status | Model | Notes |
|---|---|---|---|
| EN1 Bring the three bosses closer together | FOR OWNER (weaken Flame Reaver, or strengthen the other two) | Opus | Pick: give Flame Reaver its own lower run multiplier. Decide after playing tonight and after the boss-balance work joins |
| EN2 Let fights get more enemies on longer maps | FOR OWNER (how many) | Haiku | `enemy_step_layers` in `run.tres`. Pick: 6. Do it inside R18 ("enemies grow with the run") |
| EN3 Write real descriptions for the enemy moves | READY | Haiku | 35 files in `content/moves/`; plain words from each move's numbers |
| EN4 Fix the Ashen Sweep description | READY | Haiku | One line, `content/moves/flame_reaver_light.tres:16` |
| EN5 Give Cocolia and the Overlord new second-phase moves or a charged attack | FOR OWNER | Opus | Changes how boss fights play |
| EN6 Give the ten borrowing enemies their own sounds | READY | Sonnet | Real game sounds only, listed in `docs/assets/` |
| EN7 Give the Overlord an ordinary hit clip, if its clip library has one | READY | Sonnet | Otherwise leave it |
| EN8 Remove Time Eater and `bog_ambush`, or give them a use | FOR OWNER | Haiku | `tools/pipeline/enemy_wire.py:51` also writes to `bog_ambush` |

Tough enemies appearing from depth 3 is already a row ("E2"), so it is not repeated here.

## What the files cannot tell

- How any of these enemies look, move or sound. Only playing shows that.
- How long or hard a fight really feels; the sums above are rough.
- What the unjoined work by other helpers changes.

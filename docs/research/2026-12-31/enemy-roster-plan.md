# Enemy roster plan (31 December 2026)

> **Read this first.** The game has 13 fighting enemies (10 ordinary, 3 bosses) plus a practice target. All are Star Rail models.
> A Short run shows about 8 or 9 enemy bodies but only 4 or 5 different ones. Several more Star Rail enemies are already exported on
> your disk and were never brought in. Nothing was played or run in Godot for this page.

**Words used here**

- A **model** is the 3D shape of a character. Its **skeleton** is the set of hidden bones that move it.
- A **clip** is one animation (waiting, attack, hurt, death).
- The **importer** is our script that brings an exported enemy into the game (`tools/pipeline/enemy_import.py`).
- **Depth** is how many steps along the run map you are, starting at 1.
- **Shield layers**: hits on an enemy's weakness strip them; at zero the enemy is "broken".
- A **status effect** is something that stays on a unit for some turns (burn, stun, slow). **Damage over time** is one that hurts each turn.

## 1. What exists

This is main plus the clean-up branch `work/helper-11`, which removes the last shape-built enemies (Bog Spitter, Hollow Sentinel,
Marsh Brute, Mire Gnawer, Hollow Tyrant). All models below are real Star Rail models.

Clip short names: **base** = appear, waiting, hurt front and back, death, and broken (fall, loop, get up). **S1, S2...** = attack clips.
"From depth" is the earliest map step where the enemy can show up.

| Enemy in our game (name in Star Rail, where different) | Clips | Moves | Where the run uses it |
|---|---|---|---|
| Voidranger: Reaver | base, hurt sides, death fly, S1-S3 | Horned Strike, Twin Slash, Shattering Blow, Sweeping Rend (all enemies), Judgement Fall | pool, from depth 1 |
| Voidranger: Distorter | base, hurt sides, death fly, S1-S5 | Silver Strike, Twin Slash, Shattering Blow, Sweeping Rend (all), Judgement Fall | pool, from 1 |
| Silvermane Cannoneer (**wears the Silvermane Lieutenant's body**) | base, death fly, S1-S3 | Shot, Heavy Shell, Volley | pool, from 1 |
| Borisin Hunter (Sableclaw Wolftrooper) | base, death fly, S1-S2 | Rake, Pounce | pool, from 1 |
| Silvermane Soldier | base, death fly, S1-S3 | Halberd Cut, Guard Breaker, Rallying Charge | pool, from 3 |
| Dreamland Figure ("Tomorrow in Harmonious Chords") | base, S1-S3 | Flick, Burst, Trick | pool, from 3 |
| Claymore Guard (Furiae Praetor) | base, S1-S3 | Cleave, Great Cleave, Whirl | pool, from 5 |
| Automaton Grizzly | base, S1-S3 | Claw Swing, Crushing Blow, Missile Burst | pool, from 5 |
| Voidranger: Trampler | base, S1-S3 | Lance, Trample, Void Charge | pool, from 5 |
| Borisin Chieftain (Borisin Warhead: Hoolay, a boss in Star Rail) | base, S1-S3 | Maul, Rending Leap, Blood Howl | pool, from 5 |
| Flame Reaver | base, hurt sides, phase change, many attacks | Cinder Reap, Ashen Sweep, Dirge of Embers (burns all), Falling Pyre, Sunken Star | boss |
| Cocolia, Mother of Deception | waiting, hurt, death, broken, S1, S2, S4; no appear | Ice Lance, Frost Judgement, Eternal Winter | boss |
| Voidranger: Overlord (Doomsday Beast) | waiting, death, broken, one hurt, S1, S4, S7; no appear | Cleave, Ruin, Cataclysm | boss |
| Training dummy (wears the Distorter's body) | none of its own | Gnaw | practice screen and `rehearsal` only |

The test fights in `content/encounters/` use only the two Voidrangers, Claymore, Silvermane Soldier, Flame Reaver and the dummy.
`content/enemies/time_eater.tres` also exists: a real game model (not Star Rail) with no animations, used by no run fight.

Two things that make enemies feel alike:

- **Only Flame Reaver puts a status effect on you.** Every other enemy move is plain damage.
- **There is no separate "elite" kind of fight.** An easy fight is 2 enemies from the pool, a hard fight is 3 with 1.9 times the health and
  1.5 times the attack. The boss comes alone. The tough enemies are just pool entries that unlock at depth 5.

## 2. What the run needs

I replayed the map and pick rules in a small script (100,000 to 200,000 pretend runs, random path). This is arithmetic, not play.

| Today | Short | Normal | Long |
|---|---|---|---|
| Stops before the boss | 4 to 5 | 7 to 9 | 10 to 14 |
| Fights before the boss | 3.5 | 5.9 | 8.7 |
| Easy / hard fights | 2.0 / 1.5 | 3.4 / 2.5 | 5.0 / 3.7 |
| Enemy bodies met | 8.6 | 14.3 | 21.1 |
| Different enemies among them | 4.6 | 7.0 | 8.5 |
| Times the most common face appears | 3.2 | 4.1 | 5.0 |
| Runs with two of the same enemy in one fight | 77% | 85% | 91% |
| Runs where an enemy comes back in the very next fight | 89% | 97% | 99% |
| Runs that never meet a tough enemy | **86%** | 9% | 1% |

Where faces repeat too often:

- **Depth 1 and 2** draw from only 4 enemies, and every run starts there.
- **Short runs** almost never reach depth 5, so Claymore, Grizzly, Trampler and Chieftain are mostly unseen.
- **Bosses:** 3, one per run. A fourth and fifth matter less than more small ones.
- The run audit (`run-gap-audit.md`, section 3) suggests up to 5 or 6 enemies per fight late on. That would make repeats worse.

With 5 more small enemies (2 from depth 1, 3 from depth 3): different enemies rise to 5.9 (Short) and 8.8 (Normal), and the most common
face drops to 2.5 and 3.2. If the tough ones also unlock at depth 3 (a one-number change each in `content/run/run.tres`), a Short run
meets a tough one in 68 runs out of 100 instead of 14.

## 3. Which enemies to add next

**How sure the names are.** Every name and folder below was checked against the public Star Rail data tables (TurnBasedGameData),
and each folder has a model and attack, waiting and death clips in the map scan of your game files. "Attacks" are from the same tables.
**Not checked:** how they look, and for the ones not exported yet, whether they have two legs and two arms.

**How hard.** The importer only accepts a skeleton with two arms and two legs, like the heroes. It stops on anything else.
I looked for the bone names inside the exported model files to tell which is which.

- **Easy**: exported, right skeleton.
- **Medium**: needs an export, or a fix to the export.
- **Hard**: the importer must first learn other body shapes. That is one job (an Opus job, the strongest model) that unlocks all of them.
  An earlier test showed our clip converter already works on a spider skeleton, so it should be possible.

| Rank | Enemy (folder) | Kind | Why it fits | Attacks in Star Rail | Import |
|---|---|---|---|---|---|
| 1 | "Present Inebriated in Revelry" (`W3_Figure_01`) | tough | Debuffer; brother of the Dreamland Figure | damage over time on one or all, then sets it all off at once | Easy, exported (`dream_figure_b`) |
| 2 | Automaton Spider (`W1_Mecha01_00`) | small | A new shape: low machine | rams; arms a self-destruct that hits neighbours; explodes when killed | Hard, exported |
| 3 | Baryon (`AML_Minion01_00`) | small | Voidranger family, usable from depth 1 | one simple single hit | Hard, exported |
| 4 | Aurumaton Spectral Envoy (`W2_Valkyrie02_00`) | tough | Armoured guard, new world's look | single and all hits; marks a target, then a huge blow on the marked one | Medium, not exported |
| 5 | Stellaron Hunter: Sam (`W3_Sam_00`) | boss | Famous, big fire boss | fire on one and all; a powered-up second state; Supernova that burns all | Medium: model and clips exported, **pictures missing** |
| 6 | Wraith Warden (`W2_Valkyrie01_00`) | small | Small partner of the Envoy | one hit that can leave the same mark | Medium, not exported |
| 7 | Juvenile Sting (`SW_Minion01_00`) | small | Insect | wind hit with damage over time; copies itself; hurts friends on death | Hard, exported |
| 8 | Flamespawn (`XP_Minion01_00`) | small | A floating fire bird | not checked | Hard, exported |
| 9 | Automaton Hound (`W1_Mecha02_00`) | small | First healer enemy | a strike; heals all its friends | Hard, exported |
| 10 | Cloud Knight Lieutenant: Yanqing (`W2_Yanqing_00`) | boss | Fast swordsman | ice cuts, freeze, flying swords, a charged all-hit | Medium, not exported |
| 11 | Guardian Shadow (`XP_Elite02_00`) | tough | Puzzle enemy | lightning; "bans": use the banned move and it strikes back | Medium attacks; the bans need new rules |
| 12 | "Past Confined and Caged" (`W3_Figure_02`) | tough | Third of the Dreamland set | lashes; locks on, then one huge hit shared by the team | Medium, not exported |
| 13 | Abundance Sprite: Golden Hound (`W2_Beast01_00`) | small | Four-legged beast | horn gore; speeds up neighbours when killed | Hard, not exported |
| 14 | Depth Crawler Protoplasm (`W5_Snakeman_00`) | tough | Snake body, poison | wind on all, a toxin, then paralysis on the poisoned | Hard, exported (no legs) |
| 15 | Starcrusher Swarm King: Skaracabaz (`SW_Boss_01`) | boss | Giant insect, calls Stings | beams, calls Stings, a charged all-hit | Hard, exported, biggest job |

**Exporting.** The `hsr-export` skill (in `~/.claude/skills/`, not in the project) covers heroes only and says nothing about enemies.
Enemy files sit under `characters/monster/<folder>/`, not `characters/avatar/`. The tool is `tools/pipeline/hsr_enemy_export.py`; the
notes are at the end of the `hsr-character-import` skill. It reads an old game map unless `HSR_MAP_NAME` names the newest one
(`inbox/hsr_enemies_run/_map_out/hsr_map_1231.map`).

**Problems found in the exports** (in `inbox/hsr_enemies_run/`):

- `silvermane_gunner` holds the Lieutenant (`W1_Soldier03_00`), and `silvermane_lieutenant` holds the Gunner's clips
  (`W1_Soldier02_00`) with no model. So the Cannoneer in game has the Lieutenant's body. The Gunner had no model of its own that I
  could find in the map scan.
- `automaton_beetle` is really the Automaton **Spider**, and `automaton_spider` is the Automaton **Hound**.
- `asat_pramad` and `death_shade` ("Something Unto Death") have clips but no model. `sam` has no pictures.

## 4. First-guess kits for the top 6

**Every number is a placeholder**, copied from the matching group we already have: small (350 or 900 health), tough (1400), boss
(around 4000 to 6500). "Speed" is the turn-order number: 70 slow, 80 to 95 normal, 110 fast. Moves are used in proportion to their weight.
Weaknesses use our element names and are also guesses.

| | Present Inebriated | Automaton Spider | Baryon | Spectral Envoy | Sam | Wraith Warden |
|---|---|---|---|---|---|---|
| Kind, unlock depth | tough, 3 | small, 1 | small, 1 | tough, 4 | boss | small, 3 |
| Health / attack / defense | 1400 / 120 / 60 | 350 / 80 / 20 | 350 / 80 / 20 | 1400 / 140 / 60 | 5000 / 130 / 50 | 900 / 110 / 80 |
| Speed | 80 (normal) | 110 (fast) | 110 (fast) | 70 (slow) | 95 (normal) | 90 (normal) |
| Shield layers | 2 | 1 | 1 | 2 | 24 (as Flame Reaver) | 2 |
| Class / attack type | caster / magical | assassin / physical | assassin / magical | lancer / physical | berserker / magical | lancer / physical |
| Weak to | fire, light, earth | lightning, wind | ice, wind | earth, lightning, light | lightning, cosmic, light | earth, ice, wind |

| Enemy | Move (weight) | What it does | Status effect |
|---|---|---|---|
| Present Inebriated | Precious Blood (3) | one hero, 0.8 times attack | damage over time, 0.2 per turn, 2 turns |
| | Feast (2) | all heroes, 0.5 | the same damage over time |
| | Wash Away (1) | all heroes, 0.8 | none at first; "set off the damage over time at once" needs a new rule |
| Automaton Spider | Ram (3) | one hero, 1.0 | none |
| | Self-Destruct Module (1) | one hero and neighbours, 2.5 | none; "dies when used" needs a new rule |
| Baryon | Obliterate (1) | one hero, 1.2 | none |
| Spectral Envoy | Adjudicate (3) | one hero, 1.2 | none |
| | Subdue (2) | one hero, 1.0 | defense down, 2 turns |
| | Heaven's Fall (1) | one hero, 2.2 | none |
| Sam, first half | Fiery Advance (3) | one hero, 1.0 | burn, 2 turns |
| | Heavenly Fire (2) | one hero and neighbours, 1.0 | none |
| | Scorched Earth (1.5) | all heroes, 0.8 | none |
| Sam, below half health | Secondary Combustion (phase) | attack 1.2 times, speed 1.15 times | none |
| | Supernova Overload (1) | all heroes, 1.4 | burn, 2 turns |
| Wraith Warden | Sawing Evil (1) | one hero, 1.1 | slow, 1 turn |

The game already has pieces for these: Flame Reaver's burn (`content/statuses/flame_reaver_scorch.tres`), Kafka's shock, and the
placeholder slow and defense-down effects. **Not checked:** whether every one of them works when an enemy casts it on a hero.

## Queue rows to add

| Item | State | Model | Needs |
|---|---|---|---|
| E1 Bring in "Present Inebriated in Revelry" | READY | Sonnet | small; already exported. A row in `enemy_table.json`, data, a pool row in `run.tres`, a test fight |
| E2 Tough enemies can appear from depth 3 | READY, ask the owner (balance) | Haiku | small; `first_wave` in `content/run/run.tres`. Best together with the enemy-growth row R18 |
| E3 The importer accepts any body shape, then brings in Spider, Baryon, Juvenile Sting, Hound, Flamespawn | READY | Opus | medium to large; `enemy_import.py`. All five are exported. Done when each shows waiting, attack, hurt and death in a fight |
| E4 Enemies use status effects (burn, slow, defense down, damage over time) on moves that already exist | READY | Sonnet | small; data in `content/moves/`. Check each effect from the enemy side with a test |
| E5 Export and bring in Spectral Envoy and Wraith Warden | READY | Sonnet | medium; newest game map |
| E6 Sam as a fourth boss | after E4 | Sonnet | medium; re-export the pictures first; kit above |
| E7 Fix the Cannoneer's body or rename it to Silvermane Lieutenant | READY, ask the owner which | Haiku | small for the rename |
| E8 Yanqing as a fifth boss, Guardian Shadow, "Past Confined and Caged" | later | Sonnet | medium each |
| E9 Swarm King boss with its Stings | after E3 | Opus | large |

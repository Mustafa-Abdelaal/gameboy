---
id: "08"
title: Design the demo's 6 characters and 3 or 4 enemies
type: grilling
status: closed
assignee: Mustafa (session 2026-12-11, ticket 08)
blocked_by: ["01", "03", "04"]
---

## Question

Decide what each demo character and enemy does, using original names (never Star Rail names). For each of the 6 characters: speed, role flavor (fast light hitter, slow heavy hitter, healer, and so on), what their Basic, Light and Heavy and ultimate do. For each enemy: stats and how its simple AI picks moves. Aim for the 6 to feel different from each other, because that is what makes the team select screen worth having.

Also decide whether the owner makes "stock moves" (ready-made moves with some random multipliers) for filler characters, and how they are labelled in `content/`. Numbers go in `content/` only.

Read `CONTEXT.md`, the closed tickets it waits for, and the research file on free models first.

## Passed on from the Basic, Light and Heavy ticket

The squad starts a battle with 7 skill points (max 10). Each demo character needs a Basic, a Light, a Heavy and an ultimate. A move may be a heal, a shield or a mix of damage and healing. A character may have a deliberately weak Light or Heavy.

## Passed on from the damage with many hits ticket

- A damage effect can have **hit weights** (for example 1, 1, 1, 3 for a big last hit). An empty list means equal hits.
- The minimum damage per hit is **0**: a very high defense or flat damage cut can make an enemy immune to small hits. Keep this in mind when giving enemies defense.
- If an enemy dies mid-move, the remaining hits go to a random living enemy, so Light is strong against a crowd and Heavy is safer against a single target.

## Resolution

Decided with the owner on 2026-12-11. Planning only: no code or `content/` file was changed. All numbers below are **first guesses**: this ticket fixes what makes each character and enemy different, and the exact values get tuned while playing, in `content/`.

### The six characters

Kael Ashbrand and Liora Fen stay (they already exist). Four new original characters join them. "x1.6 total" means the whole move deals 1.6 times the character's attack, split over its hits (see the damage ticket). Names of moves are placeholders.

| Character | Flavor | Speed | HP | Attack | Defense | Crit |
|---|---|---|---|---|---|---|
| Tamsin Vale | Fast skirmisher (lean, light armor, two short knives) | 130 | 800 | 110 | 45 | global |
| Dax Ravel | Crit gambler (coat, lucky coin, curved sword) | 110 | 700 | 160 | 40 | 35% chance, x2.2 |
| Kael Ashbrand | Balanced fire striker | 105 | 950 | 150 | 60 | global |
| Liora Fen | Healer | 100 | 1050 | 100 | 70 | global |
| Mora Thistle | Leech fighter (hood, hooked blade, dark green cloth) | 98 | 1000 | 130 | 65 | global |
| Brann Oakhollow | Slow bruiser (broad, heavy armor, big hammer) | 80 | 1500 | 120 | 120 | global |

| Character | Basic | Light | Heavy | Ultimate |
|---|---|---|---|---|
| Kael | 1 hit, x1.0 | 4 hits, x1.6 total | 2 hits, x1.6 total | All enemies, 3 hits each, x1.8 total per enemy |
| Liora | 1 hit, x1.0 | 3 hits, x0.8 total on an enemy, plus a heal of 8% max HP to every ally (once per move) | Heals one ally 30% max HP, no damage | Heals the whole squad |
| Tamsin | 1 hit, x0.9 | 7 hits, x1.4 total | Deliberately weak: 2 hits, x0.8 total | 10 hits on one enemy, x2.5 total (extra hits jump to other enemies if it dies) |
| Brann | 1 hit, x1.0 | Deliberately weak: 3 hits, x0.9 total | 2 hits, x2.4 total, hit weights 1:3, costs 2 skill points | All enemies, 2 hits each, x2.0 total per enemy |
| Dax | 1 hit, x1.0 | 5 hits, x1.5 total | 1 hit, x1.8 (all or nothing on a crit) | 3 hits on one enemy, x3.0 total, hit weights 1:1:3 |
| Mora | 1 hit, x1.0, heals herself 30% of damage dealt per hit | 4 hits, x1.4 total, heals herself 20% of damage dealt per hit | 2 hits, x1.4 total, heals herself 25% per hit | 3 hits on one enemy, x2.2 total, heals every ally 40% of damage dealt per hit |

- **Skill points and energy, same for every move unless said:** Basic earns 1 point and gives 20 energy. Light and Heavy cost 1 point and give 30 energy. Brann's Heavy costs 2. The ultimate is free and costs the full energy bar.
- **Each character has their own energy bar size:** Tamsin 100, Dax 100, Kael 120, Liora 100, Mora 110, Brann 140. A bigger bar is a slower ultimate, which suits Brann.
- **Why they feel different:** Tamsin acts about 1.6 times per Brann turn and wins against crowds with her 7-hit Light. Brann is the answer to enemies with a flat damage cut. Dax lives and dies by crits. Mora keeps herself alive by fighting. Liora keeps the squad alive.
- **To watch in play:** Mora's ultimate heals every ally by a share of the damage dealt, per hit, so three big hits heal everyone a lot. If it is too strong, lower the 40% in `content/`.

### The effects the demo uses

Only **damage, heal, heal from damage dealt, and energy**. No shield, no buffs and no debuffs (those are phase 2). A shield effect can be added later as one more effect type.

### Crit per character (new field)

`CharacterData` gets two optional fields: crit chance and crit damage. If empty, the global numbers in `content/balance/balance.tres` are used. Only Dax sets them in the demo.

### The four enemies

Enemies keep 1 hit per move for now. "Weight" is how often the move is chosen.

| Enemy | First wave | Speed | HP | Attack | Defense | Flat cut | Moves (weight, target) |
|---|---|---|---|---|---|---|---|
| Mire Gnawer | 1 | 95 | 500 | 90 | 30 | 0 | Gnaw x1.0 (1, random hero) |
| Hollow Sentinel | 1 | 80 | 900 | 110 | 80 | 25 | Crushing Slam x1.2 (3, random hero); Stomp x0.6 on all heroes (1) |
| Bog Spitter | 3 | 110 | 350 | 80 | 20 | 0 | Acid Spray x0.5 on all heroes (1) |
| Marsh Brute | 5 | 70 | 1400 | 140 | 60 | 0 | Crush x1.8 (2, lowest-HP hero); Wild Swing x0.8 on all heroes (1) |

- Each enemy fills a different spot: a swarm (Gnawer), a tough wall that punishes Light (Sentinel), fast chip damage that must be killed quickly (Spitter), and a slow hunter that goes for the weakest hero (Brute).
- **Example of the flat damage cut:** Kael's Light is 4 hits of 60 before defense. Against the Sentinel each hit loses 29% to defense and then 25 flat, so about 18 per hit, 72 for the move. His Heavy is 2 hits of 120, which leaves about 61 per hit, 122 for the move. Heavy is almost twice as good, which is the point of the Sentinel.
- **`first wave`** fills the pool table from the endless mode ticket. Weights in that table are balance work for the build.

### Enemy AI

- Each move has a weight, and the move is chosen by weighted random through the battle's seeded random generator, so the same seed replays the same fight.
- Each move names its target rule: a random hero, or the hero with the lowest HP.
- All of it is data in `content/`. No fixed attack patterns.

### Stock moves

Not in the demo. The six are all hand-made. Stock moves come with the roster pipeline in phase 5, under their own folder, and move files keep the pattern `<character>_<slot>` for now.

### What goes in `content/`

- One character file per hero (the six above), one enemy file per enemy, one move file per move (the four per character plus enemy moves). The new enemy stat **flat damage cut** is a field on the enemy file.
- Any value in the tables above is data, not code.
- `tools/validate_content.gd` gets checks for the new fields (crit range, flat damage cut at or above 0, enemy move weights above 0, every character has Basic, Light, Heavy and an ultimate).

### Passed on to other tickets and to the build

- **Demo screens and flow (07):** the team select screen shows these six. The role flavors above are what the player reads there (a short line per character).
- **Build:** `CharacterData` gets `light`, `heavy` and optional crit fields; `EnemyData` gets a flat damage cut and per-move weights and target rules; the old `skill_point_start`, `skill_point_max` and `minimum_damage` change as decided in tickets 03 and 04; the two existing heroes get new Light and Heavy moves.
- **Models:** the look lines are only a guide for choosing a Quaternius body and outfit. The Bestiary pack covers the four enemy models.
- **Fog:** enemy defenses that punish many hits (layered shields) stay in the fog; the Sentinel's flat cut is the first, simple one.
- No ADR: everything here is data and cheap to change.

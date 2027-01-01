# Nahida (`nahida`): kit plan, support (marks enemies and powers up the squad)

The child-like goddess (Archon) of wisdom from Genshin Impact, who fights with plant magic.

## Words used here

- **Basic attack:** the free move that earns a skill point. **Light / heavy:** the two paid moves; light is many quick hits, heavy the big blow.
- **Ultimate:** the showpiece move, usable when the energy bar is full.
- **Skill points (SP):** a pool the squad shares. **Energy:** each hero's own bar.
- **Multiplier (x):** damage as a share of attack. **Status:** a timed effect, such as attack up.
- **Damage over time:** a status that hurts its holder at the start of each of their own turns.
- **Support buff:** a small permanent squad boost from the support zone, where the hero never takes turns.

## Real Genshin kit

Genshin calls its in-between move the **elemental skill** and its ultimate the **elemental burst**. A **passive** is an always-on extra.

- **Normal attack, Akara:** up to 4 plant-magic hits.
- **Skill, All Schemes to Know:** marks up to 8 enemies with a Seed of Skandha, which links them. When a marked enemy is hit by an elemental reaction, Tri-Karma Purification hits all the linked ones.
- **Burst, Illusory Heart:** raises a field, the Shrine of Maya, whose bonuses depend on the team's elements.
- **Passives:** Compassion Illuminated (field gives Elemental Mastery, a stat for reactions); Awakening Elucidated (Mastery makes Tri-Karma stronger).

## Looks in Genshin

From memory, not checked against film. Watch her character demo, "Boundless Bliss", before animating.

- **Akara:** small, light hand gestures; bright green leaf-shaped bursts strike the enemy. White hair with green tints, white and green dress.
- **All Schemes to Know:** she frames the enemies with her fingers like taking a photo; green vines lash out and a glowing green seed mark sits over each, joined by thin threads.
- **Tri-Karma Purification:** sharp green bursts go off on every marked enemy at once.
- **Illusory Heart:** a wide, soft green dome with a great tree pattern opens over the ground.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Akara | Four leaf hits on one enemy | +1 / +22 | 1.0x, 4 hits |
| Light | All Schemes to Know | Vines hit one enemy, then a Seed on every enemy (`nahida_seed`, 0.25x per turn, 3 turns, no limit on copies) | -1 / +29 | 0.8x, 4 hits |
| Heavy | Tri-Karma Purification | One green burst on every enemy | -1 / +29 | 1.1x each, 1 hit |
| Ultimate | Illusory Heart | The dome opens: all allies attack +0.3 for 3 turns (`nahida_shrine`), a Seed on every enemy | costs 108, +5 back | none |

**Support only:** support buff "Shrine of Maya", squad attack +0.10, permanent. No follow-up today.

## First numbers

Health 900, attack 130, defense 55, speed 103, max energy 120. Element earth (our closest to her plants), class caster, combat type magical, weapon class catalyst. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import. No Nahida model or clip is exported yet (`docs/roster.md`).

## What our rules can't do yet

| Missing | Simplest stand-in | Full version needs |
|---|---|---|
| Elemental reactions (two elements mixing for an extra effect) | Seeds are damage over time. | A follow-up: any hit on a seeded enemy makes her hit all seeded ones at once. It cannot trigger itself (queue row H56). |
| A field that stays | Attack up on allies for 3 turns. | A timed area with its own effects and picture. |
| Bonuses that depend on the team's elements | One fixed bonus. | A rule that reads the squad's elements. |
| "Takes more damage" status (queue rows C1a, C1b) | Attack up on allies instead. | Seeds could also make enemies take 15% more. |
| Elemental Mastery | Left out. | A new stat; not worth it for one hero. |

## Open points

- Element: earth is my pick; arcane would be the other choice.
- A support with no heal or shield: fine for her, but the squad still needs one of those elsewhere.
- Her looks above need checking against footage.

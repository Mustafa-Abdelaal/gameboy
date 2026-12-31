# Skirk (`skirk`): kit plan, damage (fast sword, powers herself up)

A cold, quiet swordswoman from the Abyss (the dark realm) in Genshin Impact, who fights with ice.

## Words used here

- **Basic attack:** the free move that earns a skill point. **Light / heavy:** the two paid moves; light is many quick hits, heavy the big blow.
- **Ultimate:** the showpiece move, usable when the energy bar is full.
- **Skill points (SP):** a pool the squad shares. **Energy:** each hero's own bar.
- **Multiplier (x):** damage as a share of attack. **Status:** a timed effect, such as attack up. A **stack** is one more copy of it.

## Real Genshin kit

Genshin calls its in-between move the **elemental skill** and its ultimate the **elemental burst**. A **passive** is an always-on extra.

- **Normal attack, Havoc: Sunder:** up to 5 sword hits.
- **Skill, Havoc: Warp:** tap to enter Seven-Phase Flash (a powered ice state) and gain Serpent's Subtlety (her own bar); hold to rush at high speed.
- **Burst, Havoc: Ruin:** spends Subtlety; five slashes and a last one. In Seven-Phase Flash it becomes Havoc: Extinction, which powers up her next sword hits.
- **Passives:** Reason Beyond Reason (ice reactions leave Void Rifts that she absorbs for more Subtlety); Return to Oblivion (up to 3 stacks from water and ice teammates, hitting far harder); Mutual Weapons Mentorship (all water and ice team: skill levels up).

## Looks in Genshin

From memory except her hair and dark limbs (one fan wiki). Check a video of her moves before animating.

- **Havoc: Sunder:** clean, precise sword cuts with pale blue trails. Long white hair, purple underneath; dark purple arms and legs.
- **Havoc: Warp / Seven-Phase Flash:** she blurs forward; her blade turns to dark, starry crystal with an icy blue edge.
- **Havoc: Extinction:** one huge sweeping cut that leaves a tear of deep violet in the air.
- **Havoc: Ruin:** she splits the space in front of her open; a storm of blue-violet slashes, then one final cut that shatters it.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Havoc: Sunder | Five cuts on one enemy | +1 / +22 | 1.0x, 5 hits |
| Light | Havoc: Warp | Rushes in, cuts, and enters the Flash (`skirk_flash`: attack +0.15 per stack, 2 turns, no limit) | -1 / +29 | 1.4x, 5 hits |
| Heavy | Havoc: Extinction | One great cut on one enemy, defense down 0.15 for 2 turns (`skirk_rift`) | -1 / +29 | 1.8x, 1 hit |
| Ultimate | Havoc: Ruin | Six slashes over every enemy, the last one heaviest | costs 100, +5 back | 2.1x each, 6 hits (1, 1, 1, 1, 1, 3) |

No support buff. No follow-up (a free hit that fires by itself after an action).

## First numbers

Health 880, attack 165, defense 50, speed 104, max energy 110. Element ice, class saber, combat type physical, weapon class sword. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import. No Skirk model or clip is exported yet (`docs/roster.md`).

## What our rules can't do yet

| Missing | Simplest stand-in | Full version needs |
|---|---|---|
| A powered state that ends after some turns | A stacking attack boost from the light. | A timed second move set (our changed state never ends). |
| Serpent's Subtlety, her own bar | Normal energy. | A hero's own counter that the ultimate spends. |
| Elemental reactions (they make Void Rifts) | The heavy lowers defense. | A reaction rule and rifts to collect. |
| Bonuses that depend on teammates' elements | Left out. | A rule that reads the squad's elements. |
| "Deals more damage" status (queue rows C1a, C1b) | Attack up. | Damage-dealt status once built. |

## Open points

- In Genshin, Extinction is a burst variant. Using it as our heavy is my pick, because her skill has no big hit of its own.
- Class saber is my pick.
- Her looks above need checking against footage, more than usual.

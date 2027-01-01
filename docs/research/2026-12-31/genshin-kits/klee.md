# Klee (`klee`): kit plan, area damage (hurts every enemy)

A small, cheerful girl from Genshin Impact who fights with home-made bombs.

## Words used here

- **Basic attack:** the free move that earns a skill point. **Light / heavy:** the two paid moves; light is many quick hits, heavy the big blow.
- **Ultimate:** the showpiece move, usable when the energy bar is full.
- **Skill points (SP):** a pool the squad shares. **Energy:** each hero's own bar.
- **Multiplier (x):** damage as a share of attack. **Status:** a timed effect, such as burning.
- **Damage over time:** a status that hurts its holder at the start of each of their own turns.

## Real Genshin kit

Genshin calls its in-between move the **elemental skill** and its ultimate the **elemental burst**. A **passive** is an always-on extra.

- **Normal attack, Kaboom!:** up to 3 explosive hits. Its charged (held) version is one bigger blast.
- **Skill, Jumpy Dumpty:** a bomb that bounces 3 times, then splits into small mines.
- **Burst, Sparks 'n' Splash:** for a while, sparks keep raining on nearby enemies.
- **Passives:** Pounding Surprise (50% chance of an Explosive Spark, which makes the next charged attack free and 50% stronger); Sparkling Burst (a charged critical hit gives the team energy); All Of My Treasures! (map only, left out).

## Looks in Genshin

From memory, not checked against film. Watch her character demo, "Da-Da Da!", before animating.

- **Kaboom!:** she hops and lobs small red bombs; round orange-red pops with smoke. Red coat, red cap with a white clover, big backpack.
- **Jumpy Dumpty:** an overarm throw of a round red toy bomb. It bounces, flashes orange at each bounce, then leaves little mines on the floor.
- **Charged blast (Explosive Spark):** a short wind-up, then a large fire burst blooms right on the target.
- **Sparks 'n' Splash:** a happy leap and throw; a red-orange glow hangs over the fight and fires streaks of sparks down again and again.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Kaboom! | Three little bombs on one enemy | +1 / +22 | 1.0x, 3 hits (1, 1, 2) |
| Light | Jumpy Dumpty | 3 bounces and a mine pop on one enemy, then mines burn it (`klee_mines`, 0.25x per turn, 2 turns, no limit on copies) | -1 / +29 | 1.3x, 4 hits |
| Heavy | Explosive Spark | One big blast on every enemy | -1 / +29 | 1.3x each, 1 hit |
| Ultimate | Sparks 'n' Splash | Sparks rain on every enemy, then they burn (`klee_splash`, 0.3x per turn, 2 turns) | costs 108, +5 back | 1.9x each, 8 hits |

No support buff. No follow-up (a free hit that fires by itself after an action).

## First numbers

Health 850, attack 155, defense 45, speed 100, max energy 120. Element fire, class caster, combat type magical, weapon class catalyst. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import. No Klee model or clip is exported yet (`docs/roster.md`).

## What our rules can't do yet

| Missing | Simplest stand-in | Full version needs |
|---|---|---|
| Random chance effects (Explosive Spark) | The heavy is always the Spark blast. | A chance roll that gives a free, stronger heavy. |
| Mines that stay on the ground | Damage over time on the enemy. | A field object that waits for someone to step on it. |
| Burst that keeps firing over several turns | All hits at once, then a burn. | A timed effect on the caster that fires each turn. |
| Elemental reactions (two elements mixing for an extra effect) | None. | A reaction rule. |
| Energy on a critical hit | Left out. | A "when this hits critically" trigger. |

## Open points

- Are 8 hits on every enemy readable on screen? Cut to 6 if the numbers pile up.
- Her looks above need checking against footage.
- Class caster is my pick.

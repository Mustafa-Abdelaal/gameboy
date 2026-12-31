# Neuvillette (`neuvillette`): kit plan, damage (water that hits everyone, hard to kill)

The Chief Justice of Fontaine in Genshin Impact, a calm water dragon in human form who carries a cane.

## Words used here

- **Basic attack:** the free move that earns a skill point. **Light / heavy:** the two paid moves; light is many quick hits, heavy the big blow.
- **Ultimate:** the showpiece move, usable when the energy bar is full.
- **Skill points (SP):** a pool the squad shares. **Energy:** each hero's own bar.
- **Multiplier (x):** damage as a share of attack. **Status:** a timed effect, such as attack up. A **stack** is one more copy of it.

## Real Genshin kit

Genshin calls its in-between move the **elemental skill** and its ultimate the **elemental burst**. A **passive** is an always-on extra.

- **Normal attack, As Water Seeks Equilibrium:** up to 3 water hits. Held long enough it becomes Equitable Judgment, a 3-second water beam that costs him health while above half.
- **Skill, O Tears, I Shall Repay:** a waterfall crashes down and leaves 3 Sourcewater Droplets (drops he soaks up to heal and charge faster).
- **Burst, O Tides, I Have Returned:** waves, then 2 waterfalls, leaving 6 droplets.
- **Passives:** Heir to the Ancient Sea's Authority (up to 3 stacks from reactions, beam deals up to 160%); Discipline of the Supreme Arbitration (more damage while health is high).

## Looks in Genshin

From memory, not checked against film. Watch his character demo, "Font of All Waters", before animating.

- **Normal attack:** an elegant flick of the cane; round blue water bursts. Very long white hair with blue streaks, dark blue formal coat with gold trim.
- **Equitable Judgment:** a water seal gathers in front of him, then a thick, straight blue-white beam; he barely moves.
- **O Tears, I Shall Repay:** a small gesture, and a column of water slams down; glowing blue droplets float where it hit.
- **O Tides, I Have Returned:** he raises his arm, a great wave rolls out, then two falls of water crash down.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | As Water Seeks Equilibrium | Three water hits on one enemy | +1 / +22 | 1.0x, 3 hits |
| Light | Equitable Judgment | Water beam on one enemy, then he gains a stack (`neuvillette_glories`: attack +0.1 per stack, 3 turns, no limit) | -1 / +29 | 1.6x, 8 hits |
| Heavy | O Tears, I Shall Repay | Waterfall on every enemy; droplets heal him 0.12 of max health | -1 / +29 | 1.2x each, 1 hit |
| Ultimate | O Tides, I Have Returned | Wave, then two waterfalls on every enemy; heals him 0.24 of max health | costs 108, +5 back | 2.0x each, 3 hits (1, 1, 1) |

No support buff. No follow-up (a free hit that fires by itself after an action).

## First numbers

Health 1100, attack 145, defense 55, speed 97, max energy 120. Element water, class ruler, combat type magical, weapon class catalyst. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import. No Neuvillette model or clip is exported yet (`docs/roster.md`).

## What our rules can't do yet

| Missing | Simplest stand-in | Full version needs |
|---|---|---|
| Damage that grows with max health | Attack, with a large health bar. | A damage effect that can read max health. |
| A move that costs health | No health cost. | A "lose health" effect, never below 1. |
| Droplets lying on the field | A direct self-heal. | Field objects, or his own droplet counter. |
| Elemental reactions (his stacks come from them) | His own beam gives the stack. | A reaction rule. |
| "Deals more damage" status (queue rows C1a, C1b) | Attack up. | Damage-dealt status once built. |
| A beam through a line of enemies | Hits one enemy. | A way to pick neighbours of a target. |

## Open points

- Should the beam (his famous move) hit every enemy instead? It would make the heavy less special.
- Without the health cost he is safer than in Genshin; the numbers may need lowering.
- Class ruler (the judge) is my pick. His looks above need checking against footage.

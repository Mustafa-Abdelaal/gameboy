---
id: "11"
title: Decide which buffs and debuffs the game has
type: grilling
status: closed
assignee: Mustafa (session 2026-12-11, ticket 11)
blocked_by: ["04"]
---

## Question

List the status effects the game supports at first (attack up, defense down, damage over time, shield, taunt, stun, and so on), how long they last (turns of the affected character, or time on the speed timeline), whether they stack, and how a hit count interacts with them. Each new effect is a new `EffectData` subclass in code, so keep the first list small. Read `docs/architecture.md` first.

## Passed on from the damage with many hits ticket

- Each effect fires either **per hit** or **once per move**. Statuses default to once per move, with a per-hit option for moves where "Light stacks it faster" is the point. Decide which statuses use which.
- The minimum damage per hit is **0**, so a hit can deal nothing. Say what a status that needs a damage hit does on a 0 hit.

## Passed on from the swapping ticket

- Say what a **swap** does to a character's timed effects: HP, energy and shields stay with the character; do buffs and debuffs stay, or wear off when they change rows?

## Resolution

Decided with the owner on 2026-12-11. Planning only: no code or `content/` file was changed. Statuses arrive with phase 2 (the demo has none). All numbers are tuned later, in `content/`.

### What a status is
A **status** is a timed effect on one character in a battle. A good one is a buff, a bad one a debuff. Every status is marked good or bad in its data, so a cleanse can be added later without changing the system. Heroes and enemies use the same system, both can apply and receive statuses.

### The first list (five types, four classes in code)
| Status | What it does |
|---|---|
| Attack up / down | Changes attack by a percentage. One class with "which stat" and "how much" in the data |
| Defense up / down | Same class, other stat |
| Damage over time | Hurts the character at the start of each of their own turns |
| Shield | A pool of absorb points that soaks up damage before HP |
| Taunt | Forces single-target moves of the other side onto this character |

Left out on purpose, to be added one class at a time later: stun, speed up/down, crit up/down, heal over time, cleanse and dispel.

### How long a status lasts
- Measured in **the affected character's own turns**, counted down at the end of each of their turns. The turn where it was applied does not count, so a self-buff of 2 really gives 2 further turns.
- A fast character burns through a status quickly, a slow one keeps it longer. This is on purpose.

### Stacking
- Each status in `content/` has a **max stacks** number. 1 means "refresh only": applying it again resets the timer. Higher numbers add a stack per application, and applying again resets the timer.
- Percentages from *different* statuses on the same stat add up, based on the **base** stat. Two +20% attack buffs make +40% of base. Order never matters.

### When statuses fire
| Status | Once per move | Per hit |
|---|---|---|
| Attack / defense up or down | default | allowed (Light stacks it faster) |
| Damage over time | default | allowed (each hit adds a stack) |
| Shield | only | not allowed |
| Taunt | only | not allowed |

- The content check **warns** about a shield or taunt set to per hit (guideline, not rule, as in ADR 0002).
- **A 0-damage hit applies nothing.** Per-hit statuses always need the hit to deal more than 0. A once-per-move status has a **needs damage** flag in its data, off by default (pure buffs and "lower defense without a hit" moves work). With the flag on, it lands only if at least one hit of the move on that target dealt more than 0. This keeps the Hollow Sentinel's flat damage cut meaningful: Light cannot get a status past it with 0 hits.

### Damage over time
- **Ticks at the start of the affected character's own turn.**
- **The amount is fixed when applied**: a snapshot of the caster's attack times the status's multiplier (Tamsin, attack 110, bleed 0.2 gives 22 per tick, even if she is debuffed afterwards).
- **Ignores percentage defense and the flat damage cut**, and never crits. A flat-cut enemy like the Sentinel cannot zero it. A shield still absorbs it.
- **Can kill.** If it kills a hero at the start of their turn, that turn is skipped.
- **Stacks:** each stack adds one tick's worth (3 stacks of 22 deal 66 per tick).
- It shows as a damage number, but it does **not** count as "damage dealt" for effects like Mora's heal-from-damage. Those only count the hits of a move.

### Shield
- **Size** works like a heal's: a multiple of the caster's attack, or a share of the target's max HP (both numbers in `content/`).
- **It sits after percentage defense and the flat damage cut, before HP.** What gets through to HP is the damage dealt (as `CONTEXT.md` already says).
- **Applying a second shield** keeps the larger pool and resets the timer. Pools never add.
- It absorbs **all** damage to HP, damage over time included.
- It lasts until the pool is gone or it expires, whichever comes first. A shield belongs to the character (it stays on a swap, as the swapping ticket decided).

### Taunt
- A taunting **hero** forces enemy moves that pick "a random hero" or "the lowest-HP hero" to pick them (random among several taunters). A taunting **enemy** limits the player's single-target moves to that enemy; target rings show only on it.
- Moves that hit everyone ignore taunt. **Redirected hits** (the rest of a move after its target dies) also ignore taunt, because they are the random fallback from the damage ticket.

### What happens to a status when things change
- **Swap:** the status stays on the character with its remaining turns. If back-row characters take no turns (ticket 10 decides), it is paused until they act again.
- **Defeat:** every status is removed, so a revive brings the character back with none.
- **End of a wave (endless mode):** every status on everyone is cleared. Each wave starts fresh; the wave reward cards are the only thing that carries over.

### Passed on to other tickets and to the build
- **Assist ticket (10):** if back-row characters do get turns, statuses on them tick normally; if not, they pause. Say which when you decide it.
- **Support zone ticket (12):** "permanent buffs" there are not timed statuses by default (they have no duration). Decide whether they use the same percentage-of-base stacking as statuses, so they add up with them.
- **Battle screen (when phase 2 is built):** needs status icons on each unit with a stack count and remaining turns, and a damage number for each damage-over-time tick. The spot and look are for the battle screen work, not this ticket.
- **Build:** a status is a new `EffectData` family. The five types above are four classes (stat change, damage over time, shield, taunt). `Combatant` needs a list of active statuses with stack count and turns left. The damage formula needs the shield step after the flat cut. Targeting needs a taunt check. The content check gets rules for max stacks at or above 1, durations above 0, and the shield/taunt per-hit warning.
- **Fog:** stun, speed changes, crit changes, heal over time, cleanse and dispel are in "Not yet specified" on the map.
- No ADR: everything here is data or cheap to change.

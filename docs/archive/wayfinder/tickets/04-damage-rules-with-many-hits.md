---
id: "04"
title: Decide how damage works when a move has many hits
type: grilling
status: closed
assignee: Mustafa (session 2026-12-11, ticket 04)
blocked_by: ["03"]
---

## Question

A move now has a hit count, and each hit rolls its own critical hit. Decide:
- Does defense apply per hit, or once to the total? Is there a minimum damage per hit?
- Do per-hit effects (poison, energy on hit, shield breaking) trigger on every hit?
- How does the screen show 10 hits at once (10 separate numbers, a running total, both)?
- Is damage split evenly across hits or can a move have a big last hit?
- Does an enemy that dies halfway through a multi-hit move waste the remaining hits, or do they go to another target?

Read `CONTEXT.md`, `docs/architecture.md` (damage section) and the closed ticket on Basic, Light and Heavy rules first.

## Already decided in the Basic, Light and Heavy ticket

- Every move has a hit count (Basic too). Total damage is split over the hits and each hit rolls its own crit.
- "Damage dealt" is the number on screen per hit, after defense, shields, damage cuts and crits, overkill included. Heals based on damage dealt happen once per hit.
- The owner's idea to settle here: an enemy's **flat damage cut** is subtracted from every hit, so a 10-hit combo pays it 10 times and a 2-hit Heavy pays it twice. Decide where it sits in the formula and whether it can push a hit to the minimum.

## Resolution

Decided with the owner on 2026-12-11. Planning only: no code or `content/` file was changed.

### The math for one hit
- Every hit goes through the steps on its own: its share of the move's multiplier, then the crit roll, then the percentage defense, then the enemy's flat damage cut, then rounding. The result is the **damage dealt** for that hit (see `CONTEXT.md`).
- Each hit is **rounded on its own**, and the move's total is the sum of the numbers shown. The number on screen is always the real number.
- **The minimum damage per hit is 0** (the owner's choice). Stacking enough defense or damage cuts can reduce a hit to nothing, for the player and for enemies. `content/balance/balance.tres` has `minimum_damage = 1` today and changes to 0 during the build. The content check already allows 0.
- A 0 hit gives a 0 for any heal that depends on damage dealt. That follows from the rule, not a special case.

### Splitting the damage
- Each damage effect can list **hit weights** in `content/`. An empty list means equal hits. Weights 1, 1, 1, 3 on a 4-hit move put half the total on the last hit. The hit count is the length of the list.

### Effects that fire per hit or once
- Each effect in a move says in its data whether it fires **per hit** or **once per move** (after the last hit).
- Damage and damage-based heals fire per hit. Energy and plain heals fire once per move.
- Statuses default to once per move, with a per-hit option. What each status does belongs to the buffs and debuffs ticket.

### An enemy dies halfway through a move
- The remaining hits go to a **random living enemy on the field**, picked through the seeded random generator so a battle replays the same way.
- If no living enemy is left, the rest of the hits are lost and the wave ends. Enemies queued behind the field never take hits.
- The event list needs a "this hit changed target" step so the screen can show it.

### What the screen shows (owner's choice)
- **Each hit's number appears on the enemy it hit**, one number per hit, with crits larger and in the crit color, spaced by a short delay stored in `content/presentation/battle_presentation.tres`.
- **A move total sits in a fixed spot on the screen: top right, under the menu.** It shows the damage dealt this move and counts up as the hits land. Same idea as the total in Honkai: Star Rail, but with our own look.
- My reading of "this move": the total adds up every hit of the move on every target, including hits that moved to another enemy. If the owner meant per target, say so.
- Healing numbers are grouped per ally per move (asked for by the Basic, Light and Heavy ticket). The exact spot of the total and how long it stays belong to the battle screen layout ticket.

### Passed on to other tickets
- Battle screen layout: the numbers above sit on the enemies, the move total is top right under the menu, and the owner does not want to repeat this.
- Buffs and debuffs list: statuses are once per move by default with a per-hit option. A hit can be 0, so a status that needs damage to land must say what happens on a 0 hit.
- Demo characters and enemies: hit weights exist, the minimum per hit is 0 (so a very high defense or flat cut can make an enemy immune to small hits), and redirected hits favor Light against crowds.
- Build time: `minimum_damage` in `content/balance/balance.tres` becomes 0, damage moves from once per effect to once per hit, and the test `test_minimum_damage_applies` in `tests/unit/combat/test_damage.gd` is rewritten for a 0 minimum.

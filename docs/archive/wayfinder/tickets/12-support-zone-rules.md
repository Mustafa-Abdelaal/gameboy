---
id: "12"
title: Decide how the support zone works
type: grilling
status: closed
assignee: Mustafa (session 2026-12-11, ticket 12)
blocked_by: ["10"]
---

## Question

Support characters stand in neither row. Decide: is a character's support skill either a permanent buff or a charging skill (pick one per character)? How does a charging skill charge (turns, damage dealt, energy) and when does it trigger? Can a support use an ultimate from there? Do supports take turns in the speed order? What can a support buff (max HP, attack) and do the buffs stack with each other? Read `CONTEXT.md` and the assist ticket first.

## Passed on from the buffs and debuffs ticket

- Statuses are timed effects counted in the affected character's own turns. A support's "permanent buff" has no duration, so it is not a timed status by default. Say whether it adds up with statuses the same way (percentages from different sources add up on the base stat).
- Statuses on a character who is defeated are removed, and all statuses clear at the end of a wave.

## Resolution

Decided with the owner on 2026-12-11. Planning only: no code or `content/` file was changed. Supports arrive with phase 3 (the demo has none). All numbers are tuned later, in `content/`.

### What the support zone is
- **Every supporter has exactly one kind of support skill:** a permanent buff, or a charging skill. Not both.
- **Supporters take no turns.** They never appear in the turn order. This is the difference from the back row: the back row acts, the support zone shapes the fight.
- **No ultimate from the support zone.** Supporters take no turns and are never hit, so they have no energy of their own.
- **Fixed during a fight.** The support zone is chosen when the squad is set up. Nothing moves a character in or out mid-fight, and a defeated front-row character is replaced only from the back row.
- **Never hit, never defeated.** Enemies never target the support zone. Supporters do not keep the squad alive: the squad is defeated when every front-row and back-row character is down.
- **A character with no support skill cannot be placed in the support zone.** Squad setup greys them out with a short note. A character with a support skill can stand in any role.

### Permanent buffs
- **A support buff is not a status.** It has no timer, is never cleared at the end of a wave, and nothing can remove it (a later cleanse or dispel does not touch it).
- **It lasts as long as the supporter stands in the support zone**, which is the whole fight.
- **Who gets it:** the whole squad, front row and back row, so a character stepping in from the back is already buffed. Enemies are not buffed or weakened by supports for now.
- **Which stats:** attack, defense and max HP, each as a percentage of the character's **base** stat. One supporter may give several of these.
- **It adds up with statuses on the same base stat.** Worked example: base attack 100, a support buff of +10% and an attack-up status of +20% give 100 × (1 + 0.10 + 0.20) = 130. Support buffs from different supporters add up the same way.
- **Max HP:** applied before the first move of a fight, and current HP rises by the same amount.
- **No hard cap.** The content check **warns** when the total support buff on one stat is above a number in `content/`. A guideline, not a rule, as with Light and Heavy and the assist.

### Charging skills
- **Each charging support names one charge source** and an amount per event (both in `content/`). Only moves by front-row and back-row characters count, never an enemy's, and never another support skill's.
- **The first list of sources:** hits landed (favors Light, since it has many hits), moves used by kind (Light, Heavy or Basic; each use counts once, whatever its hit count), damage dealt, and enemies defeated. More sources (being hit, healing done, skill points spent) are added later when a character needs one.
- **It fires by itself** right after the move that filled the bar has finished playing, like an assist: no click, no prompt.
- **Leftover charge carries over with no limit.** The owner chose this to make the interactions fun and does not mind exploiting it. Example: a bar needs 10 and sits at 8; a move adds 7 and the skill fires, leaving the bar at 5. If a move adds enough for several full bars, the skill fires several times, one after another, and the rest stays in the bar. This replaces my earlier suggestion that it fires at most once per move.
- **No chains.** Hits and effects from a support skill never charge any support, including itself. This is what keeps unlimited carry safe: the number of fires per move is limited by the charge, never by a loop.
- **The bar starts at 0 each fight** and keeps its charge from wave to wave. It is not a status, so the end of a wave does not clear it.
- **What the skill can do:** any effect a move can have (damage, heal, shield, energy, later statuses; `docs/adr/0002-moves-are-lists-of-effects.md`), plus a **give skill points** effect, whose number is in `content/`. It costs no skill points and earns none unless it has that effect. An energy effect only makes sense aimed at other allies, since supporters have none.
- **Targets pick themselves like an assist:** the enemy the squad hit last, else a seeded random living enemy; the ally with the lowest HP percentage for a one-ally heal or shield. No valid target means that fire is skipped and the charge is still spent.
- The content check **warns** when a triggered skill is far stronger than a Heavy move.

Recorded in `docs/adr/0004-supporters-take-no-turns-and-charge-from-events.md`. `CONTEXT.md` now has the reworded "Support zone" and "Support skill", and new entries "Support buff" and "Charge".

### Passed on to other tickets and to the build
- **Battle screen (when phase 3 is built):** the support zone sits down the right edge. Each charging supporter needs a charge bar with a short flash when it fires. Permanent supporters need no bar. Several fires in a row from one move need to play one after another, quickly.
- **Build (phase 3):** a new move kind `SUPPORT`; a `SupportBuff` data type (stat, percentage); a charge source per charging support and a charge counter on the squad; the stat calculation adds support buffs to the base-stat sum alongside statuses; the sim fires charging skills after each move and loops while the charge covers a full bar; squad setup refuses a character with no support skill in the support zone; the content check warns about a total support buff above the limit and a support skill far above a Heavy move.
- **Assist ticket (10):** nothing left over. Assists are still the only back-row turn-takers, and supporters are not back-row.
- **Buffs ticket (11):** the passed-on question is answered: permanent buffs are not statuses, but they add up with them on the base stat.

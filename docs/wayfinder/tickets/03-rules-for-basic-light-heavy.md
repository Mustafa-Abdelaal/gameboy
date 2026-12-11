---
id: "03"
title: Decide the rules for Basic, Light and Heavy attacks
type: grilling
status: closed
assignee: Mustafa (session 2026-12-11)
blocked_by: []
---

## Question

Each front-row character has three moves to choose from on their turn: Basic, Light and Heavy. The ultimate is separate (clicked on the character's icon, any time).

Decide:
- Skill points: does Basic earn 1? What do Light and Heavy cost? Same cost or different?
- Hit count: how many hits do Light and Heavy typically have, and is the total damage really the same? What is the real reason to pick one over the other (crit consistency, enemy shields that count hits, per-hit effects)?
- Energy: how much does each move give?
- What does a non-damage move look like (a heal or a shield)? Can a character's Light be a heal?
- Does Basic also have a hit count?
- How do these map onto the existing `SkillData` kinds (basic, skill, ultimate), and what do we call a move in code and content (the glossary says "move")?

Read `CONTEXT.md`, `docs/architecture.md` and `content/skills/` first. Record real decisions in `docs/adr/` only if hard to reverse.

## Resolution

Decided with the owner on 2026-12-11. Planning only: no code or `content/` file was changed.

### Skill points and energy
- The squad **starts with 7 skill points and can hold at most 10** (was 3 and 5). This is a content edit to `content/balance/balance.tres` made during the build.
- **Basic earns skill points. Light and Heavy each cost skill points** and normally cost the same. The exact numbers sit in each move's data.
- **Energy comes from the move, not from each hit.** Each move has its own energy number in its data. Energy from getting hit stays as it is.

### Hit count
- **Every move has a hit count, Basic included.** Most Basics will be 1 hit, but that is tuning, not a rule.
- Hit count applies to the damage effects of a move. Total damage is split over the hits, and each hit rolls its own critical hit.

### Why pick Light or Heavy
- **Crit swing.** Many small hits give a steady total, a few big hits are swingy. This is the only reason the demo needs.
- **Per-hit effects.** Effects can trigger on every hit (Light stacks them faster).
- **Flat damage cut (owner's idea).** An enemy's flat damage reduction is subtracted from every hit. A 10-hit combo pays it 10 times, a 2-hit Heavy pays it twice, so Heavy beats it. Its place in the damage formula goes to the ticket on damage with many hits.
- **Enemy shields that count hits.** A shield with 3 layers loses one layer per hit, so Light is better against it. This is enemy design for later (see "Not yet specified" on the map).
- Each reason matters more as the game grows. They arrive with the features that need them.

### Light and Heavy are guidelines, not rules
Light and Heavy normally match in cost, energy and total damage, but a character may break any of it on purpose (a bulky character with a very weak Light, a Heavy that costs more). The same goes for the slot meaning ("Basic earns, Light and Heavy cost"). The content check only **warns** about these. It refuses only data that cannot run (a missing target, a move with no effects).

### Non-damage and mixed moves
- Any of the three slots can hold a heal, a shield, or a mix. Basic does not have to deal damage.
- **A move is a list of effects, and each effect has its own target**, relative to the move: the target the player picked, all enemies, all allies, or the caster. A move asks the player for **at most one** target, an enemy or an ally, never both.
- Examples the owner wants to be possible: very little damage plus a team heal; damage plus a heal based on that damage; a pure heal; a pure shield.
- **Heals based on damage dealt** use the final number shown on screen for each hit, after defense, shields, damage cuts and crits. Overkill counts in full. A shield or damage cut on the enemy means little healing; a defense debuff means more.
- Such a heal happens **once per hit**, so a later flat "heal bonus" applies per hit.
- A team heal gives **each ally the full amount** (the percentage in `content/` is what each ally receives, not a total to split).

### Names in code and content
- `SkillData` becomes **`MoveData`**. The kinds become `BASIC`, `LIGHT`, `HEAVY`, `ULTIMATE`; assist and support kinds arrive in phases 2 and 3.
- A character has the fields `basic`, `light`, `heavy` and `ultimate`. The pool keeps its name, **skill points**.
- The rename happens while building the demo (9 move files and 2 hero files exist today).

Recorded in `docs/adr/0002-moves-are-lists-of-effects.md`. The glossary (`CONTEXT.md`) now has the new "Damage dealt" and the reworded Basic, Light and Heavy.

### Passed on to other tickets
- Ticket on damage with many hits: heals use damage dealt per hit; the flat damage cut idea.
- Ticket on the battle screen layout: group the healing numbers per ally per move so six hits don't pile up six green numbers.
- Ticket on demo characters and enemies: the squad starts at 7 skill points, and each character needs Basic, Light, Heavy and an ultimate.

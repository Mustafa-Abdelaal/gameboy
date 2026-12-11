---
id: "09"
title: Decide how swapping front and back row works
type: grilling
status: closed
assignee: Mustafa (session 2026-12-11)
blocked_by: ["03"]
---

## Question

Characters can swap places between front row and back row, in the style of FGO. Decide: does a swap cost a turn, skill points, or nothing? Is there a limit per fight? Where does the incoming character land in the speed order? Can a character that has no back-row move (they do nothing there) still be swapped to the back? Read `CONTEXT.md` and the Basic, Light and Heavy ticket first.

## Resolution

Decided with the owner on 2026-12-11. Planning only: no code or `content/` file was changed. Swapping needs a back row, so it arrives with phase 2 (back row); the demo has no back row.

### What a swap is
- **A swap is one-for-one.** One front-row character and one back-row character trade places. Both stay in the squad, and a swap never leaves a front-row slot empty.
- **The acting character swaps themselves out.** On a hero's turn the player gets a fourth choice next to Basic, Light and Heavy: "Swap", then picks one back-row character to come in. Swapping any other front-row character is not possible.
- **A swap uses up the acting character's turn.** It costs **no skill points** and no other currency.
- **No limit.** There is no cap per fight and no cooldown. The turn cost and the fresh countdown below already make swapping expensive.

### Where the incoming character lands in the turn order
- **The incoming character gets a fresh full countdown from their own speed**, as if they had just acted. They wait their whole interval before their first turn. The leaving character's countdown ends with the turn they spent.
- So a swap costs tempo: the hero's turn is gone and the newcomer does not act for a while. A fast newcomer is cheaper than a slow one.
- This only covers the moment of entering. Whether back-row characters have countdowns of their own is for the assist ticket. If that ticket gives them one, revisit this rule.

### Edge cases
- **A character with no back-row move can still be swapped to the back.** The game may show a hint such as "no assist move", but never forbids it (same guideline-not-rule approach as ADR 0002). Their ultimate still works there, and their energy still fills.
- **A front-row character who is defeated can be replaced for free.** When a front-row character falls and a living character waits in the back row, the player picks one back-row character to step in. This is not a swap: it uses no turn and costs nothing. The newcomer gets the same fresh full countdown. The defeated character takes the back-row slot of the one who stepped in, so the slot counts stay the same, and a revive effect can still bring them back there. (This last part, where the defeated character goes, was filled in while writing this up; the owner can overrule it.)
- **What a character keeps:** HP, energy and shields stay with the character. What happens to timed buffs and debuffs on a swap waits for the buffs and debuffs ticket.

### Passed on to other tickets
- Assist ticket: do back-row characters have their own countdown? If yes, the "fresh full countdown" rule for an incoming character may need to change.
- Buffs and debuffs ticket: do timed effects stay or wear off when a character changes rows?
- Battle screen (when phase 2 is built): the "Swap" button next to the three move buttons, and a pick-a-replacement prompt when a front-row character falls.

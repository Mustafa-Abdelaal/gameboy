---
id: "10"
title: Decide how a back-row assist works
type: grilling
status: closed
assignee: Mustafa (session 2026-12-11, ticket 10)
blocked_by: ["03"]
---

## Question

Back-row characters use an assist move and can use their ultimate from the back row, so energy keeps filling. Decide: how is an assist triggered (the player picks it, it happens automatically after a front-row move, or on its own turn in the speed order)? Is there a cost or a cooldown? Does it gain energy for the assisting character? How many can fire per front-row turn? With 8 back slots, how do we keep it from being tedious or too strong?

## Passed on from the swapping ticket

- A swap uses the acting hero's turn and costs no skill points. The incoming character gets a **fresh full countdown from their own speed** on entering. If back-row characters have their own countdown (decided here), say whether the swap rule should change.
- A defeated front-row character can be replaced for free by a living back-row character; the defeated one takes the back slot. Say whether a defeated character in the back row still counts for assists (it should not act).

## Resolution

Decided with the owner on 2026-12-11. Planning only: no code or `content/` file was changed.

### An assist is a turn on the speed timeline
- **A back-row character has a speed and appears in the turn order like anybody else.** On their turn they use their assist. The owner chose this over "automatic after a front-row move" and over "the player picks an assist button".
- A character has **one speed**, the same in every role. After an assist turn their place on the timeline resets, as for any move.
- A content number (`assist turn delay multiplier`, starting at 1.0) can stretch the wait after an assist turn, so the back row can be slowed in testing without editing characters. At 1.0 the back row acts exactly as often as the front row at the same speed.
- **No assist means no turns.** A back-row character with no assist stays out of the turn order. Their ultimate still works.
- Because the turn is the rhythm, there is **no cooldown, no cap on assists per move and no trigger condition**. Those only made sense for the dropped "after a front-row move" idea.

### What an assist costs and gives
- **No skill points either way.** An assist neither spends nor earns skill points.
- **It gives the assisting character energy**, from the move's own number in `content/` (the rule from the Basic, Light and Heavy ticket). Back-row characters are never hit, so this is their only energy.

### What an assist can do
- An assist is a move, so a list of effects with their own targets (`docs/adr/0002-moves-are-lists-of-effects.md`): damage, heal, shield, energy and later buffs.
- The content check **warns** if an assist's total damage or healing is far above a Light move's. It refuses only data that cannot run. Same approach as Basic, Light and Heavy.
- **Enemies never hit the back row** in the demo or the back-row phase. Whether enemies can ever do that is a later decision.

### Does the player choose?
- **No. An assist plays itself** on its turn, with a short animation and no click, so 8 back-row characters do not add 8 prompts per cycle.
- **Enemy target:** the enemy the squad attacked most recently. If that enemy is gone or nobody has attacked yet, a random living enemy chosen with the seeded generator, so a battle replays the same way.
- **One-ally heal or shield:** the ally with the lowest HP percentage.
- All-enemies, all-allies and caster effects need no choice.
- If this feels wrong in play, "the player picks the target" is an easy later change.

### Edge cases
- **No valid target:** the turn is skipped. Nothing plays, no energy is gained, and the character's place on the timeline resets. This stops energy being farmed by useless turns. The existing code has a "turn skipped" event for a unit with no usable move; the screen can show a short flash.
- **A back-row ultimate works exactly like a front-row one:** clicked on the character's icon, any time, free of their turn, and it asks the player for at most one target.

Recorded in `docs/adr/0003-assists-are-turns-on-the-timeline.md`. The glossary (`CONTEXT.md`) now has the reworded "Assist".

### Passed on to other tickets
- **Swapping between rows (already closed):** back-row characters do have a countdown of their own, so that ticket's question "revisit the fresh-countdown rule?" is answered like this: the rule for the incoming front-row character stands. A character swapped to the back gets a fresh full countdown from their own speed too, the same rule in the other direction. The owner was not asked about this second half; I wrote it so the two rules match. A character with no assist can still go to the back and then takes no turns.
- **Buffs and debuffs list (already closed):** back-row characters take turns, so statuses on them tick normally on their assist turns (the answer that ticket asked for).
- **Support zone rules:** a support skill is not an assist. Say whether support characters take turns at all. Assists are the only back-row turn-taker.
- **Battle screen layout:** the turn-order strip can hold up to 13 characters plus enemies. Decide how many icons show, and how a skipped assist turn looks. The assist animation must be short.
- **Demo characters and enemies:** the demo has no assists (they are phase 2). Only the speed rule matters: one speed per character.
- **Build time (phase 2):** the timeline must accept back-row characters, a move kind `ASSIST` is added, the "assist turn delay multiplier" goes in `content/balance/balance.tres`, and the content check warns about an assist that is far stronger than a Light.

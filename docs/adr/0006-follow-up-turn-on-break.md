# A hero who breaks a boss charge gets a follow-up turn

Status: accepted. Date: 12 Dec 2026.
Since 31 Dec 2026 the screen calls this turn "Extra turn!"; "Follow-up!" now means a follow-up attack (0007).

This is the game's own turn mechanic (it replaces the dropped idea of "more actions per turn"). When a hero's damage is the hit that reaches a boss's break threshold (`BOSS_BREAK`, the charge is cancelled), that hero immediately takes one extra turn, right after the current action resolves and before the timeline moves on. The turn comes through the normal turn path: a `FOLLOW_UP_TURN` event (source = the hero), then that hero's `TURN_STARTED`, so the screen asks for input as usual. Skill points and energy work as normal.

## Rules
- Only the hero whose own turn move landed the breaking hit gets it. A break caused by an assist (back-row turn), a support skill, an ultimate or a damage-over-time tick gives nothing. Kept simple on purpose.
- The extra turn does not move the hero on the timeline: their wait was already set when the normal turn ended, and the follow-up leaves it alone, so their next regular turn keeps its timing. It also does not count statuses down (it is not a full turn of its own).
- A follow-up turn that breaks another charge grants nothing more once `follow_up_chain_limit` (most follow-up turns in a row) is reached. With the default of 1, there is no chain.
- Data, in `content/balance/balance.tres`: `follow_up_turns_per_break` (default 1, 0 = off) and `follow_up_chain_limit` (default 1). The "Extra turn!" notice text, time, size and color are in `content/presentation/vfx.tres`.
- It uses the action queue (ADR 0005): the extra turn is an ordinary player turn resolved from the queue, so the same seed gives the same fight.

## Considered options
- Extra turn for the whole squad: too strong and hard to follow; rejected.
- Extra turn from an assist or support skill break: the player did not choose it; rejected for now.
- Resetting the hero's wait after the extra turn (a real second turn): would push their next turn back; rejected.

Check: `tools/check_boss.gd`.

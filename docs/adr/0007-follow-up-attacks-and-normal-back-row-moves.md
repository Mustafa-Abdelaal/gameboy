# Follow-up attacks fire at once without a limit, and the back row uses normal moves

Status: accepted. Date: 31 Dec 2026. Changes 0003 and 0005.

Two rules from the owner.

**Follow-up attacks.** A front-row hero can have a follow-up attack: an extra attack that needs a number of points and fires by itself when it has them. It costs no turn, no skill points and no click. It fires straight after the action that triggered it, before the next turn. There is no limit on how many fire, but one can never trigger itself.

**The back row.** The computer plays the back row. A back-row hero takes turns in the normal speed order, uses its light and heavy move in turn (light first) without touching the shared skill points, fills its own energy, and fires its ultimate by itself when the energy is full. After a back-row turn it waits longer than a front-row hero (`assist_turn_delay_multiplier` in `content/balance/balance.tres`). There are no assist moves any more: only a supporter has a special move.

## What stops an endless chain without a limit
Two heroes whose follow-ups set each other off would never stop. The options were:
- **"Itself" also counts through another hero (chosen).** A chain is a row of follow-ups that set each other off. A follow-up collects no points and does not fire inside a chain it is already part of. Himeko can set off Blade, and Blade a third hero, but not Himeko again. This always ends, because every step deeper leaves one follow-up fewer that may fire, and each one spends points.
- **Only block a follow-up that triggers itself directly.** Two heroes could go back and forth until every enemy is dead.
- **A follow-up never triggers another one.** Safe, but it removes the combinations the owner asked for.

The most that can happen is four heroes whose follow-ups each need 1 point for any attack: one attack then sets off 15. Real heroes need 3 points or more, and the content check warns about the 1-point case.

## Why follow-ups don't wait in the action queue
In the queue, the next fighter's turn would already have begun when the free attack came, and the player would not see what caused it. Supporters already fire straight after an action, and follow-ups now do the same (`BattleSim._after_action`).

## The order after one action
After an action: first everything it caused (boss phases, waiting enemies stepping in), then the follow-up attacks in front-row slot order, then the full back-row ultimates in slot order, each at most once per action. After each of those ultimates the follow-ups get another go. Last comes the question who steps in for a fallen hero, then the next turn.

## Consequences
- A back-row ultimate ignores the shared skill points, also when they are at 0, and the player can't fire it with a click.
- Follow-up points start again each fight, are kept between waves, and what is left over after firing stays.
- A stunned hero collects points but fires only once it is free. A back-row hero neither collects nor fires. A defeated hero goes back to its start number.
- The free turn for breaking a boss's big attack (0006) is a different thing. The screen calls it "Extra turn!", and a follow-up attack never earns it.
- `MoveData.Kind.ASSIST` stays in the list, because data files save the kind as its position number. The content check refuses any move that still uses it.

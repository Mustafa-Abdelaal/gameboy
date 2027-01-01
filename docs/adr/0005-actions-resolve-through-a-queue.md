# Every action resolves through a queue, one at a time

Status: accepted. Date: 11 Dec 2026.
Changed by 0007: a follow-up attack does not wait in the queue, it fires straight after the action that triggered it.

Anything that makes something happen in a fight (a character's move, an enemy's move, an ultimate, and later a follow-up attack or a counter) is put in one **action queue** that the battle simulation owns. The simulation resolves one queued action at a time, in order, and returns its events. The battle scene plays those events back and only asks for the next action when it has finished. So a click on an ultimate at any moment, even in the middle of an enemy's animation, is added to the queue and fires as soon as everything ahead of it has finished. An action that triggers other actions (a counter after a hit) adds them to the queue as well, and they wait their turn the same way.

We chose this now, before follow-ups and counters exist, because the old way (each call to the simulation resolves a whole action at once and returns) would have to be reshaped the day the first trigger appears, and the scene's pacing code would change with it. The queue is the same idea Honkai: Star Rail uses for out-of-turn ultimates and follow-up attacks.

## Considered options
- **Ultimates only when the game waits for input (the first idea in the demo spec):** simpler, but the player can't press an ultimate while enemies act, and every later trigger needs its own special case.
- **Cancel or interrupt the running animation for an ultimate:** feels instant, but breaks "one action at a time" and makes the events hard to replay from a seed.
- **A queue owned by the scene:** easy to write, but then the rules would live in the presentation layer, against the rule that the scene never works out gameplay.

## Consequences
- The simulation's public calls change from "do this action now and return everything" to "add this action to the queue" and "resolve the next queued action". A pending request is checked again when it reaches the front: if the character was defeated in the meantime, or the energy is no longer full, it is dropped and costs nothing.
- Triggered actions need a guard against endless loops. The rules for follow-ups and counters themselves are not decided; this record only makes room for them.
- The same seed still gives the same fight, because the queue order is fixed by the rules and not by timing on screen.
- Tests can feed the queue and read the events without any scene.

# Supporters take no turns, and charging skills charge from events

Status: accepted. Date: 11 Dec 2026.

A character in the support zone never takes a turn and never appears on the speed timeline. A permanent-buff support just applies its buff for the whole fight. A charging support fills a bar from things that happen in the fight (hits landed, moves used by kind, damage dealt, enemies defeated) and fires by itself when the bar is full. Leftover charge carries over with no limit, so one big move can fire a skill several times; hits from support skills never charge any support, which stops loops.

We chose this so the roles stay different: the back row acts on the timeline, the support zone shapes the fight without adding turns or prompts. It also lets a support reward Light (many hits) or Heavy moves directly.

## Considered options
- **Supporters take turns and charge by turns:** simple to explain, but the timeline grows to 16 characters plus enemies and a support becomes a second kind of assist.
- **The player clicks a full support skill like an ultimate:** more control, but 3 more buttons to manage.
- **Cap the carry-over at one full bar:** safer for balance, rejected by the owner because uncapped carry is more fun.

## Consequences
- Uncapped carry means one move can fire a skill many times. The content check cannot stop that, so balance must be watched. The "no chains" rule keeps the count finite.
- The sim needs a charge counter per charging support and a loop that fires skills after each move.
- Supporters are never hit and do not keep the squad alive.

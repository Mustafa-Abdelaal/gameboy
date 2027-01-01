# Assists are turns on the speed timeline, and they play themselves

Status: accepted. Date: 11 Dec 2026.
Changed by 0007: back-row characters use their light and heavy move and their ultimate; assist moves are gone.

A back-row character has a speed and takes turns in the same order as everyone else. On their turn they use their assist, which plays itself: no player click, the game picks the target by a fixed rule. An assist gives energy and neither costs nor earns skill points. A back-row character with no assist takes no turns.

We chose this because the order stays one simple idea (speed decides who acts), the back row keeps filling energy toward its ultimate, and the player's own turn stays one choice. A character has one speed in every role, so swapping a character between rows does not need a second speed number.

## Considered options
- **Automatic after a front-row move**, with a cooldown, a cap and a trigger condition: it ties assists to Light and Heavy moves, but needs three extra rules and the player cannot tell why an assist did not fire.
- **The player picks an assist as an extra button:** most control, but with 8 back-row slots the player gets up to 8 more choices per cycle.

## Consequences
- The timeline holds up to 13 characters plus enemies. The turn-order strip and the fight length need watching; a content number stretches assist turns if the back row is too busy.
- Assists are a move kind of their own (`ASSIST`) and give energy from the move.
- Auto-targeting needs the seeded random generator, so a battle replays the same way.
- Back-row characters are never hit, so energy from moves is their only energy source.

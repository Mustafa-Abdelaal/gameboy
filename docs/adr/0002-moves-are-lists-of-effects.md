# A move is a list of effects with their own targets, and the Basic, Light and Heavy rules are guidelines

Status: accepted. Date: 11 Dec 2026.

Every move (basic, light, heavy, ultimate, and later assist and support) is a list of effects, and each effect names who it applies to: the target the player picked, all enemies, all allies, or the caster. This lets one move deal damage and heal the team, or heal for a share of the damage dealt, without special cases. A move asks the player for at most one target. The existing code gives a move a single target rule for all its effects, so it changes.

The rules about the three front-row slots (Basic earns skill points, Light and Heavy cost them and are about equal in cost, energy and total damage) are guidelines. The content check warns about breaks and refuses only data that cannot run. We chose this so one character can have a deliberately odd kit (a bulky character with a very weak Light), and so a big roster of different characters never gets squeezed into one shape.

## Considered options
- **Hard rules per slot** (the check fails if Light and Heavy differ): easier to balance and to explain, but rules out unusual characters.
- **One target rule per move** (as in M1): simpler, but "damage one enemy and heal all allies" needs a second move type for every mix.

## Consequences
- `SkillData` is renamed `MoveData` with the kinds `BASIC`, `LIGHT`, `HEAVY`, `ULTIMATE`.
- Balance is checked by warnings and tuning tools, not by the shape of the data.

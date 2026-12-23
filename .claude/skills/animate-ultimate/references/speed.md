# Speed changes

For filling `T` rows, and opened by step 5. **Slow motion** = the world runs at part speed.
**Hit-stop** = bodies frozen, effects alive. **Ease** = how a movement starts and stops.

| Name | What | Frames (60 a second) | Today |
|---|---|---|---|
| HOLD | nothing moves but hair and breath | 20 to 60, in an opening | yes: a slow part in the body clip |
| SNAP | no in-between into contact | the last 3 to 8 before 0 | yes: in the clip |
| FREEZE | both bodies stop, effects go on | 16 at the finisher | yes: `hitstop` cue |
| BREATH | world at 0.2 just before the hit | 24 to 36, ends 2 before 0 | **to build** (speed cue) |
| AFTER | enemies at 0.2 after the last hit | 60 | **to build** (speed cue) |
| FLOAT | quarter speed for one whole shot | 40 to 90 | **to build** (speed cue) |

- One slow-motion moment per ultimate; AFTER is extra. BREATH plus a freeze is allowed only if the
  freeze is 16 or less. Fully frozen time under 60 frames in all.
- Never slow motion inside the strike itself (the last 2 frames).
- Card frames are **screen** frames. 24 frames at 0.2 speed show only 5 frames of movement: the clip needs
  only those 5. Say so in the A row.
- Effects and sound: effects slow down with the world in BREATH, never in FREEZE. Sound is never slowed.

**Until the speed cue exists:** a T row with a speed other than 1 needs a B row. For the grey version the
body clip may fake it: play that part of the clip at 0.3 to 0.4 (lowest the join file allows). Write
"faked slow motion, bodies only" in the report.

## Camera eases

| Feeling | Ease in `shots.json` |
|---|---|
| rushes off, then glides (reveals, pull-backs) | `EXPO_OUT` |
| same, softer (orbits) | `CUBIC_OUT` |
| soft both ends (push on a face, crane down) | `SINE_IN_OUT` |
| steady | `LINEAR` |

The game has no ease that starts slowly and ends fast. A crash-in is a cut instead.

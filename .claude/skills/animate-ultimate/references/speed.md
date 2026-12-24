# Speed changes

For filling `T` rows: `T | -26>-2 | 0.2 | what slows down`. **Slow motion** = the world runs at part speed.
**Hit-stop** = bodies frozen, effects alive. **Ease** = how a movement starts and stops.

| Name | What | Frames (60 a second) | Today |
|---|---|---|---|
| HOLD | nothing moves but hair and breath | 20 to 60, in an opening | yes: a slow part in the body clip |
| SNAP | no in-between into contact | the last 3 to 8 before 0 | yes: in the clip |
| FREEZE | both bodies stop, effects go on | 16 at the finisher | yes: `hitstop` cue |
| BREATH | world at 0.2 just before the hit | 24 to 36, ends 2 before 0 | yes: a T row |
| AFTER | enemies at 0.2 after the last hit | 60 | yes: a T row, but it slows everybody |
| FLOAT | quarter speed for one whole shot | 40 to 90 | yes: a T row |

- One slow-motion moment per ultimate; AFTER is extra. BREATH plus a freeze is allowed only if the
  freeze is 16 or less. Fully frozen time under 60 frames in all.
- Never slow motion inside the strike itself (the last 2 frames).
- Card frames are **screen** frames: 24 frames at 0.2 speed show 5 frames of movement. `ult.sh` converts: it writes a card on
  the game's own clock for the body clip. Never slow the clip down as well.
- Effects, props and sets slow down with the world in BREATH, never in FREEZE. Sound is never slowed.

## Time to see

The owner sees the move once, at normal speed: "way too quickly to appreciate". Impacts stay fast; everything new gets
time. 7 to 8 seconds in all is right; an ultimate that builds a world and charges may take 11, with the owner's yes. `card` checks these, least frames on the screen (rule name `time to see`):

| New thing | Frames | Where it is in the card |
|---|---|---|
| her last look in a close-up, nothing else starting | 42 | from when the last prop has appeared, the set has unfolded or the face has changed, to the end of the S row |
| a hand before it acts (snap, throw) | 32, of which 8 to raise it | from the A row's start to the V row it sets off |
| a finished world, slow camera | 36 | the set's `idle` before the next thing happens |
| a thing forming in the hands | 36 | P `appear` and `grow` together |
| the big thing falling | 24 | the last P `fly` before 0; a slow part counts as long as it is on the screen |
| the shatter, still camera | 48 | the set's `shatter` |
| a detail of a world being built (hero and enemies `not seen`) | 48 | the S row with `SET:` |
| the whole world, camera standing | 42 | `stand=` of the S row after the details |
| the charge | 72, best 90 to 108 | the set's `charge` |
| the silence before the blow | 18 to 30 | the set's `held` |
| the smile | after the name card | F row |
| between two new things | 12 | first rows of props and sets, before the hit |

Too little time: make the whole card longer (move all earlier rows by the same number), not the neighbour shorter.

## Camera eases

| Feeling | Word in the S row |
|---|---|
| rushes off, then glides (reveals, pull-backs) | `slow_end` |
| soft both ends (push on a face, crane down) | `smooth` |
| starts slowly, ends fast (a crash toward something) | `slow_start` |
| steady | `even` |

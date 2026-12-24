# A hero who floats

Opened by step 2. A standing pose lifted into the air looks like a doll on a string. A floating body has legs together
or one knee bent, toes down, a slow drift, hair and cloth moving all the time.

`body` does this by itself when the card has `WEAPON: none` and an A row `hover`. It plays pieces of one real floating
clip (`flame_reaver/Ani_Skill08`) and lays arm poses over it; both stand in `tools/ult/body.json`.

```
tools/ult/ult.sh <id> body --dry-run
tools/ult/ult.sh <id> body
```

The A rows it knows. Any other row: `STOP`, and the line says so.

| A row begins with | Feet | What you see |
|---|---|---|
| `ready`, `settle`, `hold` | planted | the hero's own idle; the first row is `ready`, the last `settle` |
| `cast`, `R_hand`, with "snaps at <frame>" in the pose | planted | a snap of the fingers on that frame |
| `rise`, `hover` | off the floor | lifts off, hangs there |
| `cast`, `both_hands` | off the floor | gathers power between the hands |
| `toss`, `R_hand`, `down` | off the floor | presses it down on the enemies |
| `fall`, then `land` | off the floor, planted | sinks, toes first; then at least 20 frames of `settle` |

- The clip stays at floor height. The `G` rows lift the hero: `wire` does that.
- An example: Alice's card. Her finished clip was made by hand, so `ult.sh alice body` leaves it alone.

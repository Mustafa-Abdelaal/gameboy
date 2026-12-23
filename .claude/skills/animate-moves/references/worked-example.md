# Worked example: Alice's basic, from form to report

The form is `pipeline/alice/forms/Alice_Basic_TinySpark.form.md`. She flicks a paper spark at one enemy.
This was worked out on paper (untested): the printouts are made up. Use it to see what each step
produces, not as proof that it looks good.

**Step 1, form.** `tools/anim/move.sh alice form pipeline/alice/forms/Alice_Basic_TinySpark.form.md` shows no
`FAIL`. `KIND` is `basic`, so `<moment>` is `basic`.

**Step 2, a clip per beat.** The first true line of the table wins.

| Beat (`A` row) | Frames | Its last field | Use |
|---|---|---|---|
| ready -42>-36 | 6 | her idle | idle clip |
| gather -36>-23 | 13 | recipe over idle | recipe |
| wait -23>-17 | 6 | recipe, held | recipe |
| strike -17>-13 | 4 | recipe | recipe |
| follow -13>-5 | 8 | recipe | recipe |
| hold -5>8 | 13 | recipe, held | recipe |
| settle 8>54 | 46 | recipe into idle | idle clip |

`anim_idle` in `content/skins/alice_default.tres` is `imported/Shared_welt_idle`.

**Step 3, the recipe.** Block 1 in [gestures](gestures.md), saved as
`pipeline/alice/recipes/Alice_Basic_TinySpark_hand.json` with that `name`. Time 0 is the start of the `wait`,
frame -23.

| End of | Frame | Seconds | In block 1 |
|---|---|---|---|
| wait | -17 | 6 / 60 = 0.10 | 0.10 |
| strike | -13 | 10 / 60 = 0.17 | 0.17 |
| follow | -5 | 18 / 60 = 0.30 | 0.30 |
| hold | 8 | 31 / 60 = 0.52 | 0.52 |

All four match, so nothing changes.

**Step 4, plan.** After `plan`, the join file must read:

```json
{"parts": [
  {"clip": "imported/Shared_welt_idle", "to": 0.1, "blend": 0.217},
  {"clip": "Alice_Basic_TinySpark_hand", "blend": 0.6},
  {"clip": "imported/Shared_welt_idle", "to": 0.17}
]}
```

Where each number comes from:

- `"to": 0.1`: the ready row, 6 frames / 60.
- `"blend": 0.217`: the gather row, 13 / 60. The blend raises her hand.
- `"blend": 0.6` and `"to": 0.17`: the settle row, 46 frames = 0.77 s. A blend may be 0.6 at most, so the
  other 0.17 s is idle.
- Length: 0.1 + 0.217 + 0.52 + 0.6 + 0.17 = 1.6 s. The form says 96 / 60 = 1.6 s.

**Step 5, try.** `tools/anim/move.sh alice try Alice_Basic_TinySpark --moment basic`. Suppose it prints:

```
FAIL  Alice_Basic_TinySpark: 1 problem(s) to fix, 0 thing(s) to look at
  FIX  R hand inside body at 0.35 s
```

[Symptoms](symptoms.md) says: move that upper arm's `z` 10 toward 0. In the recipe, lower the `z` (the third
number after the time) of every `R_UpperArm` key by 10. Try again: `PASS`. That was 1 fix round.

**Step 6, look.** Four lines, one per picture row, then the seven answers:

- Whole, front: arms down, right hand rises to the collarbone, opens, sinks back.
- Whole, side: body almost still, forearm folds up and tips forward once.
- Fast, front: closed hand, then open hand, with the head tilted.
- Fast, side: the wrist tips toward the enemy; the feet do not move.

Question 3 is "no", but this is a gesture, so that is allowed.

**Step 7, keep and check.** `keep` prints one skin line; change only that line. The form has a `release` row
at -14, so the planned time is (-14 + 42) / 60 = 0.47 s. `detect_hits.sh` says 0.48 s: good. If it prints
nothing, write "not measured".

**Step 8, timeline.** In `content/presentation/timelines/alice_basic.tres`:

| Form row | Change |
|---|---|
| first `A` frame -42 | `contact_frame = 21` |
| `C` 0, L1 | `tier = &"light"` on `hitstop` and `shake`, frame 0 |
| `V` -14, `PROJECTILE LIGHT` | `bolt_small`, on disk: `at = "contact"`, palette `fire`, size `M` |
| `V` 0, `BLUNT_HIT LIGHT` from a spark, 0.9 m | `hit_burst`, on disk: `at = "contact"`, `fire`, `M` |
| `V` 1, glitter puff | `embers`, on disk: `at = "contact+1"`, `fire`, `M` |
| those three | in the new file `fx_schedules/alice_basic.tres`; a cue `fx_schedule` at frame -21; the old `vfx` and `tell` cues deleted |
| `M` -42, `hand push` | `camera_move` `light_shot` at frame -21 (basic, thrown) |
| `M` 8, `return` | `camera_shot` `idle` at frame 4 |
| `F`, `H`, `P`, `D` rows, and the `M` target row | needs game code: report |

The content check ends without errors.

**Step 9, report.**

| Move | Moment and length | Clip or recipe per beat | Fix rounds | Result | Hit time: planned / measured | Rows that need game code | Picture lines, WARN and LOOK left |
|---|---|---|---|---|---|---|---|
| Alice_Basic_TinySpark | basic, 1.6 s | ready, settle: Shared_welt_idle; rest: Alice_Basic_TinySpark_hand | 1 | kept | release 0.47 / 0.48 s | half smile; hand shapes; the paper spark; sleeve and cape; camera follow to target | the four lines above; whole hand opens instead of one finger |

Watch it with `tools/viewer.sh alice`, Animations tab.

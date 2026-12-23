# Worked example: Alice's basic, from form to report

The form is `pipeline/alice/forms/Alice_Basic_TinySpark.form.md`. She flicks a paper spark at one enemy.
Steps 1 to 6 were run for real, except the one `FIX` line. Steps 7 to 9 were worked out on paper (untested).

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

`anim_idle` in `content/skins/alice_default.tres` is `imported/HSR_Idle_HandOnHip`.

**Step 3, the recipe.** All five recipe beats follow each other, so they are one recipe. `plan` writes it.

**Step 4, plan.** It prints `WROTE` twice: `Alice_Basic_TinySpark_hand.json` (0.517 s, frames -23 to 8, a finger
flick) and the join file:

```json
{"parts": [
  {"clip": "imported/HSR_Idle_HandOnHip", "to": 0.1, "blend": 0.217},
  {"clip": "Alice_Basic_TinySpark_hand", "legs": "imported/HSR_Idle_HandOnHip", "blend": 0.6,
   "wave": {"hand": "R", "times": 2, "deg": 16}},
  {"clip": "imported/HSR_Idle_HandOnHip", "to": 0.17}
]}
```

Where each number comes from:

- `"to": 0.1`: the ready row, 6 frames / 60.
- `"blend": 0.217`: the gather row, 13 / 60. The blend raises her hand.
- `"legs"`: every row says `planted`, so the feet stay where the idle has them.
- `"wave"`: the settle row says "two small waves".
- `"blend": 0.6` and `"to": 0.17`: the settle row, 46 frames = 0.77 s. A blend may be 0.6 at most, so the
  other 0.17 s is idle.
- Length: 0.1 + 0.217 + 0.52 + 0.6 + 0.17 = 1.6 s. The form says 96 / 60 = 1.6 s.

**Step 5, try.** `tools/anim/move.sh alice try Alice_Basic_TinySpark --moment basic`. It took 63 s and said `PASS`.
Suppose it had said:

```
FAIL  Alice_Basic_TinySpark: 1 problem(s) to fix, 0 thing(s) to look at
  FIX  R hand inside body at 0.35 s
```

[Symptoms](symptoms.md) says: move that upper arm's `z` 10 toward 0. In the recipe, lower the `z` (the third
number after the time) of every `R_UpperArm` key by 10. Try again: `PASS`. That was 1 fix round.

**Step 6, look.** One line per picture row, then the seven answers:

- Whole, front: right hand leaves the hip, rises to the collarbone, opens, goes back to the hip.
- Whole, side: knees bend and hips go back, then hips and chest come forward with the hand.
- Whole, battle view: right shoulder turns away, then toward the enemy; weight changes hip; free arm swings back.
- Fast, all rows: bent hand, then open hand; the feet do not move.
- Hand, all rows: middle finger bent against the thumb, then all fingers spring open.

Question 3 is "yes": with the arms covered you still see her turn away, come through and rest on a hip.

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
| `F`, `P`, `D` rows, and the `M` target row | needs game code: report |

The content check ends without errors.

**Step 9, report.**

| Move | Moment and length | Clip or recipe per beat | Fix rounds | Result | Hit time: planned / measured | Rows that need game code | Picture lines, WARN and LOOK left |
|---|---|---|---|---|---|---|---|
| Alice_Basic_TinySpark | basic, 1.6 s | ready, settle: HSR_Idle_HandOnHip; rest: Alice_Basic_TinySpark_hand | 1 | kept | release 0.47 / 0.48 s | half smile; the paper spark; sleeve and cape; camera follow to target | the five lines above |

Watch it with `tools/viewer.sh alice`, Animations tab.

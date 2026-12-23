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

**Step 6, look.** `try` printed six `ANSWER` lines, all "yes": copy them. Then the pictures: no body part
missing or bent backwards, nothing flying off, no T-pose. Then `MUST_READ_AS`, one by one, for example:

- "a lazy finger snap": I see it in picture 4 of the hand close-up.
- "half smile": can't tell (note it, go on).

**Step 7, keep and check.** `keep` prints one skin line: put it in the skin now, change only that line. The form has a
`release` row at -14, so the planned time is (-14 + 42) / 60 = 0.47 s. A finger leads this strike, so skip
`detect_hits.sh` and write "not measured".

**Step 8, timeline.** `tools/anim/move.sh alice wire pipeline/alice/forms/Alice_Basic_TinySpark.form.md`
printed one line per form row, among them:

| Form row | What it said |
|---|---|
| `C` -14, the finger snap | WRITTEN: skin swing sound `swing` |
| `C` 0, L1 | WRITTEN: the hit's cues, strength `light`; hit sound `welt_basic_hit` |
| the three `V` rows | WRITTEN: `bolt_small`, `hit_burst`, `embers` in the effect schedule |
| `M` -42 `hand push`, `M` -14 `target follow`, `M` 8 `return` | WRITTEN: camera `cast_front_follow` at -21, back at 4 (timeline frames) |
| any row with NOT IN THE GAME YET | report it |

The content check ends without errors. `watch` said "yes" 12 times and "no" once: the spark is in the
picture for 62% of its flight, 80% is asked. Its `FOR THE FORM'S WRITER` line goes in the report; nothing is changed.
Its picture: `docs/art/moves/alice_basic_battle.png`.

**Step 9, report.**

| Move | Moment and length | Clip or recipe per beat | Fix rounds | Result | Hit time: planned / measured | Rows that need game code | ANSWER lines, can't tell, WARN and LOOK left |
|---|---|---|---|---|---|---|---|
| Alice_Basic_TinySpark | basic, 1.6 s | ready, settle: HSR_Idle_HandOnHip; rest: Alice_Basic_TinySpark_hand | 1 | kept | release 0.47 s / not measured | sleeve and cape | try 6 yes, watch 12 yes, 1 no (flight 62%); can't tell: half smile |

Watch it with `tools/viewer.sh alice`, Animations tab.

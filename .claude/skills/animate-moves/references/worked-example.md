# Worked example: Alice's basic, from form to report

The form is `pipeline/alice/forms/Alice_Basic_TinySpark.form.md`. She flicks a paper spark at one enemy.
Steps 1 to 4 show the form as it is now. Steps 5 to 9 are from its first version, which was quicker (1.6 s), so
yours will print other seconds. The one `FIX` line is made up.

**Step 1, form.** `tools/anim/move.sh alice form pipeline/alice/forms/Alice_Basic_TinySpark.form.md` shows no
`FAIL`. `KIND` is `basic`, so `<moment>` is `basic`. It also prints `What the viewer sees`: the hand floats up and
she smiles 0.50 s, the spark folds itself 0.50 s, the flick, the spark flies 0.40 s, the hit 1.02 s.

**Step 2, a clip per beat.** The first true line of the table wins.

| Beat (`A` row) | Frames | Its last field | Use |
|---|---|---|---|
| ready -93>-87 | 6 | her idle | idle clip |
| gather -87>-57 | 30 | recipe over idle | recipe |
| wait -57>-27 | 30 | recipe, held | recipe |
| strike -27>-23 | 4 | recipe | recipe |
| follow -23>-13 | 10 | recipe | recipe |
| hold -13>16 | 29 | recipe, held | recipe |
| settle 16>57 | 41 | recipe into idle | idle clip |

`anim_idle` in `content/skins/alice_default.tres` is `imported/HSR_Idle_HandOnHip`.

**Step 3, the recipe.** All five recipe beats follow each other, so they are one recipe. `plan` writes it.

**Step 4, plan.** It prints `WROTE` twice: `Alice_Basic_TinySpark_hand.json` (1.217 s, frames -57 to 16, a finger
flick) and the join file:

```json
{"parts": [
  {"clip": "imported/HSR_Idle_HandOnHip", "to": 0.1, "blend": 0.5},
  {"clip": "Alice_Basic_TinySpark_hand", "legs": "imported/HSR_Idle_HandOnHip", "blend": 0.6,
   "wave": {"hand": "R", "times": 2, "deg": 16}},
  {"clip": "imported/HSR_Idle_HandOnHip", "to": 0.08}
]}
```

Where each number comes from:

- `"to": 0.1`: the ready row, 6 frames / 60.
- `"blend": 0.5`: the gather row, 30 / 60. The blend raises her hand.
- `"legs"`: every row says `planted`, so the feet stay where the idle has them.
- `"wave"`: the settle row says "two small waves".
- `"blend": 0.6` and `"to": 0.08`: the settle row, 41 frames = 0.68 s. A blend may be 0.6 at most, so the
  other 0.08 s is idle.
- Length: 0.1 + 0.5 + 1.217 + 0.6 + 0.08 = 2.5 s. The form says 150 / 60 = 2.5 s.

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

**Step 7, keep and check.** `keep` prints one skin line: put it in the skin now, change only that line. It also
prints `HIT TIME  from the form, 0.47 s`, because a recipe makes this strike: measure nothing, write "hit time from the
form".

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
| Alice_Basic_TinySpark | basic, 1.6 s | ready, settle: HSR_Idle_HandOnHip; rest: Alice_Basic_TinySpark_hand | 1 | kept | release 0.47 s / from the form | sleeve and cape | try 6 yes, watch 12 yes, 1 no (flight 62%); can't tell: half smile |

Watch it with `tools/viewer.sh alice`, Animations tab.

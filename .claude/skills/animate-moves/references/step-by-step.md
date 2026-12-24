# Step by step: the commands behind `build`

Only when `tools/anim/move.sh <id> build <form>` cannot be used (its last line says so), or for an idle
([idle](idle.md)). Do the steps in order. The Never list and the words are in [SKILL.md](../SKILL.md).

`<moment>` is the form's `KIND:` line (`followup` becomes `light`; `buff` stays `buff`). The commands wait for
nothing by themselves: `free -m` first, and after `WAIT memory` wait a minute and run the same command again.
Fix rounds: at most 3 per move in total, over steps 5, 6, 7 and 8. One round is one change and its new run.

## Step 1. Check the form

No `assets/characters/<id>/<id>_model.tscn`: stop, report. `ls content/characters/<id>.tres content/moves/<id>_*.tres` finds
no files: do everything up to `keep`, then stop and report "<id> is not playable yet". Else:

```
tools/anim/move.sh <id> form pipeline/<id>/forms/<Name>.form.md
```

- No `FAIL` line: go on. `WARN` lines and `What the viewer sees` go in the report.
- Any `FAIL` line: stop and report it. The form's writer fixes it.
- `KIND` is `ultimate`: stop. Another skill does those.

## Step 2. Pick a clip for each beat

```
tools/anim/move.sh <id> find pipeline/<id>/forms/<Name>.form.md
```

For each `A` row, use the **first** line of this table that is true:

| The beat | Use |
|---|---|
| it is `ready`, `settle` or `home` | the skin's idle clip (`anim_idle` in the skin) |
| it is `vanish` | no clip: `wire` hides the hero |
| `find` says "a recipe" (last field has the word recipe, also next to a clip name) | step 3. No `--pick` needed |
| it is `wait` or `hold`, and its last field is empty | the clip of the beat before it, played slowly (step 4) |
| its last field names a clip | that clip |
| no `A` row names a clip, the hero is Gintoki, and [gintoki-formulas](gintoki-formulas.md) has this `KIND` | that formula |
| `find` gave clips, and one is the clip the beat before it uses | that one |
| `find` gave clips | number 1, or the next one that is right. Gintoki: skip the "Do not use" list in [real-clips](real-clips.md) |
| `NOTHING FITS`, and the lead is a hand or finger, or the verb is `cast`, and `WEAPON` is none | a recipe: step 3 |
| `NOTHING FITS`, anything else | stop. Report the row and "no clip fits" |

`find` prints `bring <clip>` under a clip this hero lacks. Bring only those you picked, in **one** line:
`tools/anim/move.sh <id> bring <clip> <clip>`. Each ends with `BROUGHT` or `FAILED`. `FAILED`: take the next
one of `find`. None left: stop, report "needs import: <clip>".
`bring` starts Godot. A clip name works with or without its folder (`Ani_StandBy` = `imported/Ani_StandBy`).

## Step 3. Only if a beat needs a recipe

`plan` writes it, named `<Name>_hand`; you never write poses. What it knows: [gestures](gestures.md).
A weapon in the hand: also [weapons](weapons.md).

## Step 4. Plan

```
tools/anim/move.sh <id> plan pipeline/<id>/forms/<Name>.form.md
```

Clip 1 of `find` is used for each beat. Another: add `--pick 2=3` (beat 2 of `find`, its
clip 3), once per beat. `--pick 2=recipe` makes a recipe.

It writes the join file and recipes. `MISSING`: stop, report that line.
New pick, or the form changed: run `plan` again with **all** your `--pick`s.
Check each part of it. Change only what breaks a line:

1. The first and last parts are the idle clip.
2. `clip` is the one you picked in step 2. Recipe parts have no `speed`. Leave every other key `plan` wrote
   (`legs`, `arms`, `weapons`, `at_home`...). A run is one clip twice.
3. `speed` and `blend`: leave what `plan` wrote; only a `FIX` line changes one. No `hold` value.
4. Swords are taken out or put away in that blend: `"swap": true`.

A Gintoki formula replaces the `parts` list and keeps its numbers.

## Step 5. Try

```
tools/anim/move.sh <id> try <Name> --moment <moment>
```

Bash timeout 600000. It prints `PASS` or `FAIL`, `FIX`, `LOOK` (doubts), `ANSWER` lines, the length (its own `PASS` or `FIX` line) and picture paths.

After a `FAIL`, fix **the first `FIX` line only**, try again. Copy the join file before each round; go back
if it gets worse. A `FIX` line about a recipe, or one that names no change: [symptoms](symptoms.md).

## Step 6. Look

Copy the `ANSWER` lines into the report. Open **all** pictures with Read,
after every try. Rows: front, side, what the player sees. `WEAPON` names a weapon and no picture shows it: stop and report,
don't judge the hit. Look only for:

1. A body part missing, bent backwards or stuck in another one.
2. Hair, cloth or a prop flying off.
3. A T-pose (arms straight out).
4. Each `MUST_READ_AS` and `MUST_NOT` point, one by one: "I see it in picture N" or "can't tell".

**"can't tell" never stops the work**: note it, go on. Only a clear "no" (an `ANSWER`
"no", or something you plainly see) uses a fix round. Do what its `FIX` or `LOOK` line says; none:
[symptoms](symptoms.md). Rounds used up: go back to the best version that said `PASS`, keep it,
list what is left. Stop without keeping only when no version said `PASS`. Never judge how it *feels*.

## Step 7. Keep it, then check the hit

```
tools/anim/move.sh <id> keep <Name>
```

`keep` prints lines for the skin. **Put them in the skin now**, nothing else (replace a line of the same `&"..."` name). A `buff` has no lines: leave the skin alone, skip `wire` and `watch`, report "buff: no slot yet".

Then do what its `HIT TIME` line says:

- **"from the form"** (a recipe or a finger strikes): measure and change nothing. Report "hit time from the form".
- A `vanish` row between the `strike` row and the first hit: the cut opens by itself. Do as for "from the form".
- **"planned N s"**: run the `detect_hits.sh` line it printed. It lists several stops of the limb: compare only the
  one nearest to N. Within 0.03 s: good. Measured later: lower `to` of the gather part by the difference; earlier: raise it (no gather
  part: report both times), then steps 5 to 7 again. A fix round. Never add `--write`.

Then `tools/anim/move.sh <id> reindex`, so `find` knows `custom/<Name>`.

## Step 8. Effects, sound, camera, face, props

```
tools/anim/move.sh <id> wire pipeline/<id>/forms/<Name>.form.md
tools/godot.sh headless --script res://tools/validate_content.gd
tools/anim/move.sh <id> watch pipeline/<id>/forms/<Name>.form.md
```

Never edit what `wire` wrote. `NOT IN THE GAME YET` rows "need game code". `WARN` lines only go in the report,
except `the game still plays ...` (`watch` then says `FAIL` with the same words): do step 7, then
`wire` again. Effects: [effects](effects.md).

`watch` films the real battle, no window (Bash timeout 600000). Open its picture, copy `ANSWER` lines.

- `PASS`: go on. Report `NOTE` lines; `NOT ASKED` is fine.
- `FAIL` without `NOT PASSED` (no film): `run wire first` means run `wire`; anything else, report.
- `FAIL  NOT PASSED`: do the **first `FIX` line**; none: the "Do this" of the first `CANNOT SAY` line (it blocks a
  `PASS`; if it only says look at a picture, report it and stop). For an `M` or `F` row: `form`, `wire`,
  `watch`. Else: `form`, `plan` (all `--pick`s), `try`, `keep`, `wire`, `watch`. A fix round.

A `FIX` that gives more than one way, or touches, glides or planted feet: [watch-fixes](watch-fixes.md).

## Step 9. Report, then stop

The row and the Result words of "Report" in [SKILL.md](../SKILL.md).

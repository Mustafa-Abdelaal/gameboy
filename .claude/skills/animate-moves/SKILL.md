---
name: animate-moves
description: Build a character's move from a filled-in move form (pipeline/<id>/forms/<Name>.form.md) with safe commands - check, plan, try, keep, wire, watch, report. Use for "animate this form", "build Alice's basic", "animate these moves". No form yet, only a sentence - use describe-move first.
---

# animate-moves

Do the steps in order: plan, try, look, `keep`, `wire`, `watch`. **Never invent a number.**

## Words

- **Clip**: one saved animation. **Beat**: one `A` row of the form (gather, wait, strike...).
- **Join file**: `pipeline/<id>/recipes/<Name>.move.json`, which plays pieces of clips in a row.
- **Part**: one piece in it. **Blend**: the smooth change into the next part. **Pop**: a visible jump.
- **Recipe**: a file of poses, `pipeline/<id>/recipes/<Name>_hand.json`.
- **Timeline**: the file that fires effects, sound and camera. **Skin**: `content/skins/<id>_default.tres`.
- **Needs game code**: the game cannot do it yet. Report, go on.
- `<id>` is the character's folder name. `<Name>` is the form's `MOVE:` line. `<moment>` is its `KIND:` line
  (`followup` becomes `light`; `buff` stays `buff`).

An idle or victory pose without a form: [idle](references/idle.md).

## Never

- Never build or save except with `tools/anim/move.sh`. `build_library.gd`, `join_clips.gd` and
  `tools/pipeline.sh` delete clips.
- Never run two `move.sh` or Godot commands at once. One moves to the background: wait for its notice.
- Never touch anything named `kiana`, a template, `tools/anim/recipes/` or another character's files.
  Never commit or push. Never change the form (one exception: a `FIX` line in step 8).
- Never type an effect size, colour or strength. Never decide left or right from a picture.

## Step 1. Check the form

No `assets/characters/<id>/<id>_model.tscn`: stop, report. `ls content/characters/<id>.tres content/moves/<id>_*.tres` finds
no files: do everything up to `keep`, then stop and report "<id> is not playable yet". Else:

```
tools/anim/move.sh <id> form pipeline/<id>/forms/<Name>.form.md
```

- No `FAIL` line: go on. `WARN` lines and `What the viewer sees` go in the report (never repair "more than 4 camera rows" when one is a face shot, or "no wait between gather and strike" on a swipe that misses). `GESTURE` lines say what a recipe beat becomes.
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
| no `A` row names a clip, the hero is Gintoki, and [gintoki-formulas](references/gintoki-formulas.md) has this `KIND` | that formula |
| `find` gave clips, and one is the clip the beat before it uses | that one |
| `find` gave clips | number 1, or the next one that is right. Gintoki: skip the "Do not use" list in [real-clips](references/real-clips.md) |
| `NOTHING FITS`, and the lead is a hand or finger, or the verb is `cast`, and `WEAPON` is none | a recipe: step 3 |
| `NOTHING FITS`, anything else | stop. Report the row and "no clip fits" |

`find` prints `bring <clip>` under a clip this hero lacks. Bring only those you picked, in **one** line:
`tools/anim/move.sh <id> bring <clip> <clip> <clip>`. Each ends with `BROUGHT` or `FAILED`. `FAILED`: take the next
one of `find`. None left: stop, report "needs import: <clip>".
`bring` starts Godot: `free -m` first. The form keeps the name `find` prints; a recipe calls it `imported/Shared_<folder>_<clip>`.

## Step 3. Only if a beat needs a recipe

`plan` writes it, named `<Name>_hand`; you never write poses. What it knows: [gestures](references/gestures.md).
A weapon in the hand: also [weapons](references/weapons.md).

## Step 4. Plan

```
tools/anim/move.sh <id> plan pipeline/<id>/forms/<Name>.form.md
```

It takes clip 1 of `find` for each beat. Another: add `--pick 2=3` (beat 2 of `find`, its
clip 3), once per beat. `--pick 2=recipe` makes a recipe.

It writes the join file and recipes. `MISSING`: stop, report that line.
New pick, or the form changed: run `plan` again with **all** your `--pick`s.
Check each part of it. Change only what breaks a line:

1. The first and last parts are the idle clip.
2. `clip` is the one you picked in step 2. Recipe parts have no `speed`. Leave every other key `plan` wrote
   (`legs`, `arms`, `weapons`, `at_home`...). A run is one clip twice: leave it.
3. `speed` is 0.85 to 1.3. Two exceptions: a `wait` or `hold` part is 0.3 to 0.4, and the strike part of
   a recorded free clip (`Stock_`, `Mix_`) is 3 (2.5 to 4 allowed).
4. No `hold` value. Use the slow part of line 3.
5. `blend`: leave what `plan` wrote; change it only for a pop (step 5).
6. Swords are taken out or put away in that blend: `"swap": true`.

A Gintoki formula replaces the `parts` list and keeps its numbers.

## Step 5. Try

```
tools/anim/move.sh <id> try <Name> --moment <moment>
```

Bash timeout 600000. It prints `PASS` or `FAIL`, `FIX` lines (must fix), `LOOK`
lines (doubts), `ANSWER` lines, the length and picture paths.

After a `FAIL`, fix **the first `FIX` line only**, try again: one **fix round**. You have 3.
Copy the join file and recipes before each round; go back if it gets worse.

| The `FIX` line is about | Do this |
|---|---|
| a pop, "change to/from" | move `to` of the part before it 0.1 s earlier; second time, `blend` +0.1 (at most 0.6) |
| "strike too slow" | strike part `speed` +0.2 for a game clip (at most 1.3), +0.5 for a recorded one (at most 4). A recipe has no `speed`: [symptoms](references/symptoms.md) |
| "no wind-up" | start the gather part 0.1 s earlier. One recipe for the whole gesture has none: [symptoms](references/symptoms.md) |
| "not a recipe", clip not found | spelling; if right, use the next clip `find` gave for that beat |
| memory, or exit code 2 | wait for other work to end, run it once more, then report |
| body, foot, elbow, knee, wrist, or anything else | [symptoms](references/symptoms.md); not there: stop, report the line |

**The length** must be within 10% of the form (last `A` frame minus first, divided by 60). If not:
change `to` of the settle part, never the strike.

## Step 6. Look

Copy the `ANSWER` lines into the report; do not judge them again. Open **all** pictures with Read,
after every try. Rows: front, side, what the player sees. `WEAPON` names a weapon and no picture shows it: stop and report,
don't judge the hit. Look only for:

1. A body part missing, bent backwards or stuck in another one.
2. Hair, cloth or a prop flying off.
3. A T-pose (arms straight out).
4. Each `MUST_READ_AS` and `MUST_NOT` point, one by one: "I see it in picture N" or "can't tell".

**"can't tell" never stops the work**: note it, go on. Only a clear "no" (an `ANSWER`
"no", or something you plainly see) uses a fix round. Do what its `FIX` or `LOOK` line says; none:
[symptoms](references/symptoms.md). After round 3, go back to the best version that said `PASS`, keep it,
list what is left. Stop without keeping only when no version said `PASS`. Never judge how it *feels*.

## Step 7. Keep it, then check the hit

```
tools/anim/move.sh <id> keep <Name>
```

`keep` prints lines for the skin. **Put them in the skin now**, nothing else: without them
the old clip keeps playing (replace an old line of the same `&"..."` name). A `buff` has no lines: leave the skin alone, skip `wire` and `watch`, report "buff: no slot yet".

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
`wire` again. Effects: [effects](references/effects.md).

`watch` films the real battle, no window (`free -m` first, Bash timeout 600000). Open its picture, copy `ANSWER` lines.

- `PASS`: go on. Report `NOTE` lines; `NOT ASKED` is fine.
- `FAIL` (no film): `run wire first` means run `wire`; anything else, report.
- `NOT PASSED`: do the **first `FIX` line**; none: the "Do this" of the first `CANNOT SAY` line (it blocks a
  `PASS`; if it only says look at a picture, report it and stop). For an `M` or `F` row: `form`, `wire`,
  `watch`. Else: `form`, `plan` (all `--pick`s), `try`, `keep`, `wire`, `watch`. At most 3 rounds, then report.

| `FIX` about (else do what it says) | Change first |
|---|---|
| reaches the enemy | `wire` again; still no: do what the line says |
| touches | hidden: end the `vanish` row before the hit. Else in this order: 1. the line prints clip seconds: write those in the `A` rows; 2. it prints metres: move hero x in that hit's `G` row that far toward enemy x (never nearer than 0.8); 3. still no: another `--pick` for the strike |
| glides on his feet | run on until 0.6 m before his place (`G` row at the end of `run`), then one `step` row of 10 to 12 frames |
| whole hero in the picture | the `M` row at the hit: the words the line gives |
| planted feet | he turns or changes stance in that row: feet `step_R`/`step_L`. Else same hero x in its `G` rows. The line names every such row: change all at once |
| home and idle | last `G` row hero x 0.0, last `A` row `ready` |

## Step 9. Report, then stop

One table row: move; moment and length; clip or recipe per beat; fix rounds; result; hit time planned /
measured; rows that need game code; ANSWER, FIX, NOTE and CANNOT SAY lines, rows changed, can't tell, WARN and LOOK left.

**Result** is one of: `kept`, `kept, watch NOT PASSED`, `no PASS`, `no clip fits`, `form has a FAIL`.
End with: "Watch it with `tools/viewer.sh <id>`, Animations tab." Do not run `tools/verify.sh`.

A whole move: [worked-example](references/worked-example.md).

---
name: animate-moves
description: Build a character's move from a filled-in move form (pipeline/<id>/forms/<Name>.form.md) with safe commands a small model can follow - check, find clips, plan, try, look, keep, add effects and sound, report. Use for "animate this form", "build Alice's basic", "animate these moves". No form yet, only a sentence - use describe-move first.
---

# animate-moves

Do the steps in order. **Never invent a number.**

## Words

- **Clip**: one saved animation. **Beat**: one `A` row of the form (gather, wait, strike...).
- **Join file**: `pipeline/<id>/recipes/<Name>.move.json`, which plays pieces of clips in a row.
- **Part**: one piece in it. **Blend**: the smooth change into the next part. **Pop**: a visible jump.
- **Recipe**: a file of poses, `pipeline/<id>/recipes/<Name>_hand.json`.
- **Timeline**: the file that fires effects, sound and camera. **Skin**: `content/skins/<id>_default.tres`.
- **Needs game code**: the game cannot do it yet. Report, go on.
- `<id>` is the character's folder name. `<Name>` is the form's `MOVE:` line. `<moment>` is its `KIND:` line
  (`followup` becomes `light`; `buff` stays `buff`).

An idle or victory pose without a form: follow [idle](references/idle.md) instead.

## Never

- Never build or save except with `tools/anim/move.sh`. `build_library.gd`, `join_clips.gd` and
  `tools/pipeline.sh` delete clips.
- Never run two `move.sh` or Godot commands at once. One moves to the background: wait for its notice.
- Never touch anything named `kiana`, a template, `tools/anim/recipes/` or another character's files.
  Never commit or push. Never change the form (one exception: a `FIX` line in step 8).
- Never type an effect size, colour or strength. Never decide left or right from a picture.

## Step 1. Check the form

No `assets/characters/<id>/<id>_model.tscn`: stop, report. Else:

```
tools/anim/move.sh <id> form pipeline/<id>/forms/<Name>.form.md
```

- No `FAIL` line: go on. `WARN` lines and `What the viewer sees` go in the report. `GESTURE` lines say what a recipe beat becomes.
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
| it is `wait` or `hold` | the clip of the beat before it, played slowly (step 4) |
| its last field names a clip | that clip |
| the character is Gintoki and [gintoki-formulas](references/gintoki-formulas.md) has this move | that formula |
| `find` gave clips, and one is the clip the beat before it uses | that one |
| `find` gave clips | number 1, or the next one that is right. Gintoki: skip the "Do not use" list in [real-clips](references/real-clips.md) |
| `NOTHING FITS`, and the lead is a hand or finger, or the verb is `cast`, and `WEAPON` is none | a recipe: step 3 |
| `NOTHING FITS`, anything else | stop. Report the row and "no clip fits" |

`find` prints `bring <clip>` under a clip this hero lacks. Bring all you need in **one** line:
`tools/anim/move.sh <id> bring <clip> <clip> <clip>`. Each ends with `BROUGHT` or `FAILED`. `FAILED`: take the next
one of `find`. None left: stop, report "needs import: <clip>".

Clips only move the body. `wire` makes hero and enemy run, fly and hide.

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
New pick, or the form changed: run `plan` again with **all** your `--pick`s. It replaces old files (`REPLACED` says where the copy is).
Check each part of it. Change only what breaks a line:

1. The first and last parts are the idle clip.
2. `clip` is the one you picked in step 2. Recipe parts have no `speed`. Leave every other key `plan` wrote
   (`legs`, `arms`, `weapons`, `at_home`...). A run is one clip twice: leave it.
3. `speed` is 0.85 to 1.3. Two exceptions: a `wait` or `hold` part is 0.3 to 0.4, and the strike part of
   a recorded free clip (`Stock_`, `Mix_`) is 3 (2.5 to 4 allowed, untested).
4. No `hold` value: a frozen body looks dead. Use the slow part of line 3.
5. `blend` is on the list in [joining](references/joining.md). Two pieces of the same clip: about `0`.
6. Swords are taken out or put away in that blend: `"swap": true`.

A Gintoki formula replaces the whole `parts` list and keeps its own numbers.

## Step 5. Try

```
tools/anim/move.sh <id> try <Name> --moment <moment>
```

About 1 minute: Bash timeout 600000. It prints `PASS` or `FAIL`, `FIX` lines (must fix), `LOOK`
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
after every try. Rows: front, side, what the player sees. Look only for:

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
the game never plays the clip. A `buff` has no lines: leave the skin alone, skip `wire` and `watch`, report "buff: no slot yet".

Then do what its `HIT TIME` line says:

- **"from the form"** (a recipe or a finger strikes): measure nothing, change nothing. Report "hit time from the form".
- **"planned N s"**: run the `detect_hits.sh` line it printed. It lists several stops of the limb: compare only the
  one nearest to N. Within 0.03 s: good. If not: change `to` of the gather part by the difference (no gather
  part: report both times), then steps 5 to 7 again. A fix round. Never add `--write`.

Then `tools/anim/move.sh <id> reindex`, so `find` knows `custom/<Name>`.

## Step 8. Effects, sound, camera, face, props

```
tools/anim/move.sh <id> wire pipeline/<id>/forms/<Name>.form.md
tools/godot.sh headless --script res://tools/validate_content.gd
tools/anim/move.sh <id> watch pipeline/<id>/forms/<Name>.form.md
```

Never edit what `wire` wrote. `NOT IN THE GAME YET` rows "need game code". `WARN  the sound ...`: that sound does
not exist, report it. Reaction shots, soot, several hits, the arena's jolt: all from the form. The rest: [effects](references/effects.md).

`watch` plays the move in the real battle, no window. Open its picture, copy its `ANSWER` lines.

- `PASS`: go on. `NOTE` lines go in the report, nothing else.
- `NOT PASSED`: do the **first `FIX` line**. It names one `M` row and what to write there: change only that row,
  run `form`, `wire` and `watch` again. At most 3 rounds, then report the `FIX` lines left.

## Step 9. Report, then stop

One table row: move; moment and length; clip or recipe per beat; fix rounds; result; hit time planned /
measured; rows that need game code; ANSWER, FIX and NOTE lines, `M` rows changed, can't tell, WARN and LOOK left.

**Result** is one of: `kept`, `no PASS`, `no clip fits`, `form has a FAIL`.
End with: "Watch it with `tools/viewer.sh <id>`, Animations tab." Do not run `tools/verify.sh`.

A whole move: [worked-example](references/worked-example.md).

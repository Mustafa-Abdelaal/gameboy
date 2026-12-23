---
name: animate-moves
description: Build a character's move from a filled-in move form (pipeline/<id>/forms/<Name>.form.md) with safe commands a small model can follow - check, find clips, plan, try, look, keep, add effects and sound, report. Use for "animate this form", "build Alice's basic", "animate these moves". No form yet, only a sentence - use describe-move first.
---

# animate-moves

You turn one **move form** into an animation. The form holds every decision. Do the steps in order. **Never invent a number**: copy it from the form, a command or the file a step names.

## Words

- **Clip**: one saved animation. **Beat**: one `A` row of the form (gather, wait, strike...).
- **Join file**: `pipeline/<id>/recipes/<Name>.move.json`, which plays pieces of clips in a row.
- **Part**: one piece in it. **Blend**: the smooth change into the next part. **Pop**: a visible jump.
- **Recipe**: a small file of poses, `pipeline/<id>/recipes/<Name>_hand.json`.
- **Timeline**: the file that fires effects, sound and camera. **Skin**: `content/skins/<id>_default.tres`.
- **Needs game code**: the game cannot do this yet. Report the row and go on.
- `<id>` is the character's folder name. `<Name>` is the form's `MOVE:` line. `<moment>` is its `KIND:` line
  (`followup` becomes `light`).

No form, but an idle or a victory pose: open [idle](references/idle.md) instead of these steps.

## Never

- Never build or save except with `tools/anim/move.sh`. `build_library.gd`, `join_clips.gd` and
  `tools/pipeline.sh` delete clips.
- Never run two `move.sh` or Godot commands at once. One moves to the background: wait for its notice.
- Never touch anything named `kiana`, a template, `tools/anim/recipes/` or another character's files.
  Never change the form, commit, or push.
- Never type an effect size, colour or strength. Never decide left or right from a picture.
- Never write a whole attack by hand.

## Step 1. Check the form

Check that `assets/characters/<id>/<id>_model.tscn` exists. If not, stop and report. Then run:

```
tools/anim/move.sh <id> form pipeline/<id>/forms/<Name>.form.md
```

- No `FAIL` line: go on. `WARN` lines go in the report.
- Any `FAIL` line: stop. Report the line. The form's writer fixes it, not you.
- `KIND` is `ultimate`: stop. Another skill does those.

## Step 2. Pick a clip for each beat

```
tools/anim/move.sh <id> find pipeline/<id>/forms/<Name>.form.md
```

For each `A` row, use the **first** line of this table that is true:

| The beat | Use |
|---|---|
| it is `ready`, `settle` or `home` | the skin's idle clip (`anim_idle` in the skin) |
| it is `vanish` | no clip. Needs game code: report it |
| its last field names a recipe ("recipe", "recipe, held") | a recipe: step 3 |
| it is `wait` or `hold` | the clip of the beat before it, played slowly (step 4) |
| its last field names a clip | that clip |
| the character is Gintoki and [gintoki-formulas](references/gintoki-formulas.md) has this move | that formula |
| `find` gave clips, and one is the clip the beat before it uses | that one |
| `find` gave clips | number 1, or the next one that is right. Gintoki: skip the "Do not use" list in [real-clips](references/real-clips.md) |
| `NOTHING FITS`, and the lead is a hand or finger, or the verb is `cast`, and `WEAPON` is none | a recipe: step 3 |
| `NOTHING FITS`, anything else | stop. Report the row and "no clip fits" |

`move.sh` later says a clip is not found: it belongs to another hero. Take the next one. None left: stop,
report "needs import: <clip>".

**A body that dodges, flies, falls or is launched, and a hero who leaves the floor or hides:** these rows
start with a name such as `H_LAUNCH_HIGH`, or have feet `off_floor` or `hidden`. Animate the hero's poses in
place and report the row as "needs game code: <name>", unless a page in `docs/animation/` says that name
works. The names: [two-bodies](references/two-bodies.md).

## Step 3. Only if a beat needs a recipe

`plan` writes it, named `<Name>_hand`. [gestures](references/gestures.md) lists what it knows.
A weapon in the hand: also [weapons](references/weapons.md).

## Step 4. Plan

```
tools/anim/move.sh <id> plan pipeline/<id>/forms/<Name>.form.md
```

It takes clip 1 of `find` for each beat. You picked another: add `--pick 2=3` (beat 2 of `find`, its
clip 3), once per beat. `--pick 2=recipe` makes a recipe.

It writes the join file and recipes, and prints the effect and sound frames. **Keep that printout for
step 8.** `MISSING`: stop, report "gesture missing". `KEPT`: an older file stayed.
New pick since? Copy the printed `parts` into the join file.
Open the join file and check each part against this list. Change only what breaks a line:

1. The first and last parts are the idle clip.
2. `clip` is the one you picked in step 2. Recipe parts have no `speed`; keep their `"legs"`.
3. `speed` is 0.85 to 1.3. Two exceptions: a `wait` or `hold` part is 0.3 to 0.4, and the strike part of
   a recorded free clip (`Stock_`, `Mix_`) is 3 (2.5 to 4 allowed, untested).
4. No `hold` value: a frozen body looks dead. Use the slow part of line 3.
5. `blend` is on the list in [joining](references/joining.md). Two pieces of the same clip: about `0`.
6. Swords are taken out or put away in that blend: `"swap": true`.

A Gintoki formula replaces the whole `parts` list and keeps its own numbers.

An error not named on this page: report its last 5 lines and stop.

## Step 5. Try

```
tools/anim/move.sh <id> try <Name> --moment <moment>
```

It takes about 1 minute: use a Bash timeout of 600000. It prints `PASS` or `FAIL`, `FIX` lines (must fix),
`LOOK` lines (check in the pictures), the length, the pose at the
end of each beat, and two or three picture paths.

After a `FAIL`, fix **the first `FIX` line only**, then try again. That is one **fix round**. You have 3.
Keep a copy of the join file before each round; go back to it if the round makes things worse.

| The `FIX` line is about | Do this |
|---|---|
| a pop, "change to/from" | move `to` of the part before it 0.1 s earlier; second time, `blend` +0.1 (at most 0.6) |
| "strike too slow" | strike part `speed` +0.2 for a game clip (at most 1.3), +0.5 for a recorded one (at most 4) |
| "no wind-up" | start the gather part 0.1 s earlier in its clip |
| "not a recipe", clip not found | spelling; if right, use the next clip `find` gave for that beat |
| memory, or exit code 2 | wait for other work to end, run it once more, then report |
| body, foot, elbow, knee, wrist, or anything else | [symptoms](references/symptoms.md); not there: stop, report the line |

**The length** must be within 10% of the form (last `A` frame minus first, divided by 60). If not:
change `to` of the settle part, never the strike.

## Step 6. Look

Open **all** pictures with Read, after every try. In each, the top row is the front, the bottom row the
side. Write one line per row: where the hands are and what changes. Then answer yes or no:

1. Does it start and end standing like the idle?
2. Does something pull back before the strike?
3. Do the chest and hips change too, not only one arm? (A gesture may be arm only.)
4. Is the face clear of arms and weapons?
5. Are the feet on the floor when the form says `planted`?
6. Are arms and weapons outside the body, and is the weapon in the hand?
7. Can you see each `MUST_READ_AS` point the body can show? And no `MUST_NOT`?

Any "no": find it in [symptoms](references/symptoms.md) and use one fix round. After round 3 with a
"no" or a `FAIL` left: do not keep it. Report "needs the owner". Never judge how it *feels*.

## Step 7. Keep it, then check the hit

After `PASS` and seven good answers:

```
tools/anim/move.sh <id> keep <Name>
tools/anim/detect_hits.sh assets/characters/<id>/<id>_model.tscn <Name> --lib=assets/characters/<id>/<id>_anims.res
```

`keep` prints lines for the skin: change only those. `detect_hits.sh` prints when the limb
stops, in seconds. The planned time: (frame of the `C` row minus first `A` frame) / 60.
Use the `C` row with kind `release` if there is one, else `hit`.

- Within 0.03 s: good. If not: change `to` of the gather part by the difference, then steps 5 to 7 again.
  That is a fix round.
- A small finger or wrist move may print nothing. Write "not measured" in the report.
- Never add `--write`.

Then `tools/anim/move.sh <id> reindex`: `find` can then offer `custom/<Name>`.

## Step 8. Effects, sound, camera, face, props

Open [effects](references/effects.md) and follow it, with the frames `plan` printed. "Needs game code" rows go in the report. Then run:

```
tools/godot.sh headless --script res://tools/validate_content.gd
```

It must end without errors. An error names your file: correct it.

## Step 9. Report, then stop

| Move | Moment and length | Clip or recipe per beat | Fix rounds | Result | Hit time: planned / measured | Rows that need game code | Picture lines, WARN and LOOK left |
|---|---|---|---|---|---|---|---|

**Result** is one of: `kept`, `needs the owner`, `no clip fits`, `form has a FAIL`.
End with: "Watch it with `tools/viewer.sh <id>`, Animations tab." The main session runs
`tools/verify.sh`, not you.

One whole move, form to report: [worked-example](references/worked-example.md).

---
name: animate-ultimate
description: Build a character's cinematic ultimate (5 to 8 seconds, one big hit) from a filled shot card - check what must exist, build a grey version (body, camera, timing), then impact, effects, surroundings and sound, with a check after every step. Written for a small model. Use for "build Alice's ultimate", "animate this ultimate", "make the ultimate cinematic". No filled card yet - a stronger model fills one with the owner first (references/card.md). Basic, light and heavy moves use animate-moves.
---

# animate-ultimate

You turn one **shot card** into an ultimate that plays in the game. The card holds every decision.
Run everything from the repo root. Do the steps in order. After each: check, then go on. **Never invent a number.** Copy it from the
card, from a table a step names, or from what a command prints.

## Words

- **Card**: `pipeline/<id>/forms/<Name>.form.md`. `<id>` = hero's folder name, `<Name>` = its `MOVE:` line.
- **Shot**: one unbroken piece of picture. **Cut**: the jump to the next one.
- **Frame 0**: the main hit. 60 frames a second; before the hit is negative.
- **First frame**: the smallest number in the card's `A` rows, like -246.
- **Cue**: a line that says "at this frame, do this". **Timeline**: the file that holds the cues.
- **Clip**: one saved body animation. **Grey version**: body, camera and timing, no effects.

## Never

- Never change the card, a combat number in `content/moves/`, or a file of another character.
- Never touch `game/battle/flash_limiter.gd`: it protects players with epilepsy.
- Never write game code or make a missing prop yourself. Report it.
- Never replace something missing by something similar.
- Never run two Godot commands at once; never poll or restart one that is running. Long ones: Bash
  timeout 600000, or background, then wait for the notice.
- Never commit. Never open a game window. Never say whether it *feels* good: the owner does.

## Step 1. Is everything there?

Read the card. For every `B` row, look for its file with `ls`, or for the word it names with `grep`. "Build
list" means `docs/animation/cinematic-build-list.md`: the entry must be marked **done**.
A row about a number (like `hits = 1`): open the file and compare.

- All there: go on.
- Something missing: **stop**. Report each missing name and which step needs it.
- Only if your brief says "grey only": just the rows marked `grey` must exist; do steps 2 to 6, then 12.

## Step 2. Check the card

```
python3 -I -c "import sys;sys.path.insert(0,'tools/anim');import check_form as c;[print('\n'.join(c.check(t))) for t in c.forms(sys.argv[1])]" pipeline/<id>/forms/<Name>.form.md
```

Pass: it prints a line with the length and no `FAIL`. No output at all is a fail: the card has no form block.
Then open [checks](references/checks.md), part "On the card", and go through the `S` rows by hand.
A limit is broken and no `X` row excuses it: stop and report the row. You don't repair cards.

## Step 3. Copy the old state

Run `mkdir -p pipeline/<id>/work/before`. Copy the skin file (`content/skins/<id>_default.tres`), `content/presentation/camera/camera_rig.tres` and,
if they exist, the `<id>_ultimate.tres` files in `timelines/` and `fx_schedules/`
(both in `content/presentation/`) there. Pass: `ls` shows them.
If a later step makes things worse, go back to your last good copy.

## Step 4. Body

Follow steps 2 to 7 of `.claude/skills/animate-moves/SKILL.md` with this card and `--moment ultimate`. Its line
"KIND is ultimate: stop" does not count here. Exception: a `B` row names the
clip `custom/<Name>`. Then somebody made it already: write "clip from the B row" as proof and go to step 5.
An `A` row says `to build` and no such `B` row exists: stop and report it.
If `tools/anim/move.sh` does not know `form`, `find` or `plan`, stop and report it.

Pass: `move.sh ... try` prints `PASS`, and the clip's length is within 10% of the card.

## Step 5. Camera

1. Open [shots](references/shots.md) and part 1 of [wiring](references/wiring.md). Write
   `pipeline/<id>/work/ult_shots.json`, one entry per `S` row.
   Slow parts and eases: [speed](references/speed.md).
2. Run:

```
python3 -I docs/research/animation/results/F02-scripts/shotlist_to_move.py pipeline/<id>/work/ult_shots.json content/presentation/camera/moves/<id>_ult.tres
python3 -I docs/research/animation/results/F02-scripts/lint_camera.py content/presentation/camera/moves/<id>_ult.tres
```

3. Add the move to the camera rig (wiring, part 1).

Pass: the number of frames printed = start of the `game idle` row minus the first frame. No `problem:` line.
From the second command only lines that [checks](references/checks.md) allows.

## Step 6. Timing, then look at the grey version

Write the timeline and the skin line (wiring, part 2), only the cues marked step 6. Then:

```
tools/godot.sh headless --script res://tools/validate_content.gd
tools/move_frames.sh pipeline/<id>/work/grey <id> ultimate <length> 6
```

`<length>` = card length / 2, plus 60. The pictures count 30 a second. The first picture that shows shot 1 is the
first card frame; each picture after it is 12 card frames later (up to 12 off, no finer).
Open `sheet.png` there with Read, and the
full picture nearest the middle of each shot. Write one line per shot:
what you see, and **where hero and enemies are**. Pass, all yes:

1. No error from the first command?
2. Every shot of the card is there, in order?
3. Hero and enemies sit where the `S` row says?
4. Eyes, hands and feet are not cut off by accident?
5. The hero stands in no T-pose (arms straight out) and nothing passes through the camera?
6. Bars and buttons are hidden, and back at the end?

A "no": find it in [failures](references/failures.md), fix **one** thing, run again. Three tries per step,
then stop and report. "Grey only" ends here. Otherwise copy the good files to `pipeline/<id>/work/grey_ok/`.

## Step 7. Impact

Open [impact](references/impact.md). Add the cues of the card's level. Pass: `validate_content` is clean, and
in new pictures (step 6 command, folder `impact`) the enemy reacts in the first picture after the hit.

## Step 8. Effects

Open part 3 of [wiring](references/wiring.md). One entry for each `V` and `P` row whose thing is marked `effects` or is on the
shelf (`content/presentation/fx_presets/`). Add them **one at a time**, in card order, then the `fx_schedule` cue.
Pass: `validate_content` is clean; in new pictures (folder `effects`) each effect is seen at its frame, and
the hero's face and hands stay visible except in the flash.

## Step 9. Surroundings

Open [surroundings](references/surroundings.md). Add the `W` rows and the remaining `P` and `V` rows to the
schedule. Pass: new pictures (folder `world`) show each change, and the last one looks like the arena before the move.

## Step 10. Sound

Open [sound](references/sound.md). One cue for each sound in the card's `C` row and `B` rows marked `sound`. Its frame
is the frame of the thing you hear. Pass:
`python3 -I docs/research/animation/results/F05-scripts/sync_check.py <id>_ultimate` prints no line about a sound off its frame.

## Step 11. Final checks

Run every "script exists" line under "On captured frames" in [checks](references/checks.md), except `verify.sh`.
Then the six questions of step 6 once more on new pictures (folder `final`), plus: 7. Can you see
each `MUST_READ_AS` point, and no `MUST_NOT`? A fail: [failures](references/failures.md), one fix, three tries.

## Step 12. Report, then stop

Every row needs proof: a printed line or a picture path. "Looks fine" is no proof. A step not done: "not done" and why.

| Step | Result (pass, fail, not done) | Proof | Tries |
|---|---|---|---|

Under it: files changed; the shot lines you wrote in step 6; everything missing; checks done "by hand"; WARN lines;
and "The owner still has to judge the feel".

A finished card to compare with: [worked-example-alice](references/worked-example-alice.md).
For the card's writer only: [card](references/card.md), [templates](references/templates.md).

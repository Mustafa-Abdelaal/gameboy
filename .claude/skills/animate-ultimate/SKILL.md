---
name: animate-ultimate
description: Build a character's cinematic ultimate (5 to 8 seconds, up to 11 if the owner says so, one big hit) from a filled shot card with six commands - check the card, make the body clip, wire everything into the game, film it in the real battle, fix what the film test says no to. Written for a small model. Use for "build Alice's ultimate", "animate this ultimate", "make the ultimate cinematic". No filled card yet - a stronger model fills one with the owner first (references/card.md). Basic, light and heavy moves use animate-moves.
---

# animate-ultimate

**First read `docs/animation/flow-and-impact.md`** (why our ultimates looked like slideshows, the six rules, what earlier moves taught us, how to
let Gemini watch the film). Where it and this skill disagree, that page wins. Add your lessons to it before you finish.

A **shot card** holds every decision about one ultimate. You turn it into a move that plays in the game.
The commands write all game files. **You never type a number into a game file.**
Run everything from the repo root, one step at a time.

## Words

- **Card**: `pipeline/<id>/forms/<Name>.form.md`. `<id>` = the hero's folder name, `<Name>` = the card's `MOVE:` line.
- **Shot**: one unbroken piece of picture (an `S` row). **Cut**: the jump to the next one.
- **Frame 0**: the main hit. 60 frames a second, as the viewer sees them; before the hit is negative.
- **Clip**: one saved body animation. **Set**: scenery that unfolds around the fight. **Prop**: a thing, like a book.
- **Grey version**: body, camera and timing work; some art or effects are still missing.

## Before the card: does the body move while the camera looks?

This was the hidden reason Welt's ultimate looked like a slideshow, and no command here checks it. Star Rail's long clip
(`Ani_Skill03_Full`) holds the body still for seconds and acts after the picture has already cut away.

- First list the hero's own animation files, so a real one is not passed over: `pipeline/<id>/clips_all.md` (Star Rail heroes), the
  packs in `inbox/`, the index of all clips once it exists (`tools/anim/find_clip.sh`), and the mod-site scout's list once it exists
  (`reports/morning/<date>/mod_scout/index.html`). Poses typed by hand only where no clip has the action, and only for Welt, Madara,
  Archer and Alice (hand-made moves cost the most).
- Measure first: play each clip headless and print how fast the hands and the head move, every tenth of a second.
- A shot whose body speed is about zero needs another clip. The short ones (`Ani_Skill02`, `Ani_Skill03`,
  `Ani_Skill03_End`) are the same acting in pieces: one `clip` cue per shot puts each action where it is seen. A `clip` cue may
  also start between the two hits (scope FIRST_HIT). The effects of the blow itself go in their own schedule with scope LAST_HIT,
  never on the move's own clock: the real hit comes a little earlier or later than planned, and the blast then misses it.
- A `clip` cue's `amount` is its pace. A second cue for the same clip changes only the pace: fast in, slow while he loads, fast out.
- A recorded camera linked to a clip in the skin (`clip_cameras`) takes the picture away from your own cameras. Take the link
  out when the owner's film has no such shot.

## The six commands

| Command | What it does |
|---|---|
| `tools/ult/ult.sh <id> card` | checks every row. Each `FAIL` line says how to fix it |
| `tools/ult/ult.sh <id> body` | makes the body clip from the `A` rows, checks it, saves it, puts it into the skin |
| `tools/ult/ult.sh <id> camera` | shows the camera the `S` rows make (`wire` does this too) |
| `tools/ult/ult.sh <id> wire` | writes camera, timeline, effects, sounds, light and the skin's lines. Safe to run again |
| `tools/ult/ult.sh <id> watch` | plays it in the real battle, unseen, answers yes or no, and saves pictures. About 5 minutes; `--shots=3,4` films only those shots, in about half the time |
| `tools/ult/ult.sh <id> unwire` | puts everything back as it was before the first `wire` |

## Never

- Never edit a file `wire` writes: the next `wire` overwrites it. Change the card, then run `wire`. The one exception: `content/lighting/<id>_ultimate.tres`.
- Never change a combat number in `content/moves/`, another hero's files, or `game/battle/flash_limiter.gd`
  (it protects players with epilepsy).
- Never edit the join file `pipeline/<id>/recipes/<Name>.move.json`, unless the `FIX` of a `STOP` or `FAIL` names it.
- Never write game code and never build a missing prop, set or effect. Report it.
- Never swap something missing for something similar.
- Never run two Godot commands at once. `watch`: start it in the background and wait for the notice.
- In a work folder, commit as `docs/helper-brief.md` says; in the main folder, do not commit unless told. Never open a game window. Never say whether it *feels* good: the owner does.

## Step 1. Check the card

```
tools/ult/ult.sh <id> card
```

- `ls content/characters/<id>.tres content/moves/<id>_*.tres` finds no files: do only `card` and `body`, then report "<id> is not playable yet".
- `PASS`: go on. Read the `WARN` lines: they name what does not exist yet. `WARN` lines with `body clip` go away in step 2.
- `FAIL`: the line names the row and the fix. A wrong word, a hole between two rows, a missing end: fix it.
  A fix that changes **what the viewer sees** (another shot, another order, a longer move): stop and report.
- A missing prop, set or effect: go on only if your brief says "grey version". Otherwise stop and report.
- **A `FIX` that says what to change: do it as written. A `FAIL`, `STOP` or `no` without one: stop and report it.** This holds in every step.
- Never write an `X` row (an exception to a limit). Only the owner's words allow one.

## Step 2. Make the body clip

```
tools/ult/ult.sh <id> body
```

It reads the A rows, fetches the clips they name, joins them, checks the result, saves it and writes the line into the skin.
About 2 minutes. `body --dry-run` only shows the plan and writes nothing into the game.
`body --fresh` throws your changes of the join file away and plans again from the card.

- `PASS`: **the clip is finished.** Open the pictures it names with Read, then step 3. Report only something plainly broken
  in a picture: a body part missing or bent backwards, a T-pose, a prop flying off. Change nothing for `LOOK` lines or your own taste.
- `STOP`: the line names the next action. Do that one thing, then run `body` again.
- `WAIT memory` (exit code 3): the computer is short of memory. Wait a minute, run it again. Never close other programs.
- A picture is broken: report the A row and what you see. Never pick another clip: the card's writer does that.

At most three tries. Still `STOP`: report it. `wire` still works, with the hero's old clip (grey version).
A hero who floats: the same command. [floating](references/floating.md) says which rows it knows.

## Step 3. Wire it

```
tools/ult/ult.sh <id> wire
tools/godot.sh headless --script res://tools/validate_content.gd
```

Pass: no `FAIL`, and the second command names no error. A line about something left out goes in your report.

## Step 4. Film it

```
tools/ult/ult.sh <id> watch
```

It prints one line per question, for each shot: is the hero where the card says, are the enemies, are eyes, hands
and feet in the picture, is anything in front of the face, does the camera jump. Then for the whole move: hit on
time, bars hidden and back, flashes safe for the eyes, arena the same as before.

At the end it prints one `PICTURE shot N: <path> LOOK FOR: ...` line per shot and one `PICTURE blow:` line.
Open those files **one by one** with Read. Each shows one shot (start, middle, end) under its own `LOOK FOR` sentence.
Compare it with that sentence only (and, in the blow's picture, that hit effects come off the enemy where it was hit, not out of open
air, which looks random). A sheet that puts ours beside a reference shows this hero's own body from a matching angle, with a body row
(head, elbows, feet) at matching moments, or a wrong head or arm passes. Write one line per file: `shot N: I see ..., as LOOK FOR says` or `shot N: doubt: ...`.
A doubt is anything odd: not what the sentence says, a stiff pose, arms straight out, a prop missing or upside down.
After all files, write one line for each `MUST_READ_AS` point and each `MUST_NOT` of the card.
**Doubts go into the report. They never change the result word and never start a fix round.**
`SHEET` is the same pictures on one page, for people: skip it.

Too small to judge: `tools/ult/ult.sh <id> watch --frames=-142,-30,2` saves those card frames bigger.

**Film sizes.** Look at stills (pictures taken from a clip, `tools/anim/sheet.sh`) for review rounds; film once, at the end of the run.
`watch` already films small; run it as written. Any other film you make for a review round (for the video judge, or to
check nothing is broken) is small too: put `FILM_SIZE=small` in front (960x540, 30 pictures a second), for example
`FILM_SIZE=small HEAVY_WAIT=3000 tools/heavy.sh tools/move_video.sh <abs>.avi <id> ultimate 1.0 16`. Only the final film for the owner in
`reports/morning/<date>/` is full size: the same command without `FILM_SIZE=small`, made once, after the last round.

## Step 5. Fix, then film again (only after a `no`)

Do what its `FIX` line says; no fix there: look in [failures](references/failures.md).
Change the card row, run `card`, `body` (only if an A row changed), `wire`, `watch`. Fix every `no` in one round before you film again.
While you fix, film only the shots you changed: `watch --shots=3,4`. The last film must be a whole one, without `--shots`.
At most **four rounds**. Still a `no`: stop and report it with the row.
A round made it worse: undo your last change to the card.

## Step 6. Report, then stop

First line, `Result:` and one of these words, never your own. The last whole film prints it on its `RESULT` line.

| Result | When |
|---|---|
| `built` | the last whole film printed `PASS`. Doubts do not change this |
| `built, watch NOT PASSED` | it is wired, and the last whole film still has a `no` |
| `grey version` | wired, but the body clip, a prop, a set or an effect is missing |
| `card has a FAIL` | `card` fails and the fix is not yours: nothing was built |

Then:

| Step | Result (pass, fail, not done) | Proof (printed line or picture path) | Rounds |
|---|---|---|---|

Under it:
- "Doubts": your lines from step 4;
- every card row you changed, old and new;
- everything missing, every `WARN`, every `no` that is left;
- "The owner still has to judge the feel."

"Looks fine" is no proof. A step not done: "not done", and why.

## When you need more

| Question | File |
|---|---|
| what a row means, how to write it | [card](references/card.md) |
| what a shot or camera word shows | [shots](references/shots.md) |
| what is checked, and its limit | [checks](references/checks.md) |
| which file comes from which row | [wiring](references/wiring.md) |
| something is wrong in the film | [failures](references/failures.md) |
| a finished card | [worked example](references/worked-example-alice.md) |

For the card's writer (a stronger model, with the owner): [templates](references/templates.md), [impact](references/impact.md),
[surroundings](references/surroundings.md), [sound](references/sound.md), [speed](references/speed.md). What the
game cannot do yet: `docs/animation/cinematic-build-list.md`.

---
name: animate-ultimate
description: Build a character's cinematic ultimate (5 to 8 seconds, up to 11 if the owner says so, one big hit) from a filled shot card with five commands - check the card, make the body clip, wire everything into the game, film it in the real battle, fix what the film test says no to. Written for a small model. Use for "build Alice's ultimate", "animate this ultimate", "make the ultimate cinematic". No filled card yet - a stronger model fills one with the owner first (references/card.md). Basic, light and heavy moves use animate-moves.
---

# animate-ultimate

A **shot card** holds every decision about one ultimate. You turn it into a move that plays in the game.
The commands write all game files. **You never type a number into a game file.**
Run everything from the repo root, one step at a time.

## Words

- **Card**: `pipeline/<id>/forms/<Name>.form.md`. `<id>` = the hero's folder name, `<Name>` = the card's `MOVE:` line.
- **Shot**: one unbroken piece of picture (an `S` row). **Cut**: the jump to the next one.
- **Frame 0**: the main hit. 60 frames a second, as the viewer sees them; before the hit is negative.
- **Clip**: one saved body animation. **Set**: scenery that unfolds around the fight. **Prop**: a thing, like a book.
- **Grey version**: body, camera and timing work; some art or effects are still missing.

## The five commands

| Command | What it does |
|---|---|
| `tools/ult/ult.sh <id> card` | checks every row. Each `FAIL` line says how to fix it |
| `tools/ult/ult.sh <id> camera` | shows the camera the `S` rows make (`wire` does this too) |
| `tools/ult/ult.sh <id> wire` | writes camera, timeline, effects, sounds, light and the skin's lines. Safe to run again |
| `tools/ult/ult.sh <id> watch` | plays it in the real battle, unseen, answers yes or no, and saves pictures. About 5 minutes; `--shots=3,4` films only those shots, in about half the time |
| `tools/ult/ult.sh <id> unwire` | puts everything back as it was before the first `wire` |

## Never

- Never edit a file `wire` writes: the next `wire` overwrites it. Change the card, then run `wire`.
- Never change a combat number in `content/moves/`, another hero's files, or `game/battle/flash_limiter.gd`
  (it protects players with epilepsy).
- Never write game code and never build a missing prop, set or effect. Report it.
- Never swap something missing for something similar.
- Never run two Godot commands at once. `watch`: start it in the background and wait for the notice.
- Never commit. Never open a game window. Never say whether it *feels* good: the owner does.

## Step 1. Check the card

```
tools/ult/ult.sh <id> card
```

- `ls content/characters/<id>.tres content/moves/<id>_*.tres` finds no files: do only `card` and the body clip, then report "<id> is not playable yet".
- `PASS`: go on. Read the `WARN` lines: they name what does not exist yet. Leave both `WARN body clip` lines to step 2.
- `FAIL`: the line names the row and the fix. A wrong word, a hole between two rows, a missing end: fix it.
  A fix that changes **what the viewer sees** (another shot, another order, a longer move): stop and report.
- A missing prop, set or effect: go on only if your brief says "grey version". Otherwise stop and report.
- Never write an `X` row (an exception to a limit). Only the owner's words allow one.

## Step 2. Make the body clip

No `WARN body clip` line: the clip is saved. Go to step 3.

Otherwise `card` has just written a second card for the body, and its last lines name that file. Give **that file** to
steps 2 to 7 of `.claude/skills/animate-moves/SKILL.md`, with `--moment ultimate`. Its line "KIND is ultimate: stop"
does not count here. The slow part is already worked in: don't slow the clip down yourself.

`pipeline/<id>/recipes/<Name>.move.json` is there already (a stronger model wrote it): go straight to `try` with it.

A hero who floats: read [floating](references/floating.md) first.

Pass: `tools/anim/move.sh <id> try ...` prints `PASS`, then `keep` saves the clip. `keep` comes before `wire`: without
it the film shows the old clip. Forgot? Run `keep`, then `wire` again.
No `PASS` after three tries: stop and report. The grey version can still be wired with the old clip.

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

Every `no` line ends with a fix. Then open the picture sheet it names with Read and answer for every shot, in one line each:

1. What do I see? Is it what the last field of the `S` row says?
2. Does the hero stand or float like a living person: no arms straight out, no stiff standing pose in the air?
3. Is every prop, set and effect of the card there, the right way round, in the right place?
4. Can I read each `MUST_READ_AS` point? Is any `MUST_NOT` there?
5. After the last shot: does it look like a normal battle again?

Too small to judge: `tools/ult/ult.sh <id> watch --frames=-142,-30,2` saves those card frames bigger.

## Step 5. Fix, then film again

A `no`, or a wrong picture: find it in [failures](references/failures.md). Change the card row it names (or the clip), run
`card`, `wire`, `watch`. Fix everything you saw in one round before you film again.
While you fix, film only the shots you changed: `watch --shots=3,4`. The last film must be a whole one, without `--shots`.
At most **four rounds**. Still wrong: stop and report the picture and the row.
A round made it worse: undo your last change to the card.

## Step 6. Report, then stop

| Step | Result (pass, fail, not done) | Proof (printed line or picture path) | Rounds |
|---|---|---|---|

Under it:
- your one line per shot from step 4;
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

---
name: animate-moves
description: Animate every move on a character's moves sheet (pipeline/<id>/moves.md), one by one, with two safe commands a small model can follow (tools/anim/move.sh try and keep) - use a prepared real clip, else a template or a hand-written recipe, join parts, else mark it missing; check numbers and pictures, keep, connect to the skin, report. Use for "animate these moves", "animate the moves sheet for X", or after the owner writes new moves for a character.
---

# animate-moves

Turn described moves into animations. Do the steps in order. **Do not invent numbers**: copy them
from a template or from the files in `references/`.

## Words (once)

- **Clip**: one saved animation. **Recipe**: a small JSON file that lists poses at times.
- **Key**: one body part's pose at one time. **Template**: a ready recipe you copy and change.
- **Join file**: `<Name>.move.json`, which plays several clips one after another.
- **Blend**: the short smooth change from one part to the next. **Pop**: a sudden visible jump.
- **Library**: the file holding a character's clips. **Lint**: a script that lists a recipe's faults.
- **Moment**: when a move plays: `idle basic light heavy ultimate light_hit heavy_hit stagger_start
  stagger_loop stagger_recover revive defeat victory entrance ready`. `light` is the character's
  skill, `heavy` the stronger one.

## Never

- Never run `build_library.gd`, `join_clips.gd`, `tools/pipeline.sh wire`, or `tools/pipeline.sh
  anims` on a character that already has `<id>_anims.res`. They delete clips or rewrite the skin.
  `move.sh` is the only way you build or save.
- Never touch anything named `kiana`. Never commit or push.
- Never edit a template, anything in `tools/anim/recipes/`, or another character's files.
- Never run two `move.sh` or Godot commands at once.

## The two commands

```
tools/anim/move.sh <id> try <Name> --moment <moment>   # checks and pictures; saves nothing
tools/anim/move.sh <id> keep <Name>                    # only after PASS and good pictures
```

`try` takes 3 to 6 minutes. Use a 600000 ms Bash timeout. If it goes to the background, wait for the
notice; do not start it again. It prints PASS or FAIL, then `FIX` lines (must fix, each says how),
`LOOK` lines (check that moment in the pictures), and two PNG paths.

## Steps for each move

The list is `pipeline/<id>/moves.md`, one line per move: `- <Name> | <moment> | <description>`.
First check `assets/characters/<id>/<id>_model.tscn` exists. If not, stop and report it.

### 1. Split the move into parts

A move may have several beats (draw, strike, sheathe). Vanishing, dashing, moving home, hit effects,
sound and hit timing are **battle code, not yours**: list them in the report, animate only the body
and weapons standing in place.

### 2. Build from real clips (this is the normal way)

A **real clip** was made by professional animators for a finished game. It moves the whole body.
A hand-written pose moves a few joints and looks like a man standing still and waving one arm.
**So build every move from real clips.** Open [real-clips](references/real-clips.md): start with its
"Proven formulas", then its groups; never use its "Do NOT use" list.

**If a "Proven formula" in real-clips.md fits the move, copy it exactly and try it first.** Then
try its "Near misses" variant if there is one: they look better but failed a check by a little.
Fix the `FIX` line (usually a slightly longer `blend` on the part it names, up to 0.6; use the
number the line asks for) and keep whichever picture is better. Change numbers one at a time.
A proven formula may be longer than the length rule below: keep it and say so in the report. A FIX
line that says "change to/from" means: move the `to` of the part before the pop by 0.1 to 0.2 s,
earlier first.

Write `pipeline/<id>/recipes/<Name>.move.json`. It plays parts one after another:

```json
{"parts": [
  {"clip": "imported/<idle>",   "to": 0.1, "blend": 0.25, "swap": true},
  {"clip": "imported/<action>", "speed": 1.2, "blend": 0.45, "swap": true},
  {"clip": "imported/<idle>",   "to": 0.2}
]}
```

| Per part | What it does |
|---|---|
| `clip` | `imported/<clip name>`, or the name of one of your recipes |
| `from`, `to` | play only this piece of it, in seconds of that clip |
| `speed` | 2 = twice as fast, 0.5 = half speed |
| `hold` | freeze this many seconds on the piece's last moment |
| `blend` | seconds of smooth change into the NEXT part (0.15 if left out) |
| `swap` | `true` when swords are taken out or put away during that change |

For the whole move: `"loop": true` (idles only) or `"hold_end": true` (defeat only).

**Rules for every move**

1. **Attacks start and end on the idle clip**, the same one the idle move uses, as in the example.
   Then no move pops when it starts or ends.
2. **Freeze a pose:** `"from": 1.9, "to": 1.92, "hold": 0.7`. That shows the moment at 1.9 s,
   held still for 0.7 s.
3. **Snap** (a sudden change, for a vanish or a lightning cut): `"blend": 0.05`. **Settle**
   (coming back to standing): `"blend": 0.45`. Between two attacks: 0.15 to 0.25.
4. **Total length** (the sum of all pieces, holds and blends): basic 1.2 to 2.0 s, light 2.0 to
   3.5 s, heavy 2.0 to 3.0 s. Too long: raise `speed` (up to 1.6) or cut with `from`/`to`.
5. A clip that begins or ends low is fine in the middle. The settle back to idle fixes the end.

**Patterns**

| The description says | Parts |
|---|---|
| stands, waits, breathes | one idle clip, `"loop": true` |
| hits with a weapon | idle, one hit clip, idle |
| draws, waits, passes the enemy, sheathes | idle, stance clip FROZEN 0.5 to 0.8 s with `"blend": 0.05`, follow-through clip FROZEN 0.5 to 1 s, sheathe clip at speed 0.6, idle |
| string of hits with two weapons | idle, one or two two-sword clips, idle |

### 3. Only if no real clip fits a beat

Take a near one and freeze or cut it. Still nothing: write a small recipe for **that beat only**
(copy blocks from [hands-and-weapons](references/hands-and-weapons.md); place hands with
`R_HandPos` / `L_HandPos`, swords with `R_Blade` / `L_Blade`, never guessed arm angles) and put it
in the join file as one part. Seconds are in [timing](references/timing.md), words to numbers in
[posing](references/posing.md), ready poses in `templates/`. A spin, flip, run or face acting that
no clip has: write `missing` and why. Vanishing, dashing, hit effects, sound and hit timing are
battle code: list them in the report.

### 4. Try

Run `try`. Fix every `FIX` line, then `try` again. Each new `try` after a change is one **fix round**;
after 3 rounds report "needs the owner". For a problem with no clear fix:
[symptoms](references/symptoms.md).

### 5. Look (after EVERY try that made pictures)

Open **both** PNGs with Read. Before judging, write **one honest line per picture row** saying what
you actually see: full front, full side, fast front, fast side. "Looks fine" is not a line; say where
the hands and swords are and how the pose changes. Then check:

**Good looks like**
- Starts standing normally (no arms straight out), ends standing unless it is a defeat.
- An attack: pulls back the opposite way, strikes fast, holds the pose a moment, comes home.
- The main pose reads as a clear black shape; chest and hips help the arms; feet stay on the floor.
- It shows what the description says; swords are in the right hand or sheath at each moment.

**Common failures (any one means not good)**
- A sword or an arm crosses the face, or he turns his back during a stance the viewer must see.
- Both arms do the same thing (mirror images).
- The pose barely changes from picture to picture (idles and frozen holds are the exception).
- Only one arm moves while the legs and chest stay still. Swap that part for a real clip.
- Arm or weapon inside the body or floor; elbow or knee bent backwards.
- A sword jumps, or floats away from the hand (fingers not closing round the grip is a known limit).
- Strike keys closer than 0.08 s apart: it flickers. Spread them.

### 6. Keep and connect

Only after PASS **and** good pictures: run `keep`. It adds or replaces that one clip and keeps all
others. It then prints the lines to change in `content/skins/<id>_default.tres`: change only those.
(For a real clip used alone with no changes, skip `keep` and write `imported/<clip>` in the skin.)

If the skin has a `timelines` entry for that move, its hit times belong to the old clip. Do not edit
it; get the new times for the report:
`tools/anim/detect_hits.sh assets/characters/<id>/<id>_model.tscn <Name> --lib=assets/characters/<id>/<id>_anims.res`

## Finish

After all moves run `tools/verify.sh` with `run_in_background: true` (it takes over 10 minutes) and
wait for the notice. Report one table, then stop:

| Move | Moment | Parts used (clip names, or by hand / missing) | Fix rounds | Result (pass / needs owner / missing) | Battle work needed | Picture lines and LOOKs left |
|---|---|---|---|---|---|---|

End with: the owner judges how it feels by playing, or in `tools/viewer.sh <id>` (Animations tab).

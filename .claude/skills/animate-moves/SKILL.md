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

### 2. Pick a source for each part (first that works)

1. **Real clip** (taken from a finished game): [real-clips](references/real-clips.md), including its
   "Do NOT use" list. To see shared clips:
   `tools/anim/apply_move_set.sh --list --moment <moment>`; take one only if the name clearly matches
   (same action, same weapon); `<id> <moment>=<move id> --write` adds it to `<id>_imported.res`.
2. **Template**, when no hand has to be at a particular spot. Copy it to
   `pipeline/<id>/recipes/<Name>.json`, set `"name"`, change only the knobs in `templates/README.md`.
   stands or breathes: `idle`; swing or slash: `slash`; chop down: `overhead_chop`; punch or stab:
   `punch`; cast or point: `cast`; flinch: `hit_light`; staggers back: `hit_heavy`; cheer: `victory`.
3. **By hand**, when a hand grabs, holds or aims (draw, sheathe, two swords). Copy blocks from
   [hands-and-weapons](references/hands-and-weapons.md). Place hands with `R_HandPos` / `L_HandPos`
   and swords with `R_Blade` / `L_Blade`; **never guess arm angles for this**. Swords need a
   `"weapons"` block. Seconds are in [timing](references/timing.md), words to numbers in
   [posing](references/posing.md).
4. Else write `missing` and why (spin, flip, jump, run, grabbing someone, face or finger acting,
   moving camera). Still do the other parts.

### 3. Join parts (only if there is more than one, or you cut or re-time a real clip)

Write `pipeline/<id>/recipes/<Name>.move.json`. Do not give it the same name as a recipe.

```json
{"parts": [
  {"clip": "Gintoki_Heavy_Draw", "to": 0.9},
  {"clip": "imported/HSR_TwoSword_String"},
  {"clip": "Gintoki_Heavy_Finish", "blend": 0.2}
]}
```

`clip` is a recipe name, or `imported/<clip>`. Optional per part: `from`, `to` (seconds of that
clip), `speed` (2 = twice as fast), `hold` (seconds frozen on its last pose), `blend` (seconds into
the next part, normally 0.15). Parts before the last need **not** return to standing: end them in the
pose the next part starts from (cut a recipe with `to` before it walks home). Swords stay where each
part puts them. For the whole move, `"hold_end": true` or `"loop": true` if needed.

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
- A sword or an arm crosses the face.
- Both arms do the same thing (mirror images).
- The pose barely changes from picture to picture.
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

After all moves run `tools/verify.sh`. Report one table, then stop:

| Move | Moment | Parts and source (real / template / by hand / missing) | Fix rounds | Result (pass / needs owner / missing) | Battle work needed | Picture lines and LOOKs left |
|---|---|---|---|---|---|---|

End with: the owner judges how it feels by playing, or in `tools/viewer.sh <id>` (Animations tab).

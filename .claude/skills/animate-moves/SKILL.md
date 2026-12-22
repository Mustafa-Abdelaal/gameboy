---
name: animate-moves
description: Animate every move on a character's moves sheet (pipeline/<id>/moves.md), one by one, with fixed steps a small model can follow - reuse a shared move, else copy a template and turn its knobs, lint, build, check numbers and pictures, connect it, report. Use for "animate these moves", "animate the moves sheet for X", or after the owner writes new moves for a character.
---

# animate-moves

Turn a list of described moves into animations. Follow the steps in order. **Do not invent
numbers**: every number comes from a template or from the tables in `references/`.

## Words used here (once)

- **Clip**: one saved animation. **Frame**: one picture; we count 60 per second.
- **Key**: the pose of one body part at one time. **Recipe**: a small JSON file listing keys.
- **Ease**: how the speed changes on the way to a key (slow start, sharp stop and so on).
- **Library**: the file that holds a character's clips. **Lint**: a script that reads a recipe
  and lists faults. **Strip**: one picture showing several moments of a clip side by side.
- **Bind**: tell the game which clip plays for which move.
- **Moment**: when a move plays (`basic`, `light_hit`, `victory` and so on).

## Rules

- Run commands from the repo folder, one Godot command at a time.
- Never touch anything named `kiana`. Never commit or push. Never edit a template, a general
  recipe in `tools/anim/recipes/` or another character's files.
- At most **3 fix rounds** per move. Then report it as "needs the owner".

## Input: the moves sheet `pipeline/<id>/moves.md`

One line per move: `- <Name> | <moment> | <plain description>`. Example:

```
# Moves for mira
- Mira_Idle    | idle      | relaxed, weight on the back leg, sword in right hand
- Mira_Basic   | basic     | quick sword slash from right to left
- Mira_Skill   | heavy     | big overhead chop, holds the blade low at the end
- Mira_Hurt    | light_hit | head snaps back, small step back
- Mira_Win     | victory   | lifts the sword high and holds
```

`<Name>` is new and unique (letters, numbers, `_`). Moments: `idle basic light heavy ultimate
light_hit heavy_hit stagger_start stagger_loop stagger_recover revive defeat victory entrance
ready`. In this game `light` is the character's skill and `heavy` the stronger one.

Before the first move, check that `assets/characters/<id>/<id>_model.tscn` exists. If not, stop
and report that the character has not been imported.

## For each line, do (a), else (b), else (c)

### (a) Use a shared move, only if its name clearly matches

A shared move is a finished clip taken from another character. "Clearly" means same action and
same weapon (`sword slash` for a sword slash). Unsure: go to (b).

```
tools/anim/apply_move_set.sh --list --moment <moment>
tools/anim/apply_move_set.sh <id> <moment>=<move id>            # trial only, writes nothing
tools/anim/apply_move_set.sh <id> <moment>=<move id> --write    # writes the clip and binds it
tools/anim/motion_meter.sh <id>
tools/anim/sheet.sh assets/characters/<id>/<id>_model.tscn assets/characters/<id>/<id>_imported.res Shared_<move id> pipeline/<id>/work/sheets/Shared_<move id>.png 8 front,side
```

Motion meter exit code: 0 good, 1 fault, 2 could not run. Then do step 4 (look). Binding is
already done. Shared clips are not edited; if it looks wrong, go to (b).

### (b) Make it from a template

1. Pick from `.claude/skills/animate-moves/templates/` (read its `README.md` for the knobs, the
   values you are allowed to change):

   | The description says | Template |
   |---|---|
   | stands, waits, breathes | `idle.json` |
   | swing, slash, sweep, swipe | `slash.json` |
   | chop, smash down, overhead | `overhead_chop.json` |
   | punch, jab, thrust, stab | `punch.json` |
   | cast, spell, point, push out a hand | `cast.json` |
   | small hit, flinch | `hit_light.json` |
   | big hit, staggers back | `hit_heavy.json` |
   | cheer, win, show off | `victory.json` |

2. Copy it to `pipeline/<id>/recipes/<Name>.json` and set `"name"` to `<Name>`.
3. Change only the knobs. Read [timing](references/timing.md) for seconds and
   [posing](references/posing.md) to turn words like "arm high" into numbers.

### (c) Otherwise: missing

Write `missing` and why, then go to the next line. Examples: a full spin, flip, jump or run;
grabbing another body; face or separate finger acting; a cinematic ultimate (moving camera,
effects); no template and no shared move fits.

## Check and fix a recipe

**Step 1, lint** (no Godot). Fix every FAIL; fix a WARN only if the strip shows the problem.

```
python3 tools/anim/lint_recipe.py pipeline/<id>/recipes/<Name>.json --moment <moment>
```

**Step 2, build.** This rebuilds the character's recipe library. Exit code 5: run it again.

```
tools/godot.sh headless --script res://tools/anim/build_library.gd -- --model res://assets/characters/<id>/<id>_model.tscn --out res://assets/characters/<id>/<id>_anims.res --recipes all --library-name custom
```

If the model has never had a library, also run `tools/pipeline.sh model <id>` once.

**Step 3, numbers.** FAIL means fix. WARN means look at it in the strip.

```
tools/godot.sh headless --script res://tools/anim/qa_library.gd -- --model res://assets/characters/<id>/<id>_model.tscn --lib res://assets/characters/<id>/<id>_anims.res --clips <Name>
```

**Step 4, look.** Make the strip, then open the PNG with the Read tool.

```
tools/anim/sheet.sh assets/characters/<id>/<id>_model.tscn assets/characters/<id>/<id>_anims.res <Name> pipeline/<id>/work/sheets/<Name>.png 8 front,side
```

To zoom into the strike add `--from <seconds> --to <seconds>`. Answer each with yes or no:

1. Is the character standing normally in frame one (no T-shape with arms straight out)?
2. Does it show what the description says?
3. Attack: is there a picture pulled back the opposite way before the strike?
4. Is the main pose readable as a black shape from the front or side?
5. Are hands, arms and weapon outside the body and the floor?
6. Are both arms doing different things (not mirror images), unless asked?
7. Do the chest and hips help, not only the arms?
8. Are the feet on the floor, not sliding?
9. Are elbows and knees bending the natural way?
10. Does the last picture match the first (not for defeat or victory)?

Any "no", FAIL or meter fault: find it in [symptoms](references/symptoms.md), apply that one fix,
and go back to step 1. That is one fix round. [rules](references/rules.md) says why.

## Bind (only moves on the sheet, only after they pass)

Edit `content/skins/<id>_default.tres`. Change only the lines for this move:

| Moment | Line to change |
|---|---|
| basic, light, heavy, ultimate | in `move_anims`: `&"<id>_<moment>": [&"custom/<Name>"]` (the id is in `content/moves/<id>_<moment>.tres`); for basic also `anim_attack`, for ultimate also `anim_ultimate` |
| idle | `anim_idle = &"custom/<Name>"` |
| light_hit | in `moments`: `&"light_hit"`, and `anim_hit` |
| defeat | `anim_defeat` |
| any other | in `moments`: `&"<moment>": &"custom/<Name>"` |

If the skin has a `timelines` entry for that move, its hit times were made for the old clip.
Do not edit it; get the new times with the command below and put them in the report.

```
tools/anim/detect_hits.sh assets/characters/<id>/<id>_model.tscn <Name> --lib=assets/characters/<id>/<id>_anims.res
```

After all moves run `tools/verify.sh`. Do not run `tools/pipeline.sh wire <id>` afterwards: it
rewrites the skin file.

## Report (one table, then stop)

| Move | Moment | How (shared / template / missing) | Fix rounds | Result (pass / needs owner / missing) | Note (why, new hit times, WARNs left) |
|---|---|---|---|---|---|

End with: the owner judges how it feels by playing, or in `tools/viewer.sh <id>` (Animations tab).

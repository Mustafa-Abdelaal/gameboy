---
name: animate-moves
description: Animate every move on a character's moves sheet (pipeline/<id>/moves.md), one by one, with fixed steps a small model can follow - use a prepared real clip, else a template or a hand-written recipe (hands and swords placed by position), else mark it missing; lint, build, check numbers and pictures, connect it, report. Use for "animate these moves", "animate the moves sheet for X", or after the owner writes new moves for a character.
---

# animate-moves

Turn a list of described moves into animations. Follow the steps in order. **Do not invent
numbers**: they come from a template or from the files in `references/`.

## Words used here (once)

- **Clip**: one saved animation. **Frame**: one picture; we count 60 per second.
- **Key**: the pose of one body part at one time. **Recipe**: a small JSON file listing keys.
- **Template**: a ready recipe you copy and change. **Ease**: how speed changes on the way to a key.
- **Library**: the file that holds a character's clips. **Lint**: a script that lists a recipe's faults.
- **Strip**: one picture showing several moments of a clip side by side.
- **Bind**: tell the game which clip plays for which move.
- **Moment**: when a move plays (`basic`, `light_hit`, `victory` and so on).

## Rules

- Run commands from the repo folder, one Godot command at a time.
- Never touch anything named `kiana`. Never commit or push. Never edit a template, a general
  recipe in `tools/anim/recipes/` or another character's files.
- At most **3 fix rounds** per move. Then report it as "needs the owner".

## Input: the moves sheet `pipeline/<id>/moves.md`

One line per move: `- <Name> | <moment> | <plain description>`. A "Beats" part below may list
each move step by step. `<Name>` is unique (letters, numbers, `_`). Moments: `idle basic light
heavy ultimate light_hit heavy_hit stagger_start stagger_loop stagger_recover revive defeat
victory entrance ready`. In this game `light` is the character's skill and `heavy` the stronger one.

Before the first move, check that `assets/characters/<id>/<id>_model.tscn` exists. If not, stop
and report that the character has not been imported.

## Parts and source order

A move may be **several parts** (a stance, a draw, a still pose, a sheathe). Split it by its
beats. For **each part** take the first source that works: **(a)**, else **(b)**, else **(c)**.
Note which part came from where.

**Battle work is not yours.** Vanishing, dashing or appearing behind the enemy, moving back home,
hit effects (cut lines, flashes, sparks, sound) and hit timing belong to the battle code.
Animate only what the body and weapons do, standing in place, and list the rest in the report.

### (a) A prepared real clip

A real clip is an animation taken from a finished game. Look in this order:

1. [real-clips](references/real-clips.md): if it lists a clip for this part, follow its steps.
2. The shared move library (finished clips any character can use). Take one only if the name
   clearly matches: same action, same weapon.

```
tools/anim/apply_move_set.sh --list --moment <moment>
tools/anim/apply_move_set.sh <id> <moment>=<move id>            # trial only, writes nothing
tools/anim/apply_move_set.sh <id> <moment>=<move id> --write    # writes the clip and binds it
tools/anim/motion_meter.sh <id>
tools/anim/sheet.sh assets/characters/<id>/<id>_model.tscn assets/characters/<id>/<id>_imported.res Shared_<move id> pipeline/<id>/work/sheets/Shared_<move id>.png 8 front,side
```

Motion meter exit code: 0 good, 1 fault, 2 could not run. Then do step 4 (look). Real clips are
not edited; if it looks wrong, go to (b).

### (b) A recipe: from a template, or written by hand

**Template** (no hand has to be at a particular spot). Pick from `templates/` and read
`templates/README.md` for the knobs (the values you may change):

| The description says | Template |
|---|---|
| stands, waits, breathes | `idle.json` |
| swing, slash, sweep, swipe | `slash.json` |
| chop, smash down, overhead | `overhead_chop.json` |
| punch, jab, thrust, stab | `punch.json` |
| cast, spell, point, push out a hand | `cast.json` |
| small hit, flinch / big hit, staggers back | `hit_light.json` / `hit_heavy.json` |
| cheer, win, show off | `victory.json` |

Copy it to `pipeline/<id>/recipes/<Name>.json`, set `"name"` to `<Name>`, change only the knobs.
[timing](references/timing.md) gives seconds; [posing](references/posing.md) turns words like
"arm high" into numbers.

**By hand** (a hand grabs, holds or aims something: draw, sheathe, two swords, hand in clothes).
Read [hands-and-weapons](references/hands-and-weapons.md). Place hands with `R_HandPos` /
`L_HandPos` and point swords with `R_Blade` / `L_Blade`; **never guess arm angles for this**.
Copy its blocks into a recipe with `"name"`, `"length"`, `"interp": "eased"`,
`"base": "stance_relaxed"`, `"loop"`, `"hold_end"` and `"keys"`. Take body, hips and feet from the
nearest template or from posing. A character with swords also needs a `"weapons"` block.

### (c) Otherwise: missing

Write `missing` and why, then go on. Examples: a full spin, flip, jump or run; grabbing another
body; face or separate finger acting; a cinematic ultimate (moving camera). Do the other parts.

### Putting parts together

- Parts that are all recipes: write them as **one recipe**, one after another in time.
- Parts that are all clips in one library: list them in `pipeline/<id>/joins.json` (copy the
  shape of `pipeline/welt/joins.json`), then run the command below. The joined clip **loses its
  parts' sword positions** (swords go back to the hip), so do not join sword-drawing parts.
- A move with several hits: the skin's `move_anims` list may hold one clip per hit.
- Anything else: leave the parts unbound and report "needs the owner: join parts".

```
tools/godot.sh headless --script res://tools/anim/join_clips.gd -- --spec=res://pipeline/<id>/joins.json
```

## Check and fix a recipe

**Step 1, lint** (no Godot). Fix every FAIL; fix a WARN only if the strip shows the problem.

```
python3 tools/anim/lint_recipe.py pipeline/<id>/recipes/<Name>.json --moment <moment>
```

**Step 2, build.** This rebuilds the character's recipe library. Exit code 5: run it again. Read
its `WARNING` lines (`wrist clamped`, `out of reach`); fixes are in hands-and-weapons.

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

To zoom in add `--from <seconds> --to <seconds>`. Answer each with yes or no:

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
11. Swords: in the right place at each moment, hand on the grip, no sudden jump?

Fingers not wrapping round a grip is a known limit, not a "no". Any "no", FAIL or meter fault:
find it in [symptoms](references/symptoms.md) or the traps table in hands-and-weapons, apply that
one fix, go back to step 1. That is one fix round. [rules](references/rules.md) says why.

## Bind (only moves on the sheet, only after they pass)

Edit `content/skins/<id>_default.tres`. Change only the lines for this move. `custom/<Name>` is a
recipe clip; for a real clip use the library name shown by its source (for example `imported/`).

| Moment | Line to change |
|---|---|
| basic, light, heavy, ultimate | in `move_anims`: `&"<id>_<moment>": [&"custom/<Name>"]` (the id is in `content/moves/<id>_<moment>.tres`); for basic also `anim_attack`, for ultimate also `anim_ultimate` |
| idle | `anim_idle = &"custom/<Name>"` |
| light_hit | in `moments`: `&"light_hit"`, and `anim_hit` |
| defeat | `anim_defeat` |
| any other | in `moments`: `&"<moment>": &"custom/<Name>"` |

If the skin has a `timelines` entry for that move, its hit times were made for the old clip.
Do not edit it; get the new times and put them in the report.

```
tools/anim/detect_hits.sh assets/characters/<id>/<id>_model.tscn <Name> --lib=assets/characters/<id>/<id>_anims.res
```

After all moves run `tools/verify.sh`. Do not run `tools/pipeline.sh wire <id>` afterwards: it
rewrites the skin file.

## Report (one table, then stop)

| Move | Moment | Parts and where each came from (real clip / template / hand-written / missing) | Fix rounds | Result (pass / needs owner / missing) | Battle work needed (vanish, dash, effects, hit times) | Note (why, WARNs left) |
|---|---|---|---|---|---|---|

End with: the owner judges how it feels by playing, or in `tools/viewer.sh <id>` (Animations tab).

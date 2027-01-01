# Fast content check (a quick Python check before queueing for Godot)

> **Update, 1 January 2027: fixed and proven** (joined as `d05feb80`). It reads 16 files at once and checks 1499 files in
> 2 to 25 seconds. It catches a missing linked file, a duplicate id and a misspelt hero name. The note below is out of date.

> **Read this first.** `tools/check_content_fast.py` is written but **not proven**: on the real `content/` folder it
> did not finish within 100 seconds on tonight's overloaded disk, so it has never produced a result.
> Next step: one helper runs it when the disk is quiet, finds out why it is slow, and studies its first report. Do not tell helpers to rely on it yet.

## What it is

All gameplay data is text files ending in `.tres` (Godot's saved-resource format) under `content/`. The real check,
`tools/validate_content.gd`, needs a Godot start (about 2.4 GB of memory and a wait in line). This tool is plain
Python, standard library only, with no Godot. It is meant to catch typing mistakes before anyone queues.

## How to run it

```
python3 -I tools/check_content_fast.py                      # all of content/
python3 -I tools/check_content_fast.py content/moves content/characters/welt.tres
python3 -I tools/check_content_fast.py --changed-only my_files.txt   # one path per line
python3 -I tools/check_content_fast.py --json
```

Exit code 0 means clean (warnings allowed), 1 means problems, 2 means the tool itself failed or could not read a
file. Every message gives the file, the line, and what to fix.

## What it checks (as written; none of it confirmed by a finished run)

- Every file parses: the `[gd_resource]` header, `[ext_resource]` lines (links to other files), `[sub_resource]`
  blocks (small resources stored inside the file), one `[resource]` block, `name = value` lines, values that run
  over several lines, matching quotes and brackets.
- Merge-conflict markers (`<<<<<<<`, `=======`, `>>>>>>>`).
- Every `ext_resource` path exists on disk (`res://` is mapped to the repo root).
- Every `ExtResource("id")` and `SubResource("id")` used is declared, a sub-resource is declared above its use,
  and declared ones that are never used get a warning.
- The class script exists and its `class_name` matches the header's `script_class`.
- Fields not declared with `@export` in the class script or its parents (typos), with a "did you mean" hint.
- A field set twice in one block.
- Ids unique per kind (kind = the class script, the same rule as `type_name_of()` in
  `game/content/content_registry.gd`, the loader that indexes content by id).
- Links by name: a weapon's `signature_owner` must be a real hero id; the move names in a skin's `move_anims`
  must be real move ids (warning).
- Warnings only: the same entry twice in a list, and any `max_stacks` above 0 on a status (the owner wants no caps).

Most links between files (a hero's moves, a move's statuses, the run's hero list, encounters naming enemies) are
written as file paths, not ids, so the "path exists" check covers them.

## What only the Godot check can catch

- Value rules: a number out of range, a missing required field, a wrong type, an empty kit.
- Everything in `tools/validate_content.gd` that compares values across files.
- Whether a model, animation or scene actually loads, and whether an animation name exists inside a model.
- Fields added by tool scripts or by classes outside `game/content_types/` whose parent chain it cannot follow
  (the field check is skipped for those, silently).

## Run time

**Unknown, and this is the open problem.** Two runs on all 1,430 `.tres` files were stopped at 120 s and 100 s
without finishing. The first run had a real slowness bug (it recounted brackets from the start for every line of a
long value); that is fixed. The second was still too slow. Not yet known whether the cause is tonight's overloaded
disk (the repo sits on a Windows drive read through WSL, and one class script, `game/content_types/idle_variation.gd`,
gave "Cannot allocate memory" to a plain `wc`) or another bug in the tool.

## Real faults found in content/

None reported, because no run finished. Seen by eye while reading samples:
- `content/enemies/aml_boss.tres`: the line `[sub_resource type="Resource" id="phase_2"]` follows
  `target_rule = 0` with no blank line. Godot accepts this; not a fault.
- 5 or more status files set `max_stacks` (for example `content/statuses/acheron_knot.tres:15: max_stacks = 2`,
  `content/statuses/himeko_burn.tres:15: max_stacks = 1`). The owner asked for no caps on stacking effects, so
  each needs a look. Full list: search `max_stacks` in `content/statuses/`.

## Proposed line for docs/helper-brief.md (only after the tool is proven)

> Before queueing for any Godot check after editing `content/`, run
> `python3 -I tools/check_content_fast.py` (seconds, no Godot). Fix every ERROR it prints. Clean here does not
> replace the Godot content check; it only means the queue wait will not be wasted on a typo.

## Not checked

- The tool has never completed a run, so false alarms are not weeded out and the count of real faults is unknown.
- The three deliberately broken files test was not done.
- `--changed-only` and `--json` were written but never run.
- `tools/validate_content.gd` was not read line by line; the list of "only Godot can catch" is from its purpose,
  not from its code.
- `.tscn` files (56) and the one `.json` file under `content/` are not looked at by the tool.

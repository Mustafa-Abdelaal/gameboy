---
name: character-pipeline
description: Run the owner's new 3D character model through the whole pipeline (inspect, Mixamo rig, Godot import, animations, QA, skin). Use when the owner hands over a new model or says "run the pipeline".
---

# Character pipeline

One command per step: `python3 tools/pipeline/pipeline.py <command> <id> [...]` (wrapper: `tools/pipeline.sh`). Owner's guide: `docs/pipeline/README.md`. Animation authoring: `docs/pipeline/authoring-animations.md`.

## How to run it
1. New model: `tools/pipeline.sh init <id> <model file>` (short relative path; id is lowercase, like `mira`). Edit `pipeline/<id>/manifest.json` only if the owner gave a name, weapons or a scale.
2. **Always run `tools/pipeline.sh status <id>` first** and do exactly the "Next" it prints.
3. `tools/pipeline.sh all <id>` runs every scripted step and stops at the manual Mixamo step.
4. Mixamo is the owner's job (about 5 minutes). Run `tools/pipeline.sh mixamo <id>`, show the owner its output (what to upload, what to click), and wait. When they have downloaded the file: `tools/pipeline.sh mixamo-done <id> [path]`, then `all` again.
5. At the end, show the owner the contact sheets in `pipeline/<id>/work/sheets/` (read the PNGs, say honestly what looks wrong) and run `tools/verify.sh`.

## Who should do what
- The scripted steps need no thinking: the cheapest agent (a Haiku `test-runner` style agent) can run `status` and `all` and report the output.
- Only two things need real reasoning: a step that FAILED (read `pipeline/<id>/work/logs/`, use the hint the command prints), and a new custom animation (use the `author-animation` skill).
- A first Godot run after new files can fail with exit code 5. The pipeline retries once itself; if you run Godot by hand, run it again.

## Rules
- Never invent the character's stats or moves. `wire` writes only the skin; the owner designs stats and moves, then `wire` runs again to bind clips to move ids.
- Do not commit anything unless asked. Private models (Kiana) are git-ignored; do not overwrite `assets/characters/kiana_*`.
- Errors and what-to-try are in the README table "When something fails".

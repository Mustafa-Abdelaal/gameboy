---
name: author-animation
description: Write or tweak one humanoid animation recipe (JSON) and test it on a model. Use when asked for a new or changed character animation such as a dodge, taunt or cast.
---

# Author an animation

1. Read `docs/pipeline/authoring-animations.md` first (schema, axis cheat sheet, workflow).
2. Write one recipe into `tools/anim/recipes/<Name>.json`. Copy the nearest existing recipe as a start.
3. Build: `tools/heavy.sh tools/godot.sh headless --script res://tools/anim/build_library.gd -- --model <scene> --out <lib.res> --recipes <Name>`
4. QA: `tools/heavy.sh tools/godot.sh headless --script res://tools/anim/qa_library.gd -- --model <scene> --lib <lib.res>`
5. Sheet: `tools/heavy.sh tools/anim/sheet.sh <scene> <lib.res> <Name> <out.png>`, then look at the PNG.
6. Adjust numbers and repeat, at most 3 rounds, then report what is still off.

`tools/heavy.sh` is the memory guard: it makes heavy programs wait until the PC has memory. Set the variables from
`docs/helper-brief.md` ("Heavy programs") in every command.

Rules: never hand-write keyframes into `.gd` files and never re-derive the rotation math;
`tools/anim/pose_lib.gd` does it. Do not touch `tools/blender/`, `game/` or `content/`.

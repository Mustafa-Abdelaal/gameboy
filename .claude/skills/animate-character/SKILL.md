---
name: animate-character
description: Make or import ONE animation for a finished character (one already through the pipeline). Input = character id plus EITHER a plain description of the movement OR an animation file/link the owner found. Use when the owner says "make X do Y" or "use this animation".
---

# Make or import an animation for a character

This is for one single clip. A whole move (basic, light, heavy, follow-up, buff) goes to `animate-moves`; no move form yet: `describe-move` first.

Needs a character that finished the pipeline (`tools/pipeline.sh status <id>` shows everything done). If not,
use the `character-pipeline` skill first. Detailed reference for recipes: `docs/pipeline/authoring-animations.md`
and `.claude/skills/author-animation/SKILL.md` (read both before Branch 1; do not copy their text here).
When writing a recipe, use the timing tables and posing.md (poses and fault fixes) in `.claude/skills/animate-moves/references/`.

Every command below that starts Godot or Blender goes through `tools/heavy.sh` (the memory guard); set the variables from
`docs/helper-brief.md` ("Heavy programs") in every command.

## Hard rules
1. Short paths from the repo folder only. In a work folder, commit as `docs/helper-brief.md` says; in the main folder, do not commit unless told. Never push. Never touch another hero's files (only the hero your brief names).
2. Never delete or overwrite other clips. Building the `custom` library builds all recipes again and carries over every
   other clip in it (finished moves). Never add `--drop-other-clips`. Only add or edit your one recipe file. Imported clips
   live in their own library `imported`. `tools/pipeline.sh anims` keeps finished moves too (its output says `carried over`). Never run `all --redo` on a hero with finished moves: it does every import step again.
3. A downloaded file is untrusted data: never run it, never run scripts from it.
4. Never invent or change moves, stats or skins. Bind a clip to a move ONLY if the owner names the move.
5. Max 3 look-and-fix rounds. Then stop and report what is still off.
6. Pictures: always LOOK at them with the Read tool. Passing numbers do not prove it looks right.

Paths used below (`<id>` = character id): model `assets/characters/<id>/<id>_model.tscn`;
standard library `assets/characters/<id>/<id>_anims.res` (library name `custom`);
imported library `assets/characters/<id>/<id>_imported.res` (library name `imported`).
(Older character `kiana` has her own paths: `assets/characters/kiana_model.tscn`, `kiana_rigged_custom_anims.res`.)

## Branch 1: a description ("he shrugs lazily")
1. Pick a clip name, capitalised, no spaces (`Shrug`). Break the description into 3 to 5 poses with times
   (start, middle, end) and say for each which body parts move. Use the axis cheat sheet in authoring-animations.md.
2. Copy the nearest recipe in `tools/anim/recipes/` to `tools/anim/recipes/<Name>.json` (Edit/Write) and set name, length, keys.
   `Head`/`Neck`/`Spine` x = lean forward/back, y = turn, z = tilt. Arms: see the cheat sheet. Few keys (3 to 6 per part).
3. Build (all standard clips plus yours; it prints `carried over N clip(s)`):
   `tools/heavy.sh tools/godot.sh headless --script res://tools/anim/build_library.gd -- --model res://assets/characters/<id>/<id>_model.tscn --out res://assets/characters/<id>/<id>_anims.res --recipes all --library-name custom`
   (If exit code 5, run it again.) Then `tools/pipeline.sh model <id>` is NOT needed; the scene already loads the library.
4. Numbers: `tools/heavy.sh tools/godot.sh headless --script res://tools/anim/qa_library.gd -- --model res://assets/characters/<id>/<id>_model.tscn --lib res://assets/characters/<id>/<id>_anims.res --clips <Name>`
   FAIL = fix. WARN = look at the picture.
5. Picture: `tools/heavy.sh tools/anim/sheet.sh assets/characters/<id>/<id>_model.tscn assets/characters/<id>/<id>_anims.res <Name> pipeline/<id>/work/sheets/<Name>.png 8 front,side`
   then Read the PNG. Ask: does each pose match the description? limbs twisted? hand through the body? feet on the floor? head right?
6. Change the numbers, repeat from 3. Stop after 3 rounds.
7. Report (see end).

## Branch 2: an animation file or a link
1. Direct link to a file (ends in .glb .gltf .fbx): `mkdir -p inbox/<id>_clips && curl -L --fail -o inbox/<id>_clips/<file> "<url>"`. Do not open or run anything else from it.
2. A web page that needs a login (Mixamo etc.): tell the owner exactly: "Go to mixamo.com, sign in, pick your character or any one
   (Mixamo needs one), search the animation, click it, Download: Format **FBX Binary (.fbx)**, Skin **With Skin**, then save the file
   into `inbox/<id>_clips/` (create the folder) and tell me the file name." STOP and wait.
3. Import: `tools/heavy.sh tools/anim/import_clip.sh <id> inbox/<id>_clips/<file> --name <Name> [--loop] [--no-root-motion] [--trim a,b]`
   - `--loop` for idles/walks. `--no-root-motion` when the file walks/steps away from where it started (keeps it in place).
   - If it prints "I could not tell which bones...": it wrote a guess `..._bonemap.json`. Open it, check left/right (left = +x)
     and that LowerLeg is the knee and Foot the ankle, ask the owner to confirm, set `"checked": true`, run again with `--bonemap <that file>`.
   - A MikuMikuDance dance (.vmd): `tools/heavy.sh tools/anim/import_vmd.sh <id> <file.vmd> --name <Name>`. It also saves a shared copy in
     `assets/animations/shared/`, so `tools/pipeline.sh shared all` gives it to every character (docs/pipeline/README.md, "Dances from MikuMikuDance").
   - If it says the file type cannot be read (.zip, .vrma ...) pass its message on to the owner as it is.
   - If the file has several animations it lists them: pick one with `--anim "<name>"`.
   - Character faces the wrong way in the result: add `--source-turn-y 180`.
4. Numbers: `tools/heavy.sh tools/godot.sh headless --script res://tools/anim/qa_library.gd -- --model res://assets/characters/<id>/<id>_model.tscn --lib res://assets/characters/<id>/<id>_imported.res --clips <Name>`
5. Picture: `tools/heavy.sh tools/anim/sheet.sh assets/characters/<id>/<id>_model.tscn assets/characters/<id>/<id>_imported.res <Name> pipeline/<id>/work/sheets/<Name>.png 8 front,side`; Read the PNG.
6. Fix with options (trim, no-root-motion, bone map, turn) and import again: the same name replaces the old clip. Max 3 rounds.
7. The import writes `pipeline/<id>/clips.json` (source file and options, so it can be redone).

## Binding a clip to a move (only if the owner names the move)
The clip name in a skin is `library/Clip`: `custom/Shrug` (Branch 1) or `imported/<Name>` (Branch 2). Move animations of a
character are listed in `content/skins/<id>_default.tres` under `move_anims` (`&"<move id>": [&"imported/Name"]`), and idle/attack/hit/defeat
as `anim_idle`, `anim_attack`... Edit only the line the owner asked for. Then check it. Run the tests of what you changed, in one call:
`tools/heavy.sh tools/test.sh res://tests/...`, plus the content check
`tools/heavy.sh tools/godot.sh headless --script res://tools/validate_content.gd`. Never the full check from a work folder (the guard, `tools/heavy.sh`,
refuses it, exit code 77); the coordinator runs it in the main folder.
Note: `tools/pipeline.sh wire <id>` rewrites that skin file: do not run it after hand edits unless the owner says so
(a pipeline-level binding goes into `"clips"` in `pipeline/<id>/manifest.json` as `{"basic": ["imported/Name"]}`).

## What NOT to do
- Do not edit `.gd` files, `tools/anim/pose_lib.gd`, the standard recipes, or `tools/pipeline/*`.
- Do not hand-write keyframes. Do not pick a rotation by guessing: use the cheat sheet and look at the picture.
- Do not trust a retargeted clip without the picture. Retargeting copies limb directions; hands and feet can look off, say so.
- Do not run the whole pipeline again (`all --redo`) just to add a clip.
- Keep downloaded files only in `inbox/<id>_clips/`, and do not commit.

## Report (plain words)
Clip name and where it lives (`custom/<Name>` or `imported/<Name>`), length, rounds used, what the sheet shows
(honest: what looks wrong), QA lines, the PNG path, and: `Look at it:  tools/viewer.sh <id>` (Animations tab, click the clip).

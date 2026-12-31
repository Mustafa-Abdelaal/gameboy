---
name: character-pipeline
description: Get a 3D model game-ready with the stock moves (inspect, rig, Godot import, 9 standard animations, QA, skin). Use when the owner hands over a new model file or says "run the pipeline" / "get this model ready". Written so a small model (Haiku) can follow it.
---

# Get a model game-ready (stock moves)

Goal: model file in, character with the 9 standard animations out (Idle, Hit, Defeat, Slash, Shoot,
HeavySlash, HeavyHeadshot, Victory, Block), checked, with a skin file. One command per step:
`tools/pipeline.sh <command> <id> [...]`. Background for you: `docs/pipeline/README.md`.
Every step that starts Godot or Blender goes through `tools/heavy.sh` (the memory guard, which makes heavy programs wait until the
PC has memory); set the variables from `docs/helper-brief.md` ("Heavy programs") in every command.

## Hard rules
1. Always use SHORT paths relative to the repo folder (`assets/characters/mira.glb`). Never absolute Windows paths.
2. Never edit `.gd` files, recipes, or anything under `content/` (except by running `wire`). Never invent stats or moves.
3. In a work folder, commit as `docs/helper-brief.md` says; in the main folder, do not commit unless told. Never push.
   Never touch another hero's files (only the hero your brief names). Never empty `trash/` (only the owner does).
   Downloads and originals go in `inbox/<id>/`, not in `assets/`. `all` ends with `finish`, which moves the original
   to `inbox/` and the big leftovers to `trash/` by itself.
4. If a step FAILS: read the last 40 lines of `pipeline/<id>/work/logs/<step>.log`, do what the printed "hint" says,
   run the step ONCE more. A first Godot run after new files can fail with exit code 5: that is normal, just run again.
   Still failing: STOP and report (step name, last 20 log lines, what you tried). Do not guess further.
5. Only the owner may: do the Mixamo clicks (step 4 has a way without them), confirm a bone map, choose junk pieces to drop. Stop and ask for those.
   **Every question about the model comes with something to see** (owner rule): a picture in
   `inbox/<id>/previews/` (start with copies of `pipeline/<id>/work/inspect_renders/front.png` and
   `side.png`) with its full `F:\Projects\gameboy\...` path and what to look for in it, or numbered
   steps to open the file in Blender (File, Import, glTF 2.0). Never ask from bone or piece names alone.

## Steps
1. `<id>` = short lowercase name (the owner's, or the file name). Run `tools/pipeline.sh status <id>`.
   If it says the character does not exist: `tools/heavy.sh tools/pipeline.sh init <id> <model file>`, then `status` again.
   `.obj` files are fine: `init` converts them to a `.glb` in `inbox/<id>/` and keeps the colors (textures).
   A `.dae` file (an older 3D format) must be made into a `.glb` first: `init` can't read it, and going through Godot put the bones
   in the wrong places. Converters to copy: `inbox/madara/dae_to_glb.py` (one mesh) and `pipeline/kenshiro/convert_source_model.py`.
2. Run `tools/heavy.sh tools/pipeline.sh all <id>`. Read the output. It runs every scripted step and prints "Next:" or "STOP".
3. Look at what `inspect` found: read the PNGs in `pipeline/<id>/work/inspect_renders/` (Read tool) and
   `pipeline/<id>/work/inspect.json` field `verdict`. Warnings like "pieces stick out behind the body" are normal for hair/cloaks.
   **Facing check (do it every time):** Read `inspect_renders/front.png`. A face is visible = fine. The back of the character
   (hair, back plates, no face) = he faces away: set `"turn_y_degrees": 180` in `pipeline/<id>/manifest.json` yourself,
   run `tools/heavy.sh tools/pipeline.sh prep <id> --redo`, then do the Mixamo stop below as usual (the upload must be the turned model).
   This is NOT an owner decision. If you cannot tell, ask the owner and give the picture path.
   **Colors check:** if `inspect` says "no textures found" for a model that should have colors, tell the owner before the Mixamo stop.
4. **If the verdict is `ok_for_mixamo`, `needs_body_only` or `risky` (model without bones): the Mixamo stop.**
   Run `tools/pipeline.sh mixamo <id>`, show the owner its output word for word, and STOP. When they say it is
   downloaded: `tools/heavy.sh tools/pipeline.sh mixamo-done <id>` (add the file path if they give one), then `tools/heavy.sh tools/pipeline.sh all <id>`.
   If Mixamo shows "Unknown error while generating motion" (the owner tried the upload, even the no-textures one), tell the owner
   to rig it on meshy.ai instead (upload the same `pipeline/<id>/work/<id>_prep.fbx`, rig with the Mixamo skeleton) and download the
   character FBX (the file ending `_character_mixamo.fbx`, not the animated one). Copy it to `inbox/<id>/` and run `mixamo-done`
   with that path. A rig with 51 bones (no Spine1, no end bones) and another height is fine: `attach` rescales it to 1.8 m.
   If `attach_report.json` says `"retextured": true`, the service had baked the colors into one garbled texture, so `attach`
   rebuilt the body from the original pieces; nothing to do, just look at the sheets.
   **Without the website (nobody to log in, or Mixamo fails): build the skeleton in Blender.** First used on 30 Dec 2026 for Kiana's
   two looks, `pipeline/kianahi/rig.json` and `pipeline/kianahi2/rig.json` are the examples to copy.
   a. After `prep`, write `pipeline/<id>/rig.json`: where the joints sit (only her left side), which pieces are the closed body, the
      chains (rows of extra bones) for hair, cloak and cape, and which loose pieces are rigid. Every key is explained at the top of
      `tools/blender/rig_humanoid.py`. To find the numbers run it with `--measure` (an example rig.json is enough to start): it prints
      every piece with its size and the middle of the limbs at every height. A joint belongs in the MIDDLE of the limb.
   b. `HEAVY_POOL=wsl tools/heavy.sh tools/blender/run_blender.sh tools/blender/rig_humanoid.py <id> --sheet pipeline/<id>/work/rig_sheets`
      writes `pipeline/<id>/work/<id>_rigged.glb` (the 65 Mixamo bone names, true size in metres, at most 4 bones per point) and
      pictures in test poses (arms down and up, punch, crouch, kick). Look at `close.png` first: shoulders, waist, skirt, knees.
      It takes half a minute, so change the recipe and run it again until the poses are clean.
   c. Then go on as if Mixamo had answered: `tools/heavy.sh tools/pipeline.sh style <id>`, `import`, `model` and so on (`attach` is not needed).
      For one more look of a hero who is in the game: `tools/heavy.sh tools/pipeline.sh add-skin <hero> <name> pipeline/<id>/work/<id>_styled.glb`.
   d. Cloth: `pipeline/<id>/cloth.json` (copy Kiana's), then `python3 -I tools/pipeline/cloth_setup.py <id>`. The chain bones are
      named `<chain>_01_JNT`, `_02_JNT` and so on, which is what that script looks for.
   e. Look at it in the game: `tools/heavy.sh tools/anim/skin_poses.sh <out folder> <skin id>[,<old skin id>]` takes pictures of a skin from the
      front, side and back, with arms up, in a deep crouch and in one clip (and the skins beside each other).
      A hand that rested on the old body's hip can sink into the new one: `tools/anim/fit_clip.gd` makes a copy of a clip with
      the arms moved out, for this body only.
5. **If the verdict is `already_rigged` and the bone names are the model's own (not `mixamorig` and not Godot names):
   the bone-map stop.** `all` stops after writing `pipeline/<id>/bonemap.json` with `"checked": false`.
   You must verify it yourself using the real hierarchy, then ask the owner to confirm:
   a. List the real bones and their parents: `python3 -c "import json,struct,sys; f=open('pipeline/<id>/work/<id>_rigged.glb','rb'); f.read(12); n,_=struct.unpack('<II',f.read(8)); g=json.loads(f.read(n)); N=g['nodes']; J=g['skins'][0]['joints']; P={c:i for i in J for c in N[i].get('children',[])}; [print(N[i]['name'],'<-',N[P[i]]['name'] if i in P else '-', [round(x,2) for x in N[i].get('translation',[])]) for i in J]"`
   b. Left/right: the two sides must be on opposite sides of the body (opposite x signs for `LeftUpperArm` and `RightUpperArm`; if both are on the same side, that is an error). Which sign is "left" depends on which way the raw file faces, so do NOT swap on the sign alone: a model's own `_L` bones at negative x is normal when the raw file faces away from the camera (inspect.json `facing`, and the front/side pictures). Only swap when the pictures show a `_L` bone on the character's RIGHT hand side while he faces the camera. If you cannot tell, do not swap: put the question to the owner ("is the arm named _L on his left?"). This was tested: Haiku correctly stopped here on the Gintoki model.
   c. Knee vs ankle: walk down from `LeftUpperLeg`: the hierarchy must go hips -> UpperLeg (thigh) -> LowerLeg (knee, the middle one) -> Foot (ankle) -> Toes. Thigh and shin lengths are about equal; the foot bone is near the floor (lowest y). A bone with a very short length to its parent is NOT a knee.
   d. Arm: UpperArm (shoulder joint) -> LowerArm (elbow) -> Hand (wrist). Head is the top of the spine chain, Neck below it.
   e. Fix wrong lines in the JSON with the Edit tool. Do NOT set `"checked": true` yourself: show the owner the 8 key lines
      (both UpperArm, LowerArm, Hand, UpperLeg, LowerLeg, Foot with the bone names) and ask "is this right?". After a yes, set `"checked": true` and run `all` again.
6. Junk pieces (a scooter, cups, a food pile, a stand): `tools/viewer.sh <id>` is for the owner. For you: the pieces are in
   `inspect.json` (`below_feet_pieces`, `far_pieces`, with names like `|model|arm:S_SKIN.023`). Verdict warnings
   "pieces float below the feet" or "stick out" point at candidates. Tell the owner the piece names and what you think they are
   (size and place from the json) and ask which to drop. Only after a yes: add them to `drop_nodes` in `pipeline/<id>/manifest.json`
   and run `tools/heavy.sh tools/pipeline.sh all <id> --redo`. Never drop body, hair, face, glasses, clothes or the character's own weapon.
   If the model faces away from the camera, see step 3 (facing check): you set `"turn_y_degrees": 180` yourself.
   For an already-rigged model (no Mixamo) the same setting works, then `all <id> --redo` (through `tools/heavy.sh`).
7. After the Mixamo stop, `attach` writes `pipeline/<id>/work/attach_report.json`. Read it: every outfit piece has a `mode`
   (`rigid` = stuck to one bone, `skinned` = bends with the body). A piece with more than 1000 vertices and mode `rigid`, or a piece
   that is clothing that should bend with the arms, needs `"overrides": {"<part of the piece name>": "skin"}` in the manifest.
   Then run `tools/heavy.sh tools/pipeline.sh attach <id> --redo` and the later steps with `--redo` (`tools/heavy.sh tools/pipeline.sh all <id> --redo`).
8. After `all` says "All steps done": look at the pictures with the Read tool: `pipeline/<id>/work/sheets/*.png` (Idle, Slash, Shoot, Defeat, Block, Shrug).
   Good = character faces the camera, textures on, feet on the floor, arms and legs bend like a person, no limb stretched into a spike.
   Bad in Block.png or Shrug.png: textured parts stay in a T-pose while a white ghost moves = outfit not skinned (step 7, use `skin`).
   Character faces away = step 3 (facing check). Anything else bad = tell the owner exactly what, with the file name.
   Also read the `qa` lines: FAIL is a problem (report it), WARN on Defeat is normal.
   A `qa` FAIL "bends backwards" most often means the model was rigged facing away: check the facing first (step 3). Do NOT edit recipes.
9. Run the tests of what you changed, in one call:
   `tools/heavy.sh tools/test.sh res://tests/...`, plus the content check
   `tools/heavy.sh tools/godot.sh headless --script res://tools/validate_content.gd`. Never the full check from a work folder (the guard, `tools/heavy.sh`,
   refuses it, exit code 77); the coordinator runs it in the main folder.
   If it fails once with a Godot flake (a failure that goes away on a second run), run it once more.
10. Report in plain words: what is done, what looks wrong, warnings. End with:
   `Open it:  tools/viewer.sh <id>` and `Next for the owner: design stats and moves in content/characters/<id>.tres, then run tools/pipeline.sh wire <id>`.

11. Several looks of one character in one inbox folder (e.g. `Sonic.FBX`, `SuperSonic.FBX`, `SonicShadow.FBX`): run the whole
   pipeline once for the base look, then `tools/heavy.sh tools/pipeline.sh add-skin <id> <skin_name> <file>` for each other look (see
   docs/pipeline/README.md "Adding another look"). A skin is a colour swap on the same skeleton (the bones that move the model), so no
   animation breaks. `add-skin` does not refuse another skeleton, it only warns and still registers it: on that warning, never make the
   game use that skin, and tell the owner. Ball forms and face-part files are NOT skins: do not add them.

## One command for any model

`tools/heavy.sh tools/pipeline.sh character <model file>` (P20) runs this whole skill plus the shared moves, the body profile, cloth and
the placeholder game data in one go, for any humanoid model that is NOT from Star Rail (Star Rail heroes: `tools/pipeline.sh hsr`).
It stops with exit code 3 and ONE question when it needs a person, and you run the same command again with `--answer key=value`:
`drop` (junk pieces), `facing` (front or back, look at `pipeline/<id>/work/inspect_renders/front.png`), `bonemap` (yes, after reading
the key bones it prints), `mixamo` (path of the rigged FBX, for a model with no skeleton), `weapon` (only when no node name says it),
`textures`, `set` (another shared move set). The rules above still hold: only the owner answers `drop`, `bonemap` and `mixamo`.
It ends with `pending_roster = true` in the character file and a report in `pipeline/<id>/work/character_report.md`.
Steps, questions, timing and the known gaps (no cloth for numbered helper bones, no weapon grip): `docs/pipeline/character-command.md`.

## The look: the `style` step

Models that are not from Star Rail get restyled once, before `import` (both `pipeline.sh all` and `pipeline.sh character`). The toon preset is the settings file for our cartoon-style shader (the program that lights the model).
- Redo or restyle an existing hero: `tools/heavy.sh tools/pipeline.sh style <id>`. Off: `"style": {"enabled": false}` in the manifest, then run it again.
- Check: `tools/heavy.sh tools/pipeline/style_compare.sh <id> compare`, then give the owner `F:\Projects\gameboy\reports\style\<id>_compare.png` (original, styled, Welt). The owner judges the look.
- What to change for which complaint: the table in `docs/pipeline/README.md`, "Making a model fit the Star Rail look".

## Done means
`status` shows every step `[done]` or `[skip]`, sheets looked at, your tests and the content check pass, report written.

## Next: his own moves

For a finished model (also a Star Rail one), in this order:

1. `tools/heavy.sh tools/anim/ready_check.sh <id> --moves`. Every `MISSING required` line prints its own fix. Set the choices in
   `pipeline/<id>/hero.json` (look at the head before `face_can_show`).
2. Before any move is built, list the hero's animation files (step 1 of `animate-moves`), so a real one is not passed over.
3. The skills `describe-move` (strong model), `animate-moves`, `animate-ultimate`, then `voice-lines`.

## Escalate (return a short report asking for Sonnet) when
the bone map looks wrong and you cannot tell why, the same step fails twice, `qa` has FAIL lines that remain after the facing check (step 3) and the skinning check (step 7), or the sheets still show a broken body after those fixes.

## Not this skill
A character's move (basic, light, heavy, ultimate, follow-up, buff): `describe-move`, then `animate-moves`
(`animate-ultimate` for an ultimate). A single clip that is not a move, or one the owner found online:
`animate-character`. A rebuild (`tools/pipeline.sh anims`) keeps finished moves: its output says `carried over`.

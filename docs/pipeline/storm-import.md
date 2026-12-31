# Bringing a hero in from Naruto Storm files, with his own animations

Proven on Naruto (The Last), 31 December 2026. Words used here: **.xfbin** is the game's file format for models and
animations; **.glb** is one file that holds a model, its bones and its clips, which Godot can read; a **clip** is one
animation; a **bone map** is a list saying which of the file's bones is the hips, the head and so on.

## 1. Find the right files
- A `.nsc` mod is a zip. Unpack it into its own new folder under `inbox/storm_<hero>/files/` (never run anything in it).
- Each character has a 4-letter code (`6kcm`). `<code>bod1.xfbin` is the model. `<code>bod1c`, `bod1l` (combos),
  `bod1s`, `skl1`, `skl2` (jutsu), `spl1` (ultimate) hold the clips. A folder with only `prm` or sound files has no model.
- Look before choosing, because mods swap outfits: `tools/storm/blender.sh look.py <out.png> <model.xfbin>`
  writes front and side pictures and the textures.

## 2. List the clips, then export
- Edit `tools/storm/plans.py`: folder, model, clip files, and which source clip becomes `idle`, `basic`, `light`,
  `heavy`, `ultimate`, `hit`, `stagger`, `defeat`, `victory`. First run it with no `out` to get `clips.tsv`
  (every clip with its length and how far the hips travel). Pick clips that travel little; most ultimate clips fly
  10 m or more and cannot play on a fixed battle stage. Naruto's list: `storm-clips-naruto_last.tsv`.
- Export ONE clip first and look at the stills, then all: `tools/storm/blender.sh export.py <plan.json>`.
  It writes the `.glb` and five stills per clip. Blender runs in the background through `tools/heavy.sh`.
- The script already handles three traps: doubled animation curves (the importer add-on fails on them), bone names
  with a model prefix (`6kcm00t0 pelvis` becomes `pelvis`), and eyes and teeth that hang from a bone and would float
  beside the hero.

## 3. Into the game
1. `pipeline/<id>/bonemap.json`: copy `tools/anim/bonemaps/storm.json`, keep `name`, `about`, `map`, add `"checked": true`.
2. Put the `.glb` in `pipeline/<id>/source/<id>.glb` beside an empty `.gdignore` file (`inbox/` is git-ignored, so
   a model left there is lost on a fresh clone).
3. `tools/pipeline.sh character pipeline/<id>/source/<id>.glb --id <id> --answer drop=none --answer weapon=none`
   It builds the model, textures, toon look, cloak cloth and a skin with borrowed moves.
4. `python3 tools/storm/into_game.py <id>` imports the hero's own clips, points the skin at them and reads the hit
   moments again. Defeat keeps the shared clip (see below).
5. Kit: copy `content/characters/<similar hero>.tres` and its six `content/moves/<hero>_*.tres`, rename, keep
   `pending_roster = true` (then the hero needs no weapon or run row yet). Do this BEFORE step 3, or the data step
   writes its own.
6. The content check, `python3 tools/anim/ready_check.py <id>`, and `tools/move_strip.sh <out.png> <id> <move> <frames>`
   for each move to see him in a battle.

## Traps (all met on Naruto)
Solved in the scripts, nothing to do:
- Doubled animation curves break the Blender importer add-on (`common.py` skips them).
- Bone names carry a model prefix (`6kcm00t0 pelvis`); `export.py` cuts it, so one bone map serves every hero.
- Eyes and teeth hang from a bone through a helper object and floated beside the hero; `export.py` welds them.
- Storm calls the face `kao` and the hair `kami`; the style step knows both now (it stopped with
  "found no face piece" before). No `style.pieces` needed in the manifest.

- The exported `.glb` carries its own clips, so the model got a second AnimationPlayer (the Godot node that plays
  moves). The battle found that one first and he stood with arms out in every move. `into_game.py` now switches
  `animation/import` off in `assets/characters/<id>/<id>.glb.import`. The ready check and the Blender stills do
  NOT show this fault: only the battle does.
- `import_clip.sh` capitalizes clip names (`idle` becomes `imported/Idle`); the script writes them that way.

Still by hand:
- Look at a battle strip of every hero before calling it done.
- A chakra-mode body (`6kcm` on Naruto) is pale gold all over in its own texture. The pack also holds a shadow
  colour texture and an orange gradient that Storm's own shader adds; we do not use them yet. Check the textures in
  `look/` before choosing a body.
- Choose clips from `clips.tsv`: hips travel small. The four-letter `skl`/`spl` clips often fly metres away.
- Defeat: the `dow0` clip keeps the hero upright (the game presumably lays the body down itself), and `dsf0`/`dsb0`
  are slides and flips. The skin keeps the shared defeat.
- Move names and numbers are stand-ins: the mod does not say what the jutsu are called.
- The thighs hang from the spine bone in Storm skeletons; the bone map is right all the same.
- The clips carry no effects (no Rasengan, no chakra): those are the game's own particle files and are not converted.
- `tools/pipeline.sh character` rewrites `pipeline/board.json`; a helper puts the saved one back
  (`git show HEAD:pipeline/board.json > pipeline/board.json`).

## Time per hero
On a busy PC the pipeline command took about 35 minutes (style 7, stock 8, moves 6, check 7), converting and looking
about 30, clips and kit about 20. Importing the 8 clips took another 1.5 hours and the four strips up to 1 hour, both in the
heavy-job queue. Budget 3 hours per hero, mostly waiting; several heroes can queue together.

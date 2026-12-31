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
2. `tools/pipeline.sh character <file>.glb --id <id> --answer drop=none --answer weapon=none`
3. For each clip: `tools/anim/import_clip.sh <id> <file>.glb --anim <clip> --name <clip> --bonemap tools/anim/bonemaps/storm.json`
   (add `--loop` for idle).
4. In `content/skins/<id>_default.tres` point `anim_idle`, `anim_hit`, `anim_defeat`, `move_anims` and `moments` at
   `imported/<clip>`.
5. `tools/pipeline.sh style <id>`, the content check, and stills of him in a battle.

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
- `look.py` prints every bone with its place (`BONE ... @ x y z`): compare those of two bodies before making one a skin of the other.

## 2. List the clips, then export
- Edit `tools/storm/plans.py`: folder, model, clip files, and which source clip becomes `idle`, `basic`, `light`,
  `heavy`, `ultimate`, `hit`, `stagger`, `defeat`, `victory`. First run it with no `out` to get `clips.tsv`
  (every clip with its length and how far the hips travel). Pick clips that travel little; most ultimate clips fly
  10 m or more and cannot play on a fixed battle stage. Naruto's list: `storm-clips-naruto_last.tsv`.
- Choosing clips by eye: `sheet.py <plan.json> <folder>` takes 8 stills of every clip that stays in place, straight from the pack's files;
  `~/.cache/compare-venv/bin/python -I tools/storm/sheet_join.py <folder> <out.png>` joins them, one named row per clip.
- A part that comes out bright pink has a picture the mod left to the game itself (Mecha-Naruto's headband). In the plan, `"drop"` leaves out
  parts by name and `"pictures"` gives a material another picture.
- Export ONE clip first and look at the stills, then all: `tools/storm/blender.sh export.py <plan.json>`.
  It writes the `.glb` and five stills per clip. Blender runs in the background through `tools/heavy.sh`.
- The script already handles three traps: doubled animation curves (the importer add-on fails on them), bone names
  with a model prefix (`6kcm00t0 pelvis` becomes `pelvis`), and eyes and teeth that hang from a bone and would float
  beside the hero.
- A body for a skin: leave `clips` empty and set `out`; `export.py` saves the `.glb` and stops (no stills).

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
- **Memory (31 December):** one clip import needs up to 3.0 GB and the pipeline command 3.1 GB, more than the queue's guess of 2.0 to 2.4.
  When the PC is full the guard then stops the job. Set `HEAVY_MB=3200` for both.
- **Picking up a stopped pipeline command:** run `tools/pipeline.sh character <id>` with the id only. Giving `--answer drop=none` again
  makes it forget everything from the rig step on and start over.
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
- A chakra-mode body looks like a flat cream statue after the pipeline. Give it its glow (next section).
- Choose clips from `clips.tsv`: hips travel small. The four-letter `skl`/`spl` clips often fly metres away.
- Defeat: the `dow0` clip keeps the hero upright (the game presumably lays the body down itself), and `dsf0`/`dsb0`
  are slides and flips. The skin keeps the shared defeat.
- Move names and numbers are stand-ins: the mod does not say what the jutsu are called.
- The thighs hang from the spine bone in Storm skeletons; the bone map is right all the same.
- The clips carry no effects (no Rasengan, no chakra): those are the game's own particle files and are not converted.
- `tools/pipeline.sh character` rewrites `pipeline/board.json`; a helper puts the saved one back
  (`git show HEAD:pipeline/board.json > pipeline/board.json`).

## A chakra-mode body: give it its glow
Naruto's `6kcm` body (Minato has one too) is pale cream with dark red lines in its own texture; Storm's shader lays
the orange glow on top. We bake it in once, after step 3 (words: a **ramp** is the small picture that says what colour
the shadow side takes; the **toon file** is `content/presentation/toon/<id>_toon.tres`):
1. `tools/storm/blender.sh chakra.py <look folder> <code>_tex_<code>body_0.png <code>_tex_<code>_falloff00_0.png FF9800
   assets/characters/<id>/toon <id> FFBE00` writes a golden body texture, a yellower hair texture with dark markings and two ramps tinted by the
   pack's orange gradient (`falloff00`). `FF9800` is Naruto's gold, `FFBE00` his hair.
2. In the toon file, point every surface except the eyes at `<id>_chakra_base.png` (hair: `_chakra_hair.png`), `_chakra_warm` and `_chakra_cool`.
3. Make it glow with `glow_key` (colours near this one glow): set it to the same colour as that surface's texture, `glow_key_range` 0.3 and
   `glow_key_strength` about 0.2 on body and hair, lower on the face so it stays readable. Dark lines do not glow.
   A brighter edge is `rim_strength`. No shader change is needed.
4. The pipeline's style step rewrites the toon file: run it again only if you redo these lines afterwards.

## Time per hero
On a busy PC the pipeline command took about 35 minutes (style 7, stock 8, moves 6, check 7), converting and looking
about 30, clips and kit about 20. Importing the 8 clips took another 1.5 hours and the four strips up to 1 hour, both in the
heavy-job queue. Budget 3 hours per hero, mostly waiting; several heroes can queue together.

# Hero pipeline audit: where the 2 to 3 hours go

> **Read this first.** This is a read-only audit of the scripts that bring a new hero into the game (nothing was run or changed).
> Verdict: one hero causes roughly 60 to 80 separate Godot starts, and about 50 of them are avoidable, because clips and pictures are done one Godot start each although a many-clips-in-one-start tool already exists.
> Next step: make the stock-clip step and the Storm step use `tools/anim/import_clips_batch.gd` (change 1 below).

A "Godot start" means launching the Godot program once from the command line. Each start loads the whole project before doing any work, which is the slow part on tonight's overloaded disk. A "clip" is one saved animation (idle, a hit, a victory pose).

Two things in the job text do not match the main folder: `tools/pipeline.sh` is only a 6-line launcher (the real code is `tools/pipeline/pipeline.py`, `hsr.py`, `hsr_late.py`, `character.py`, `board.py`), and `tools/storm/hero.sh` and `tools/storm/make_kit.py` **do not exist here** (the Storm folder holds `into_game.py`, `export.py`, `render.py`, `run.sh` and small helpers). They may sit in a helper's folder that was not joined yet.

## 1. Step-by-step map

### A. One Star Rail hero: `tools/pipeline.sh hsr <name>`

Step list from `tools/pipeline/hsr.py:49-66`. Godot-start counts marked "about" were read from the calls I saw, not measured.

| Step | Program | Godot starts | Writes |
|---|---|---|---|
| export | Python (game-file exporter) | 0 | `inbox/<id>/hsr_export/` |
| model | Blender (inspect, convert) | 0 | `pipeline/<id>/manifest.json`, one rigged `.glb` |
| bonemap | Python (`match_bonemap.py`) | 0 | the bone map (which of the model's bones is the arm, the leg and so on) |
| textures | Python / Blender | 0 (not read in detail) | colour pictures on the model |
| scale | Blender, then Godot | 2: whole-project import + `check_import.gd` (`pipeline.py:704-705`) | `assets/characters/<id>/<id>.glb`, `.import`, model scene |
| cloth | Python, Godot | not read | cloth chains |
| clips | Godot | about 5: `hip_scan.gd`, `detect_hits.gd`, `make_reset.gd`, `fix_clips.gd`, `lib_dump.gd` (`hsr.py:663-711`), plus the clip import itself | `<id>_imported.res` (the clip library) |
| moments | Python (`write_hsr_skin.py`) | 0 | `content/skins/<id>_default.tres` |
| weapon, toon, marks, data, body | mixed | not counted (`hsr_late.py:210-446`) | weapon scene, toon look, hit marks, placeholder stats |
| cameras | Python (`hsr_camera_bake.py`) | 0 | baked camera files, `pipeline/<id>/clips_all.md` |
| check | Godot many times | `ready_check.sh` (1 or more) + one `motion_meter.sh` per move + one `sheet.sh` per clip (`hsr_late.py:523-533`) + the full `tools/verify.sh` (`hsr_late.py:478`, itself several starts and about 4700 MB) | report, sheets, **and rewrites `pipeline/board.json`** (`hsr_late.py:520`) |

### B. A generic or Naruto Storm hero

`tools/pipeline.sh character <file>` then `tools/storm/into_game.py <hero>`.

| Step | Program | Godot starts | Writes |
|---|---|---|---|
| inspect, rig, style | Blender | 0 | manifest, rigged `.glb`, styled `.glb` |
| import | Godot | 2, up to 4 with the automatic retry (`pipeline.py:704-705`) | `.glb`, `.import` |
| anims | Godot | 1 (`pipeline.py:818`) | `<id>_anims.res` |
| qa | Godot | 1 (`pipeline.py:834`) | log |
| sheets | Godot | **6**, one per clip in `RECIPES_FOR_SHEETS` (`pipeline.py:33`, `858-861`) | 6 pictures |
| stock | Godot | **38**: one `import_clip.sh` per catalog clip (`pipeline.py:1265-1270`; `content/animation_catalog/stock_clips.json` has 38 entries) | `<id>_stock.res` |
| shared | Godot | one per shared dance file (`pipeline.py:1197`) | `<id>_imported.res` |
| check | Godot | board (Python) + ready check + sheets (`character.py:755-769`) | report, **`pipeline/board.json`** |
| Storm: `into_game.py` | Godot | **10**: 1 whole-project import (line 35) + 8 clips one start each (lines 37-39) + the marks step (line 51) | `<id>_imported.res`, edits `content/skins/<id>_default.tres` |

So a Storm hero is about 60 Godot starts before any film is made.

## 2. Where Godot starts can be saved

1. **38 stock clips, 38 starts** (`pipeline.py:1265-1270`). `tools/anim/import_clips_batch.gd` already "imports MANY clips of one source file ... in ONE Godot run" (its line 2), but nothing under `tools/pipeline/` or `tools/storm/` calls it (searched). Stock clips come from different source files, so the batch script needs a spec with a file per clip (a small change), then 38 starts become 1.
2. **Storm: 8 clips from the SAME `.glb`, 8 starts** (`tools/storm/into_game.py:37-39`). This is exactly the case the batch importer was built for. 8 starts become 1, no importer change.
3. **Sheets, one start per picture** (`pipeline.py:858`, `hsr_late.py:531`). `sheet.gd` could take a list of clips and draw them all in one start. 6 starts become 1.
4. **Whole-project import where only the hero's files are new** (`pipeline.py:703-704`, `into_game.py:35`). Godot's `--import` scans every file in the project; the comment says "it only does new work for the new files", but the scan of `assets/` is what is slow on this disk. Godot has no "import one file" switch, so the gain is from doing it ONCE per hero: today `import`, `add-skin` and `into_game.py` each run their own.
5. **The five small scripts in the Star Rail clips step** (`hsr.py:663-711`: hip scan, hit detection, reset pose, clip fix, library dump) each load the same library in their own start. One wrapper script that runs them in order in one start saves 4.
6. **The full check inside each hero** (`hsr_late.py:478`). `tools/verify.sh` is the most expensive command in the repo and is refused in a helper's folder (exit 77, per `docs/helper-brief.md`). The switch `HSR_SKIP_VERIFY` exists (line 476) but is off by default. Make skipping the default in a helper folder.
7. **Automatic second try on every failure** (`pipeline.py:167-169`, `1271-1272`, and `import_clip.sh:107`). A real failure costs two, sometimes four, Godot starts before it is reported. Retry only on the known start-up exit code (5), as `import_clip.sh` already does.
8. **`check_import.gd` right after import** (`pipeline.py:705`) and `qa` after `anims` could each be folded into the start before them.

## 3. Files every hero job edits (merge clashes)

- **`pipeline/board.json`** (4550 lines, checked). `tools/pipeline/board.py:372` rewrites the whole file on every `tools/pipeline.sh board`, and both one-command flows call it in their check step (`hsr_late.py:520`, `character.py:769`). It is a *generated* file: everything in it is worked out from other files. Fix: stop saving it in git, or write `pipeline/<id>/board_row.json` per hero and let the table command read the folder. Smallest fix: a `--no-write` switch used by the two check steps. Note the owner rule "nothing of the game is git-ignored": the board is a report, not a game part, so it qualifies, but the coordinator should confirm.
- **`content/meta/meta.tres`, `content/run/run.tres`, `docs/assets.md`, the hidden-hero lists in tests: not read in this audit** (out of time). The layout I would propose, to be checked against the real files: each hero adds one small file, `content/roster/<id>.tres`, holding its roster flags (hidden or shown, run pool, starter or not, signature weapon). The loader (the content registry under `game/`) lists the folder at load, as it already does for `content/characters/`. `meta.tres` and `run.tres` then keep only global numbers. Tests read "hidden" from the same per-hero file instead of a list typed into a test. `docs/assets.md` is already only an index (CLAUDE.md says rows go to `docs/assets/<hero id>.md`); generate the index from the folder instead of editing it by hand. `tools/validate_content.gd` gets a check for the new resource type.
- This pattern is already used and works for sounds, subtitles and faces (`content/audio/sounds/<hero>.tres` and so on, per `docs/helper-brief.md`).

## 4. Bugs and fragile spots

| Where | What | Why it matters |
|---|---|---|
| `tools/storm/run.sh:3` | `B=/tmp/claude-1000/s/137916078249/scratchpad/batch`: a path into ANOTHER session's temporary folder, and it runs `render.py` and `page.py` from there, not from the repo | Breaks after a reboot or cleanup; the Storm preview cannot be rebuilt from the repo alone |
| `tools/storm/run.sh:8` | Calls Windows `blender.exe` directly, not through `tools/heavy.sh` | Goes around the memory guard |
| `tools/storm/into_game.py:22` | Calls `tools/heavy.sh` from inside a script | If a helper starts this script under `tools/heavy.sh` (the natural thing), it breaks the rule "never call heavy.sh from inside a script that already runs under it" and can deadlock in the queue |
| `pipeline.py:1195` and `1249` | "Already imported?" is `name.encode() in lib_bytes`: a plain text search in the binary file | A clip named `Hit` is found inside `HitHeavy`, so a missing clip is reported as up to date |
| `pipeline.py:1187`, `1244` | The "tools changed" stamp covers every import tool file | Any edit to `import_clip.gd` (1355 lines, edited often) makes all 38 stock clips re-import for every hero: 38 starts each |
| `pipeline.py:693-694`, `1117` | Deletes the hero's cached import before importing | Forces a re-import even when the `.glb` did not change |
| `pipeline.py:70` | Hint says "Sheets need a display (they open a Godot window)" | Out of date and against the owner's no-window rule; a helper may follow it |
| `hsr_late.py:478-480` | In a helper folder `verify.sh` exits 77 with no `RESULT` line, so the result is "unknown" | The report shows an unclear state instead of "skipped here, coordinator runs it" |
| `hsr_late.py:481` | Pattern `\bFAIL|FAILED|ERROR\b` binds the word edges to the wrong parts | Matches words such as `FAILOVER` or `XERROR`; minor noise in reports |
| `pipeline.py:1501-1504` | `cmd_all` runs `shared` and `stock` every time, even with nothing new | Cheap when stamps match, but each reads the whole library file per clip check |

## 5. The ten changes that save the most time

| # | Change | Saves per hero | Size | Needs Godot to check |
|---|---|---|---|---|
| 1 | Stock step uses one batch import (spec with a file per clip) | about 37 starts | medium | yes |
| 2 | `into_game.py` uses `import_clips_batch.gd` for its 8 clips | 7 starts | small | yes |
| 3 | Stop writing `pipeline/board.json` from hero jobs (`--no-write`, or per-hero row files) | every board merge clash | small | no |
| 4 | Skip `verify.sh` by default in a helper folder; coordinator runs it once for all heroes | the biggest single job, 4700 MB | small | no |
| 5 | `sheet.gd` draws a list of clips in one start | 5 or more starts | medium | yes |
| 6 | One whole-project import per hero, at the end of the file-writing steps | 1 to 3 starts | small | yes |
| 7 | Retry only on exit code 5, not on any failure | 1 to 3 starts on each real failure | small | no |
| 8 | One wrapper for the five scripts of the Star Rail clips step | 4 starts | medium | yes |
| 9 | Per-hero roster file instead of rows in `meta.tres` / `run.tres` / test lists | merge clashes, not starts | large | yes |
| 10 | Stamp stock clips by the import settings, not by every tool file; fix the name-in-bytes check | avoids 38-start re-imports across all heroes | small | no |

Changes 1 to 4 are about one helper run together and remove most of the waiting.

## Not checked

- `content/meta/meta.tres`, `content/run/run.tres`, `docs/assets.md` and the hidden-hero test lists: not opened. Part 3's layout for them is a proposal from the pattern, not from their contents.
- `tools/blender/*`, `tools/hsr/*`, most of `tools/anim/*`, the two skills and `docs/plans/character-pipeline.md`: not read.
- Steps textures, cloth, weapon, toon, marks, data, body: Godot starts not counted.
- `tools/storm/hero.sh` and `make_kit.py`: not in the main folder, so not audited.
- How many starts `ready_check.sh`, `motion_meter.sh` and `verify.sh` cause inside; no timings were measured (nothing was run).
- Whether `import_clips_batch.gd` handles the stock options `--in-place`, `--trim`, `--source-turn-y` per clip (its header says it does: `in_place`, `trim`, `turn_y`), not tested.

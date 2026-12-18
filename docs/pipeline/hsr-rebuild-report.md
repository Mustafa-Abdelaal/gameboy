# One command for a Star Rail hero: rebuild test and the Phainon probe (P15, session S3)

> **Read this first**
> `tools/pipeline.sh hsr <name>` now has all its steps except the optional face expressions (step 11, off by default).
> Archer was rebuilt from his export as the scratch hero `archer_p15` and `compare_hero.py archer archer_p15` says **same result**.
> Phainon went through all 15 steps as `phainon_probe`: one question asked, no code edit needed to run him.
> Written 2026-12-18. Design: `hsr-one-command-design.md`. Numbers the steps use: `content/clip_marks/hsr_guess_limits.tres`.

## What session S3 added

| Step | File | What it does |
|---|---|---|
| 9 weapon | `tools/pipeline/weapon_setup.py`, `weapon_fist.gd`, `tools/blender/weapon_extract.py` | Lists the meshes of `*_Model_Others.fbx`. None means no weapon. One mesh named `Weapon` builds `assets/weapons/<id>_weapon/`, puts the grip on the fist line measured from the finger bones (Welt's method) and draws an idle sheet and a strike sheet. Any other file is a question. |
| 10 toon | `toon_setup.py` (new extra-set rule), `hsr_late.py` | Runs `toon_setup.py`, links `toon_preset` in the skin, picks the face shadow map (adult male at 1.75 m or taller, else the manifest's `hsr.face_map`, else a question). An extra `<Part>_Color` / `_LightMap` / `_Mat_<Part>` set gets a surface with the body ramps. |
| 12 marks | `hsr_late.py`, `detect_hits.gd` (new `--min-score`) | `detect_hits.sh --write` for every move clip. Blows under score 0.5 are listed as guesses. A weaker second blow is looked for with a lower threshold. The ultimate's first blow must land 1.0 to 1.8 s into the trimmed clip, else a question. |
| 13 data | `hsr_late.py` | `make_character.sh` with Archer's stats; each move is rolled from the closest move template; hit count equals the number of marks. Never touches the run roster. |
| 14 body | `hsr_late.py` | `measure_bodies.sh <id>`. |
| 15 check | `hsr_late.py` | `ready_check.sh`, board, `motion_meter.sh` for basic, heavy and ultimate, six sheets, `tools/verify.sh`. Writes `pipeline/<id>/work/hsr_report.md`. Stylised FAILs are listed, not stopped on. |
| compare | `tools/pipeline/compare_hero.py` | `compare_hero.py <a> <b>`: bone map, manifest choices, clip library, skin moments, hit marks within 0.05 s, cloth and toon files, board row, ready_check FAIL list. |
| numbers | `content/clip_marks/hsr_guess_limits.tres` + `game/content_types/hsr_guess_limits.gd` | Every number above, with checks in `validate()`. |

Two fixes made while proving it:
- The clip step left `pipeline/<id>/clips.json` (the import's own record) listing 30 clips after the second pass kept 16 in the library, so the board counted 15 unused clips instead of 1. Step 7 now drops the clips that are not in the library from that record.
- The compare had an allowed difference "unused clip count differs" because of that. It is removed: the board rows now match exactly.

## Archer rebuilt: the final compare

Run: `tools/pipeline.sh hsr archer --id archer_p15 --from bonemap` (steps 3 to 15 end to end, no question, the check step took 16 minutes because of `tools/verify.sh`), then:

```
compare_hero: archer (reference) against archer_p15
compared: 52 bones mapped, 16 clips of the reference, 21 skin entries, marks on 5 clips, cloth, toon, moves, board row, ready check
board row of archer: O O O O O O O O O O TC.F.. 1 Ani_Skill02 shared by heavy, signature; 1 unused clip(s)
ready check FAILs of archer (both heroes must show the same ones): QA imported/Ani_Skill01

DIFFERENCES THAT COUNT (0)

ALLOWED DIFFERENCES (rule, then what was found)
  - the scratch library holds every battle clip the export has; the hand-made one only the clips it uses  (none found)
  - move numbers, names and texts are placeholders rolled from move templates (the owner tunes them); icons and portraits are hand-made
      moves: numbers: multipliers, energy and texts are rolled placeholders
  - weapon_class, description and the hand-written text of the character file are not generated
      character: placeholder: character file stats copied, weapon_class and texts not generated
  - the scratch manifest carries the runner's hsr block and decided_by records and its own source path
      manifest: decided_by only in the scratch manifest
      manifest: hsr only in the scratch manifest

same result
```

What "same result" does and does not prove:
- The rebuild used Archer's hand choices for in-place, root motion and trim (the manifest was copied, so those are a replay). The fresh guesses (what it would have chosen alone) are written to `pipeline/<id>/clip_guess.json`; their comparison with the hand choices is in `hsr-guess-report.md`.
- Hit marks are within 0.05 s on all five move clips (basic 1, light 2, heavy 3, ultimate 2, assist 1 marks).
- The ready check shows the same single FAIL as the hand-made Archer (Ani_Skill01, a stylised fast move).
- Not compared: sounds, effects, portraits, face expressions (Archer has the face hook, the one command does not build it yet).

## Phainon probe (`phainon_probe`), steps 1 to 15

Result: all 15 steps finished with one question. No code edit was needed to run him.

Questions asked, every one:
1. Step 12 marks: "The ultimate's first blow lands at 0.45 s of the trimmed clip, outside 1.0 to 1.8 s. Accept them, or fix by hand?" Answered `accept` for the probe. The detector score there is 0.03, so the mark is a guess; his ultimate (`Ani_Skill03`, trimmed 0 to 2.37 s) is a fixed-timeline move and the strike is probably later than the detector found. A person must look at the Skill03 sheet. Not a code problem.

Things that needed code, and whether it exists now:
- **Cloak (own texture set `Cloak_Color`, `Cloak_LightMap`, `Mat_Cloak_D`):** there is no Cloak mesh; the Body mesh has UVs above 1, so it is the body's second set. The new extra-set rule in `toon_setup.py` put it into the Body surface as `base_2` / `light_map_2` with the body ramps. Done and working (the board row shows toon, cloth and weapon present: `TCWF..`). Look at a capture to judge the colours.
- **Weapon:** `Others.fbx` holds exactly one mesh, `Weapon` (a 1.91 m greatsword). No question. `weapon_setup.py` built `assets/weapons/phainon_probe_weapon/` and a first-guess grip (offset [-0.001, 0.024, 0.09], rotation [2.4, 2.5, 92.4]). Needs an eye on `pipeline/phainon_probe/work/sheets/weapon_idle.png` and `weapon_strike.png`. A 1.91 m blade held like Welt's cane may sit wrong.
- **Idleshow and Phone:** there is no mesh with those names in his model files (the character file has Body, Face, Face_Mask, Hair; Others has only the Weapon). Only their pictures are in the export. Nothing is drawn, so `hide_meshes` stays empty and no code is needed. The "known props" list in `hsr.py` was not used for him.
- **Texture rule for `Body_Color_L`:** worked without `--map`.
- **Cloth:** `cloth_propose.py` found skirt 10, ribbons 10, hair 12 chains, 111 bones.
- **Clips:** 22 clips; ultimate in place, trimmed 0 to 2.37 s; `Ani_Skill03_End` is a separate clip nobody plays (listed as unused; I did not check whether it is the end of a transformation). Entrance and victory are borrowed (`Skill01_Ready`, `TeamStandBy`).
- **Ready check:** 2 FAILs (`Ani_Skill01` hand pop 10518 deg/s at 1.78 s; `Ani_Skill02` pop 6803 deg/s at 3.65 s). Stylised-move FAILs, listed in `pipeline/phainon_probe/work/hsr_report.md` (moved to trash with the scratch; the numbers are here).
- **Hit marks:** 3 guesses under 0.5: light at 1.517 s (0.11), heavy at 1.117 s (0.32), ultimate at 0.450 s (0.03).
- **verify.sh:** FAILED only because the scratch heroes have no run row and no signature weapon (see below).

## verify.sh and the scratch heroes

`tools/verify.sh` reports the content validator and the tests as failed while a scratch hero exists: the content check wants every character to own one signature weapon and appear in the run config, which a generated placeholder hero does not. That is by design (design doc section 6: "Scratch copy in the repo ... clean up before any commit"). After the scratch was moved to `trash/` (and the board regenerated, so `pipeline/board.json` has no scratch rows) `tools/verify.sh` gave RESULT: PASSED (import, scripts, content, run, boss, roster, numbers, tests).

## What is left

- Face expressions (step 11) are not built.
- A hero from this command still needs: a signature weapon, a run row, a portrait, move balance. That is the golden session's job.
- Weapon grips and the Phainon ultimate marks need a human look; the sheets are in the report of each run.

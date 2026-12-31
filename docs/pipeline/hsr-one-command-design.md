# `tools/pipeline.sh hsr <name>`: one command per Star Rail hero (design for P15)

> **Read this first**
> The design of the one command that takes a Star Rail hero from exported files to a finished fighter. Written 2026-12-18 by an Opus planner, saved by the coordinator. Nothing is built yet.
> Next step: session S1 (section 4). Decisions in section 5 were taken by the coordinator on 2026-12-18 (all "my pick").

Builds on the four hero journeys (Welt, Saber, Archer, Mydei) and the enemy journey (`aml-minion03-journey.md`).

## What it does

`tools/pipeline.sh hsr phainon` takes a hero name and ends with a fighter: model, toon look, cloth, every battle clip, hit marks, skin, placeholder game data and a ready report. When it needs a choice it can't make, it stops with exactly one question, saves where it stopped, and continues from there on the next run. Every step can also run alone. It never runs `pipeline.py wire`, `anims`, `all` or `stock`: those write the generic stiff clips into the skin.

Words used here:
- **Manifest:** `pipeline/<id>/manifest.json`, the record of every choice for a hero.
- **Progress file:** `pipeline/<id>/hsr_state.json`, the record of which steps are done.
- **Trim:** the seconds of a clip that are kept.
- **In place:** a dash clip whose out-and-back hips travel is removed, because the battle moves the hero itself.
- **Root motion:** the clip's hips may travel (only death clips).
- **Moment:** a battle beat that plays a clip (idle, basic, light hit, stagger start ...).
- **Hit mark:** the second a blow lands, so the damage number shows then.

## 1. The steps, in order

Two kinds of stop. A *question* is a choice for the owner; the answer goes into the manifest. A *failure* is a broken tool: it prints the log tail and the hint text `pipeline.py` already has. Every step runs alone with `--only <step>`. **NEW** means it must be written.

1. **export**: get the game files. In: the name and skin folder (default `avatar_00`). Out: `inbox/<id>/hsr_export/avatar_00/{model,textures,anim}`. If `/mnt/c/Users/Mustafa/Downloads/hsr/<name>/avatar_00` exists copy it, otherwise run `python3 -I ~/.claude/skills/hsr-export/hsr_export.py export <name>`. Check: the `*_Model_Chara.fbx` is over 1 MB and there is at least one `Ani_*.anim`. Question: "The game has no hero called `<name>`; close names: ... Which one?"
2. **model**: existing `pipeline.py init`, `inspect`, `convert`. Out: manifest (first time only), `work/inspect.json`, `work/<id>_rigged.glb`, `work/inspect_renders/front.png`. Failure: Blender can't read the FBX.
3. **bonemap**: wire in `tools/anim/match_bonemap.py <rigged.glb> <id>` (template `hsr_unity`); on exit 0 run the existing `pipeline.py bonemap` as the check. Out: `pipeline/<id>/bonemap.json` with `"checked": true`. Question when match_bonemap exits 3: "The skeleton is not the usual Star Rail one (missing: X, Y). Let a review agent check the best guess, or stop?"
4. **textures**: `apply_textures.py` with two **NEW** rules: no `Body1` means use `Body_Color_L` for Body (Archer and Phainon needed `--map` by hand); meshes in the manifest's `hsr.hide_meshes` are dropped (known props: `Idleshow`, `Phone`). Question: "Mesh X has no colour picture. File A, file B, or a prop to hide?"
5. **scale**: `rescale_mesh.py <glb> 100` if the height in inspect.json is under 0.1 m, then `pipeline.py import --redo` and `model`. Check: new height 1.2 to 2.2 m. Question: "He comes out 0.9 m tall. Right (a child hero), or wrong?"
6. **cloth**: **NEW** `cloth_propose.py` writes `pipeline/<id>/cloth.json` if missing: it finds chains of two or more bones named like Saber's and Archer's families (skirt, Ribbon, Hair, ClothBack, Cloak, Cape, belt, Pendant) and uses Archer's numbers scaled by height. Then the existing `cloth_setup.py <id> --no-skin` sets `exclude_bones`. Runs before the clips so they import once. Never stops; no chains means no cloth, and the report says so.
7. **clips**: clip list is every `Ani_*` except `*_Camera`, in `hsr.clips` (the export step keeps every `.anim`, and the later `cameras` step bakes the camera files and lists all of them in `pipeline/<id>/clips_all.md`). Pass 1: existing `port_pack.sh` (`--fingers --fps 60 --no-clearance --loop-auto`). Then `hip_scan.gd` (**NEW** `--json`) feeds **NEW** `propose_clip_options.py`, which guesses: in place when the hips go out more than 0.3 m and come back; root motion on for `Die*`; start trim 0.05 s for a jump in the first 0.1 s; a camera cut is a single-frame hips turn over 90 degrees in a clip that doesn't keep spinning. Pass 2: `port_pack` again with the settings, then `make_reset.gd`, then `fix_clips.gd` if `fixes.json` exists. `--fit-body` does not apply (own clips). Question only for a camera cut with blows on both sides: "Ultimate Ani_Skill03 has a cut at 4.83 s. Keep part A (0 to 4.8 s) or part B (4.9 to 8.1 s)?" with a picture `work/sheets/Ani_Skill03_cut.png`.
8. **moments**: **NEW** `write_hsr_skin.py` writes `content/skins/<id>_default.tres` from the standard table unless the manifest overrides: idle StandBy, basic Skill01, light MazeAttack01, heavy Skill02, ultimate Skill03, assist MazeSkill01, signature Skill02, support Skill01_Ready; entrance and ready Skill01_Ready, light hit Hit_L, heavy hit Hit_H, stagger State_Stun / _Loop / _Recover, revive Revive, victory TeamStandBy. Missing entrance or victory clips are borrowed and listed in `borrowed_moments`. Links the cloth. If the skin exists it only fills empty fields and lists differences. Question: "No clip for the ultimate. Use Skill02 (as for Mydei)?"
9. **weapon**: list meshes in `*_Model_Others.fbx`. None: no weapon. One mesh named `Weapon`: **NEW** `weapon_setup.py` builds `assets/weapons/<id>_weapon/`, places the grip on the fist line measured from the finger bones (Welt's method) and draws an idle-plus-strike sheet for review. Question: "The extra file holds knife, knife, bow, sword. Which does he hold, or none?" (Archer: none.)
10. **toon**: existing `toon_setup.py <id> <textures> [--weapon Weapon] [--face-map]`, then link `toon_preset` in the skin. Face shadow map: adult male if body type is standard and the hero is 1.75 m or taller; otherwise the manifest's `hsr.face_map`. **NEW:** any extra `<Part>_Color` / `_LightMap` / `_Mat_<Part>` set (Phainon's Cloak) gets a surface that uses the body ramps. Question: "Which face shadow map: short woman, tall woman, girl, boy?"
11. **face** (optional, `--face`, off by default): export `Emo_*` clips, convert with `unity_anim_to_glb.py`, copy Welt's `face_clips.json` matching clips by name, then `face_import.sh`. Later, once the face hook is in `combatant_view.gd`.
12. **marks**: existing `detect_hits.sh ... --write --character=<id>` per move clip. Blows scoring under 0.5 are listed as guesses. Ultimate check: the strike should land 1.0 to 1.8 s into the trimmed clip (hero ultimates use a fixed timeline). Question: "The ultimate's strike lands at 3.1 s. Move the trim start to 1.6 s?"
13. **data**: existing `make_character.sh`, stats and move templates copied from `hsr.data_template` (default `archer`); each move's hit count equals its number of marks. Writes `content/characters/<id>.tres` and `content/moves/<id>_*.tres`. Every number is a placeholder. Never touches the run roster.
14. **body**: existing `measure_bodies.sh <id>` writes `content/body_profiles/<id>.tres`.
15. **check**: `ready_check.sh <id>`, `tools/pipeline.sh board`, `motion_meter.sh <id> basic|heavy|ultimate`, sheets of StandBy, Hit_L, Skill01 to 03 and Die, then `tools/verify.sh`. Writes `pipeline/<id>/work/hsr_report.md` listing stylised FAILs for the owner; does not stop on them. Failure only if the model doesn't load or a moment points at a clip that doesn't exist.

## 2. The manifest

Keep every key that exists today (`port_pack`, `cloth_setup`, `write_model_scene` read them): `id`, `display_name`, `source`, `weapons`, `deterministic`, `root_motion`, `trim`, `in_place`, `exclude_bones`, `borrowed_moments`. Add:

```json
"hsr": {"name": "phainon", "variant": "avatar_00", "export_dir": "inbox/phainon/hsr_export/avatar_00",
  "clips": ["Ani_StandBy", "..."], "skip_clips": [], "texture_map": {}, "hide_meshes": ["Idleshow", "Phone"],
  "moves": {"ultimate": "Ani_Skill03"}, "moments": {}, "weapon_mesh": "Weapon", "face_map": "default",
  "data_template": "archer", "face": false},
"decided_by": {"trim.Ani_Skill03": "auto: camera cut at 4.83 s", "weapon_mesh": "owner 2026-12-20", "in_place.Ani_Skill01": "hand"}
```

A step re-writes only values whose `decided_by` starts with `auto`. Owner and hand values are never touched. For the four existing heroes everything already in the file counts as `hand`. What a step did (files, numbers, warnings) goes in the progress file, not the manifest.

## 3. The progress file and re-running

`pipeline/<id>/hsr_state.json` (new; the old `status.json` stays untouched, the board ignores it):

```json
{"steps": {"clips": {"status": "done", "at": "...", "seconds": 312, "outputs": [...], "notes": ["in_place: Ani_Skill01 (4.9 m)"]}},
 "waiting": {"step": "weapon", "question": "...", "options": ["knife", "bow", "none"], "key": "hsr.weapon_mesh"}}
```

Commands: `hsr <name>` skips done steps and runs the rest; `--from <step>` redoes that step and all after; `--only <step>`; `--answer weapon_mesh=none` writes the answer into the manifest as `owner`, clears `waiting`, continues; `--id <id>` uses a different id (how the scratch copy works). Exit codes: 0 done, 3 a question is waiting, 1 failure.

## 4. Build plan: four sessions

Code goes in `tools/pipeline/hsr.py`, called from `pipeline.py` the way `board` is. Session 3 also writes `compare_hero.py`.

- **S1 (Sonnet/high, 40 to 50 turns).** Runner, progress file, `--from` / `--only` / `--answer`, question printout, steps 1 to 5 (wire in match_bonemap, the Body_Color_L rule, hide props). Proves: `hsr archer --id archer_p15` gives a rigged model with the same bone count, same textures, height within 1 cm of Archer's. Test on Phainon: run steps 1 to 5 as `phainon_probe` and list anything that would need new code.
- **S2 (Sonnet/high, 50 to 60 turns).** Steps 6 to 8 (`cloth_propose.py`, `hip_scan --json`, `propose_clip_options.py`, `write_hsr_skin.py`). Proves, with Archer's hand choices copied in (replay): same clip names, lengths within one frame and track counts as `archer_imported.res`, same skin `moments` and `move_anims`. Proves, with no choices (fresh): a written diff of the automatic guesses against the hand ones. Test on Phainon: steps 6 to 8.
- **S3 (Sonnet/high, 50 to 60 turns).** Steps 9, 10, 12, 13, 14, 15 (`weapon_setup.py`, the extra-set rule in toon_setup) and `compare_hero.py <a> <b>` (bone map, manifest choices, library, skin, marks within 0.05 s, cloth and toon files, board row, ready_check FAIL list). Proves: Archer rebuilt, "same result" passes. Then moves all `archer_p15` files to `trash/` with `tools/cleanup.sh`, never commits them, and points the `hsr-character-import` skill at the command.
- **S4 (Sonnet/medium, about 20 turns, no code).** Run `tools/pipeline.sh hsr phainon`, answer the questions, judge with captures and the board. Done when no code edits and under 20 minutes of work (machine time doesn't count). Any code need is a failed done-check, noted for a fix session.

## 5. Decisions (taken 2026-12-18, the planner's picks)

1. **Game data:** the command writes stats and moves with Archer's numbers as placeholders; the run roster stays the golden session's job.
2. **Phainon's second form (`avatar_10`):** only `avatar_00` now.
3. **Face expressions:** off by default until the face hook is in the battle view.

## 6. Risks

- **New texture sets.** Phainon has a Cloak set and two props (Idleshow, Phone) the scripts don't know. Each build session ends with a test on his files.
- **His ultimate** may be a transformation (separate `Skill03_Camera` / `_End` clips, a second form) and unusable like Mydei's; then the "No clip for the ultimate" question fires.
- **Guesses vs taste.** Automatic trims and in-place choices will differ from hand ones. The replay run proves the steps work; the fresh run measures the guesses.
- **Hit detection** sometimes picks the wind-up (as on the enemies). Low scores are listed as guesses.
- **Weapon placement** is a first guess; Saber's angle was set by eye, so the sheet goes to review.
- **Scratch copy in the repo** sits beside real files, so the content validator sees `archer_p15`. Clean up before any commit.
- **Shared files:** `content/characters` and `content/moves` are in the other session's area too. Commit them alone, straight away.
- **Game updates** make the export map stale (see the hsr-export skill).
- **Godot's first import** sometimes fails once. Keep the existing retry.

## Critical files

`tools/pipeline/pipeline.py`, `tools/anim/port_pack.py`, `tools/anim/match_bonemap.py`, `tools/pipeline/toon_setup.py`, `pipeline/archer/manifest.json`.

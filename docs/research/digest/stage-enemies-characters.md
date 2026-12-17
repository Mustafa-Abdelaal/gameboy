# Digest: stage, enemies and original characters

> **Read this first**
> The golden battle still fights on the green marsh floor with box-and-sphere enemies, and no stage-art work is in the build order yet. Result 23's obsidian arena is the biggest look gain per hour left (about 2 hours for a floor and sky that finally match the art target, about 5 for the whole arena). Real Star Rail monsters (result 16) are the next gain but the export route is untested, so spend 1 hour proving it before committing.
> One next step: build item S1 below (floor shader, sky shader and an obsidian stage file, rehearsal pointed at it).

Written 2026-12-17. Covers results 16 (enemy and creature models), 23 (stage and environment art) and 27 (original characters). The results date from 2026-12-14. I checked every claim against the code as of commit `60952e9` (D01 landed). Nothing was run in Godot; I only read files, searched, and listed folders.

Words used: **stage** is everything around the fighters (floor, far shapes, sky, light, fog). **Backdrop** is the far part nobody walks on. **MultiMesh** draws one shape many times in a single draw call. **Clip state** is a named slot in Star Rail's animation logic (`StandBy`, `Skill01`, `Hit`, `Die`). **Asset map** is AnimeStudio's index of which game file holds which asset.

**Update, same day:** the monster export was tried and works, and the enemy picks changed (Gnaw Sting has only one clip of its own). For enemies follow `docs/research/results/16b-monster-export-test.md`, not E0 to E3 below.

Item codes `S1`, `E1` and so on are defined in this file only. Codes like `B15` and `D01` are in `docs/research/BUILD-ORDER.md`.

## 1. Build items, ranked by visible gain per hour

Sizes are agent hours. The first four are the top; the rest are fallbacks or later.

| # | Item | What it does in plain words | Files | Depends on | Size | Done when | Does it hold? (check first) |
|---|---|---|---|---|---|---|---|
| S1 | Obsidian floor, sky and light | Dark glossy floor with fine cyan hex lines, three gold rings, near-black starry sky. Two new optional stage fields, a new stage file, a new light preset, and the rehearsal battle pointed at it | `game/content_types/stage_data.gd`, `game/battle/stage_builder.gd`, new `game/battle/arena_floor.gdshader` and `sky_void.gdshader` (copy from `docs/research/results/23-scratch/shaders/`), new `content/stages/obsidian_duel.tres`, new `content/lighting/obsidian_duel.tres`, `content/encounters/rehearsal.tres` | D01 (done) | 2 | Capture with `tools/screenshot.sh --rehearse=...` shows the black floor with hex lines and rings; `tools/verify.sh` green | Confirm `StageBuilder._floor()` is one `MeshInstance3D` that a shader material can replace, and `game/battle/battle.gd` `_pick_stage()` returns the rehearsal encounter's stage (it does, line 847 to 849) |
| S2 | Arena and backdrop scenes | A plinth with steps, an edge ring, eight pylons with gold caps, a ring of 56 dark prisms and 40 far spires (MultiMesh), three floating light rings, drifting motes. Fixes the three flaws result 23 listed (see section 3) | `stage_data.gd` (fields `arena_scene`, `backdrop_scene`, `ambience_scene`, `battle_radius`), `stage_builder.gd`, new `.tscn` files under `game/stages/` or `assets/stages/`, scratch `make_stages.gd` as the recipe | S1 | 3 | Capture of the wide shot shows depth: floor, ring of shards, sky, no shard inside the battle circle | Scene files must be saved with a renderer, not `--headless` (headless drops MultiMesh data, result 23 section 6). `tools/godot.sh headless` would hit this |
| E0 | Monster export probe | Find out if Star Rail monsters export at all with the tool we have. List the real asset names for two monsters, export the model, open it in Godot | `docs/research/results/16-scripts/list_monster_assets.py` (untested), AnimeStudio on the PC, nothing in the game | none | 1 | A monster model opens in Godot with textures, and the real clip names are written down | The map exists at `.../AnimeStudio-.../Maps/hsr_map.map`; `list_monster_assets.py` has never run. Stop rule in section 2 |
| E1 | Hollow Sentinel from Automaton Grizzly | Replace the grey box with the real plated monster (folder `W1_Mecha03_00`). It is what the rehearsal enemy already wears (`content/enemies/training_dummy.tres` uses `hollow_sentinel_default`) | `content/skins/hollow_sentinel_default.tres`, `assets/enemies/` new scene, clips converted by `tools/anim/unity_anim_to_glb.py` | E0, B15 (done) | 4 to 6 | Capture of the battle: the real model idles, strikes, flinches and dies, and the toon shader is on it | Section 2 list of what could fail |
| E2 | Mire Gnawer from Gnaw Sting | Same for the insect grunt (`SW_Minion01_02`). Second monster is much faster once E1 works (1.5 to 3 h by the result's guess) | `content/skins/mire_gnawer_default.tres` | E1 | 2 to 3 | Same | Same |
| E3 | Fallback creature | Mesh2Motion spider or kaiju (CC0, four clips named `Idle`, `Attack`, `Hit`, `Death`, which the battle view already finds by name, so no skin fields needed) | scratch tool `16-scripts/merge_creature_clips.gd` | none | 1 | Spider plays four clips in a real battle capture | Result tested this on 14 December in a copy of the repo (test T2). Needs `npx @gltf-transform/cli copy` first because Godot 4.8 rejects the meshopt compression |
| S3 | Stage swap test and validator rules | A test that builds every stage file, fails if a shape sits inside the battle circle or an id repeats | `tests/`, `game/content/content_validator.gd` `_check_stage` | S2 | 1.5 | Test passes and fails on a deliberate bad stage | Must run with a renderer, but `tools/verify.sh` runs Godot headless; needs a separate route |
| S4 | Floor logo decal and water or lava variants | A painted logo on the floor (the Star Rail reference still has one), then the other two stage looks | new stage files | S2 | 0.5 for the decal, 2 to 4 per extra stage | Capture | Only for after the golden battle's first stage is done |
| S5 | `music_key` field on the stage | The stage names a music key that `AudioHub.play_music` plays | `stage_data.gd`, `battle.gd` | none | 1 | Stage change changes the music | Belongs to the sound work, not the stage work; do it with that |
| C1 | VRoid test character | Build a rough original in VRoid Studio, export VRM 1.0, run the pipeline in a scratch copy | VRoid on Windows, `27-tools/vrm_bonemap.py` | none | 3 to 4 | A clip plays on it without twisted limbs | Only needed when the owner wants original heroes |
| C2 | Pipeline reads a VRM's own bone map | `pipeline.sh bonemap` uses the file's exact list before guessing | `tools/pipeline/pipeline.py`, `tools/anim/match_bonemap.py` | C1 | 1 to 2 | VRoid file maps all 54 bones with no hand fix | Same |

## 2. Detail a builder needs

### S1 and S2: the obsidian arena (result 23 sections 4 and 5, scratch `make_stages.gd` lines 160 to 207)

**Stage fields to add to `StageData`.** Today it has sky colours, `lighting`, `tonemap_mode`, fog (`fog_enabled`, `fog_color`, `fog_density`), floor colour and checker, `props`, and particles. Add these, all optional (empty means the old path runs, so the six old stages keep working):

| Field | Type | Meaning |
|---|---|---|
| `floor_material` | `Material` | Put on the node named `Floor` |
| `sky_material` | `Material` | Sky shader; empty keeps the two-colour sky |
| `arena_scene` | `PackedScene` | Platform around (0,0,0), top at y = 0, must contain a node named `Floor` |
| `backdrop_scene` | `PackedScene` | Far shapes, outside `battle_radius`; when set, `props` are ignored |
| `ambience_scene` | `PackedScene` | Moving things (motes) |
| `battle_radius` | `float`, 10.0 | Clear circle, checked by the validator |

Skip `camera_offset` from the result: the camera director (B18, done) now owns shots. Use `music_key` (a `StringName`) not an audio file, if at all (S5).

**Floor material (shader `arena_floor.gdshader`, 91 lines, copy as is).** `pattern` 0 (hex), `cell_size` 1.6, `line_width` 0.02, `line_color` (0.25, 0.7, 1.0), `line_energy` 2.2, `line_fade_start` 5.0, `line_fade_end` 11.5, `ring_color` (1.0, 0.76, 0.38), `ring_energy` 3.0, `ring_radii` (3.2, 7.4, 11.4, 0), `base_color` (0.012, 0.013, 0.018), `base_color_2` (0.03, 0.032, 0.045), `roughness_base` 0.16, `roughness_var` 0.14. Its `emission_scale` uniform is for the ultimate dim (D03); LightingDirector could write it, today it does not.

**Sky material (`sky_void.gdshader`, 43 lines).** `top_color` (0.003, 0.004, 0.008), `horizon_color` (0.03, 0.045, 0.08), `band_color` (0.35, 0.55, 0.95), `band_energy` 0.5, `band_width` 0.04, `cloud_color` (0.05, 0.07, 0.14), `cloud_amount` 0.6, `star_amount` 0.7.

**Lighting preset `content/lighting/obsidian_duel.tres`** (field names as they are in `game/content_types/lighting_preset.gd` today): `ambient_color` (0.10, 0.11, 0.14), `ambient_energy` 0.9, `key_color` (0.85, 0.88, 1.0), `key_energy` 1.2, `key_angle_degrees` (-55, -35), `rim_color` (0.65, 0.85, 1.0), `rim_energy` 2.0, `rim_angle_degrees` (-18, 150), `rim_specular` 0, `agx_contrast` 1.35 (result 09; marsh uses 1.25), `glow_hdr_threshold` 1.0, `glow_intensity` 0.8 (result 09), `saturation` 0.95, `floor_glow` start at 0.5 and tune. Do not copy the scratch file's `key_angle` or `rim_angle` names: they are `_degrees` in the game.

**Fog** stays on `StageData` (the game's `LightingPreset` has no fog fields, the scratch copy does): `fog_enabled` true, `fog_color` (0.02, 0.03, 0.05), `fog_density` 0.004. The scratch also had height fog (`fog_height` -2.5, density 0.35); `StageBuilder._environment()` sets no height fog today, so adding it is optional (about 0.3 h).

**Arena scene.** Disc radius 12 m, obsidian material (0.02, 0.021, 0.028) roughness 0.22, ice-white edge ring (0.7, 0.88, 1.0) emission 2.4, plinth with two steps, eight hexagonal pylons (radius 0.45 to 0.55, height 1.4) at radius 13.9 m, caps (1.0, 0.72, 0.32) emission 3.0.

**Backdrop.** Two MultiMesh rings: 56 prisms at 30 to 52 m, height 10 to 34 m, width 2.5 to 7; 40 far spires at 70 to 95 m, height 20 to 55 m. Three torus rings (radius 24, 33, 42 m, thickness 0.25) floating at height 16, 23, 30 m; the middle one gold (1.0, 0.75, 0.35), the others (0.6, 0.85, 1.0). 40 motes, colour (0.7, 0.88, 1.0), area (26, 6, 26).

**Measured on grey capsules (software renderer):** 46 draw calls in the wide shot, 66,000 triangles, 10.5 ms to build. Hiding the whole `Stage` node drops it to 6 draw calls, which is what the ultimate's "hide the level" step (D03) needs.

**Fix three flaws on purpose** (result 23 section 5): the shard ring reads as one flat wall (add fog or a darker top-to-bottom fade); hex lines near the camera are busy (start the fade at 4 m or lower `line_energy`); keep the floor's reflection to sky only (floor reflections are off until the owner measures frame time, build order `O2`).

**Finally:** point `content/encounters/rehearsal.tres` (today `stage = marsh.tres`) at the new stage. Also point `boss_arena.tres` and `cave.tres` later with a crimson or violet variant (S4).

### E0 to E2: monsters

**The two picks (result 16 section 2.2):**

| Role | Folder | Name in game, rank | Known states | Looks like |
|---|---|---|---|---|
| Hollow Sentinel (plated guard) | `W1_Mecha03_00` | Automaton Grizzly, Elite | `Skill01` to `Skill05`, `Die`, `Die_Hit`, `Die_Fly` | "Reinforced with durable armor so that it could charge into battle" |
| Mire Gnawer (insect grunt) | `SW_Minion01_02` | Gnaw Sting, MinionLv2 | `Skill01`, `PassiveSkill01`, `Die`, `Die_Hit`, `Die_Fly` | "quantum toxins in their mandibles" |

Nobody has seen either model. Look at them before keeping them. Spare grunts: `SW_Minion01_00`, `W2_Valkyrie01_02`.

**Clip-state mapping** (result 16 section 2.3, from counts across 442 event files). Skin field to Star Rail state: `anim_idle` to `StandBy`, `anim_attack` to `Skill01`, `anim_hit` to `Hit`, `anim_defeat` to `Die`. `Appear` is the entrance and `Stagger_Loop` could carry a broken look later. All of these are known only from event-file counts; that every monster has `StandBy` and `Hit` is a guess until E0 prints real names. Clip file names are probably `Monster_<folder>_Ani_<State>` (a guess).

**Export steps (result 16 section 2.4, untested):**
1. `python3 -I docs/research/results/16-scripts/list_monster_assets.py <hsr_map.map> ~/.claude/skills/hsr-export/hsr_scan.py SW_Minion01_02 W1_Mecha03_00 --tsv monsters.tsv` prints assets, clip names, blocks and two AnimeStudio commands.
2. Export the model with `--types Animator Texture2D Shader:None` (the `Shader:None` skips the shader parse that hangs).
3. Expect clips missing from the model file (the CLI loads one block at a time). Export clips as text with `--types AnimationClip --names "^Monster_<folder>_Ani_" --export_type Convert`.
4. Put them on the model: `python3 -I tools/anim/unity_anim_to_glb.py <model.glb> <out.glb> *.anim --fps 60 --strip-prefix <regex>`. **The regex in result 16 is wrong for these folders**: `'^Monster_[A-Za-z0-9]+_\d+_'` needs digits right after the first word, but folder names are `W1_Mecha03_00` and `SW_Minion01_02`. The script uses `re.sub` (`tools/anim/unity_anim_to_glb.py:211`), so use `'^Monster_.+?_(?=Ani_)'`.
5. Import the glb in Godot directly, not through `import_clip.gd` (humanoid only). Set `anim_idle`, `anim_attack`, `anim_hit`, `anim_defeat` on the skin.
6. Check axes with `tools/anim/sheet.sh`; the converter's axis flip was tuned on Welt, a monster's top bone may need `--skip-bones`.

**Same as the hero skill (`hsr-export`):** same AnimeStudio CLI and map; one block at a time; `--game SR`; `--types` as separate words; Convert export; `Shader:None`; the converter `unity_anim_to_glb.py` matches bones by name or path hash with nothing humanoid in it.

**Missing for monsters:**
- `hsr_export.py` and `hsr_scan.py` only know `characters/avatar/<name>/avatar_NN/...`. The result's guess for monsters is `characters/characterprefabs/monster/<folder>/Monster_<folder>.prefab`. The scan by folder is `list_monster_assets.py` (untested).
- No `tex` folder convention: textures may not sit under `/texture/` the way hero textures do.
- `pipeline.sh` and `port_pack.sh` need a humanoid bone map; a monster has none. That is why the route goes straight from `.anim` to glb to Godot.
- No ToonPreset for monsters. Do monsters have the hero's light map and ramp? A guess. If not, the toon shader (`game/battle/toon_body.gdshader`) gets only the colour texture and a default ramp. The Welt look came from the light map, and a monster without it will look flatter than Welt.
- No hit marks for monster clips (`content/clip_marks/`), so the timeline falls back to its own contact frame.
- Rig scale: Welt needed a rescale by 100; monsters probably the same.

**Stop rule from the result:** if clips are missing after two fixes, or the body is mirrored, use E3 (the spider). I would add a time box: 6 hours total for the first monster, then E3.

## 3. What is out of date since 14 December

- **Result 23 said BUILD-ORDER has no stage item and put one after B06.** Still true: BUILD-ORDER has no stage-art item at all (phase D, items D01 to D15, has none). I suggest S1 and S2 go ahead of D03.
- **B06 and D01 are done.** The tonemap is `StageData.tonemap_mode = 4` (AgX), glow and exposure are in `content/lighting/*.tres`, `project.godot` has `msaa_3d=2` (4x). Result 23's "add `lighting` once D01 lands" is now plain: the field exists, so the obsidian stage needs a new `content/lighting/obsidian_duel.tres`. The scratch `LightingPreset` has fog fields the game's does not.
- **B18 to B20 are done (camera).** `camera_offset` is not needed. The framing test (B20) was tuned on the marsh with five enemies; check it after S2 since the camera height may change.
- **B15 to B17 are done.** Result 16 section 2.4 step 7 says "the toon shader is not in the repo yet"; it is (`toon_body.gdshader`, `toon_face.gdshader`, `toon_outline.gdshader`).
- **Licence points in results 16, 23 and 27 are not for us.** The owner uses these assets privately and asked not to be warned. I left out result 16's "publishing" question and result 27's Egypt or EU territory notes.
- **The golden-hero choice moved.** `docs/handoffs/autonomous-run-2026-12-17.md` says the golden battle's hero changed from Welt to Kael Ashbrand (a plain free mannequin) and that Star Rail face clips, sounds and voices are skipped. That contradicts the owner's note of 2026-12-17 that Star Rail characters should get the full Welt treatment, and it also leaves the golden battle with an unfinished hero body. Result 27's route (original VRoid characters) does not fix that soon: first character takes about two weeks of evenings.
- **Contradiction inside BUILD-ORDER:** it says "enemy models wait for brief 16" (line 146) and "four new enemies frozen until phase E". Result 16 needs no new enemy, only new skins for the two that exist, so the freeze does not block E1 and E2. D11 (bronze and steel-blue enemy colours, data only) fights the real monster textures: `tint_model` is false on `hollow_sentinel_default.tres`; drop D11's colour part once real models land.
- **Result 27's "build items B14 to B17" naming.** In BUILD-ORDER those are toon textures, shader, face shadow and outline, all done. No smoothed-normal bake script exists in `tools/` (the outline went in without one); the same-facing rule from result 27 only matters if a bake is added later.

## 4. Tested versus guessed

| Claim | Status |
|---|---|
| Result 23: three stages built with shared shaders and MultiMesh rings in a scratch Godot 4.8 project; swap test passes and catches a bad stage; headless saves empty MultiMesh | Tested, on grey capsules and a software renderer (draw counts are real, times are not) |
| Result 23: look on real characters, the toon rim hand-off, real GPU time, HDRI sky, GridMap, decals, contact shadows | Not tested |
| Result 23: all light numbers | Tuned on capsules, treat as starting values |
| Result 16: Mesh2Motion spider and kaiju play four clips in the real battle scene with no code change; converter works on a non-human skeleton | Tested |
| Result 16: 209 monster models, ten candidates, state names, clip counts | Read from public data tables (TurnBasedGameData), not from the game |
| Result 16: export of a real monster, clip names and blocks, textures, axes, how monsters look in Godot, toon shader on a monster, time per monster (4 to 8 h, then 1.5 to 3 h) | Guessed or not tested |
| Result 27: VRM opens in Godot 4.8 as a plain glb with 154 bones; the VRM carries its own bone map; clips retarget; smoothed-normal bake with the same-facing fix gives 0.00% inward normals | Tested on two public sample files |
| Result 27: VRoid Studio itself, the look under our toon shader, outfits via `add-skin`, the two-week plan hours, all AI image and 3D tools | Not tested |

## 5. What to drop or postpone for a golden-stage-only focus

- **Result 27 entirely (C1, C2, the two-week plan):** original characters are the "scale sideways" phase. Heroes for the golden battle already exist (Welt, Archer, Mydei imported; Saber and Phainon exported but not imported).
- **AI 3D generation, AI skies, Meshy, Tripo, Hunyuan (all three results):** result 16 itself says not yet; no tool gives non-human fight clips.
- **Result 16's other eight monsters (Brute, Spitter, boss monsters):** the run is frozen; the golden battle has one or two enemy types.
- **Doomsday Beast (`AML_Boss_00`):** multi-part boss with separate hand deaths, harder to set up.
- **Free Quaternius, KayKit and Kenney packs, GridMap kits, Poly Haven, ambientCG:** different style from Star Rail; the shader-built stage is better and free.
- **Drowned Ruins and Ember Caldera stage concepts (S4 beyond the logo):** only after the first stage is finished.
- **Stage swap test (S3):** worth it once there are three stages, not for one.
- **Floor reflections and the Low or High graphics setting (D14):** wait for the owner's frame-time check.
- **`music_key` (S5):** do it inside the sound work.
- **Painted backdrop cards, volumetric fog, contact shadows:** the gain per hour is small next to S1 and S2.

# 01 · Extract models and animations: is there a better way than the AnimeStudio route?

> **Read this first**
> **Answer:** No other tool can open Star Rail's game files; AnimeStudio stays. What loses data is our own path after it: the Blender step and our clip converter throw away blend shapes, shading data, face-bone and prop movement, visibility switches and clip events.
> **Confidence:** high on what is lost (read in our code and tested on a made-up clip); medium on the fix, because nothing was tried on real game files here.
> **Next step (about 2 hours):** export Welt once as one FBX with materials switched on, open it straight in Godot 4.8 without Blender, and count what arrives (blend shapes, colours, tangents, clips).

Research done 2026-12-14 against repo `main` at `1f3f14e` (2026-12-14). Nothing in the game, its tools or its content was changed. All experiments ran in a scratch folder outside the repo (`/tmp/scratch01`), on a made-up clip, because the real game files are on the owner's Windows PC and not reachable from here.

How to read the marks: **verified** = I read it in the source code or file myself, or ran it; **reported** = a project page or article says so and I did not check it; **guess** = my own reasoning, not yet tested. Every source has a number like [S3]; the list is at the end with the date I read it.

---

## 1. What the brief got wrong or already has

1. **The "23 tracks" problem is already solved.** The brief lists it as an open loss. `docs/pipeline/welt-journey.md` (entry 2026-12-13) says same-skeleton mode in `tools/anim/import_clip.gd` now copies the rotation of all 194 bones, and the library has 195 tracks (hip position + one rotation per bone). **verified** [S1]. So this report does not research it again.
2. **Already solved too:** clips at 60 frames per second (`--fps 60`), finger bones (`--fingers`), the back cloth bone left out and replaced by a run-time spring (`exclude_bones: ["ClothBack"]`, `content/presentation/welt_cloth.tres`), and cuts around camera jumps (manual `trim` per clip in `pipeline/welt/manifest.json`). **verified** [S1][S2].
3. **"The skeleton has no prop or weapon bone"** (welt-journey) is only half true. Welt's model file `assets/characters/welt/welt.glb` has nodes named `prop_JNT` and `dagger_All_JNT` under `Root_M`. They are in the file but not in the skin, so Godot does not treat them as bones. **verified** (scratch script read the glb, 2026-12-14). Whether the game's clips move them is not known yet (**guess** that some do: the names say "prop").
4. The brief says earlier research lives in `docs/research/results/`. That folder did not exist before this report; earlier findings sit in `docs/pipeline/*` and `docs/art/*`. **verified**.

## 2. Words used here

- **Unity bundle / block file:** the packed files the game ships (`StarRail_Data/StreamingAssets/Asb/Windows/*.block`). Star Rail adds its own encryption on top of Unity's format.
- **Skinned mesh:** a 3D model whose points follow bones. **Weights** say how strongly each bone pulls each point.
- **Blend shape** (Blender: shape key; glTF: morph target): a stored second shape of a mesh, mixed in by a number, used for mouths and blinks. An **in-between** shape is an extra step inside one blend shape (for example 50% and 100%).
- **Clip:** one animation. **Curve / track:** the change of one value over time (a bone's rotation, a blend shape's weight). **Key:** one stored point on a curve. **Sample rate:** keys per second the game stored.
- **Root motion:** how far the whole character travels in a clip.
- **Baked physics:** cloth or hair motion that was simulated once and saved as keys. **Run-time physics:** motion the game computes while playing, which is not in the clip at all.
- **Vertex colour, tangent, UV1:** extra numbers per mesh point. In Star Rail they are not paint; the toon shader uses them for shadows and the outline.
- **Asset map:** AnimeStudio's index of every asset in the game files (name, container path, which block, id inside it, a content hash).
- **Manifest:** a small file that lists everything one export produced, with enough detail to redo or check it.

## 3. Findings

### 3.1 What our current route loses (the real answer to "what do we lose today")

The route today: AnimeStudio exports the model FBX and each clip as a Unity text `.anim` file → Blender turns the model into `.glb` → `tools/anim/unity_anim_to_glb.py` puts the clips on the glb → `tools/anim/import_clip.gd` resamples them into Godot animations. [S1][S3]

| # | What is lost | Where | Effect in the game | Mark |
|---|---|---|---|---|
| L1 | **All blend shapes** (mouth shapes like `Mouth_00_A`, eye closes). Blender's FBX importer fails on Star Rail's in-between shapes; our wrapper `allow_fbx_without_inbetween_shapes()` catches the error and returns no shapes at all. | `tools/blender/pipeline_common.py` | No lip shapes, no blinks from shapes. `welt.glb` has 0 morph targets. | **verified** (code + glb read) [S4] |
| L2 | **Vertex colours, tangents and the second UV map.** `welt.glb` meshes carry only position, normal, UV0, joints, weights. Colours are removed on purpose because Godot multiplied them into the base colour and turned Welt brown (2026-12-13). | `tools/pipeline/apply_textures.py`, Blender export defaults | A later toon shader has no outline width, no shadow mask, no smoothed outline normals. | **verified** [S4][S5] |
| L3 | **Every material texture except `*_Color.png`** (light map, ramp, face shadow map) and all material settings. AnimeStudio's command-line tool also defaults `exportMaterials` to False, so no material files are written. | `apply_textures.py`; AnimeStudio `App.config` | Flat colour only. | **verified** [S5][S6] |
| L4 | **Float curves in clips:** blend-shape weights, show/hide switches (`m_IsActive`, for example a weapon appearing), script values. The converter reads only rotation, position and scale sections. | `unity_anim_to_glb.py` `parse_anim` | Face expressions that use shapes, weapon pop-in and similar cues are missing. | **verified**, tested (3.7) |
| L5 | **Clip events** (`m_Events`, the game's own "hit now", "sound now" markers) and euler-angle and object-swap curves. | same | We set hit timing by hand instead of reading it. | **verified**, tested |
| L6 | **Per-bone position and scale** for every bone except the hips. The importer only writes hip position and per-bone rotation. Face bones (jaw, lips, eyelids) and `prop_JNT` often move by position; eye squash uses scale. | `import_clip.gd` (tracks added only at lines 597, 614, 819, 828) | Face moves less than in the game; props cannot follow. | **verified** (code); effect on real clips is a **guess** |
| L7 | **Native timing.** Keys are thinned to the `--fps` value in the converter, then resampled a second time in Godot. Asking for 60 cannot add detail above the clip's own sample rate; asking for less than the clip's rate drops keys. The clip's `m_SampleRate` is never read. | both tools | Small: fine at 60 if the game stores 30 or 60. | **verified**, tested |
| L8 | **Face-expression clips** shipped inside the model FBX. `convert_to_glb.py` exports with `export_animations=False`. | `tools/blender/convert_to_glb.py` | Unknown until checked: Star Rail models carry `Emo_*` / `PhotoGraph_*` expression clips that Hoyo2VRC turns into shape keys. | code **verified**; that our exports contain them is a **guess** [S12] |

Not lost: skin weights (194 joints, `WEIGHTS_0` present), all ~70 face bones as bones, body rotations at 60 per second. **verified**.

### 3.2 Question 1: every tool that can read these files

Only tools with Star Rail's own decryption can open the block files. Everything else stops at the first file.

| Tool (version read) | Opens Star Rail files? | Skinned mesh + weights | Blend shapes | Clips at full rate | Materials | Particles | Runs on Linux / no window | Mark |
|---|---|---|---|---|---|---|---|---|
| **AnimeStudio** (Escartem, `76234e9`, 2026-11-14, the build the owner uses) | **Yes** (game option `SR`, decrypts blocks, decodes Star Rail's compressed clips with its own native library) | Yes, to FBX | Yes, `exportBlendShape` on by default | Yes: compressed clips decoded one key per stored sample; written to `.anim` with `m_SampleRate` | Material settings as JSON, **only if** `exportMaterials=True` (off by default in the command-line tool) | Particle systems are not an export type (absent from its `types` list in `App.config`); the repo already dumps effect prefabs with its own script | Builds for Windows x64 only; command-line tool runs from WSL through Windows interop (that is what `tools/hsr/` already does) | **verified** [S6][S7] |
| HoYoStudio (razmoth / seiKiMo fork of AssetStudio) | Yes, older games' versions | Yes | Yes | Older; no Star Rail clip fixes since | Partly | No | Windows; has a command-line tool | **reported** [S13]. Its own page calls its release "probably the last". AnimeStudio is the maintained successor. |
| _Studio (Modder4869) | Older Star Rail versions | — | — | — | — | — | — | not read beyond the search result; treat as older line [S14] |
| AssetStudioMod (aelurum, `aa13151`, 2026-11-01) | **No** (no miHoYo support; handles Chinese-Unity encryption only) | Yes | Yes | Yes for normal Unity clips | Yes | No | Command-line tool runs on Linux and Mac | **verified** [S8] |
| AssetRipper (`65a5407`, 2026-12-13) | **No** (reports "likely encrypted or using a custom compression algorithm") | Yes | Yes | Normal Unity only; glb export writes no clips | Yes | Writes them as Unity assets | Yes, has a `--headless` web mode | **verified** [S9]. Has a paid Premium edition; not needed. |
| UABEA (`057e2f6`, 2026-05-11) | **No** | It is an editor, not an exporter; its author points to AssetRipper/AssetStudio for exporting | — | — | — | — | Cross-platform | **verified** [S10] |
| UnityPy (`4d3022d`, 2026-12-11, Python) | **No** (no miHoYo code) | Mesh to `.obj` only, no weights | No | No | No | No | Yes | **verified** [S11] |
| SR Model Importer / XXMI (3DMigoto mods) | Not a file reader: it hooks the running game and dumps what the graphics card draws | Mesh buffers, no clean bone names | No | **No clips** | Shader buffers | No | Windows, inside the live game | **reported** [S15]. Its page warns that using it on official servers carries "a high risk of being banned". Not suitable. |

**Result:** AnimeStudio is the only maintained tool that does the decryption and the Star Rail clip decoding. **verified** (the others' source has no Star Rail code). So "a better tool" is not the gain; a better path after AnimeStudio is.

### 3.3 Question 2: how the Blender, Unity and VRChat communities get complete characters

- **HoyoToon** (Unity shaders, `d9e5ca2`, 2026-08-10) shows what the toon look reads from each mesh point: position, normal, **tangent** (outline direction = the smoothed normal stored in the tangent), UV0 **and UV1**, and **vertex colour**: alpha = outline width, green/blue = face and lip outline fixes, red = shadow factor. **verified** in its Star Rail shader source [S16]. This is exactly the data L2 removes.
- **Setup Wizard for Blender** (michael-gh1, `fb942ec`, 2026-08-10) builds full characters from AnimeStudio output plus the **material JSON files** (light map, ramp, face shadow map, outline materials). For Star Rail it **requires "Better FBX"**, a paid Blender add-on (price not checked; not needed for us). **verified** [S17].
- **Hoyo2VRC** (`8988b8e`, 2025-07-21, GPL-3) converts Star Rail models for VRChat: it uses Blender's built-in FBX importer and bakes the face clips named `Emo_*`, `Ani_*`, `PhotoGraph_*` into shape keys on the `Face` mesh; it expects shape keys like `Mouth_00_A`, `00_Close01_Eye`. **verified** [S12]. So the face is driven both by bones (clips) and by blend shapes.
- **AnimeStudio's own guide** exports a character by picking the `avatar_…` game object and choosing "Export selected" to one FBX; afterwards it hides collider meshes, effect meshes and eye effects by hand. **verified** in the wiki [S7].

Extra data the communities use and we skip: material JSON (L3), light map / ramp / face shadow map textures (L3), vertex colours and tangents (L2), blend shapes (L1), the separate effect meshes (we export them already for Welt's effects). An **outline mesh** as a separate object is not how Star Rail does it: the outline is drawn from the same mesh using tangent + vertex colour. **verified** [S16].

### 3.4 Question 3: one command for a whole character, and what its manifest holds

Today it is 14 manual steps (`.claude/skills/hsr-character-import/SKILL.md`). **verified**. A single command is practical because every step already exists as a script:

`tools/hsr/export_character.sh <id>` (**guess**, proposed name) would: read the cached asset map → call the AnimeStudio command-line tool once for the character's model + textures + materials (`--containers` regex on the character folder) and once for all its clips → write a manifest → hand over to `tools/pipeline.sh all <id>`.

What the manifest should hold (all values come from AnimeStudio's asset map or our own files):

| Field | Why |
|---|---|
| game version, asset-map file name and date, AnimeStudio commit | Know which game build it came from |
| for each asset: name, container path, block file, path id, content hash | Re-export just one asset; spot changes after a game update (3.6) |
| model: mesh names, bone count, blend-shape names, vertex attributes present | Check nothing was dropped (L1, L2) |
| textures with their role (Color, LightMap, Ramp, FaceMap) and material JSON paths | Shader work later |
| each clip: name, sample rate, length, number of curves per section, events, bones moved by position or scale, bones guessed as baked physics, camera-cut times found | Replace hand-written trims and exclusions with checked data |
| choices made (trims, root motion, excluded bones, weapon bone) | Already in `pipeline/<id>/manifest.json`; keep them there |

### 3.5 Question 4: keyed motion vs baked physics vs run-time motion

- Run-time physics (springs on hair and cloth computed while playing) is **not in a clip**. If a bone has no curve in any clip, it is either still or driven at run time. **verified** for Unity in general (a clip stores curves only), [S3]; for Star Rail specifically, which components drive which bones was not found (**guess**).
- Baked physics **is** in the clip and looks like any other key. The repo already found one: Welt's `ClothBack` chain moves in the clip and looked wrong after retargeting. **verified** [S1].
- No community tool I read separates the two automatically (Hoyo2VRC and the Setup Wizard leave clips as they are). **verified** for those two [S12][S17].

A practical automatic test (**guess**, tested only on a made-up clip, see 3.7): for each bone curve measure (a) how far it swings, (b) how often it turns back per frame ("wobble"), and (c) whether its name looks like a chain (`Cloth`, `Hair`, `Skirt`, `Belt`, `Ribbon`, `_JNT`) and it is not in the humanoid bone map. Big swing + high wobble + chain name = "likely baked physics". Bones never keyed in any clip = "run time or still". Calibrate the thresholds on Welt's real clips, where `ClothBack` is known physics and the spine is known keyed. Camera cuts are already found by a hip-turn jump; `tools/anim/hip_scan.gd` exists.

### 3.6 Question 5: noticing a game update without a full rebuild

- AnimeStudio's guide says the maps only need rebuilding when the game updates, and the tool can load two asset maps side by side "to see what changed between versions". **verified** [S6][S7].
- Each asset-map entry stores Name, Container, Source (block file), PathID and a **content Hash** (for blobs over 16 MB it stores the size instead). **verified** in `AssetsHelper.cs` [S6].
- Our own index (`tools/hsr/build_asset_id_index.py`) is known to be wrong when path ids repeat between blocks. **verified** [S3]. Keying on (container, name) or (block, path id) fixes that.

Plan (**guess**, untested): keep a list of block files with size and date; if it changed, rebuild the asset map once (the only full scan), then compare each character's manifest entries against the new map: same hash → skip; new hash or new block → re-export only that asset; missing → report. This turns "rebuild everything" into "rebuild the map, re-export what changed".

### 3.7 Scratch experiment (outside the repo)

What: a made-up Unity `.anim` written in the same layout AnimeStudio's text writer produces, with rotation, position, scale, blend-shape weight, show/hide curves and one event, keyed at 30 per second. Then (a) the repo's `parse_anim` from `unity_anim_to_glb.py`, read-only, and (b) a prototype reader that reads every section (Appendix A).

Results, 2026-12-14, **verified** by running:

- The repo's reader returned rotation, position and scale curves only. The blend-shape weight, the show/hide switch and the event were dropped without a warning (L4, L5).
- Its key thinning kept all 31 keys at `--fps 60` and at `--fps 30`, but only 16 of 31 at `--fps 24`: it cannot add keys above the clip's own rate and silently drops them below it (L7).
- The prototype reader found everything, including the sample rate (30) and the event (`OnHit` at 0.5 s), and labelled the made-up cloth bone "likely physics", the spine "keyed" and an unmoving eye bone "still". The wobble threshold had to be lowered from 0.25 to 0.15 to catch the made-up cloth, so the thresholds are not trustworthy until checked on real clips.

Not tested here (no Windows, no game files, no Godot or Blender in this sandbox): AnimeStudio itself, Godot's FBX import of a real Star Rail FBX, the shader-skip idea in 3.8.

### 3.8 Speed: the block that hangs

`tools/hsr/README.md` notes one block (`69ed5fc9…`) where shader parsing loops past 8 GB. In AnimeStudio, every object type is only built when its "parse" flag is on; the command-line tool first loads the `types` table from its config (Shader: parse on) and then applies `--types`. So adding `--types Shader:None` to our calls should stop shader objects being read. **verified** in source (`Program.cs` lines 50–86, `AssetsManager.cs` parse switch, `TypeFlags.cs`) [S6]; that it fixes that block is a **guess**. The wiki also says the tool "tends to use a lot of RAM" and suggests keeping each load to 4–8 GB. **reported** [S7].

### 3.9 Godot 4.8 can read the FBX directly

Godot 4.8-stable (`6b1d992`, 2026-12-10) imports FBX with the ufbx library. Read in `modules/fbx/fbx_document.cpp`: it keeps blend shapes (for in-between shapes it "use[s] the last shape keyframe", line ~778, instead of failing like Blender), tangents (line 616), the second UV map (line 640), vertex colours (line 690), and blend-shape animation tracks; it bakes clips at the import "bake fps" (line 1374) with position, rotation and scale per node. **verified** [S18]. Whether a Star Rail FBX from AnimeStudio imports cleanly is not tested (**guess**: likely, since Blender's problem was only the in-betweens). Skipping Blender would also remove the 90° up-axis turn on `Main` that Blender adds (`unity_anim_to_glb.py` notes) (**guess**).

One catch in AnimeStudio's FBX: its model converter writes bone transforms and blend-shape weights only; show/hide switches and events never reach the FBX. **verified** in `ModelConverter.cs` [S6]. And the command-line tool can only put clips into the FBX that the character's animator controller lists (`collectAnimations`); picking any clip set needs the window version or a small change. **verified** in `Exporter.cs` lines 455–485 [S6]. So clips are best taken from the `.anim` text files, with a better reader.

### 3.10 Rules of the game company

HoYoverse's terms text was not found in this research (a search led only to its privacy policy), so I cannot quote it. **reported:** in February 2026 Cognosphere (HoYoverse) sued a fan-wiki operator, partly over "circumventing protections through datamining" of unreleased content [S19]; the 3DMigoto tool page warns of bans for using mods on official servers [S15]. Reading files from an installed copy for a private study build is a different act from publishing them, but the risk grows if any extracted model or animation ever leaves this private repo. The brief puts licences out of scope; this is noted only so it is not forgotten before anything is shared.

## 4. Options compared

| Option | What it gives | Cost | Risk |
|---|---|---|---|
| A. Keep today's route | Works for Welt, Archer, Mydei | Nothing | Keeps losses L1–L8 |
| B. Replace AnimeStudio with another reader | Nothing: none opens Star Rail files | — | Dead end (3.2) |
| C. AnimeStudio FBX straight into Godot 4.8, no Blender for the model | Blend shapes, colours, tangents, UV1 kept; one step fewer | ~2 h to test, ~1 day to wire into `tools/pipeline.sh` | Bone names or scale may differ from today's glb; bonemaps may need redoing (guess) |
| D. New clip reader for `.anim` that keeps every section (same skeleton, no retarget) | Face-bone and prop motion, blend-shape weights, show/hide, events, native rate | ~1–2 days (Python reader + extend `import_clip.gd` to write position/scale/blend-shape/method tracks) | Godot tracks per bone grow files; physics bones must still be filtered |
| E. Switch on `exportMaterials` and keep all texture types | Material JSON, light map, ramp, face shadow map for later shader work | Minutes (one config line in the owner's AnimeStudio folder). All tools in this table are free except Better FBX in I | None for the game; more files on disk |
| F. One-command export with manifest + map diff on update | Faster ports, repeatable, partial rebuild after updates | ~1–2 days | Depends on C/D being settled first |
| G. `--types Shader:None` on every call | May stop the hanging block and cut memory | Minutes to test | Guess only |
| H. Runtime dumping (3DMigoto, SRMI/XXMI) | Mesh buffers only | Free | No clips, ban risk; rejected |
| I. Blender add-on route (Setup Wizard + Better FBX) | Good-looking Blender scenes | Paid add-on | Ends in Blender, not Godot; adds a paid step |

**Top five for quality** (best first): 1. D (full clip reader); 2. C (Godot reads the FBX); 3. E (materials and all textures); 4. F (manifest makes every port check its own completeness); 5. Hoyo2VRC-style face-expression bake, only if face bones alone look wrong in Godot.

**Top five for speed** (biggest time saving first): 1. F (one command instead of 14 steps); 2. C (drops the Blender model step and its fixes); 3. F's map diff after a game update; 4. G (skip shader parsing); 5. one AnimeStudio call per character with a container regex instead of per-asset calls.

## 5. Recommendation

Keep AnimeStudio and change what happens after it: **C + E first, then D, then F.** Reason: no other tool opens the files (3.2), but most of the loss is in our Blender step and our clip reader (3.1), and Godot 4.8 can already read the parts Blender breaks (3.9).

What to try first, in order:

1. **(about 2 hours)** In the owner's AnimeStudio folder set `exportMaterials` to `True` in the command-line tool's config file next to its exe (the built form of `App.config`; exact file name is a guess), export Welt's `avatar_…` model as one FBX with `--types GameObject` (plus `Shader:None` to test G), drop it into a scratch Godot 4.8 project, and count: blend shapes, vertex colours, tangents, UV2, bones (194?), and whether `prop_JNT` is a bone. Success = shapes and colours present.
2. **(about 30 minutes)** Run the prototype reader in Appendix A over Welt's existing `.anim` files and list, per clip: sample rate, float curves, events, bones moved by position or scale, and the physics guess. This shows how big L4–L7 really are before any code is written.
3. Only if 1 and 2 look good: build D, then F.

No commit or pull request was made to game code. This report is the only file added.

## 6. Sources (all read 2026-12-14 unless a different date is shown)

- [S1] gameboy repo, `docs/pipeline/welt-journey.md`, `archer-journey.md`, `mydei-journey.md`, `porting.md` at `1f3f14e`.
- [S2] gameboy repo, `pipeline/welt/manifest.json`, `pipeline/welt/clips.json`.
- [S3] gameboy repo, `tools/anim/unity_anim_to_glb.py`, `tools/anim/import_clip.gd`, `tools/hsr/README.md`, `tools/hsr/build_asset_id_index.py`, `.claude/skills/hsr-character-import/SKILL.md`.
- [S4] gameboy repo, `tools/blender/pipeline_common.py`, `tools/blender/convert_to_glb.py`, and `assets/characters/welt/welt.glb` (read with a scratch script).
- [S5] gameboy repo, `tools/pipeline/apply_textures.py` (comment on removing vertex colours, 2026-12-13).
- [S6] AnimeStudio source, https://github.com/Escartem/AnimeStudio at `76234e9` (2026-11-14): `README.md`, `AnimeStudio.CLI/App.config`, `Settings.cs`, `Program.cs`, `Exporter.cs`, `AnimeStudio.Utility/ModelConverter.cs`, `AnimeStudio.Utility/YAML/AnimationClipExtensions.cs`, `AnimeStudio/TypeFlags.cs`, `AnimeStudio/AssetsManager.cs`, `AnimeStudio/AssetsHelper.cs`.
- [S7] AnimeStudio wiki, https://github.com/Escartem/AnimeStudio/wiki/Introduction and its pages "Configuring the tool for Hoyo games", "Example 1 – Extracting a character model", "Common issues" (wiki commit `7579bab`, 2026-09-11).
- [S8] AssetStudioMod, https://github.com/aelurum/AssetStudioMod at `aa13151` (2026-11-01).
- [S9] AssetRipper, https://github.com/AssetRipper/AssetRipper at `65a5407` (2026-12-13).
- [S10] UABEA, https://github.com/nesrak1/UABEA at `057e2f6` (2026-05-11).
- [S11] UnityPy, https://github.com/K0lb3/UnityPy at `4d3022d` (2026-12-11).
- [S12] Hoyo2VRC, https://github.com/Hoyotoon/Hoyo2VRC at `8988b8e` (2025-07-21).
- [S13] HoYoStudio, https://github.com/seiKiMo-Inc/HoYoStudio (page copy from 2026-12-03); backup https://github.com/TomyJan/HoYoStudio.
- [S14] _Studio, https://github.com/Modder4869/_Studio (search result only, not read).
- [S15] SR Model Importer, https://github.com/SilentNightSound/SR-Model-Importer (page copy from 2026-11-12); XXMI Launcher, https://github.com/SpectrumQT/XXMI-Launcher (search result only).
- [S16] HoyoToon, https://github.com/Hoyotoon/HoyoToon at `d9e5ca2` (2026-08-10), `Shaders/Honkai Star Rail/Includes`.
- [S17] Setup Wizard, https://github.com/michael-gh1/Addons-And-Tools-For-Blender-miHoYo-Shaders at `fb942ec` (2026-08-10).
- [S18] Godot 4.8-stable, https://github.com/godotengine/godot/blob/4.8-stable/modules/fbx/fbx_document.cpp (tag commit `6b1d992`, 2026-12-10).
- [S19] PC Gamer, "Genshin Impact fan wiki operator may be having second thoughts about datamining…", 10 Feb 2026, https://www.pcgamer.com/games/rpg/genshin-impact-fan-wiki-operator-may-be-having-second-thoughts-about-datamining-after-cognosphere-unleashes-the-lawyers-says-it-will-only-update-live-game-data-in-the-future (page copy from 2026-10-15).
- [S20] Blender manual, glTF 2.0 export options (Tangents, Vertex Color, Shape Keys), https://docs.blender.org/manual/en/latest/addons/import_export/scene_gltf2.html.

## Appendix A. Prototype clip reader (scratch only, not part of the game)

Reads a Unity text `.anim` and prints every section, the sample rate, events and a rough per-bone guess. Run with `python3 -I anim_audit.py <clip.anim>`. Thresholds are untested on real clips.

```python
"""Prototype: read EVERY section of a Unity YAML .anim (as AnimeStudio writes it) and say what is in it,
and give a rough guess per bone: static, keyed, or likely baked physics. Reads text only."""
import json, math, re, sys
SECS = {"m_RotationCurves:": "rot", "m_EulerCurves:": "euler", "m_PositionCurves:": "pos",
        "m_ScaleCurves:": "scl", "m_FloatCurves:": "float", "m_PPtrCurves:": "pptr"}
VEC = re.compile(r"value: \{x: ([^,]+), y: ([^,]+), z: ([^,}]+)(?:, w: ([^}]+))?\}")
PHYS_NAME = re.compile(r"(cloth|hair|skirt|belt|ribbon|tail|_jnt$)", re.I)

def parse(path):
    out = {k: [] for k in SECS.values()}
    info = {"name": None, "sample_rate": None, "events": []}
    sec, keys, attr = None, [], None
    t = 0.0
    in_events = False
    for line in open(path, errors="replace"):
        if line.startswith("  m_"):
            s = line.strip()
            in_events = s.startswith("m_Events")
            if s.startswith("m_Name:"):
                info["name"] = s.split(":", 1)[1].strip()
            elif s.startswith("m_SampleRate:"):
                info["sample_rate"] = float(s.split(":", 1)[1])
            sec = SECS.get(s)
            keys, attr = [], None
            continue
        s = line.strip()
        if in_events:
            if s.startswith("- time:"):
                info["events"].append({"time": float(s[7:])})
            elif s.startswith("functionName:") and info["events"]:
                info["events"][-1]["function"] = s.split(":", 1)[1].strip()
            continue
        if sec is None:
            continue
        if s.startswith("time:"):
            t = float(s[5:])
        elif s.startswith("value:"):
            m = VEC.match(s)
            keys.append((t, [float(g) for g in m.groups() if g is not None] if m else [float(s[6:])]))
        elif s.startswith("attribute:"):
            attr = s.split(":", 1)[1].strip()
        elif s.startswith("path:"):
            out[sec].append({"path": s[5:].strip(), "attribute": attr, "keys": keys})
            keys, attr = [], None
    return info, out

def quat_angle(a, b):
    d = abs(sum(x * y for x, y in zip(a, b)))
    return 2 * math.acos(min(1.0, d))

def classify(curve):
    vals = [v for _, v in curve["keys"]]
    if len(vals) < 3:
        return "static", 0, 0
    steps = [quat_angle(vals[i], vals[i + 1]) for i in range(len(vals) - 1)]
    rng = max(quat_angle(vals[0], v) for v in vals)
    # sign changes of the step direction ~ how often the motion turns back (wobble)
    sgn = [math.copysign(1, vals[i + 1][1] - vals[i][1]) for i in range(len(vals) - 1)]
    turns = sum(1 for i in range(len(sgn) - 1) if sgn[i] != sgn[i + 1]) / max(1, len(sgn) - 1)
    if rng < 1e-4:
        kind = "static"
    elif turns > 0.15 and PHYS_NAME.search(curve["path"].split("/")[-1]):
        kind = "likely-physics"
    else:
        kind = "keyed"
    return kind, round(math.degrees(rng), 1), round(turns, 2)

if __name__ == "__main__":
    info, c = parse(sys.argv[1])
    print(json.dumps(info))
    for sec, lst in c.items():
        print("%-6s curves=%d" % (sec, len(lst)), [(x["path"].split("/")[-1], x["attribute"], len(x["keys"])) for x in lst])
    for cu in c["rot"]:
        print("rot", cu["path"].split("/")[-1], classify(cu))
```

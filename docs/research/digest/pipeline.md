# Digest: the pipeline (getting models, clips, effects and sounds into Godot)

> **Read this first**
> This page boils down six research results about our import pipeline: models and clips (result 01, run twice), effects and particles (result 02), audio and voice (result 03), Godot import quality and cost (result 04) and animation sources (result 14).
> Main conclusion: no other tool can open Star Rail files, so AnimeStudio stays. The real losses are in our own steps after it, and the biggest one is that every clip is baked at 30 frames per second even though we ask for 60.
> One next step: in `tools/anim/import_clip.gd`, pass the frame rate into the glTF bake (about 1 hour), then re-import Welt's clips and compare one fast attack.

Written 2026-12-14 against the repo at commit `7bbb109`. Nothing in the game was changed. Words used: a **clip** is one animation. A **bake** turns a smooth curve into a fixed number of keys per second. **AnimeStudio** is the tool that opens Star Rail's game files. **Blend shape** is a stored second shape of a mesh, used for mouths and blinks. **Wwise** is the sound engine the game uses. **Welt** is our first ported hero.

## 1. Build items

| Name | What it does and why it matters | Files or tools | Depends on | Hours | Kind |
|---|---|---|---|---|---|
| Bake clips at their real frame rate | Today Godot's glTF reader resamples every clip at 30 keys per second, so Welt's "60 fps" clips only carry 30 fps motion and fast swings look smeared. Passing the rate in fixes every re-imported clip. | `tools/anim/import_clip.gd` (line 222, inside `_load_foreign`, which has no frame rate yet), `tools/anim/import_clips_batch.gd` | none (re-importing Welt's clips needs the clip files on the owner's PC) | 1 to 2 | QUICK WIN |
| Fix BVH clips playing too slow | Clips from motion-capture BVH files are played at Blender's default 24 fps and come out up to 2.5 times too slow. Two options on one call fix it. | `tools/blender/anim_to_glb.py` (line 18) | none | 0.25 | QUICK WIN |
| Check the real clip facts on Welt's files | Seven one-line searches over Welt's `.anim` files: real sample rate, hit events, body clips stored as muscle curves, face and blend-shape curves, whether the weapon bone is keyed. These answers decide how big the clip losses are before any code is written. | Welt's `.anim` files in the owner's AnimeStudio export folder | none | 0.25 | OWNER STEP |
| Re-export Welt with materials and all textures on | Switch on `exportMaterials` in AnimeStudio's command-line config, keep the light map, ramp and face-shadow textures, keep extra UV sets, and parse no shaders. Feeds the toon shader work (result 06) and the FBX test below. | AnimeStudio's `AnimeStudio.CLI.dll.config` on the PC | none | 1 | OWNER STEP |
| Stop the stuck block in the effects export | One block hangs on shader parsing and eats 8 GB. Adding the flag `Shader:None` to the types list should skip shaders. That block holds 14 textures and 7 meshes the basic attack needs. | `tools/hsr/export_welt_effects.py` (line 31) | a re-export of Welt on the owner's Windows PC | 0.5 | QUICK WIN |
| Decode the particle dumps | The raw bytes of all 76 Welt effect prefabs are already dumped but unreadable. The script in the appendix of result 02 turns them into JSON with delays, lifetimes, counts and bursts. Needs saving into the repo first. | new `tools/hsr/decode_particles.py`, the `effects_dump` folder on the PC | a re-export of Welt on the owner's Windows PC | 0.75 | OWNER STEP |
| Open the AnimeStudio FBX straight in Godot | Godot 4.8 reads blend shapes, tangents, vertex colours and a second UV set that our Blender step throws away. Test on Welt's FBX and count what arrives (blend shapes, 194 bones, colours, tangents, scale, outline direction). | scratch Godot project, `assets/characters/welt/welt.glb` for comparison | a re-export of Welt on the owner's Windows PC | 2 | BUILD |
| Wire the FBX route into the model pipeline | If the test holds, replace the Blender model steps. Bone maps and node paths may need redoing. | `tools/pipeline.sh`, `tools/blender/convert_to_glb.py`, `tools/pipeline/apply_textures.py`, `assets/characters/*/*.glb.import` | Open the AnimeStudio FBX straight in Godot | 8 | BUILD |
| Read every clip curve, not just bone rotation | The clip converter drops blend-shape weights, show/hide switches, Euler curves and clip events without a warning, and never reads the sample rate. Import also writes only hip position, not face-bone or prop position and scale. Start with a "drop report" that prints what was skipped. | `tools/anim/unity_anim_to_glb.py`, `tools/anim/import_clip.gd` (tracks added at lines 597, 614, 819, 828) | Check the real clip facts on Welt's files | 10 | BUILD |
| Export face expression clips | The `Emo_*` clips drive blinks and mouth shapes. We never export them, so Welt's 72 face bones never move. | AnimeStudio export step, `tools/anim/`, `pipeline/welt/manifest.json` | Read every clip curve, not just bone rotation | 6 | BUILD |
| Put the cane on the game's weapon bone | `prop_JNT` and `dagger_All_JNT` exist in `welt.glb` but are not skin bones, so Godot ignores them. If the clips key them, the cane can follow instead of a hand-tuned offset. | `assets/characters/welt/welt.glb`, `pipeline/welt/manifest.json` (weapon offset) | Check the real clip facts on Welt's files | 3 | BUILD |
| Shrink and speed up the clip libraries | Remove keys that add nothing, compress the file on save, and save once per batch instead of after each clip. Measured: Welt's library goes from 15.3 MB to about 4.5 MB with a largest error of 3.6 degrees (fingers and hair). | `tools/anim/import_clip.gd` (`_save_clip`, line 175), `tools/anim/import_clips_batch.gd` | Bake clips at their real frame rate (sizes grow after that fix, so measure again) | 1.5 | BUILD |
| Compress character textures | Character textures are set to "lossless". Setting VRAM compressed cut texture memory from 228 MB to 112 MB for nine characters. The owner's editor may already have switched it. | `assets/characters/*/*_Color.png.import` (`compress/mode=0` today) | none | 0.5 | QUICK WIN |
| Cheaper battle sun shadow | The battle sun only has `shadow_enabled`, so it uses Godot's default of four shadow slices. Two slices and a 20 metre distance cut the shadow pass from 470k to 186k triangles. Result 09 (render settings) already assumes this. | `game/battle/battle.tscn` (node `Sun`) | none | 0.25 | QUICK WIN |
| Add import self-checks | Plain-number checks that fail a bad import: key rate, bone count, track coverage, blend-shape count, hip height, materials, texture mode, triangle and file-size budgets. | `tools/anim/qa_library.gd`, `tools/anim/ready_check.gd` | Bake clips at their real frame rate | 4 | BUILD |
| One command per character for model and clips | A script that runs the AnimeStudio calls, writes one manifest file (blocks, clip facts, choices) and hands over to `tools/pipeline.sh`. Replaces about 14 manual steps. Both runs of result 01 propose it, under different names. | new script in `tools/hsr/`, `pipeline/<id>/`, `.claude/skills/hsr-character-import/SKILL.md` | Read every clip curve, not just bone rotation; Wire the FBX route into the model pipeline | 12 | BUILD |
| Spot a game update without a full rebuild | Block file names are the MD5 of their content, so a changed block gets a new name. Comparing block name lists finds what changed. | `tools/hsr/build_asset_id_index.py`, the asset map on the PC | One command per character for model and clips | 6 | BUILD |
| Read sound and voice events from the game's battle configs | The public TurnBasedGameData repo lists every sound and voice event per move with its time in the animation, for old and new characters. The prototype script in result 03 prints a timeline per character. | new `tools/hsr_audio/move_sound_plan.py`, `content/clip_marks/welt.tres` (to compare hit times) | none | 2 | BUILD |
| Resolve voice and extra sound packs | The sound resolver only reads `Banks*.pck` and `Streamed*.pck`. Add `VoBanks*.pck`, the `*_Add` packs and the English folder, so voice, turn-begin and skill-select sounds and the two missing ultimate sources can be found. | `tools/hsr_audio/resolve_event.py` (globs at lines 29 and 50) | none (needs the game folder on the owner's PC) | 3 | BUILD |
| Keep sound variety when exporting | Read each event's random, layer and pitch settings with wwiser and write `AudioEntry` data from them. Today every file becomes a plain random variant (for example nine hit sounds). One command `export_character.py` ties it together. | `tools/hsr_audio/`, `content/audio/audio.tres` | Resolve voice and extra sound packs | 8 | BUILD |
| Build 8 clips for a new character from free libraries | Start from the CC0 Quaternius clips already in the repo, add free Mixamo and Rokoko packs, retime in Blender (or Cascadeur), bake at 60. | `assets/animations/`, `docs/pipeline/mixamo-shopping-list.md`, `tools/anim/import_clip.sh` | Bake clips at their real frame rate; Fix BVH clips playing too slow | 8 | BUILD |

Note on gameplay numbers: none of these items puts a gameplay number in code. The frame rate and the shadow settings are tool and rendering settings. The sound variety item writes volume and pitch ranges into `content/audio/audio.tres`, which is the right place.

## 2. How sure are we

**Bake clips at their real frame rate.** Result 04 (import quality and cost) ran it. A made-up glTF with 61 keys zig-zagging 0 and 20 degrees became a flat line with Godot's default and kept the full zig-zag with `bake_fps = 60`. In Welt's saved library, one key in each pair sits on the straight line between its neighbours. Not verified: whether the game's own clips really exceed 30 keys per second (only a code comment says "usually 60"). The does-it-hold check: run the clip-facts searches below for `m_SampleRate`, then re-import `Ani_Skill02` and confirm fewer than half the keys sit on a straight line.

**Fix BVH clips playing too slow.** Result 14 ran it: a 1.2 second, 60 fps BVH became 3.04 seconds, and became 1.22 seconds with `update_scene_fps=True, update_scene_duration=True`. Tested on a made-up clip in Blender 5.3.1, not on real mocap. Check: import one real BVH and compare its length with the length in the file.

**Check the real clip facts on Welt's files.** Written by result 01's second run as seven `grep` lines. Nothing ran on real files. This check is the proof for the rest of the clip work: if sample rate is 30, events are empty and muscle curves are absent, items 9 to 11 shrink a lot.

**Re-export Welt with materials and all textures on.** Result 01 (both runs) read in AnimeStudio's source that `exportMaterials` is off by default and writes material JSON when on. Not run on real files. Check: after the re-export, count the `Materials/*.json` files and look for light map, ramp and face-map textures.

**Stop the stuck block.** Results 01 (both runs) and 02 read the same cause in the source: unlisted types keep their config defaults, so shaders are still parsed. The fix is read from code, not run. Check: rerun block `69ed5fc9...` with `Shader:None` and watch memory; if it still hangs, set Shader to off in the config, then rerun with `--logger_flags Debug` to see the last object read.

**Decode the particle dumps.** Result 02 tested the decoder round trip on made-up Unity 2019.4 data (exact values back, short or long input reported). Not run on real Star Rail bytes, and the game may use a changed layout. The script checks every object for an exact byte match, so a changed layout shows at once. Check: run it, open `summary.json` for the four `skill01_*` prefabs, and look for mostly `exact`.

**Open the AnimeStudio FBX straight in Godot.** Result 01 (both runs) and 04 read Godot's FBX code and ran Godot 4.8 on a public test file with in-between shapes: both blend-shape channels, tangents and animation arrived. Not run on a real Star Rail FBX. Two catches: shapes with in-between steps arrive as one shape at their last step (so a mouth blends straight, not through 50 percent), and AnimeStudio flips the tangent X sign, so outline direction needs one look. Check: the probe script in result 01's second run counts shapes, tangents, colours and UV2; success means shapes and colours are present and 194 bones.

**Wire the FBX route in.** A guess until the test passes. Risk: bone maps, node paths and the 100 times scale need redoing.

**Read every clip curve.** Result 01 (both runs) ran the repo's reader on a made-up clip and watched it drop blend-shape, switch and event data silently. How much real loss this causes is a guess until the clip-facts check. Check: the drop report on all of Welt's 22 `Ani_*` clips.

**Export face expression clips.** Result 01's second run read community code naming `Emo_*` clips, and Welt's 83 clips contain none. That our export skips them is a guess (the export skill lives outside the repo). Check: list clip names in the asset map for the `emotion` folder.

**Put the cane on the weapon bone.** Verified: the two nodes exist in `welt.glb` and are not skin joints. Guess: that clips key them. Check: `grep -c "prop_JNT"` on Welt's `Ani_*` files.

**Shrink and speed up the clip libraries.** Result 04 measured every number on Welt's committed library (size, load time, error). After the frame rate fix the data will be denser, so the sizes will grow. Check: re-measure after the first item and keep the largest error under about 4 degrees.

**Compress character textures.** Result 04 measured the memory drop; it did not check a face close-up. Check: view Welt's face at the closest battle zoom before and after.

**Cheaper battle sun shadow.** Measured on a software renderer: counts are real, frame times are not. The 20 metre figure is a guess for a stage about 10 metres deep. Check: set it, then look at the floor shadows under every character.

**Add import self-checks.** Design only, no code written. Check: break an import on purpose (wrong frame rate) and see the check fail.

**One command per character.** Design only. Both runs of result 01 name the same pieces but disagree on names (section 3). Check: it must first reproduce Welt's existing manifest outputs.

**Spot a game update.** Result 01's second run read two independent launcher projects that name each block by its MD5. Not run on two game versions. Check: compare block name lists from two installed versions and confirm unchanged characters have unchanged names.

**Read sound and voice events from battle configs.** Result 03 ran the script on the public JSON for Welt, Mydei and Archer (11, 14 and 16 states). Times in seconds assume animation speed 1 and one of three Welt checks is off by 0.25 seconds (Skill01 hit at 1.32 seconds in the config against 1.067 in our hand-set marks). Check: replay `Ani_Skill01` once and see which time lines up with the hit.

**Resolve voice and extra sound packs.** Verified only that the resolver reads two pack types and that the config names the voice and `_Add` packs. Not run on voice packs. Check: resolve `Ev_vo_avatar_atk_cast_welt` after adding the globs.

**Keep sound variety when exporting.** wwiser's parser was read; not run on a real bank. Check: does the nine-file `welt_ult_hit` turn out to be random choices or layers?

**Build 8 clips from free libraries.** Licences and import routes verified; nobody could run the AI tools or paid tools. The recommendation is reasoning, not measurement. Check: build two clips, retime them, and play them in `--rehearse`.

## 3. Where the results disagree or overlap

1. **Is the 60 fps problem solved?** Result 01 (both runs) lists "clips at 60 fps already solved" because Welt's journey notes say so. Result 04 (import quality) shows it is not solved: the clips are stored at 60 keys but carry 30 fps motion. Result 13 (animation quality) and result 14 (animation sources) repeat result 04's finding. Result 04 is right and verified by code. Treat the 60 fps work as open.
2. **Same line, three results.** Result 04, result 13 and result 14 all point at `tools/anim/import_clip.gd` line 222. It is one fix, not three. Result 04 calls it "one line", but line 222 is in a function that never receives the frame rate, so the rate must be passed through.
3. **Where face clips live.** Result 01 first run guesses face expression clips are shipped inside the model FBX and lost because we export with `export_animations=False`. Result 01 second run says they are separate `Emo_*` clips in the game's emotion folder, never exported. The second is better supported (community code names them). Check the asset map for both.
4. **Physics bones.** Result 01 first run proposes finding baked physics by swing size, wobble and bone name. Result 01 second run says key density cannot tell them apart (the clip format writes one key per sample for all bones) and proposes lag against the parent bone. Result 01 second run also wants the coat tail's keys kept as the spring's moving rest pose. Result 07 (cloth and hair) says excluding `ClothBack` is right because its baked keys sit 80 to 96 degrees from rest and are broken, and only adds colliders. Result 07 is the one measured on the real model; skip the automatic finder until a second hero has this problem.
5. **Names for the same one-command script.** Result 01 first run says `tools/hsr/export_character.sh`. Result 01 second run says `tools/hsr/hsr_character.py` with a `pipeline/<id>/hsr.json` manifest. Result 03 uses `tools/hsr_audio/export_character.py`. Pick one design: one manifest per character that holds model, clips and sound.
6. **Update detection.** Result 01 first run compares content hashes inside the asset map. Result 01 second run compares block file names and also notes a second `Persistent` folder. The second is cheaper and covers hot-update blocks; use it.
7. **Texture and export flags, repeated.** `exportMaterials` and `Shader:None` appear in results 01 (both runs), 02 and 06 (toon shader). One owner re-export serves all of them. Result 06 also wants vertex colours kept, which needs the FBX route (or an exporter change) because `tools/pipeline/apply_textures.py` strips them on purpose (line 95).
8. **Effects overlap.** Result 02 plans three scene files with four shaders and a hook that spawns a `PackedScene`. Result 05 (rebuild effects in Godot) plans a `VfxDef` library with a palette and a player. Both want one new cue hook. The working tree already has `game/battle/scene_fx.gd` and `assets/effects/welt/welt_basic_hit.tscn` uncommitted, so someone has started. Merge into result 05's design; use result 02's decoded numbers only for timing.
9. **Public-repo licence worry.** Result 02 (effects), result 03 (audio) and result 14 (animation sources) each say the committed Star Rail files, 36 sound files and 38 Mixamo clips (plus two converted dance clips) may not be shareable. Result 14 suggests `.gitignore`. That conflicts with the owner's rule that nothing belonging to the game is ever git-ignored, and with the owner's note to ignore licence concerns. See the question below.
10. **Sun shadow.** Result 04 recommends two slices and 20 metres, result 09 (render settings) assumes it. Nobody has set it; no conflict.
11. **Shadow meshes.** Result 04 says Godot's "create shadow meshes" does nothing for skinned characters. Do not spend time on it.

## 4. Already stale?

HEAD is `7bbb109`. Checked with grep and reading.

| Claim | Result | Status now |
|---|---|---|
| `tools/anim/import_clip.gd` line 222 calls `doc.generate_scene(state)` without a rate (results 04, 13, 14) | 04, 13, 14 | **Confirmed at `tools/anim/import_clip.gd:222`**, inside `_load_foreign` (line 203) |
| `const FPS := 30.0` at line 23; sampling at lines 521 to 522 | 04 | **Confirmed** at lines 23 and 521 to 522 |
| Position and rotation tracks added at lines 597, 614, 819, 828 | 01 | **Confirmed** at those lines |
| `tools/blender/anim_to_glb.py` BVH import with defaults | 14 | **Confirmed at line 18**, no scene-rate options |
| `tools/hsr/export_welt_effects.py` line 31 has `"--types", "Texture2D"` | 02 | **Confirmed at line 31** (`"Texture2D" if kind == "tex" else "Mesh"`, no `Shader:None`) |
| `tools/pipeline/apply_textures.py` strips `COLOR_0` on purpose | 01, 06 | **Confirmed at line 95** (comment from line 91) |
| `allow_fbx_without_inbetween_shapes()` in `tools/blender/pipeline_common.py` | 01 | **Confirmed at line 28** (used at line 61) |
| `tools/blender/convert_to_glb.py` exports with `export_animations=False`, tangents off | 01 | **Confirmed at line 35** |
| Resolver reads only `Banks*.pck` and `Streamed*.pck` | 03 | **Confirmed** at `tools/hsr_audio/resolve_event.py` lines 29 and 50 |
| Character textures set to lossless with detect-3D switch | 04 | **Confirmed**, `compress/mode=0` in the Welt `.png.import` files (line 21), `detect_3d/compress_to=1` (line 46) |
| Battle sun has shadows on, default slices | 04 | **Confirmed**: `Sun` in `game/battle/battle.tscn` has only `shadow_enabled = true` |
| `combatant_view.gd` line 352 `_anim.stop()` (result 13, outside my theme) | 13 | **Confirmed at line 352** |
| 38 Mixamo FBX files tracked in git | 14 | **Confirmed**: 38 tracked under `assets/animations/stock/`; `assets/animations/shared/sente_mais_1.json` and `_2.json` are tracked too |
| `pipeline/welt/manifest.json` excludes `ClothBack` | 01, 07 | **Confirmed** (result 07 quotes it; not re-read in full here) |
| The "23 tracks" loss is fixed | 01, 01b | **Confirmed fixed**: `docs/pipeline/welt-journey.md` records 195 tracks per clip |
| `docs/pipeline/welt-journey.md` still says `unity_anim_to_glb.py` samples at 30 and battle clips need 60 | 01 | **Partly moved**: the journal says it was re-ported at 60, but the Godot bake is still 30 (result 04) |
| `effects_dump` folder with raw particle bytes | 02 | **Not in the repo**: the folder is on the owner's PC; the script cannot be run here |
| Welt source files in `inbox/` | 01, 14 | **Moved**: `inbox/` holds only `MOVED.txt` and a few folders here; the AnimeStudio export folder is on the owner's PC |
| `tools/anim/unity_anim_to_glb.py` comment "Unity clips are usually 60" (line 14) | 04 | **Confirmed** (comment on the `--fps` line, around line 14) |

Anything else the results cite was written against a commit within one day of HEAD, and the last commits only add research text and Welt effect work, so no further drift was found.

## 5. Questions for the owner

1. **Should the repo that holds Star Rail and Mixamo files stay public?** Results 02, 03 and 14 note that the Star Rail effect files, 36 sounds, 38 Mixamo clips and two dance clips may breach terms if the repo is public on GitHub. Options: (a) keep as is; (b) make the GitHub repo private, so no file leaves the game and your rule against git-ignoring game parts stays; (c) git-ignore those files and re-download from a list. My pick: **(b)**, because it costs nothing and keeps a fresh clone complete. I could not confirm from here whether the repo is public today.
2. **Should Welt's basic attack effect copy Star Rail's look or use our own?** Result 02 notes Star Rail's attack is a purple and black "mini black hole", while `docs/art/target.md` asks for clean cyan and gold. Options: (a) copy the look with extracted textures (about 12 to 16 hours, private only); (b) rebuild with our own textures and palette, using decoded numbers only for timing (about 15 to 19 hours). My pick: **(b)**.
3. **Spend $19 on one month of Cascadeur Indie for retiming clips?** Result 14 says Blender can retime for free and Cascadeur adds physics help. My pick: **not yet**; try Blender first and buy only if two retimed clips still look floaty. Phone motion capture ($12 to $18 a month) is the fallback for moves no library has.
4. **Take the sound timeline from a third-party datamine?** Result 03's plan uses data published by a fan project (TurnBasedGameData) to name and time sounds. Options: (a) use it, pin one commit and keep a local copy of the few files per character; (b) keep guessing event names, which already fails for Mydei and Archer. My pick: **(a)**.

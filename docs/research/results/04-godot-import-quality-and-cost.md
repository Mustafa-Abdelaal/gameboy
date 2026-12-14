# 04 · Import characters into Godot at higher quality and lower cost

> **Read this first**
> **Answer:** keep today's route (glTF plus our clip tools) but fix one line: `import_clip.gd` bakes every clip at 30 frames per second, so Welt's "60 fps" clips only carry 30 fps motion. Then shrink the clip data, compress the character textures and trim the sun's shadow. The library is already binary and loads in about 40 ms; rendering 9 characters is not the problem.
> **Confidence:** high for the bake bug, the sizes and the render counts (measured in Godot 4.8 on copies of Welt, Mydei and Archer). Medium for the FBX-direct model route, which was not tried on real Star Rail files.
> **Next step (about 1 hour):** pass the `--fps` value into `generate_scene` in `tools/anim/import_clip.gd` (line 222), re-import Welt's 22 clips, and check one fast clip side by side.

Research for brief [`04-godot-import-quality-and-cost.md`](../04-godot-import-quality-and-cost.md). Written 2026-12-14 against repo `main` at `22daed5` (2026-12-14), Godot **4.8-stable** (`6b1d9928d`, Linux build). Nothing in the game, its tools or its content was changed. Every test ran in a scratch folder outside the repo (`/home/user/scratch04` on a cloud Linux machine), on copies of the committed Welt, Mydei and Archer files. No game files were added to the repo.

Marks used on every claim, with a source number [S#] from the list at the end:

- **verified**: I read it in the primary source (engine source code at the `4.8-stable` tag, our repo) or ran it myself on 2026-12-14.
- **reported**: a secondary source or a project page says so, and I did not run it.
- **guess**: my own judgement, with the reason.

---

## 1. What the brief gets wrong or already has

Read this section first: three of the brief's premises do not hold, and one earlier "solved" item is not solved.

1. **"Welt clips are 60 fps" is only half true. They are stored at 60 keys per second but move at 30.** `tools/anim/import_clip.gd` calls `doc.generate_scene(state)` (line 222) without a frame rate, and Godot's default is 30 (`GLTFDocument.generate_scene(..., bake_fps = 30)`). Godot's glTF reader then resamples every bone curve at 30 per second (`gltf_document.cpp`, the bake loop near line 5785). Our script afterwards samples that 30 fps curve 60 times a second (line 521), so every second key is just the average of its neighbours. **verified** three ways [S2][S8]:
   - Reading the code above.
   - A made-up glTF with 61 keys at 60 per second, zig-zagging 0° then 20°: Godot's default import gives 31 keys and a flat line (0°); the same file with `bake_fps = 60` gives 61 keys and the full 20° zig-zag. Run 2026-12-14 in Godot 4.8.
   - In the committed `welt_imported.res`, in most clips one key in every pair sits on the straight line between its neighbours (mean 0.06°, max 0.27° off), while the other keys move by up to 12° to 70°. Mydei's `Skill01`, `Skill02` and `MazeAttack01` are stored at 30 keys per second, same cause.

   So brief 01's item "clips at 60 frames per second (`--fps 60`) already solved" [S7] is not solved. Whether the game's own clips really have more than 30 keys per second is still unknown: our converter says "Unity clips are usually 60" (`unity_anim_to_glb.py` line 14) **reported** [S4]; check `m_SampleRate` on one real `.anim` file.
2. **"`.res` libraries are text-heavy and slow" is wrong.** Every `*_imported.res` in the repo is already binary (file header `RSRC`). Welt's 25-clip library is 15.3 MB and loads in 33 to 44 ms; the same library saved as text (`.tres`) is 40.5 MB and loads in 4.5 s. **verified** (measured, section 3.5). Nothing to gain from a format change. What is big is the number of keys (647,490 for Welt), which section 3.5 fixes.
3. **"Slow to import" is not Godot's model import either.** A fresh headless import of Welt, Mydei, Archer and their 9 textures took about 10 s; a re-import with compressed textures took 3.5 s. Saving Welt's full library takes about 0.2 s, so even the batch tool's habit of re-saving the whole library after each clip (`import_clips_batch.gd` calls the single-clip path per clip) costs only a few seconds for 25 clips. **verified** (measured). The long sessions in `docs/pipeline/welt-journey.md` are manual steps and the Blender and converter stages, which could not be timed here (no game files, no Blender) **guess**.
4. **A one-command route already exists** for most of question 4: `tools/pipeline.sh all <id>` for models and `tools/anim/port_pack.sh` for clip packs, with `qa_library.gd` (pops, knee and elbow direction, floor contact, loop closing, NaN) and `ready_check` (model loads, libraries, skin slots). **verified** [S6]. Section 3.4 only adds the checks that are missing.
5. **"Create shadow meshes" does nothing for our characters.** Godot skips the shadow mesh for any mesh with bone weights or blend shapes (`importer_mesh.cpp`, around lines 960 to 970). All three tested models import with zero shadow meshes although the option is on. **verified** [S12]. Harmless, but do not count on it.
6. **Godot's built-in retargeting is already used**, not "inconsistently": every character `.glb.import` carries a `BoneMap` to `SkeletonProfileHumanoid`, and the rest fixer runs with its defaults (retarget method "Overwrite Axis", Fix Silhouette off). **verified** [S5][S13]. Section 3.2 says what is and is not worth changing.

## 2. Words used here

- **Bake / sample rate:** turning a smooth animation curve into a list of keys at a fixed number per second (30 or 60). Fewer keys per second lose fast motion.
- **Key:** one stored pose value (a rotation, position or scale) at one time.
- **Track:** the list of keys for one bone and one property.
- **Animation library (`.res`):** Godot's file holding many clips; `AnimationPlayer` loads it.
- **Blend shape** (Blender: shape key): a second stored shape of a mesh, mixed in by a number, for mouths and blinks. **In-between:** an extra step inside one blend shape.
- **LOD (level of detail):** lower-triangle copies of a mesh that Godot swaps in when the model is small on screen.
- **Draw call:** one "draw this mesh with this material" command to the graphics card.
- **Shadow pass / cascades (PSSM splits):** the sun's shadow is drawn from the light's view, cut into 1, 2 or 4 slices by distance. Each slice redraws every shadow caster inside it.
- **VRAM compression (S3TC/BPTC):** texture formats the graphics card reads directly, about 4 to 6 times smaller than raw pixels. "Lossless" keeps raw pixels.
- **BoneMap / SkeletonProfileHumanoid:** Godot's table "our bone `Shoulder_L` is the standard `LeftUpperArm`" and its standard 56-bone human skeleton.
- **Rest pose:** a bone's base position and turn. **A-pose / T-pose:** arms angled down versus arms straight out.

## 3. Findings

### 3.1 Import routes compared (question 1)

| Route | Bones | Blend shapes | Animation sample rate | Speed | Known problems | Status |
|---|---|---|---|---|---|---|
| **glTF / `.glb`** (today) | All, with skin | Kept if the file has them; Welt's `welt.glb` has 0 | Resampled evenly at `bake_fps` (default 30) | ~3 s per character in our test | Blender export loses in-betweens, tangents off by default (brief 01) | verified [S8][S29] |
| **FBX with ufbx** (Godot's built-in, default since 4.3) | All | Kept; for in-betweens Godot keeps only the **last** step of each shape | ufbx keeps the source keys and adds keys where the curve bends, at least `bake_fps` per second | Not timed here | Different node tree from FBX2glTF or Blender, so bone maps and node paths may need redoing; tangent sign from AnimeStudio untested | verified in code [S9]; key handling reported [S23] |
| **FBX with FBX2glTF** | All | Converted to glTF morph targets (guess) | As glTF | External program | Only for old files; ufbx is the default for new files, FBX2glTF stays supported in 4.x | importer switch verified [S10][S18]; rest reported [S23] |
| **`.blend` direct** | As glTF | As Blender's glTF export | As glTF | Runs Blender in the background on every import | Same losses as our Blender step, needs Blender 3.0+ path on each machine; turned off in this project | verified [S18] |
| **VRM importer** (add-on "VRM Importer & MToon Shader" 2.6.1, Godot 4.3+, MIT) | Humanoid + spring bones | Kept (VRM expressions) | VRM has no clips of its own | Not timed | Our models are not VRM; converting to VRM is an extra step for no gain | reported [S25] |
| **MMD (PMX/VMD)** | godot-pmx needs a custom engine build and says PMX support is incomplete; Godot-MMD needs C# .NET 4.2 and is aimed at video | Varies | VMD dances | n/a | We already import VMD dances through `tools/anim/import_vmd.sh`; nothing more to take | reported [S26][S27]; verified [S6] |

What this means for us:

- **Clips:** stay on glTF (our `unity_anim_to_glb.py` output) but bake at the clip's own rate. FBX would not help clips: the game ships them as Unity `.anim`, not inside the model FBX **verified** [S7].
- **Model:** brief 01 recommends opening AnimeStudio's FBX straight in Godot 4.8, skipping Blender [S7]. **I agree with the direction**, with three limits it does not spell out:
  1. Shapes with in-betweens arrive as one shape at its last step (`fbx_document.cpp` around line 778: "Use the last shape keyframe by default"). A mouth that blends through 50% to 100% becomes a straight blend. Better than Blender, which drops the whole shape, but not lossless. **verified** [S9][S29].
  2. The first-time switch changes the node tree, so `bonemap.json`, the `.glb.import` bone map and any node path in skins may need redoing. **reported** [S23] (the ufbx article warns about this when switching importers).
  3. AnimeStudio writes tangents with the X sign flipped (brief 01, `ModelConverter.cs` line 401) **reported** [S29]; whether outlines read right after ufbx import is untested. Check one character's outline before switching all.
- Nothing in this report contradicts brief 01's "count what arrives" test; it is still the right first step for the model, after the bake fix below.

### 3.2 BoneMap, SkeletonProfileHumanoid and retargeting (question 2)

What Godot 4.8 does on import when a BoneMap is set (all **verified** in `post_import_plugin_skeleton_rest_fixer.cpp` lines 43 to 82 and 455 onward [S13], and the retargeting tutorial [S28]):

- **Rename bones** to the standard names, so every character's tracks read `Skeleton3D:LeftUpperArm`. Extra bones (hair, cloth, face) keep their own names.
- **Overwrite Axis** (default retarget method): rewrites each mapped bone's rest turn to the standard reference pose and converts the clip's tracks to match. This is what makes one clip play on many humanoids. The docs warn it "can produce horrible results if the original Bone Rest set externally is important" [S28].
- **Normalize position tracks** (default on): hip movement is divided by hip height and stored as `motion_scale`, so a short and a tall character share one walk.
- **Fix Silhouette** (default off): turns an A-pose rest towards the reference T-pose. The docs say it is needed for A-pose models, cannot fix very different silhouettes, "may not work for fixing bone roll", and may break feet with heels (exclude them with its filter) [S28]. Our note to keep it off for Welt fits this: Welt's clips come from the same skeleton, so no pose correction is needed.
- **Use Retarget Modifier** (third method, added in 4.4, **reported** [S24]): keeps the original skeleton and its rest untouched, adds a second standard skeleton plus a `RetargetModifier3D` node that copies poses across every frame. Use it when the original rest matters (outlines and cloth tuned to it). Its `use_global_pose` option warns that bone lengths must match exactly or bones stretch [S14].

Recommendation for this project **guess**, based on the above and the current tools:

- **Same-skeleton clips (Star Rail clip on its own Star Rail model):** do not retarget at all. Our `import_clip.gd` same-skeleton mode already copies all 194 bones [S6]. This is the best quality path; keep it.
- **Cross-character clips (stock and MMD sets on any humanoid):** today's BoneMap plus Overwrite Axis route is right. Only try "Use Retarget Modifier" if a character's original rest must stay (cloth springs or outlines look wrong after Overwrite Axis). Cost: one extra skeleton and one modifier per character, a small per-frame CPU cost (not measured).
- **A-pose versus T-pose:** only matters for cross-character clips. Turn Fix Silhouette on per character only where arms float or cross after sharing a clip, and filter out the feet.

What Godot 4.3 to 4.8 added on this subject (release pages read from the godot-website repo at `4a90bb05`, 2026-12-13, and engine source):

| Version | Change | Mark |
|---|---|---|
| 4.3 | Built-in FBX via ufbx; new "skeletal animation import options" for retargeting: set rest poses, own templates (the rest fixer options above); `SkeletonModifier3D` base class | verified [S20][S23] |
| 4.4 | `RetargetModifier3D` and the "Use Retarget Modifier" import method; `SpringBoneSimulator3D`, `LookAtModifier3D` | verified in 4.8 source and docs [S14]; release list reported [S24] |
| 4.6 | New IK set (`TwoBoneIK3D`, `FABRIK3D`, `CCDIK3D` and others) on `SkeletonModifier3D`; better LOD for meshes made of many separate parts; compressed 3D textures import up to 2 times faster | verified [S21] |
| 4.8 | `BoneSpaceAdjuster3D` and a per-bone `skin_scale` (scale limbs without breaking clips); Makima interpolation (smooth curves with little overshoot); `AnimationNodeObservers` signals; screen-space contact shadows for the sun | verified [S22] |

None of these changes the import-time retargeting itself between 4.3 and 4.8 apart from adding the modifier method **guess** (no other mention found in the release pages).

### 3.3 Per-character cost (question 3)

Measured 2026-12-14 in Godot 4.8 Forward+, 1920×1080, the battle camera from `game/battle/battle.tscn` (position 0, 4, 10, tilted down about 20°, field of view 45°), one sun with shadows, 9 characters (3 each of Welt, Mydei, Archer) playing a clip. **Rendering ran on a software Vulkan driver (lavapipe)** on a cloud machine without a graphics card, so **frame times are not meaningful and are not reported**; draw calls, triangle counts and memory are counted by the engine and do not depend on the driver. **verified** (measured).

What one character is today:

| | Welt | Mydei | Archer |
|---|---|---|---|
| Bones | 194 | 296 | 251 |
| Surfaces / materials | 4 / 3 | 4 / 3 | 4 / 3 |
| Triangles (full detail) | 30,031 | 32,871 | 26,443 |
| Blend shapes | 0 | 0 | 0 |
| Weights per vertex | 4 | 4 | 4 |
| LOD steps generated (body mesh) | 20,027 → 10,013 / 5,005 / 2,306 / 994 | 22,263 → 11,131 / 5,521 / 2,648 | 18,391 → 9,195 / 4,597 / 2,172 |

The 9-character scene, one row per setting:

| Setting | Draw calls (main) | Triangles drawn (main) | Shadow draw calls | Shadow triangles | Texture memory |
|---|---|---|---|---|---|
| Today (LOD on, sun 4 splits, textures lossless) | 37 | 186,223 | 92 | 469,682 | 227.7 MB |
| LOD forced off (full detail) | 37 | 268,037 | n/a | 655,454 | same |
| LOD threshold 4 px (coarser) | 37 | 79,045 | n/a | 191,430 | same |
| Sun 2 splits | 37 | 186,223 | 54 | 283,000 | same |
| Sun 1 split (orthogonal) | 37 | 186,223 | 37 | 186,000 | same |
| Sun 4 splits, max distance 20 m | 37 | 186,223 | 56 | 283,000 | same |
| **Sun 2 splits + max distance 20 m** | 37 | 186,223 | **38** | **186,000** | same |
| Character textures VRAM compressed | 37 | 186,223 | 92 | 469,682 | **111.7 MB** |

Notes on each lever:

- **LOD:** already on and already working (186k triangles drawn instead of 268k). Leave the default threshold; the coarser setting would show on close-ups **guess**.
- **Mesh merging and material count:** 4 surfaces and 3 materials per character is already low; 37 draw calls for 9 characters is small. Nothing to gain **guess**.
- **Bone weights:** already 4 per vertex on every mesh; the probe found no 8-weight meshes **verified**.
- **Shadows:** the biggest geometry cost is the sun's shadow: 4 splits redraw each character up to 4 times (470k shadow triangles, 2.5 times the visible scene). With 2 splits and a 20 m shadow distance the battle stage still fits and the shadow pass drops to about 186k triangles and 38 draw calls. Look at the floor shadows after changing it; 20 m is my pick for a stage about 10 m deep **guess**.
- **Textures:** our committed texture `.import` files say "Lossless" (`compress/mode=0`) with "detect 3D" set to switch to VRAM compressed. That switch only happens when the editor sees the texture used in 3D and re-imports it, so the owner's working copy may already be compressed (**verified** in `resource_importer_texture.cpp` lines 126 to 161 [S17]; owner's copy unknown). Forcing "VRAM Compressed" on character textures cut texture memory from 227.7 MB to 111.7 MB (character textures from about 155 MB to 39 MB; one 4096×2048 body texture goes to an 11.2 MB file). At the battle camera a character is about 250 pixels tall, so the 4096 textures are already shown at a much smaller mipmap level; I did not see a difference in the overview screenshot, and did not check a close-up **guess**.
- **Animation CPU cost:** advancing 9 Welts' animation took about 33 µs per character per frame (43 µs including the skeleton update). With the key-reduced library below it is about the same (27 to 30 µs). Godot's `Animation.compress()` made it slower (46 µs). All of this is under 0.5 ms for 9 characters out of a 16.7 ms frame. **verified** (measured, CPU timings are real on this machine).

### 3.4 One-command import and its checks (question 4)

The one command exists (`tools/pipeline.sh all <id>`, `tools/anim/port_pack.sh`) **verified** [S6]. What it should do differently, and what the checks should add:

Changes to the chain:

1. `import_clip.gd`: pass the clip rate into the glTF bake: `doc.generate_scene(state, fps)` where `fps` is the `--fps` value (default 30). This is the quality fix from section 1.
2. `import_clips_batch.gd`: load the library once, add every clip, save once at the end (saves a few seconds per pack today, more as libraries grow) **guess** on the size of the gain.
3. Before saving: run `Animation.optimize()` per clip with tight limits, and save with `ResourceSaver.FLAG_COMPRESS` (section 3.5).
4. For the model: after brief 01's FBX test, make the import step write explicit options into the `.import` file (texture mode VRAM Compressed, LOD on, shadow meshes off) so the result does not depend on what the editor detects.

Checks to add (each is a plain number test that a headless script can print; current `qa_library.gd` and `ready_check` already cover pops, joint direction, floor, loops, NaN, model loads, library and skin slots [S6]):

| Check | Pass rule | Why |
|---|---|---|
| Key rate | For a clip imported at N fps, fewer than half of the keys may lie on the straight line between their neighbours | Catches the 30-in-60 bake bug |
| Bone count | Skeleton bone count equals the number in the manifest (Welt 194) | Lost or extra bones after a tool change |
| Track coverage | Every skeleton bone that the source clip moves has a track | Lost face or prop movement (brief 01) |
| Blend shapes | Count equals the manifest's expected count (0 today) | Lost expressions when switching to FBX |
| Scale | Hip height in the RESET pose within 5% of the manifest height | Wrong units (FBX is often 100× off) |
| No T-pose in clips | First frame of every non-RESET clip differs from the rest pose by more than a few degrees on the arms | A clip that silently failed to bind |
| Materials | Every surface has a material with an albedo texture | Missing or white materials |
| Texture mode | Character textures are VRAM compressed | Memory budget |
| Triangle budget | Full-detail triangles under 40,000 per character (today's three: 26k to 33k) | Cost budget |
| Library budget | Library file under a set size (for example 8 MB per 25 clips after optimizing) | Repo and load budget |

Effort to add them: about half a day in the existing scripts **guess**.

### 3.5 Clip storage: format, size and accuracy (question 5)

All on Welt's committed 25-clip library (56 s of animation, 4,775 tracks, 647,490 keys). "Error" is the largest difference from the original anywhere in any clip, sampled every key. **verified** (measured 2026-12-14).

| Storage | File size | Load time | Error |
|---|---|---|---|
| Binary `.res`, as committed | 15.3 MB | 33 to 44 ms | none |
| Text `.tres` | 40.5 MB | 4,479 ms | none |
| Binary + `FLAG_COMPRESS` (lossless file compression) | 8.5 MB | 48 ms | none |
| `Animation.compress()` (Godot's lossy packed format) | 12.9 MB | 29 ms | max 3.1° (mean 0.06°), 3.5 mm |
| `optimize(0.01, 0.01, 3)` (Godot's import default) | 5.0 MB (3.5 MB with flag) | similar | max 5.4° |
| **`optimize(0.002, 0.002, 4)`** | **6.3 MB (4.5 MB with flag)** | similar | **max 3.6° (mean 0.07°), 0.25 mm**; only 14 of about 4,750 moving tracks over 1°, all finger or hair bones |

What this answers:

- **Binary versus text:** already binary. Text would be 2.6 times larger and 100 times slower to load.
- **Separate glTF per clip:** no gain. Godot imports a glTF into the same kind of animation data, and loading the whole library is already 40 ms. It would add 25 import entries per character **guess**.
- **What is worth doing:** remove keys that add nothing (`optimize`) and compress the file. About 70% smaller with no visible change **guess** (largest error on fingertips and hair ends). Smaller files also matter for git: the repo pack is 218 MB and Welt's library alone has been committed three times.
- **Caveat:** these numbers are for today's 30-in-60 data. After the bake fix the clips carry real 60 fps motion, so the optimized size will be higher; measure again.
- Skip `Animation.compress()`: smaller gain than `optimize`, lossy, and slower to play in our test (section 3.3) **verified** [S16] for lossy.

## 4. Options and recommendation

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| A. Fix the bake rate in `import_clip.gd` | Real 60 fps motion in every re-imported clip | 15 min code, ~30 min to re-import Welt | Library doubles in size until B is done |
| B. Optimize keys + compressed save | Library about 70% smaller, same look | ~1 h | Tiny errors on fingers and hair; tune limits per character |
| C. VRAM-compressed character textures | About 115 MB less texture memory for 3 characters | 15 min + a close-up look | Small colour blocking on faces up close |
| D. Sun shadow: 2 splits, 20 m distance | Shadow pass 2.5× smaller (470k → 186k triangles) | 10 min + a look | Shadow edges softer far from the camera |
| E. New checks in `qa_library` / `ready_check` | Catches lost bones, wrong rate, scale, missing materials | ~4 h | None |
| F. FBX straight into Godot for the model (brief 01) | Blend shapes (last in-between step), tangents, colours, UV2 | ~2 h test, ~1 day to wire in | Node paths and bone maps change; tangent sign; untested on real files |
| G. Use Retarget Modifier instead of Overwrite Axis | Original rests kept | ~2 h per character to test | More nodes; only worth it if a character looks wrong |
| H. Text-to-binary or glTF-per-clip storage | Nothing (already binary, already fast) | n/a | n/a |

**Recommendation: A, then B, C and D together, then E, then F.** Reason: A is a real quality loss on every clip and costs minutes. B to D are small edits with measured gains and no change to how anything looks from the battle camera. E stops the next regression. F is the right model route but needs the owner's real files and the bonemap redone, so it comes after the cheap wins. Skip G and H.

## 5. Do first (question 6)

| Rank | Step | Time | How to know it worked |
|---|---|---|---|
| 1 | In `tools/anim/import_clip.gd` pass `fps` into `doc.generate_scene(state, fps)`; check one game `.anim` for `m_SampleRate` | 15 min | Re-import `Ani_Skill02`; the key-rate check from 3.4 passes |
| 2 | Re-import Welt's 22 clips at 60 and look at one fast clip next to the old one | 30 min | Visibly sharper snaps on hits |
| 3 | Add `Animation.optimize(0.002, 0.002, 4)` per clip and `ResourceSaver.FLAG_COMPRESS` on save; save once per batch | 1 h | Welt's library well under 15 MB; `qa_library` still passes |
| 4 | Set character textures to VRAM Compressed in their `.import` files; look at a face close-up | 15 min | Texture memory in the editor's monitor drops by about half |
| 5 | Battle sun: `directional_shadow_mode` 2 splits, `directional_shadow_max_distance` 20 | 10 min | Shadows still under every character; fewer shadow draw calls in the monitor |
| 6 | Add the checks from 3.4 | 4 h | A deliberately broken import fails |
| 7 | Brief 01's FBX-direct model test, plus outline check for the tangent sign | 2 h | Count of blend shapes, bones (194) and outline direction |

Total for ranks 1 to 5: about 2 hours.

## 6. What I could not check

- The owner's real game files and the full chain from AnimeStudio and Blender: not reachable from here, so import time per character for those stages is unknown.
- Whether Star Rail's `.anim` files are 60 fps (only our converter's comment says so).
- Frame times on a real graphics card: the bench used a software driver. Draw-call and triangle counts are engine counts and should hold.
- Close-up visual quality of VRAM-compressed faces.
- ufbx's key handling and the tangent sign on a real AnimeStudio FBX.
- Per-frame cost of `RetargetModifier3D`.

## 7. Sources

All read 2026-12-14 unless a date is given. Engine source is the `4.8-stable` tag (`6b1d9928d`).

- [S1] Brief: `docs/research/04-godot-import-quality-and-cost.md`, repo `main` at `22daed5`.
- [S2] `tools/anim/import_clip.gd` (line 23 `FPS := 30.0`, lines 219 to 222 `append_from_file` and `generate_scene(state)`, lines 521 to 522 sampling at `fps`), `main` at `22daed5`.
- [S3] `tools/anim/import_clips_batch.gd`, `main` at `22daed5`.
- [S4] `tools/anim/unity_anim_to_glb.py` (line 14, lines 97 to 101), `main` at `22daed5`.
- [S5] `assets/characters/welt/welt.glb.import` and the character texture `.import` files, `main` at `22daed5`.
- [S6] `docs/pipeline/README.md`, `docs/pipeline/welt-journey.md`, `tools/pipeline.sh`, `tools/anim/port_pack.py`, `tools/anim/qa_library.gd`, `tools/anim/ready_check.gd`, `tools/anim/import_vmd.sh`, `main` at `22daed5`.
- [S7] `docs/research/results/01-extract-models-and-animations.md`, `main` at `22daed5` (sections 1, 3.9, 4).
- [S8] Godot `modules/gltf/gltf_document.cpp` (`_import_animation` from line 5605, bake loop around lines 5785 to 5830) and `modules/gltf/doc_classes/GLTFDocument.xml` (`generate_scene`, `bake_fps` default 30): https://github.com/godotengine/godot/blob/4.8-stable/modules/gltf/gltf_document.cpp
- [S9] Godot `modules/fbx/fbx_document.cpp` (blend shapes lines 483 to 850, "last shape keyframe" line 778, bake options lines 1374 to 1375, key insertion lines 1754 to 1960): https://github.com/godotengine/godot/blob/4.8-stable/modules/fbx/fbx_document.cpp
- [S10] Godot `modules/fbx/editor/editor_scene_importer_ufbx.cpp` (importer choice lines 47 to 108): https://github.com/godotengine/godot/blob/4.8-stable/modules/fbx/editor/editor_scene_importer_ufbx.cpp
- [S11] Godot `doc/classes/ResourceImporterScene.xml` (animation fps, remove immutable tracks, trimming, LOD, shadow meshes): https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/ResourceImporterScene.xml
- [S12] Godot `scene/resources/3d/importer_mesh.cpp` (shadow mesh skipped for skinned or blend-shape meshes, around lines 960 to 970): https://github.com/godotengine/godot/blob/4.8-stable/scene/resources/3d/importer_mesh.cpp
- [S13] Godot `editor/import/3d/post_import_plugin_skeleton_rest_fixer.cpp` (options lines 43 to 82, retarget methods from line 455): https://github.com/godotengine/godot/blob/4.8-stable/editor/import/3d/post_import_plugin_skeleton_rest_fixer.cpp
- [S14] Godot `doc/classes/RetargetModifier3D.xml` and `scene/3d/retarget_modifier_3d.cpp`: https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/RetargetModifier3D.xml
- [S15] Godot `doc/classes/SkeletonProfileHumanoid.xml`, `doc/classes/BoneMap.xml`: https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/SkeletonProfileHumanoid.xml
- [S16] Godot `doc/classes/Animation.xml` (`optimize`, `compress`) and `scene/resources/animation.cpp`: https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/Animation.xml
- [S17] Godot `editor/import/resource_importer_texture.cpp` (detect 3D, lines 126 to 161) and `doc/classes/ResourceImporterTexture.xml`: https://github.com/godotengine/godot/blob/4.8-stable/editor/import/resource_importer_texture.cpp
- [S18] Godot `doc/classes/ProjectSettings.xml` (`filesystem/import/blender/enabled`, `filesystem/import/fbx2gltf/enabled`, lines 1220 to 1239): https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/ProjectSettings.xml
- [S19] Godot `doc/classes/DirectionalLight3D.xml` (shadow modes and max distance): https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/DirectionalLight3D.xml
- [S20] Godot 4.3 release page, `pages/releases/4.3.html` in https://github.com/godotengine/godot-website at commit `4a90bb05` (2026-12-13); live page https://godotengine.org/releases/4.3/
- [S21] Godot 4.6 release data, `_data/release_4_6/features.yml` (IK, LOD component pruning PR https://github.com/godotengine/godot/pull/110028, faster texture compression), same repo and commit.
- [S22] Godot 4.8 release data, `_data/release_4_8/features.yml` (BoneSpaceAdjuster3D, Makima, AnimationNodeObservers, contact shadows), same repo and commit; the page is marked draft there.
- [S23] Lyuma, "Introducing the improved ufbx importer in Godot 4.3", 2024-08-02: https://godotengine.org/article/introducing-the-improved-ufbx-importer-in-godot-4-3/ (read 2026-12-14, stored copy dated 2026-12-13).
- [S24] Godot 4.4 release page: https://godotengine.org/releases/4.4/ (read 2026-12-13, stored copy).
- [S25] VRM Importer & MToon Shader 2.6.1 in the Godot Asset Library: https://godotengine.org/asset-library/asset/5222 ; original project https://github.com/V-Sekai/godot-vrm
- [S26] V-Sekai godot-pmx: https://github.com/V-Sekai/godot-pmx (stored copy 2026-09-23).
- [S27] sselecirPyM Godot-MMD: https://github.com/sselecirPyM/Godot-MMD (stored copy 2026-09-26).
- [S28] Godot docs "Retargeting 3D Skeletons" (4.5 source text): https://docs.godotengine.org/it/4.5/_sources/tutorials/assets_pipeline/retargeting_3d_skeletons.rst.txt ; stable page https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html ; older background: Silc "Tokage" Renew, "Animation retargeting in Godot 4.0", 2022-11-07, https://godotengine.org/article/animation-retargeting-in-godot-4-0/
- [S29] Brief 01's tested notes on branch `research/01-extract-models-and-animations` (commit `6ddb3bc`): Godot 4.8 imported both blend-shape channels of ufbx's public in-between test file (`maya_blend_inbetween_7500_binary.fbx`), Blender 5.3.1 drops shapes with in-betweens, Blender's glTF export has tangents off by default, AnimeStudio flips tangent X.
- [S30] Measurements: Godot 4.8-stable Linux (`Godot_v4.8-stable_linux.x86_64`), headless for imports, sizes and CPU timings; Xvfb plus Mesa lavapipe Vulkan for the render counts. Test scripts lived in the scratch folder only.

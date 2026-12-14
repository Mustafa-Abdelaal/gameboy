# 02. Getting full VFX and particle data out of HSR, and rebuilding it in Godot

> **Read this first**
> **Answer:** every particle number is already on your PC in the raw `.dat` dumps. Unity 2019.4's own layout decodes them (script in Appendix A, tested on made-up data). The fix for the unreadable block is likely one flag, `Shader:None`. For effects you can ship or share, rebuild originals in Godot with your own textures and palette, using the decoded numbers only as a timing reference.
> **Confidence:** high for the decode method and the Godot side. Medium until the script runs on your real dumps. Medium for the flag (read from the tool's source, not run).
> **Next step:** run `decode_particles.py` on `effects_dump` (about 15 min), then rerun block `69ed5fc9…` with `--types Texture2D Shader:None` (about 15 min).

Research for brief [`02-extract-vfx-and-particles.md`](../02-extract-vfx-and-particles.md). Written 2026-12-14 against repo `main` at `1f3f14e`, Godot 4.8-stable, AnimeStudio master `76234e9` (2026-11-14). Every claim carries a mark and a source number from the list at the end:

- **verified**: I read it in the primary source (code, engine docs, the licence text) or ran it myself.
- **reported**: a secondary source says so, or a primary source says it but I could not run it.
- **guess**: my judgement, with the reason given.

Nothing in the game code or content was changed. All tests ran in a scratch folder outside the repo (`/tmp/scratch` in a Linux sandbox, Python 3 with UnityPy 1.25.4).

---

## Words used here

- **Bundle / block**: HSR packs its assets into encrypted files that end in `.block`. One block holds many bundles.
- **Serialized object**: how Unity stores one object on disk, as its fields written one after another with no names.
- **Type tree**: the list of field names and types that says how to read those bytes back. HSR strips it out, which is why tools cannot read a particle system by themselves.
- **Raw dump**: the object's bytes exactly as stored, with no decoding (`--export_type Raw` in AnimeStudio).
- **Particle system / emitter**: a node that spawns many small sprites or meshes. In Unity each one has **modules** (emission, shape, size over life, and so on) that you switch on and off.
- **Duration vs lifetime**: in Unity, *duration* is how long the system keeps spawning, and *lifetime* is how long each particle lives [S5, verified]. Godot has no separate duration (see finding 4).
- **Burst**: a fixed number of particles spawned at one moment, rather than a steady rate.
- **Shader**: the small GPU program that decides how a surface looks. **Material**: a shader plus its settings (textures, colours, numbers).
- **Flipbook**: a texture holding a grid of animation frames, played in order.
- **Dissolve**: a noise texture plus a threshold that eats the sprite away over its life.
- **Distortion**: bending the image behind the effect (heat haze, shock rings) by reading the screen texture with shifted coordinates.
- **Fresnel**: brighter edges where a surface turns away from the camera. **Soft particles**: fading a sprite out where it meets solid geometry, so there is no hard cut line.
- **LOD**: level of detail. HSR's `_lod0` and `_lod1` prefabs are cheaper copies of the same effect.

---

## What is already solved, and what the brief gets slightly wrong

1. **The full particle data is already extracted. It just isn't decoded yet.** The owner's Step 2 dump already wrote the raw bytes of every `ParticleSystem` and `ParticleSystemRenderer` for all 76 Welt effect prefabs to `effects_dump/prefabs/<prefab>/raw/` [R1, verified]. Those bytes contain every module. So item 1 does not need a new extractor, only a decoder. Finding 1 gives one, tested.
2. **Most textures and meshes are already in the repo.** `assets/effects/welt/` holds 97 PNG textures and 28 FBX meshes [R6, verified by listing]. The gap is the files that live only in block `69ed5fc9…`: 14 textures and 7 meshes [R2, verified]. **For the basic attack, 7 of its 8 missing textures and the `Eff_Model_Ripple_Circle_01` mesh are in that block** [R3, verified against the manifest]. So the block fix (finding 3) matters directly for the first rebuild.
3. **The tool version is not the problem.** The dump used AnimeStudio commit `76234e9f`, which is still the newest commit on its master branch as of 2026-11-14 [R1, S1, verified]. "A newer build" will not help. A flag does (finding 3).
4. **The tool's authors already know HSR shaders blow up memory.** A comment in AnimeStudio's map builder says HSR "ships individual shaders >100MB" and that fully parsing them "allocates multi-GB of temporary structures and is what OOMs map builds", so the map builder skips that parse [S1 `AssetsHelper.cs` L614–623, verified]. The export path you used does not skip it. That is the cause of the 8 GB loop.
5. **Item 4 overlaps brief 05** (`05-rebuild-effects-in-godot.md`). I cover only the Unity-to-Godot mapping and the converters here, and leave slash arcs and trail art to 05.
6. **The art target points away from Welt's look for the basic attack.** `docs/art/target.md` asks for "clean, fast holographic weapon trails, sharp directional slash arcs, and a tight burst of cyan/gold sparks on contact" for a Level 2 basic attack, with an obsidian, ice-white, slate, gold and crimson palette [R5, verified]. Welt's HSR basic attack is a purple and black "mini black hole" [R1, verified from the layer colours]. This is a reason to rebuild in your own style, separate from any licence question.

---

## Findings

### 1. Getting every module of the particle system out (brief item 1)

**What each tool can do (all checked in source, 2026-12-14):**

| Tool (version) | Reads HSR's encrypted blocks? | Decodes ParticleSystem modules? | Notes |
|---|---|---|---|
| AnimeStudio `76234e9` [S1] | **Yes** (forces Unity 2019.4.32f1 for HSR bundles, `BundleFile.cs` L208, verified) | **No.** It has no ParticleSystem class, and JSON and Dump need a type tree it does not have, so they give a stub or nothing [R1, verified]. **Raw gives the full bytes** [verified]. | The extractor to keep using. |
| AssetRipper `65a5407` [S2] | **No.** No miHoYo/blk decryption in its source, only UnityCN flags [verified by search] | **Yes**, full generated ParticleSystem classes [verified] | GPL-3. Useful only if you already have decrypted plain Unity files. |
| UnityPy 1.25.4 / `4d3022d` [S3] | No (no miHoYo decryption) | **Yes, from raw bytes**, using its bundled type-tree database (`Tpk`) for built-in classes [verified, tested] | MIT. Python, runs on WSL2. **This is the decoder.** |
| UnityRift `d7c1992` [S9] | Detection only. Its README sends you to AnimeStudio for these games [verified] | Yes (type-tree database), but its Godot export "approximates curve-driven values by their scalar" [verified, `GodotParticleExporter.cs` L15] | MIT, .NET. Can't open HSR files. |
| Unidot importer `9719eaa` [S7] | No | **No.** ParticleSystem support is commented out (`object_adapter.gd` L7128) [verified] | |

**The method that works (verified in scratch):**

1. AnimeStudio already gives the raw bytes (`--export_type Raw`).
2. UnityPy ships the built-in class layouts that AssetRipper's tools collected for every Unity version. `Tpk.get_typetree_node(198, "2019.4.32f1")` returns the full `ParticleSystem` layout: `lengthInSec`, `looping`, `startDelay`, then `InitialModule`, `ShapeModule`, `EmissionModule` (rate and bursts), size, rotation, colour, UV (flipbook), velocity, force, noise, sub-emitters, trails, `CustomDataModule`, and the rest [S3, verified by printing it]. Class 199 gives the renderer: render mode, mesh list, material list, custom vertex streams [verified].
3. `TypeTreeHelper.read_typetree(node, bytes)` turns the bytes into a nested dictionary.

**Tests I ran (2026-12-14, UnityPy 1.25.4, Python 3):**

- **Round trip: pass.** I built a made-up 2019.4.32f1 ParticleSystem with duration 5, looping off, rate 12.5 per second, one burst of 30, and lifetime 0.25. I wrote it to bytes with UnityPy's writer (6812 bytes) and decoded it again. All values came back exactly and the read ended on the last byte [verified].
- **Version check: pass.** The ParticleSystem and renderer layouts are identical for Unity 2019.3.0f1, 2019.4.0f1, 2019.4.32f1 and 2019.4.40f1, and differ from 2020.1 onward [verified]. So the exact 2019.4 patch number does not matter.
- **Bad-input check: pass.** A file cut short is reported as "failed at byte N", and a file with 4 extra bytes as "4 bytes left over". Neither is silently accepted [verified].

**What I could not test:** your real HSR bytes, which are on your PC. The risk is that miHoYo changed the ParticleSystem layout in their engine fork (**guess**). Two things point the other way. Your own hand parser found duration, the loop flag and the start values at the standard 2019 offsets [R1, verified]. And AnimeStudio's renderer code has no HSR-specific branches [S1, verified]. The script checks every object for an exact byte match, so a changed layout shows up straight away rather than giving wrong numbers. If many objects fail, the next step is to compare where the read stops against the layout, which tells you which module was changed.

**Material links:** inside the renderer, each material is a 12-byte pointer (file index plus object id). These are the same ids your Step 2 index already looks up [R1, verified]. So the decoded JSON joins straight onto your existing `materials/<name>.json` files.

**The script** is in Appendix A (`decode_particles.py`). It walks `effects_dump/prefabs/*/raw/`, writes one JSON per object, and writes a `summary.json` per prefab with duration, loop, delay, lifetime, speed, size, rate, bursts, shape, and which modules are switched on. It doesn't need Windows. Run it in WSL with `python3 -I`.

### 2. HSR's effect shaders: what they are and how people recover them (brief item 2)

**No public source exists for HSR's effect shaders.** The best-known HSR shader project, StarRailNPRShader, covers character, face, hair and outline shading only, with no particle or effect shaders [S11, verified by listing its `Shaders` folder at `bf44567`]. I found no public reconstruction of HSR effect shaders in code search or web search (reported: absence of evidence, searched 2026-12-14).

**How people recover miHoYo effect shaders in practice:**

1. **Rewrite them by hand from the material settings.** HoyoToon (GPL-3) did this for Genshin. Its `HoyoToonParticlesGenshin.shader` exposes a base texture with UV scroll speed, a mask texture with its own speed, a noise texture with speed and strength, dissolve (texture, softness, range, edge width, speed), colour ramps, a highlight, and depth fade (`_DepthThresh`, `_DepthFade`, which is the soft-particle trick) [S10, verified by reading the property block]. Same company, same era of Unity, so it is the closest public guide to what HSR's effect materials do (**guess** on how close it is to HSR).
2. **Decompile the compiled shader.** AnimeStudio can export a Shader with `--export_type Convert`, which runs its HLSL decompiler over the compiled bytecode [S1, verified that the path exists]. In HSR this runs into the >100 MB shaders and the memory problem from finding 3, and the output is machine-generated code with no comments. Doing it also falls under the reverse-engineering clause of the terms (see the licensing section). I don't recommend it.

**What Welt's effect shaders do.** From the 166 materials in your ingredients doc [R1, verified by count], grouped by shader id, with the function inferred from the material names (**guess** for function, verified for counts):

| Shader id | Materials | Name in material | What it most likely does | Godot 4.8 equivalent |
|---|---|---|---|---|
| sh41733 | 69 | `OneChannel` | One-channel (greyscale) glow texture tinted by colour × emission strength. Additive or alpha. | `StandardMaterial3D`, unshaded, billboard, or a 10-line spatial shader |
| sh05329 | 51 | `Dissolve`, `DissolveSwirl` | Dissolve by noise threshold, with a swirl (rotating UV) on meshes like the sphere | Spatial shader: `step(noise, threshold)` with a soft edge, threshold from particle life |
| sh73039 | 21 | `UVMove` | Main texture × mask, both scrolling, distorted by noise | Spatial shader with `TIME`-driven UV offsets |
| sh77858 | 14 | `DissolveM` | Dissolve on a mesh, with a mask | Same dissolve shader, mesh draw pass |
| sh64287 | 5 | `Distortion` | Screen-space distortion | Spatial shader reading `hint_screen_texture` with offset UVs [S4, verified that the hint exists] |
| sh77911 | 4 | `Decal`, `Dissovle_New` | Ground decal with dissolve | `Decal` node, or a flat mesh with the dissolve shader |
| sh48347 | 1 | `DissolveSwirl_Trail` | Dissolve on a trail | Dissolve shader on a `RibbonTrailMesh` |
| sh66882 | 1 | `TreeChannel` | Three greyscale masks packed in R, G and B | Channel-select in the glow shader |

So **about six small Godot shaders cover all 166 materials**, and the basic attack needs four (glow, UV-move, dissolve, distortion).

How the effects in the brief map to Godot 4.8:

- **Dissolve:** a noise texture plus a threshold. In HSR the threshold is almost certainly driven per particle from Unity's Custom Data module (`Custom1`/`Custom2` vertex streams). This is a **guess**, based on the renderer having `m_UseCustomVertexStreams` and on how Unity's Custom Data module works [S6, verified that the module exists]. The decoded renderer JSON will say for sure. In Godot, the particle's life fraction is in `INSTANCE_CUSTOM.y` in the material shader [S4 `particle_process_material.cpp`, verified], so `threshold = INSTANCE_CUSTOM.y` gives the same "dissolve over life" without custom data.
- **Distortion:** `uniform sampler2D screen_tex : hint_screen_texture;` read at `SCREEN_UV + offset` [S4, verified].
- **Fresnel:** `pow(1.0 - dot(NORMAL, VIEW), power)` in a spatial shader. This is standard shading maths (verified as Godot built-ins `NORMAL` and `VIEW`).
- **Soft particles:** `BaseMaterial3D.proximity_fade_enabled` [S4 `BaseMaterial3D.xml` L340, verified], or `hint_depth_texture` in a custom shader.
- **Flipbook:** `BaseMaterial3D.particles_anim_h_frames` / `v_frames` with the process material's `anim_speed` / `anim_offset`. The frame is taken from `INSTANCE_CUSTOM.z` [S4 `material.cpp` L1330, verified].

The exact property names (`_DissolveTex`, `_NoiseSpeed` and so on) are in your material JSON files on your PC. The repo's ingredients doc only lists the textures, `_MainColor` and `_EmissionIntensity` [R1, verified].

### 3. Getting past block `69ed5fc9…` (brief item 3)

**Cause (verified in source, not run):**

1. `AnimeStudio.CLI/App.config` sets the default for every type. Shader is `"Item1":true` (parse) and `"Item2":true` (export) [S1 L28, verified].
2. `Program.cs` loads those defaults first (L50), then changes only the types you list in `--types` (L58–97) [verified]. So `--types Texture2D` **does not turn shader parsing off**.
3. When the bundle is read, every Shader object in it goes through the full `new Shader(objectReader)` parse if Shader can be parsed [S1 `AssetsManager.cs` L894, verified].
4. HSR shaders can be over 100 MB each, and the full parse uses gigabytes [S1 `AssetsHelper.cs` L614–623, the authors' own comment, verified].

**Fix (reported, from reading the source; please test):** `--types` accepts `Name:Flag`, with flags `None`, `Parse`, `Export`, `Both` [S1 `Program.cs` L66–86 and `TypeFlags.cs` L50–56, verified]. So add `Shader:None` to the list:

```
AnimeStudio.CLI.exe "<Asb>\69ed5fc9b2b6961bd0e25397d9f86353.block" "<out>" --game SR --map_op Load --map_name hsr_map --map_type MessagePack --types Texture2D Shader:None --containers "<...>$"
```

In `tools/hsr/export_welt_effects.py` that is one change in the `cmd` list, line 31: `"--types", "Texture2D"` becomes `"--types", "Texture2D", "Shader:None"` (and the same for `"Mesh"`) [R4, verified line]. I did not change the file, because the brief says not to.

**Fallback if that is not enough (guess):** set Shader to `{"Item1":false,"Item2":false}` in `AnimeStudio.CLI.dll.config` next to the exe. That changes the default itself. If the block still fails, the slow object is something else. Then run with `--logger_flags Debug` to see the last object read before it stalls.

**What you get back:** 14 textures and 7 meshes [R2]. For the basic attack that is `Eff_Aura_83`, `Eff_Glow_04`, `Eff_Glow_36`, `Eff_Mask_01`, `Eff_Mask_07`, `Eff_Noise_01`, `Eff_Noise_05` and the mesh `Eff_Model_Ripple_Circle_01` [R3, verified]. `Eff_Noise_45` is not in the manifest at all, and `Plane001` is in another block (`5ea389c8…`) but not in `assets/` [verified]. A Godot `PlaneMesh` replaces `Plane001`.

### 4. Rebuilding Unity effects in Godot 4.8 (brief item 4)

**Which Godot node (verified against the 4.8-stable class docs [S4]):**

- **`GPUParticles3D` + `ParticleProcessMaterial`**: the default for anything with more than a handful of particles. One-shot and burst behaviour come from `one_shot`, `explosiveness` and `emit_particle()`. `amount_ratio` scales the count at run time.
- **`CPUParticles3D`**: only when you need to read particle positions in script, or for very small counts. It has the same curve set. Godot can convert one to the other (`convert_from_particles`).
- **`MeshInstance3D` + shader + `AnimationPlayer` or `Tween`**: for single "hero" pieces such as Welt's sphere, the ripple rings and the distortion plane. Most of Welt's basic-attack layers are one particle with `speed 0` [R1], which is really one animated mesh. This is simpler and more exact than a particle system.
- **`Trail3D`** (new in 4.8, inherits `LineBase3D`, "A node to draw lines behind moving objects") [S4 `Trail3D.xml`, verified; absent from the 4.6 and 4.7 docs, verified]. For the cane trail. The particle alternative is `trail_enabled` plus `RibbonTrailMesh` [S4 `GPUParticles3D.xml` L163, verified].
- **`VisualShader`**: works for all of the above, but text `.gdshader` files diff better in git, and an agent can edit them. I suggest text shaders (guess, a preference).

**Unity module to Godot 4.8 mapping (verified against both docs unless marked):**

| Unity (2019.4) | Godot 4.8 | Notes |
|---|---|---|
| Duration (`lengthInSec`) | none | Godot only has `lifetime`. Use a `Timer` or `AnimationPlayer` to stop emitting after the duration. |
| Looping / Prewarm / Start delay | `one_shot`, `preprocess`, and an `AnimationPlayer` key (for delay) | |
| Start lifetime / speed / size / rotation / colour | `lifetime` + `lifetime_randomness`, `initial_velocity_min/max`, `scale_min/max`, `angle_min/max`, `color` / `color_initial_ramp` | Unity's "random between two curves" becomes min/max plus a curve. |
| Max particles | `amount` | Godot's `amount` is the pool size. Set it to rate × lifetime + bursts. |
| Emission rate / bursts | `amount` + `explosiveness`, or `emit_particle()` from script, or one emitter per burst | No burst list in Godot. |
| Shape (sphere, cone, box, circle, edge, mesh) | `emission_shape`: point, sphere, sphere surface, box, points, directed points, ring | Cone is a ring with `direction` and `spread`. Mesh shapes need points baked from the mesh. |
| Velocity / Limit velocity / Force over lifetime | `directional_velocity_curve`, `radial_velocity`, `orbit_velocity`, `velocity_limit_curve`, `damping`, `gravity` | |
| Size / Colour / Rotation over lifetime | `scale_curve`, `color_ramp`, `angular_velocity` curve | |
| Size / Colour / Rotation by speed | `scale_over_velocity_curve` only | Colour and rotation by speed need a custom shader (guess-level workaround). |
| Noise | `turbulence_*` | Different noise. Tune it by eye. |
| Texture sheet animation | `anim_speed`, `anim_offset` + `particles_anim_h_frames/v_frames` | |
| Sub emitters | `sub_emitter` + `sub_emitter_mode` (at start, at end, at collision, constant) | **One** sub-emitter per system in Godot; Unity allows a list. |
| Trails | `trail_enabled` + ribbon/tube mesh, or `Trail3D` | |
| Collision / Triggers | `GPUParticlesCollision*` nodes / none | |
| Lights module | none; animate an `OmniLight3D` | |
| Custom Data + custom vertex streams | `INSTANCE_CUSTOM` in the draw shader, or a custom particle process shader | The built-in channels are taken (angle, life fraction, frame, lifetime) [S4 `particle_process_material.cpp`, verified]. |
| Renderer: billboard / stretched / mesh | material `billboard_mode = particles`; stretched needs `particle_flag_align_y` + velocity; mesh = `draw_pass_1` mesh | |
| Renderer sort mode / sorting fudge | `draw_order`, `sorting_offset` | |

**Converters (checked 2026-12-14):**

- **jorgegayoso `unity_godot_converter`** [S8, `cfad087`]. Its particle support is the best of the converters. It builds a `GPUParticles3D` driven by its own `unity_particles.gdshader`, which emulates Unity's modules per particle with real curves: rate and bursts, shapes, size/colour/rotation over life, velocity and force, noise, flipbook, render modes [verified, README L119]. It logs trails, collision, sub-emitters and lights as unsupported. Its blockers here: it needs the **.NET (C#) build of Godot 4.7** [verified, README L9], it reads a Unity project's text assets rather than HSR bundles, and it has **no licence file**, so you may not legally copy or reuse its code [verified: no LICENSE in the repo]. It is worth reading as a reference only.
- **UnityRift** [S9]: exports `GPUParticles3D` scaffolds but approximates curves by a single number [verified]. It cannot open HSR.
- **Unidot**: no particle support [S7, verified].

So there is no converter that takes HSR's effects to Godot as they are. If you ever want automation, the shortest path is a ~150-line Python generator from the decoded JSON (finding 1) to a `.tscn` with `GPUParticles3D` and `ParticleProcessMaterial` sub-resources (**guess**, not built). For the 29 layers of the basic attack, building by hand is faster.

### 5. Rebuilding from video or reference numbers (brief item 5)

The decoded numbers give exact timing and counts but not the look of the shaders. Video gives the look. Use both:

1. **Record your own play** at 60 fps (Xbox Game Bar or OBS on Windows), and turn effects quality to max so the `_lod0` versions don't play. This is ordinary gameplay recording, which the fan guide allows for videos [S13, reported].
2. **Step through it frame by frame.** I tested these commands with ffmpeg 6.1.1 on a generated clip (verified, 2026-12-14):

   ```
   # 24 frames from 1.0 s, as single PNGs
   ffmpeg -ss 1.0 -i clip.mp4 -frames:v 24 frames_%03d.png
   # the same 24 frames on one contact sheet, 6 across (reads left to right, top to bottom)
   ffmpeg -ss 1.0 -i clip.mp4 -vf "scale=320:-1,tile=6x4" -frames:v 1 sheet.png
   ```

   (The `drawtext` frame-number overlay needs a font file. It printed boxes in my sandbox, so I left it out.)
3. **Count frames from contact.** At 60 fps, one frame is 16.7 ms. Note when each layer appears, peaks and is gone. Check those times against the decoded `startDelay` and `startLifetime`. If they agree, trust the decoded numbers for the rest.
4. **Measure size against Welt's height** in the frame, since the effect sizes are in metres relative to the character.
5. **Compare side by side** with a still of your rebuild from `tools/screenshot.sh <out.png> <scene> <frames>` at the same frame [R7, verified command in `CLAUDE.md`].

**How people match a look quickly (guess, from common VFX practice):** block in the biggest, brightest layer first (the flash or glow), then the shape layer (sphere or ring), then sparks, then distortion last. Match timing before colour, and colour before texture detail. Most of the "feel" comes from the first 3 to 5 frames after contact.

### 6. Where the timing lives (supports items 4 to 6)

- **Per layer:** `startDelay`, `lengthInSec` and `startLifetime` in the decoded ParticleSystem (finding 1) [verified fields].
- **Per prefab, against the animation:** HSR splits the basic attack into `skill01_start01`, `skill01_start02`, `skill01_start_hit` and `skill01_hit` [R1, verified]. The names suggest wind-up, swing, contact flash and impact (**guess**).
- **Animation events:** AnimeStudio parses `AnimationClip.m_Events` (time, function name, string, float and int parameters) [S1 `AnimationClip.cs` L2031–2040, L2290, verified]. Its JSON export writes the whole parsed object [S1 `Exporter.cs` L604–614, verified]. So `--types AnimationClip --export_type JSON` on Welt's `Ani_Skill01` clip should list any events that fire effects. Whether HSR puts effect cues in clip events, or in its own skill-config files, is a **guess** either way. That's 15 minutes to find out.
- **In your game:** the cue system already times things from contact. `basic_melee.tres` has wind-up at frames 0–6, travel 6–12, contact at 12 and return 27–48 at 30 fps, and `vfx` is one of the cue kinds [R8, verified]. `EffectsPlayer.play_named_effect()` currently plays a procedural `EffectStyle`, not a scene [R9, verified L539–543]. A rebuilt effect scene needs a small new hook that can spawn a `PackedScene` at a cue (a game code change, not made here).

---

## Licensing and terms of service

The brief puts licences out of scope for a private build. I add this section because the same question decides which of the routes below gives you something you can show, share or ship. This is a plain reading of the texts, not legal advice.

**What the terms say (verified, HoYoPlay Terms of Service, last updated 23 June 2025 [S12]):**

- Section 3 b(vii): you may not "reverse engineer, decompile, disassemble or otherwise create derivative works".
- Section 3 b(viii): no "extracting source code, hacking, cracking".
- Section 3 b(iv): no developing or using "any software, script code, plug-in unit, programs or applications" to interfere with the services.
- Section 3 d: "you may not copy the COGNOSPHERE Services in whole or part".
- Section 3 d(iv): no bypassing "the Digital Rights Management (DRM) solutions".
- The licence is granted "solely for your personal entertainment and non-commercial purpose".

**The fan creations guide (reported, HSR Fan Creations Guide v2.0, effective 2024-08-23, read from a mirror [S13]; the official page would not load):** it lists "Extracting ... or copying and selling official materials" as prohibited, says "you shall not split ... the content of Honkai: Star Rail into single materials" for commercial use without permission, and bans unauthorized plug-ins. It allows video and screenshot fan works within limits.

**What that means in practice (guess, my reading):**

- Decrypting blocks and decoding their objects is what the terms call reverse engineering and copying. The terms forbid it whether or not you share the result. How much risk a private study build carries is your call.
- **Anything derived from extracted files** (HSR textures and meshes, a 1:1 copy of an effect's layer structure, decompiled shaders) **should not be shared, uploaded or shipped**. That includes a public GitHub repo. If this repo is or becomes public, the HSR files already in `assets/effects/welt/` count as shared.
- **Numbers and timing used as reference**, then rebuilt with your own textures, shaders and palette, give an effect that is yours. Game mechanics and general techniques such as "a dissolving sphere with sparks" are not owned by anyone. A close copy of a distinctive look still can be (guess).

### The rebuild-from-reference route, in full

This route gives effects you can ship and share, and it matches your art target better.

1. **Reference:** watch your own recordings and read the decoded numbers for timing, layer count and how layers stack. Write down the *recipe* in plain words: "a white flash for 3 frames, then a dark sphere that dissolves in 0.5 s, 40 sparks in a burst, a distortion ring 0.2 s".
2. **Textures that are yours:** make glows, noise and masks in Krita, GIMP or Blender (noise is one node in Blender or a `NoiseTexture2D` in Godot itself, verified class in 4.8 [S4]). Or start from a CC0 pack. Kenney's Particle Pack is 80 files under "Creative Commons CC0" [S14, verified]. Log each one in `docs/assets.md` as the repo rules ask [R7].
3. **Shaders that are yours:** the six families in finding 2 are generic techniques (glow, scroll, dissolve, distortion). Writing them from scratch for Godot is about 20 to 60 lines each (guess).
4. **Your palette:** obsidian, ice-white, slate, gold and crimson, with cyan/gold sparks for basic attacks [R5].
5. **Your timing:** your basic attack is 1.6–1.8 s and contact is frame 12 at 30 fps [R5, R8], so you fit the layers to your own beats, not HSR's.

The cost compared with a straight copy is roughly one extra evening for textures and palette work per character (guess). The gain is that nothing in the result depends on HSR's files.

---

## Options

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| **A. Decode raw dumps + rebuild by hand with HSR textures** | Closest match to HSR, exact timing and counts | Script: 15 min to run. Rebuild: about 12–16 h for the basic attack | Private only. Effects can't be shared. Purple black hole look is off the art target. |
| **B. Decode raw dumps for timing + rebuild originals (own textures, own palette)** | Exact timing as a starting point, a look that is yours and on target | About 15–19 h for the basic attack (A plus one evening for textures) | Low. The decode step itself is still covered by the ToS clauses. |
| **C. Rebuild from video only, no extraction** | A look that is yours, without touching game files | About 16–20 h (more guessing on timing) | Lowest. Timing is less exact. |
| **D. Generate Unity-style prefabs and use jorgegayoso's converter** | Automated emitters with real curves | .NET Godot 4.7 install plus writing a YAML generator; days | No licence on the converter, so its code can't be reused. Not GDScript-only. Still no trails or sub-emitters. |
| **E. UnityRift Godot export** | Emitter scaffolds | Free | Can't read HSR. Curves flattened to single numbers. |
| **F. Decompile HSR's shaders** | Exact shader maths | Many hours, memory failures on >100 MB shaders | Hardest ToS clause (decompiling). Unreadable output. |

## Recommendation

**Go with B: decode the raw dumps for timing, then rebuild Welt's basic attack as your own original effect.**

**Why:** the decode costs 15 minutes because the bytes are already on your PC, and it turns guessing into exact numbers for delay, lifetime, counts and bursts. The rebuild has to be done by hand anyway, because no converter reads HSR's files and the effects are mostly single animated meshes. Doing it with your own textures and palette costs about one extra evening, gives an effect that is on your art target (cyan/gold, crisp, Level 2), and is something you can show and share. Use HSR's textures only as stand-ins on your own machine while blocking out, if that helps you.

**Try first (in this order):**

1. Run `decode_particles.py` on `effects_dump` (15 min). Open `summary.json` for the four `skill01_*` prefabs. If most objects say `exact`, the decode is confirmed.
2. Rerun block `69ed5fc9…` with `Shader:None` (15 min). It is useful even for route B, since the missing noise textures show what the originals look like.
3. Dump `Ani_Skill01` as JSON and look for `m_Events` (15 min).
4. Start the basic-attack plan below.

**How long:** about 45 minutes for steps 1 to 3, then about 15–19 hours for the basic attack (plan below).

---

## Plan: Welt's basic attack as the first full rebuild (brief item 6)

HSR's basic attack is 4 prefabs with 29 layers in total: `skill01_start01` (7 layers), `skill01_start02` (4), `skill01_start_hit` (7) and `skill01_hit` (11) [R1, verified by counting the tables]. They use four shader families: glow (sh41733), UV-move (sh73039), dissolve (sh05329) and distortion (sh64287) [R1, verified]. Most layers have speed 0 and one particle, which makes them animated meshes rather than particle systems [R1, verified].

The plan builds three Godot scenes, grouped by moment rather than by HSR prefab. The layer counts shrink because one Godot node often replaces several HSR layers (guess).

| Step | What | Time (guess) |
|---|---|---|
| 0 | Decode and read the four `skill01_*` summaries; list each layer's delay, lifetime, count and size in a small table | 1 h |
| 1 | Four shaders in `game/vfx/shaders/` (glow, scroll+mask, dissolve over life, screen distortion), each tested on a quad | 3–4 h |
| 2 | Own textures: 2 glows, 2 noises, 1 ring mask, 1 spark (Krita or Blender, or CC0 as a start) in your palette | 3 h |
| 3 | `welt_basic_windup.tscn`: weapon glow + inward sparks + a short lightning flicker (from start01/start02) | 2 h |
| 4 | `welt_basic_contact.tscn`: flash + ripple ring + spark burst + distortion ring (from start_hit) | 2–3 h |
| 5 | `welt_basic_impact.tscn`: dissolving sphere + noise ring + cloud ring + lingering sparks + distortion (from hit) | 3 h |
| 6 | Game hook: a cue that spawns a `PackedScene` at contact (a small change to `cue_player.gd`/`EffectsPlayer`, done in a gameplay session) and three `vfx` cues on frames ~2, 12 and 12–13 of `basic_melee.tres` | 1–2 h |
| 7 | Capture with `tools/screenshot.sh` at frames 10–20, compare with your video contact sheet, tune | 1–2 h |
| | **Total** | **about 16–21 h** (4–5 evenings) |

For route A (HSR textures, private) drop step 2 and most of 7: about 12–16 h.

Done-check: the three scenes play on cue in the rehearsal battle, the whole turn stays inside 1.6–1.8 s [R5], and the `visual-qa` still pass shows nothing broken.

---

## Self-review: gaps and limits

- **The decoder has not seen real HSR bytes.** The round trip proves the method on standard Unity data, not that HSR's layout is standard. The exact-length check will tell you within a minute.
- **The `Shader:None` fix is read from source, not run.** The code path is clear, but the block may also hold something else slow.
- **Shader function per family is inferred from names**, not from the material properties on your PC. The decoded renderers and material JSON will confirm or correct the table in finding 2.
- **Effect timing against the animation** (which prefab starts on which frame) is not known yet. Animation events are a lead, not a confirmed source.
- **Time estimates are guesses** for one person who knows Godot, based on the layer counts.
- **I couldn't read GitHub issue pages** for AnimeStudio (blocked to automated readers), so there may be user reports about this block that I missed.
- **The official fan guide page didn't load**. Its text comes from a mirror.

---

## Appendix A: `decode_particles.py`

Put it anywhere outside the dump folder (for example `tools/hsr/decode_particles.py`, if you decide to add it). Needs `pip install UnityPy==1.25.4` in a venv. Run:

```
python3 -I decode_particles.py "/mnt/c/Users/Mustafa/Downloads/hsr/welt/effects_dump" /tmp/welt_decoded
```

Exit message: `decoded exactly: N, not exact: M`. Any `not exact` object has its reason in `summary.json`.

```python
"""Decode AnimeStudio raw dumps (--export_type Raw) of ParticleSystem and
ParticleSystemRenderer with Unity's own type tree for 2019.4 (from UnityPy's
bundled database), and write one JSON per object plus a short summary.

usage: python -I decode_particles.py <effects_dump_dir> <out_dir> [unity_version]
  expects <effects_dump_dir>/prefabs/<prefab>/raw/{ParticleSystem,ParticleSystemRenderer}/*.dat
The dump files are untrusted data: run with -I, pass paths as arguments."""
import json, sys
from pathlib import Path
from UnityPy.helpers import Tpk, TypeTreeHelper
from UnityPy.helpers.UnityVersion import UnityVersion
from UnityPy.streams import EndianBinaryReader

CLASSES = {"ParticleSystem": 198, "ParticleSystemRenderer": 199}

def clean(v):
    if isinstance(v, dict): return {k: clean(x) for k, x in v.items()}
    if isinstance(v, (list, tuple)): return [clean(x) for x in v]
    if isinstance(v, (bytes, bytearray)): return v.hex()
    return v

def decode(node, data):
    """Returns (dict, status). status is 'exact', or 'N bytes left over' / 'failed at byte N'."""
    r = EndianBinaryReader(data, endian="<")
    try:
        obj = TypeTreeHelper.read_typetree(node, r, as_dict=True, check_read=False)
    except Exception as e:  # ran off the end: the layout does not match
        return None, f"failed at byte {r.Position}: {e}"
    left = len(data) - r.Position
    return clean(obj), "exact" if left == 0 else f"{left} bytes left over"

def curve(c):
    """One line for a MinMaxCurve: constant, random between two, or curve."""
    st = c.get("minMaxState", 0)
    if st == 0: return f"{c['scalar']:g}"
    if st == 3: return f"{c['minScalar']:g}..{c['scalar']:g}"
    keys = c["maxCurve"]["m_Curve"]
    return f"curve x{c['scalar']:g} ({len(keys)} keys)" + (" random" if st == 2 else "")

def summarize(ps):
    em, sh, init = ps["EmissionModule"], ps["ShapeModule"], ps["InitialModule"]
    bursts = [f"t={b['time']:g} n={curve(b['countCurve'])} x{b['cycleCount']}" for b in em["m_Bursts"]]
    on = [m for m in ("SizeModule", "RotationModule", "ColorModule", "UVModule", "VelocityModule",
                      "NoiseModule", "SubModule", "TrailModule", "CustomDataModule", "ForceModule",
                      "ClampVelocityModule", "CollisionModule", "LightsModule") if ps[m].get("enabled")]
    return {
        "duration": ps["lengthInSec"], "loop": bool(ps["looping"]), "delay": curve(ps["startDelay"]),
        "lifetime": curve(init["startLifetime"]), "speed": curve(init["startSpeed"]),
        "size": curve(init["startSize"]), "max_particles": init["maxNumParticles"],
        "rate": curve(em["rateOverTime"]) if em["enabled"] else "off", "bursts": bursts,
        "shape": sh["type"] if sh["enabled"] else "off", "modules_on": on,
        "sub_emitters": len(ps["SubModule"].get("subEmitters", [])) if ps["SubModule"].get("enabled") else 0,
    }

def main():
    src, out = Path(sys.argv[1]), Path(sys.argv[2])
    ver = UnityVersion.from_str(sys.argv[3] if len(sys.argv) > 3 else "2019.4.32f1")
    nodes = {k: Tpk.get_typetree_node(v, ver) for k, v in CLASSES.items()}
    report, counts = {}, {"exact": 0, "other": 0}
    for dat in sorted(src.glob("prefabs/*/raw/*/*.dat")):
        kind = dat.parent.name
        if kind not in nodes: continue
        prefab = dat.parents[2].name
        obj, status = decode(nodes[kind], dat.read_bytes())
        counts["exact" if status == "exact" else "other"] += 1
        dst = out / prefab / kind / (dat.stem + ".json")
        dst.parent.mkdir(parents=True, exist_ok=True)
        if obj is not None:
            dst.write_text(json.dumps(obj, indent=1))
        entry = {"status": status}
        if obj is not None and kind == "ParticleSystem" and status == "exact":
            entry.update(summarize(obj))
        if obj is not None and kind == "ParticleSystemRenderer" and status == "exact":
            entry.update({"render_mode": obj["m_RenderMode"], "custom_streams": obj["m_UseCustomVertexStreams"],
                          "streams": obj["m_VertexStreams"], "materials": len(obj["m_Materials"])})
        report.setdefault(prefab, {})[f"{kind}/{dat.stem}"] = entry
    (out / "summary.json").write_text(json.dumps(report, indent=1))
    print(f"decoded exactly: {counts['exact']}, not exact: {counts['other']} -> {out/'summary.json'}")
    if counts["other"]:
        print("Some objects did not match the 2019.4 layout exactly; see 'status' in summary.json.")

if __name__ == "__main__":
    main()
```

If the raw dump folder layout differs from `prefabs/<prefab>/raw/<Type>/<name>.dat`, change the `glob` line. The ingredients doc describes it as `raw/{ParticleSystem,ParticleSystemRenderer}` [R1].

Shape `type` is a number from Unity's `ParticleSystemShapeType` enum. From memory (guess, not checked against the docs): 0 sphere, 2 hemisphere, 4 cone, 5 box, 6 mesh, 10 circle, 12 single-sided edge. Check the Unity scripting reference before relying on one.

---

## Sources

All read on 2026-12-14 unless another date is given. Code links point at the exact commit I read.

**Tools and engine**

- **S1** AnimeStudio (Escartem), master at `76234e9f6f5a839504f41f9612719529fe2309a5`, 2026-11-14. https://github.com/Escartem/AnimeStudio/tree/76234e9f6f5a839504f41f9612719529fe2309a5. Files: `AnimeStudio.CLI/App.config` L28; `AnimeStudio.CLI/Program.cs` L50, L58–97; `AnimeStudio/TypeFlags.cs` L50–56; `AnimeStudio/AssetsManager.cs` L894; `AnimeStudio/AssetsHelper.cs` L614–623; `AnimeStudio/BundleFile.cs` L208; `AnimeStudio/Classes/AnimationClip.cs` L2031–2040, L2121, L2290; `AnimeStudio.CLI/Exporter.cs` L604–614.
- **S2** AssetRipper, `65a540749f7e6135f5a93189b3e2a362d5591794`, 2026-12-13. https://github.com/AssetRipper/AssetRipper/tree/65a540749f7e6135f5a93189b3e2a362d5591794
- **S3** UnityPy (K0lb3), 1.25.4 from PyPI (https://pypi.org/project/UnityPy/), repo at `4d3022d5a5d338d922e659442858920b9d2a3310`, 2026-12-11. https://github.com/K0lb3/UnityPy. Used: `UnityPy.helpers.Tpk`, `TypeTreeHelper`. Tested locally.
- **S4** Godot 4.8-stable, `6b1d9928daae3867beddb1110a99468b4b09cf34`, 2026-12-10. https://github.com/godotengine/godot/tree/6b1d9928daae3867beddb1110a99468b4b09cf34. Files: `doc/classes/GPUParticles3D.xml` (L22, L29, L82, L118, L140, L159, L163), `ParticleProcessMaterial.xml` (L131, L159, L224, L348, L390, L402), `BaseMaterial3D.xml` (L322, L340), `Trail3D.xml`, `LineBase3D.xml`, `RibbonTrailMesh.xml`, `TubeTrailMesh.xml`, `CPUParticles3D.xml`, `BackBufferCopy.xml` (screen texture hint); `scene/resources/particle_process_material.cpp` (CUSTOM channels, about L936–1263); `scene/resources/material.cpp` L1298–1330.
- **S5** Unity Manual 2019.4, Main module. https://docs.unity3d.com/2019.4/Documentation/Manual/PartSysMainModule.html
- **S6** Unity Manual (6000.4), Custom Data module. https://docs.unity3d.com/Manual/PartSysCustomDataModule.html
- **S7** Unidot importer (V-Sekai), `9719eaa2c5ac10c6444800913a06f28934f4dc34`, 2026-09-15. https://github.com/V-Sekai/unidot_importer. File `object_adapter.gd` L7128–7130.
- **S8** unity_godot_converter (jorgegayoso), `cfad0872b874b51eb6112ee854d37ffd88a25c37`, 2026-10-08. https://github.com/jorgegayoso/unity_godot_converter. `README.md` L3, L9, L119; `ParticleConverter.cs`. No licence file.
- **S9** UnityRift (Diphome), `d7c1992a5438765feb5bcb04766852769109f664`, 2026-12-09, MIT. https://github.com/Diphome/UnityRift. `README.md` L3–23, L58–59; `UnityRiftUtility/GodotParticleExporter.cs` L15, L67.
- **S10** HoyoToon, `d9e5ca2f312bf16fba89dee67d32c08b482dcda4`, 2026-08-10, GPL-3. https://github.com/Hoyotoon/HoyoToon. File `Shaders/Particles/HoyoToonParticlesGenshin.shader`.
- **S11** StarRailNPRShader (stalomeow), `bf44567f389834b8be5e3095e5ff507caa8764fb`, 2025-02-12, GPL-3. https://github.com/stalomeow/StarRailNPRShader

**Terms and assets**

- **S12** HoYoPlay Terms of Service, last updated 23 June 2025, Section 3. https://fastcdn.hoyoverse.com/static-resource-v2/2025/08/22/2f9bf59de8378a2c58833b4b21c799ed_699432398795830104.pdf (stored copy fetched 2026-12-05, read 2026-12-14). HSR's own terms page: https://hsr.hoyoverse.com/en-us/company/terms (did not load for an automated reader).
- **S13** Honkai: Star Rail Fan Creations Guide v2.0, effective 2024-08-23, read from a mirror: https://www.animonlifeofficial.com/honkai-star-rail-info/qp6rp4exa49k68wsosabdzld872j89. Official page: https://hsr.hoyoverse.com/en-us/news/125457 (did not load).
- **S14** Kenney, Particle Pack, "Creative Commons CC0", 80 files. https://kenney.nl/assets/particle-pack

**This repo (main at `1f3f14e`)**

- **R1** `docs/art/welt-effects-ingredients.md`: dump recipe, tool commit, layer tables for every Welt effect.
- **R2** `tools/hsr/README.md` L10: the unreadable block and what it holds.
- **R3** `tools/hsr/welt_effects_manifest.tsv`: which block each texture and mesh is in.
- **R4** `tools/hsr/export_welt_effects.py` L29–36: the AnimeStudio command.
- **R5** `docs/art/target.md` L8, L15, L42, L51: palette, basic-attack effect level, basic-attack length.
- **R6** `assets/effects/welt/`: 97 PNG, 28 FBX (listed 2026-12-14).
- **R7** `CLAUDE.md`: `tools/screenshot.sh`, asset licence log rule.
- **R8** `content/presentation/timelines/basic_melee.tres`, `game/content_types/timeline_cue.gd` L15: beats and cue kinds.
- **R9** `game/battle/effects_player.gd` L539–543: `play_named_effect`.

**Local tests (scratch, not committed):** round-trip encode and decode of a synthetic 2019.4.32f1 ParticleSystem; type-tree comparison across 2019.3.0f1, 2019.4.0f1, 2019.4.32f1, 2019.4.40f1, 2020.1, 2020.3, 2021.3; decoder bad-input checks; ffmpeg 6.1.1 frame and contact-sheet commands. All 2026-12-14.

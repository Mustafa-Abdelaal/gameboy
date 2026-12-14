# 09 · Render settings, post-processing and lighting for the obsidian arena

> **Read this first**
> **Answer:** switch the battle from the default Linear tonemap to AgX, turn on 4× MSAA, keep glow but raise its threshold to 1.0, and build the ultimate dim as a blend between two `LightingPreset` resources (darker world, gold spotlight, fake beam mesh) under the existing 2D vignette. Keep screen-space reflections (SSR) as a "High" setting only, skip SSIL, SDFGI and VoxelGI, and do impact frames, chromatic aberration and radial blur in the existing `vfx_overlay` canvas shader, not as compositor effects.
> **Confidence:** high on what each setting does and what it costs relative to the others (engine source, official 4.8 docs, official benchmark results, and 24 setups measured in a scratch Godot 4.8 arena). Low on real frame times on the owner's PC, because the target hardware is unknown and my tests ran on a software renderer.
> **Next step (about 1 h):** apply stage 1 of section 8 (AgX, MSAA 4×, glow threshold 1.0, rim light without specular) and read the frame time on the owner's PC with the built-in monitor; that number decides whether SSR can be on by default.

Research for brief [`09-render-post-processing-and-lighting.md`](../09-render-post-processing-and-lighting.md). Written 2026-12-14 against repo `main` at `b11a3e6`. Engine: Godot **4.8-stable** (`6b1d9928d`, released 2026-12-10).

Nothing in the game, its tools or its content was changed. All tests ran in a scratch Godot 4.8 project outside the repo (`/root/scratch09/proj` on a cloud Linux machine, software Vulkan renderer "llvmpipe"), with made-up meshes and shaders only: capsule "characters" with thin hair strands and an outline pass, a glossy floor with a glowing hex grid, pillars with glowing caps, an additive ring. No game files, extracted assets or test images were added to the repo.

Everything named here is free: Godot, its demos and benchmarks, and every addon listed (all MIT). No paid tool is needed.

Marks used on every claim, with a source number [S#] from the list at the end. Every source was read on 2026-12-14.

- **verified**: I read it in a primary source (engine source at the `4.8-stable` tag, the 4.8 engine docs, official benchmark data, our repo) or ran it myself on 2026-12-14.
- **reported**: a secondary source says so (an addon page, a release note I could not test), or a primary source says it but I could not check it in our game.
- **guess**: my own judgement, with the reason.

## Words used here

- **Environment:** the Godot resource on `WorldEnvironment` that holds background, ambient light, fog and all built-in post-processing.
- **Post-processing:** effects applied to the finished image, after the 3D scene is drawn (bloom, colour grading, blur).
- **HDR (high dynamic range):** the 3D image is drawn with brightness values above 1.0 (a glowing cap can be 4.0). The screen can only show 0 to 1.
- **Tonemap (tonemapper):** the curve that squeezes HDR values into the 0 to 1 the screen shows. **Linear** just cuts everything above 1 off (clipping). **Filmic, ACES, AgX** roll bright values off smoothly. AgX keeps colours' hue best as they get brighter.
- **Glow / bloom:** bright parts of the image bleed a soft halo. The **HDR threshold** is the brightness above which a pixel glows.
- **Colour grading / LUT:** a colour lookup table, a small texture that remaps every colour to another, to give the image a consistent tint.
- **SSAO / SSIL:** screen-space ambient occlusion (darkening in creases) and screen-space indirect light (light bouncing off nearby surfaces), both worked out from the depth image.
- **SSR:** screen-space reflections, mirror-like reflections of what is already on screen.
- **SDFGI / VoxelGI / LightmapGI:** three ways Godot fakes light bouncing around a whole level ("global illumination", GI).
- **Volumetric fog:** fog held in a 3D grid of small cells ("froxels") so lights can make visible beams ("light shafts", "god rays") in it.
- **AA (anti-aliasing):** removing the jagged "staircase" on edges. **MSAA** takes several samples per pixel on geometry edges only. **FXAA / SMAA** blur detected edges in the finished image. **TAA** blends each frame with the previous ones (smooth, but can leave "ghost" trails behind moving things). **SSAA** draws at a higher resolution and scales down.
- **Rim light:** a thin bright edge on the side of a character facing away from the camera, separating it from a dark background. **Fresnel** is the shader trick that finds those edges from the angle between surface and view.
- **CompositorEffect:** Godot's (4.3+) hook to run your own GPU code at fixed points inside the 3D render.
- **Canvas shader:** a 2D shader on a full-screen rectangle in a `CanvasLayer`, drawn on top of the finished 3D image. The game's `vfx_overlay.gdshader` is one.
- **Draw call:** one "draw this mesh" command to the GPU. **ms (milliseconds):** frame time; 16.7 ms per frame is 60 frames per second (fps).

## 1. What the brief gets wrong or already has

**Already solved in the repo** (all **verified** in the code at `b11a3e6` [S1]):

| Brief asks for | What the repo already has | Where |
|---|---|---|
| Glow with HDR threshold | Glow is on in every battle: intensity 0.6, strength 0.9, bloom 0.06, threshold 0.9. It **overrides** whatever the stage `.tres` sets, because `battle.gd` calls `fx.apply_glow(env)` after the stage is built | `content/presentation/vfx.tres` lines 186 to 190, `effects_player.gd` `apply_glow`, `battle.gd` `_apply_stage` |
| Lighting as data per stage | `StageData` already holds sky, ambient, sun, rim light, glow, fog and floor values; `stage_builder.gd` builds the Environment and a `RimLight` from them | `game/content_types/stage_data.gd`, `game/battle/stage_builder.gd`, `content/stages/*.tres` |
| Ultimate dimming, spotlight | A 2D overlay dims the screen outside a circle around the hero, with flickering speed lines and a tint, tweened with an exponential curve, plus a white freeze flash, FOV zoom and a banner | `effects_player.gd` `ultimate_cinematic`, `vfx_overlay.gdshader` |
| Vignette, speed lines | The same `vfx_overlay` shader is a vignette with a hole; speed lines also pulse on heavy hits (`_lines_pulse`) | `vfx_overlay.gdshader`, `effects_player.gd` |
| Rim light: directional per character vs fresnel | Already decided by brief 06: the toon shader draws the rim with fresnel from stage values passed as global uniforms (`toon_rim_dir`, `toon_rim_color`, `toon_ambient`), and the `RimLight` is kept off characters with `light_cull_mask` | [`results/06`](06-toon-shader-and-hsr-look.md) section 2.4, point 4 [S2] |

**Gaps the brief does not mention** (all **verified** [S1]):

1. **The battle has no anti-aliasing at all.** `project.godot` sets no AA, and only the hub board's SubViewport turns MSAA 4× on (`hub_board_view.gd`). Thin hair, weapons and outlines will stair-step and shimmer.
2. **The tonemap is the default, Linear.** `stage_builder.gd` never sets `tonemap_mode`, and the default is 0 = Linear [S3]. The 4.8 docs say Linear "unnaturally clips bright values, causing bright lighting to look blown out" [S4]. In my scratch arena the glossy floor under a light became a flat white blob with Linear and a soft hotspot with AgX (section 2.1). So every glowing cap and emissive VFX in the game currently clips.
3. **The ultimate dim is only 2D.** The overlay darkens the bloom and the VFX together with the world, because it is drawn after them. Lighting-based dimming (section 4) keeps the hero's effects bright while the world goes dark.
4. **Who owns glow is split** between the stage `.tres` (ignored in practice) and `vfx.tres` (wins). A lighting preset system needs one owner.

**Where the brief is out of date:**

- "Compositor effects (4.3+): vignette, chromatic aberration, radial blur, speed-line overlay, impact-frame inversion" assumes the compositor is the right place. It is not for these. The last hook, `POST_TRANSPARENT`, runs "before any built-in post-processing effects" [S5], so a compositor effect sees the HDR image before glow and tonemap. My test of a compositor inversion turned the dark background light grey and every value above 1.0 into a black hole with red fringes (section 6). These effects belong in a canvas shader after tonemap, which is what the game already does.
- "Rim light per character vs fresnel": answered by brief 06; I only add one finding that affects it (the RimLight makes a big specular streak on a glossy floor, section 3).
- The brief names "AgX/Filmic/ACES" as if they cost the same. The docs say AgX is "the slowest tonemapping option" [S4], but in the Forward+ renderer the tonemapper is chosen by a flag in one pass, not a different shader (section 2.1), and I measured no clear difference.
- **No performance budget** (the brief says so itself). The repo has no note of the owner's GPU (I searched `docs/` for GPU, RTX, fps). Section 7 gives a budget anchored on official benchmark GPUs and says what to measure on the owner's PC.

## 2. Recipe list for the dark stylised arena

### 2.1 How I measured

Two sources of cost, because neither alone is enough:

- **Official Godot benchmarks** [S6][S7]: the engine team's `godot-benchmarks` project renders the Sponza scene at 1920×1080 on fixed GPUs and records GPU time per frame. I used the four runs from 2026-10-22 to 2026-11-10 (engine `4.8.beta` builds, last one `e6e2a8742`) and took the median; the four runs differ by under 0.1 ms on the AMD card. The low-end cards there are an **AMD RX 550** (old entry-level desktop card) and an **Intel UHD 730** (integrated graphics in a 12th-gen Core i5). Effects tests add one effect to a scene lit by a directional light; AA tests add the AA to an ambient-only scene (`benchmarks/rendering/sponza.gd` [S8]). The NVIDIA GT 1030 column in the same files shows 56 to 180 ms for simple tests, which looks like a driver problem, so I left it out. **verified** (numbers parsed from the result files).
- **My scratch arena** (section intro): Godot 4.8-stable, 1920×1080, Forward+, 81 draw calls, 178k triangles, two-split sun shadows at 20 m (as brief 04 recommends). It ran on llvmpipe, a CPU software renderer, so absolute times (90 to 400 ms) mean nothing and full-screen passes look much more expensive than on a GPU. I only use **relative** cost and visual results from it. Also: llvmpipe supports only 1 and 4 samples per pixel (`vulkaninfo`: `SAMPLE_COUNT_1_BIT`, `SAMPLE_COUNT_4_BIT`), so its "MSAA 2×" and "8×" rows are not real. **verified**.

Sponza is a heavy, detailed scene; our arena is much lighter, so expect our costs to be lower than the Sponza ones but in the same order. **guess**, reason: screen-size effects (glow, SSR, SSAO, AA resolve) cost per pixel, not per mesh, so they shrink less than lighting does.

### 2.2 The recipes

Cost columns: Sponza GPU ms added on RX 550 / UHD 730 [S6]; scratch = added time relative to the AgX baseline on llvmpipe (only for comparing rows).

| Setting | What it gives the obsidian look | Cost (Sponza RX 550 / UHD 730) | Scratch relative | Risk / limits | Verdict |
|---|---|---|---|---|---|
| **Tonemap AgX** (`tonemap_mode = 4`, `tonemap_agx_contrast` 1.25 default) | Bright caps, VFX and floor hotspots roll off instead of clipping; gold and cyan keep their hue when bright | No Sponza test. Same pass as Linear: the Forward+ tonemap shader takes the tonemapper as a push-constant flag, not a new shader variant (`tone_mapper.cpp` lines 39 to 145) [S9] | Linear 86.2, Filmic 88.7, ACES 86.5, AgX 89.9 ms (within run noise) | Colours look a little less saturated than Linear; emissive energies tuned for Linear will need a retune. `tonemap_agx_contrast` is documented as giving "a higher quality result than adjustment_contrast without any additional performance cost" [S3] | **Use** |
| Filmic / ACES | Similar roll-off; ACES adds strong contrast and desaturates highlights | Same pass [S9] | as above | ACES shifts bright saturated colours towards white faster; Filmic multiplies exposure by 2.0 and ACES by 1.8 internally [S3] | Second choice |
| **Glow**, Screen blend, threshold 1.0 | Crisp bloom on caps, hex lines and VFX only | **+3.4 / +6.7 ms** with bloom 1.0 and all 7 levels at 1.0 (a worst case) [S6][S8] | +69% | Threshold 0.9 (today) lets a lit white face or floor hotspot bloom too; 1.0 keeps glow to emissive things. Since 4.6, glow is blended **before** tonemapping and Screen is the default blend mode (PR #110671) [S10] | **Use** (already on) |
| Colour grading: `adjustment_*` + 3D LUT | One shared grade (cool shadows, warm gold) per stage | No Sponza test | +2% | It is applied inside the same tonemap pass: a 3D LUT uses the normal variant, and a 1D gradient LUT uses a variant (`TONEMAP_MODE_1D_LUT`) that is compiled with the others when the renderer starts [S9], so switching it on did not stall (section 2.3). A LUT texture cannot be faded into another LUT; fade with the float `adjustment_*` values instead **guess** | Later, for stage identity |
| SSAO | Dark contact creases on floor and props | **+2.4 / +8.2 ms** [S6] | +64% | SSAO darkens ambient light; the toon shader from brief 06 disables engine ambient on characters (`ambient_light_disabled`) [S2], so it would mostly darken the floor and props, not characters **guess** from how SSAO is applied | **Skip** (blob shadows already exist; see contact shadows below) |
| SSIL | Coloured bounce light | **+7.2 / +12.4 ms** [S6] | +111% | Little to bounce in a dark arena | **Skip** |
| SDFGI | Whole-level bounce light | **+7.7 / +21.5 ms** [S6] | +280%, +458 MB video memory | Far too heavy for a small arena | **Skip** |
| VoxelGI | Baked-volume bounce light | **+13.1 / +37.2 ms** [S6] | not run | Heaviest option | **Skip** |
| LightmapGI | Baked bounce light, cheap at runtime | **+0.5 / +1.9 ms** [S6] | not run | Needs bake per stage; static only; procedural stages built in code cannot easily bake **guess** | Not now |
| **SSR** (half size by default) | The art target's "subtle floor reflections": characters and pillars mirrored in the obsidian floor | **+4.5 / +10.4 ms** [S6] | +134% | Forward+ only. Only opaque geometry is reflected: "Transparent materials won't be reflected" [S4], so additive rings, glow cards and particles do not reflect (confirmed in the scratch screenshot: the additive ring had no reflection, the characters did). Reworked and made faster in 4.6 (PR #111210) [S10]. Half size is the project default (`rendering/environment/screen_space_reflection/half_size = true`) [S3] | **"High" setting only**, off on integrated GPUs |
| ReflectionProbe | Static reflection of the room in the floor | **+1.2 / +5.8 ms** [S6] | not run | Shows no characters or moving VFX | Not worth it for a dark room |
| **Volumetric fog** + light shafts | Visible beam of the ultimate spotlight | **+0.5 / +2.0 ms** [S6] | +32% | By default **every** light scatters in the fog (`light_volumetric_fog_energy` = 1.0) [S3][S11], so the sun and rim fill the room with haze (scratch: the "dimmed" ultimate turned the whole arena orange). Works only with the directional lights' fog energy at 0 and density near 0.08 (section 4) | Optional; **fake cone mesh first** |
| Fake beam: additive cone mesh | Same beam look, art-directable | One transparent draw call | –5% vs fog on | No real occlusion; the docs list quads/meshes as "generally" cheaper than volumetric fog [S11] | **Use** for ultimates |
| Contact shadows (directional lights, new in 4.8, PR #118045) [S12] | Small dark contact under feet | Not measured | not run | New feature; per-light `shadow_contact_shadows_allow` and a project setting [S3] | Try later instead of SSAO **reported** |

**Bottom line for "crisp":** tonemap + glow + AA give most of the look for little cost. SSR is the only pricey effect worth having, and only as an option. **guess**, reason: the reference stills (Master Duel hologram field, HSR ultimate cut-in [S1] `docs/art/target.md`) are defined by bloom on emissive lines, a near-black surround and clean edges, not by bounce light or occlusion.

### 2.3 Can settings be switched on mid-battle without a hitch?

Turning a feature on during the fight is how an ultimate would add fog or extra glow. I measured the wall time of the six frames after switching each one on, on top of the full preset, with the shader cache disabled (worst case) [scratch run 1]:

| Switched on | Steady frame | Six frames after |
|---|---|---|
| Glow | 285 ms | 345, 367, 350, 357, 351, 351 (new steady level, no spike) |
| SSR | 217 ms | 349, 342, 350, 352, 349, 348 (new steady level, no spike) |
| Volumetric fog | 361 ms | 372, **463**, 380, 382, 380, 394 (one frame +28%) |
| MSAA 4× → 8× | 356 ms | 343 to 352 (no change: llvmpipe has no 8×) |
| 3D LUT | 362 ms | 340 to 362 (no change) |
| Canvas post layer | 342 ms | 365 to 383 |

No feature caused a long stall here. Volumetric fog caused one slower frame (it allocates its 3D buffers). **verified** on llvmpipe. On a real GPU driver, the first use of a new pipeline can still compile shaders; Godot 4.4+ hides most of this with "ubershaders" and background compilation **reported** (not testable here). Safe rule: **switch features on at battle start, and only blend numbers during the fight** (for fog: enable it with density 0, raise density in the ultimate). That rule is what the preset system in section 4 follows. **guess**, reason: costs nothing and removes the one risk seen.

## 3. Rim and key lighting

Brief 06 already chose fresnel rim in the toon shader, fed from the stage's rim values via global uniforms, with the `RimLight` kept off the characters [S2]. That is the right call for anime shading. **verified** reasons from the code and tests:

- A `DirectionalLight3D` lights a character through the shader's `light()` function, which in a toon shader becomes a hard band; a rim from a light behind the character only shows where normals face that light, so its width changes with pose and camera. Fresnel depends only on view angle, so the line stays a constant crisp width, which is the HSR look [S2].
- The toon shader disables engine ambient (`ambient_light_disabled`) [S2], so the world's ambient and rim levels **must** reach the characters through the global uniforms. Anything that dims the world (section 4) has to update `toon_ambient` and `toon_rim_color` too, or the characters stay lit while the room goes dark. I did this in the scratch preset and it worked. **verified**.

New finding from the scratch arena: a back-facing `RimLight` with default settings makes a **large white specular streak on a glossy floor** (visible in both the Linear and AgX screenshots, centred under the light direction). Setting the rim light's `light_specular = 0.0` (default 1.0 [S3]) removed it while keeping its diffuse edge light on pillars. **verified**. So: if the stage keeps a `RimLight` for props, give it `light_specular = 0`.

Key light: one shadowed `DirectionalLight3D` (two splits, 20 m, per brief 04) is enough. Its specular on the glossy floor is what makes the obsidian sheen; keep it. The art target's "dark charcoal/slate ambient; ice-white/steel-blue rim" maps to: ambient colour around `(0.10, 0.11, 0.14)`, key light cool white `(0.85, 0.88, 1.0)` at energy about 1.2, rim `(0.65, 0.85, 1.0)` [S1 `docs/art/target.md`]. Those values are what I used in the scratch preset; they are a start, not tuned on real characters. **guess**.

## 4. Lighting presets as data, and blending them for the ultimate

**Design** (tested in scratch, code in Appendix A): a `LightingPreset` resource (`.tres`) holds only numbers and colours: background, ambient colour and energy, key and rim colour and energy, spotlight energy, exposure, glow intensity and threshold, saturation, fog density, floor emission scale. A static `blend(a, b, t)` returns a new preset with every field lerped, and `apply()` writes it to the Environment, the lights, the floor material and the toon global uniforms. **verified** working in Godot 4.8.

- A stage `.tres` references its preset (or `StageData` grows these fields); an ultimate references a second one (for example `ult_gold.tres`, `ult_crimson.tres` for the art target's gold and crimson highlights).
- The ultimate tweens `t` from 0 to 1 with the same `TRANS_EXPO` curve the cinematic already uses, then back.
- **Non-actors dim** through a per-instance shader value (`instance uniform float actor_dim`) so the hero keeps full light while others go dark. Brief 06 already plans instance uniforms for per-character values (max 16 per material, no textures) [S2]. **verified** in scratch.
- **The spotlight** is a `SpotLight3D` above the hero, energy 0 normally, raised in the ultimate preset. With the toon shader it gives a hard light band on the hero (brief 06 notes extra lights only give a soft band, so tune its energy on the real shader) [S2].
- **The beam**: an additive, unshaded, double-sided cone mesh under the spotlight is the default; it looked right at once and is one draw call. Volumetric fog works too, but only with: `volumetric_fog_ambient_inject = 0`, sun and rim `light_volumetric_fog_energy = 0`, spotlight fog energy about 64, density about 0.08 (at 0.03 the beam was hard to see). A `FogVolume` cone with its own `FogMaterial` gives a strong local shaft without fogging the room. **verified** in scratch screenshots (runs 2 and 3).
- Keep the existing 2D vignette and speed lines as the top layer, lighter than today, because the lighting now does most of the dimming. **guess**, reason: the 2D layer also darkens the hero's VFX; the lighting dim does not.

**Cost of blending:** the 21 frames of the stage-to-ultimate blend ran at 367 to 420 ms against a 370 ms steady frame, one frame +13%, which is within this machine's noise. Changing light energies, environment numbers, global uniforms and instance uniforms does not rebuild anything. **verified** on llvmpipe.

**What not to put in a blend:** on/off switches (`ssr_enabled`, `volumetric_fog_enabled`, `glow_enabled`, MSAA level) and textures (LUTs). Set those once at battle start (section 2.3).

**Who owns glow:** move glow from `vfx.tres` into the lighting preset (keeping `vfx.tres` values as the default preset's values), so stage, ultimate and battle code stop overwriting each other (section 1, gap 4). **guess**.

## 5. Anti-aliasing and thin-line quality

From the 4.8 docs table [S13]: MSAA = edges only, no blur, no ghosting, medium cost; TAA = edges and specular, some blur, ghosting; FXAA = very low cost, some blur; SMAA 1× = low cost, low blur; SSAA = very high cost. The docs: "For projects with a low amount of reflective surfaces (such as a cartoon artstyle), MSAA can work well. MSAA is also a good option if avoiding blurriness and temporal artifacts is important". **verified**.

| Option | Gain for hair and outlines | Cost Sponza (RX 550 / UHD 730) [S6] | Scratch relative | Risk | Verdict |
|---|---|---|---|---|---|
| None (today) | Jagged strands and outline steps | 0 | 0 | Shimmer in motion | Fix |
| **MSAA 4×** | Clean outline and strand edges, no blur. Inverted-hull outlines are real geometry, so MSAA smooths them | +1.2 / +5.9 ms | +59%, +124 MB video memory | Does **not** smooth aliasing made inside a shader (my procedural hex-grid lines and the toon band inside strands kept their stair-steps) | **Use** |
| MSAA 2× | Half the smoothing | +0.8 / +2.8 ms | not valid on llvmpipe | | Low setting |
| SMAA 1× | Smooths shader-made lines too, little blur | not in benchmark | +43% | Slight softening of thin strands | Add on top of MSAA on "High" |
| FXAA | Cheap | +2.1 / +3.1 ms | +18% | Visibly blurred the hex lines and strands | Lowest setting only |
| TAA | Smoothest still image (strands were cleanest in the scratch crop) | +3.3 / +8.3 ms | +84% | Docs: ghosting behind moving objects [S13]; skinned characters, fast VFX and camera punches are exactly what this game moves | **Avoid** |
| FSR2 native | Better TAA | +11.6 / +25.1 ms | not run | High cost, ghosting | Avoid |
| SSAA 1.5× (`scaling_3d_scale`) | Smooths everything | not in benchmark | +68% | Very high cost at 1080p | Screenshots/trailers only |

Comparison crops (head and hair strands of one proxy character: none, MSAA 4×, FXAA, SMAA, TAA, MSAA 4× + SMAA) were checked by eye; they are not committed. **verified**.

Also: fix shader-made line aliasing in the shader itself (use `fwidth()` to soften the edge of a procedural line by one pixel), because no edge AA reaches it except the blurring ones. **reported** (standard shader practice, not tested here). The screen-space roughness limiter is on by default and helps specular shimmer [S3]. **verified** as default.

Set it in `project.godot` (`rendering/anti_aliasing/quality/msaa_3d = 2` for 4×, `screen_space_aa = 2` for SMAA) [S3] so the battle viewport gets it; the hub board already uses MSAA 4× in its own SubViewport. **verified**.

## 6. Screen effects: vignette, chromatic aberration, radial blur, speed lines, impact frames

**Compositor is the wrong layer for these.** `CompositorEffect` is still marked experimental in 4.8 ("The implementation may change...") [S14], and its last hook runs before glow and tonemap [S5]. I ran the official compute post-process demo script [S15] as a compositor effect that inverts colour: the result was a near-white screen with a black, red-fringed hole where HDR values above 1.0 went negative (Appendix B). An inverted or black-and-white impact frame must work on the tonemapped 0 to 1 image. **verified**.

**The canvas overlay works.** I extended a copy of the idea of `vfx_overlay.gdshader` (a full-screen `ColorRect` on a `CanvasLayer` reading `hint_screen_texture`) with inversion, black-and-white threshold, chromatic aberration (red and blue sampled offset along the direction from the hero) and radial blur (8 samples towards the hero) (Appendix A). All worked in one pass. **verified**.

| Effect | Already in game? | Where to build it | Scratch relative cost | Notes |
|---|---|---|---|---|
| Vignette | **Yes** (ultimate dim) | keep `vfx_overlay` | 0 | |
| Speed lines | **Yes** | keep `vfx_overlay` | 0 | |
| Impact frame (invert / black and white) | No | add `invert`, `mono` uniforms to `vfx_overlay` | +31% for the screen read | Threshold 0.25 made pale characters white; use a per-character mask (stencil, or draw actors black on the frame) for clean silhouettes. **guess** |
| Chromatic aberration | No | add `ca` uniform | (with radial blur) +102% for 3 × 8 samples | Use 0.002 to 0.004 for 2 to 4 frames on hits; more reads as a glitch |
| Radial blur | No | add `radial`, `samples` | as above | 6 to 8 samples is enough for a 2 to 4 frame burst |

On a real GPU a full-screen pass with 8 to 24 texture reads at 1080p is a fraction of a millisecond **guess**, reason: Sponza's FXAA, also one full-screen pass, costs 2.1 ms on an RX 550 and 3.1 ms on a UHD 730 [S6], and these effects run only for a few frames.

**Ready-made addons** (all MIT; none needed, the existing overlay covers it):

| Addon | What it has | Godot | Kind | Mark |
|---|---|---|---|---|
| ItsKorin **Godot Post Process Plugin** (`6c42c8d`, 2025-06-05; author says development halted) [S16] | chromatic aberration, vignette, speed lines, blur, bloom, screen shake, glitch, lens flares, colour correction | 4.x | canvas shaders | **verified** (cloned) |
| ItsKorin **PostFX** (`7c28a27`, 2025-05-12) [S17] | chromatic aberration, colour correction, vignette, CRT, dither, Kuwahara, lens flare and more | 4.3+ | canvas shaders | **verified** (cloned) |
| **Full Screen Effects** (asset 3534, ioannis) [S18] | radial blur, screen blur, FOV shake/fade, screen shake, fade, motion blur | 4.3 | | **reported** (store page) |
| **Juicee** (asset 5218, kelpekk, updated 2026-06-27) [S19] | game-feel kit: shake, hit-stop, damage numbers, springs, screen shaders | 4.2 | | **reported** |
| **Compositor Lens Effects** (asset 5292, ARez) [S20] | lens flares and god rays as a CompositorEffect | 4.4+ | compositor | **reported** |
| Official **compute/post_shader demo** [S15] | template for any compositor effect | 4.3+ | compositor | **verified** (ran it) |

Worth borrowing: only the shader maths from PostFX's chromatic aberration if ours looks wrong. Lens Effects' god rays could replace the cone mesh if the beam needs real occlusion; untested. **guess**.

## 7. Budget table

Target: 60 fps = 16.7 ms per frame. The owner's GPU is unknown, so I give two anchors from the official benchmark GPUs [S6]. Our arena's base cost is unknown; I assume the 3D scene itself takes about half the frame. **guess**.

| Effect | RX 550 ms | UHD 730 ms | Gain | In first preset? |
|---|---|---|---|---|
| AgX tonemap | ~0 (same pass) [S9] | ~0 | No clipping, keeps hue | Yes |
| Glow (worst-case settings) | 3.4 | 6.7 | The bloom look | Yes (already on) |
| MSAA 4× | 1.2 | 5.9 | Clean outlines and hair | Yes (2× or SMAA on integrated) |
| SMAA 1× | not measured (docs: low) | | Shader-line smoothing | High only |
| SSR half size | 4.5 | 10.4 | Floor reflections | High only |
| Volumetric fog | 0.5 | 2.0 | Real light shafts | No (cone mesh) |
| SSAO | 2.4 | 8.2 | Contact darkening | No |
| SSIL / SDFGI / VoxelGI | 7.2 / 7.7 / 13.1 | 12.4 / 21.5 / 37.2 | Bounce light | No |
| Canvas post (impact, CA, blur) | under 1 (guess) | under 2 (guess) | Hit punch | Yes, a few frames only |
| 3D LUT | not measured (scratch +2%) | | Stage grade | Later |

Adding the "first preset" rows on Sponza: RX 550 about 4.6 ms on top of the scene without SSR, 9.1 ms with SSR; UHD 730 about 12.6 ms without SSR, 23.0 ms with. So **SSR on an integrated GPU like the UHD 730 alone would use more than a 60 fps frame**; on an RX 550-class card the full preset fits if our scene is light. **verified** arithmetic on [S6]; how it maps to our scene is a **guess**.

How to get real numbers on the owner's PC (no install needed): add `Performance.get_monitor(Performance.TIME_PROCESS)` and `RenderingServer.viewport_get_measured_render_time_gpu()` (after `viewport_set_measure_render_time(..., true)`) to a debug label, or open the editor's Debugger > Monitors while the battle runs [S3]. **verified** API exists (I used it in the scratch run).

## 8. Recommendation

**Use AgX + glow (threshold 1.0) + MSAA 4× as the always-on base, add a `LightingPreset` resource with a blendable ultimate preset (darker world, gold spotlight, cone-mesh beam, dimmed non-actors), extend `vfx_overlay` with impact inversion, chromatic aberration and radial blur, and offer SSR + SMAA as a "High" setting.** Reason: these give the crisp dark look, clean thin lines and a lighting-based ultimate for the smallest measured cost, use only stock Godot 4.8 features that work the same on Windows `Godot.exe`, and fit the toon shader plan from brief 06 (global uniforms, instance uniforms).

### First preset to try: "Obsidian Duel Stage"

Values from the scratch arena; tune on real characters. **guess** as starting values.

| Group | Setting | Value |
|---|---|---|
| Environment | background | colour `(0.012, 0.014, 0.02)` |
| | ambient | colour `(0.10, 0.11, 0.14)`, energy 1.0, also written to `toon_ambient` |
| | tonemap | AgX, exposure 1.0, `tonemap_agx_contrast` 1.35 |
| | glow | on, blend Screen, threshold 1.0, intensity 0.8, strength 1.0, bloom 0, levels default |
| | adjustment | saturation 0.95 (LUT later) |
| | SSR (High only) | on, `ssr_max_steps` 32, fade in 0.15, fade out 2.0, depth tolerance 0.5 |
| | SSAO, SSIL, SDFGI | off |
| | volumetric fog | off (cone-mesh beam instead) |
| Key light | `DirectionalLight3D` | colour `(0.85, 0.88, 1.0)`, energy 1.2, shadows 2 splits, 20 m |
| Rim light | `DirectionalLight3D` (props only) | colour `(0.65, 0.85, 1.0)`, energy 2.0, `light_specular` 0, cull mask excludes the character layer; same values to `toon_rim_color` / `toon_rim_dir` |
| Floor | material | albedo `(0.02, 0.022, 0.03)`, roughness 0.18 to 0.25, metallic 0, emissive grid lines cyan `(0.2, 0.7, 1.0)` × 2.5 fading with distance |
| Props | caps | gold emission `(1.0, 0.75, 0.35)` × 4 |
| Viewport | AA | MSAA 4× (SMAA on High) |
| **Ultimate preset** | changes | ambient energy 0.25, background `(0, 0, 0.005)`, key 0.15, rim gold `(1.0, 0.8, 0.45)` × 2.5, spotlight gold 14° energy 18 on the hero, glow intensity 1.2 and threshold 0.8, saturation 0.85, floor emission × 0.25, non-actors `actor_dim` 0.7, cone beam on; blend in over about 0.3 s with `TRANS_EXPO`, out the same |

### Staged plan

| Stage | Work | Time | Gain |
|---|---|---|---|
| 1 | In `project.godot`: MSAA 4×. In `stage_builder.gd`: AgX tonemap, rim `light_specular = 0`. In `vfx.tres`: glow threshold 1.0. Retune emissive energies by eye | about 1 h | Biggest visible jump: no clipping, clean edges |
| 2 | Measure on the owner's PC with the GPU monitor (section 7), in a full battle and during an ultimate | 30 min | Sets the real budget; decides SSR default |
| 3 | `LightingPreset` resource + `blend` + `apply`; move glow ownership into it; stage presets for existing stages | half a day | Data-driven lighting |
| 4 | Ultimate preset: spotlight, cone beam, `actor_dim` instance uniform (with brief 06's shader), lighter 2D vignette | half a day | The "theatrical dimming" |
| 5 | `vfx_overlay`: `invert`, `mono`, `ca`, `radial` uniforms + calls on crits and ultimate impact | 2 to 3 h | Impact frames |
| 6 | Graphics setting Low / High: Low = MSAA 2× or SMAA, no SSR; High = MSAA 4× + SMAA + SSR | 2 h | Runs on weak PCs |
| Later | 3D LUT per stage; try 4.8 contact shadows; try volumetric fog or the Lens Effects addon for the beam if the cone looks flat | | |

Overlaps: brief 04 (shadow splits, kept), 05 (VFX glow layers rely on threshold; additive VFX will not reflect in SSR), 06 (rim, globals, instance uniforms; the "warm or cool ramp switch for ultimates" fits into the ultimate preset), and later briefs on the camera and hit feel.

## 9. What I could not verify or test

- **Real GPU frame times.** All my timings are on a CPU software renderer; the only GPU numbers are the official Sponza benchmarks on three fixed GPUs, not our scene and not the owner's PC.
- **MSAA 2× and 8×**: llvmpipe has only 1× and 4×, so those rows are not measured.
- **Shader compile stalls on real drivers** when a feature is first switched on (Windows Vulkan and D3D12; 4.6 made D3D12 the default for new Windows projects, PR #113213 [S10]). Not testable here; the "enable at battle start" rule avoids the question.
- **The real toon shader from brief 06**: I used a simple two-band stand-in with fresnel rim. How the spotlight band and `actor_dim` look on real HSR materials is untested.
- **`light_cull_mask` keeping the RimLight off characters**: not tested (brief 06 also did not).
- **SMAA, glow, LUT and contact shadows on a real GPU**: not in the benchmark set or not measured.
- **Addons** marked reported were read on their store pages only, not run.
- **HDR output (4.7)** and **AreaLight3D (4.7)** exist [S10] but I did not evaluate them; HDR output needs an HDR monitor.

## Appendix A: scratch code (not in the repo)

`LightingPreset` (trimmed):

```gdscript
class_name LightingPreset
extends Resource

@export var ambient_color := Color(0.10, 0.11, 0.14)
@export var ambient_energy := 1.0
@export var background_color := Color(0.01, 0.012, 0.018)
@export var key_color := Color(0.85, 0.88, 1.0)
@export var key_energy := 1.2
@export var rim_color := Color(0.65, 0.85, 1.0)
@export var rim_energy := 2.0
@export var spot_energy := 0.0
@export var exposure := 1.0
@export var glow_intensity := 0.8
@export var glow_threshold := 1.0
@export var saturation := 1.0
@export var fog_density := 0.0
@export var floor_emission := 1.0

const FIELDS := ["ambient_color", "ambient_energy", "background_color", "key_color", "key_energy",
	"rim_color", "rim_energy", "spot_energy", "exposure", "glow_intensity", "glow_threshold",
	"saturation", "fog_density", "floor_emission"]

static func blend(a: LightingPreset, b: LightingPreset, t: float) -> LightingPreset:
	var out := LightingPreset.new()
	for f in FIELDS:
		out.set(f, lerp(a.get(f), b.get(f), t))
	return out

func apply(env: Environment, key: DirectionalLight3D, rim: DirectionalLight3D, spot: SpotLight3D, floor_mat: ShaderMaterial) -> void:
	env.ambient_light_color = ambient_color
	env.ambient_light_energy = ambient_energy
	env.background_color = background_color
	env.tonemap_exposure = exposure
	env.glow_intensity = glow_intensity
	env.glow_hdr_threshold = glow_threshold
	env.adjustment_saturation = saturation
	env.volumetric_fog_density = fog_density
	key.light_color = key_color
	key.light_energy = key_energy
	rim.light_color = rim_color
	rim.light_energy = rim_energy
	spot.light_energy = spot_energy
	floor_mat.set_shader_parameter("emission_scale", floor_emission)
	# The toon shader ignores engine ambient, so the same values go to its globals (brief 06).
	RenderingServer.global_shader_parameter_set("toon_ambient", ambient_color * ambient_energy)
```

In the real game, `toon_rim_color` from brief 06 carries strength in alpha, so write `Color(rim_color, rim_energy * k)` there.

Post-tonemap screen effects (canvas shader on a `CanvasLayer` above the 3D view):

```glsl
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 center = vec2(0.5);
uniform float invert = 0.0;  // 0..1, impact frame
uniform float mono = 0.0;    // 0..1, black-and-white impact frame
uniform float ca = 0.0;      // chromatic aberration, UV units
uniform float radial = 0.0;  // radial blur length, UV units
uniform int samples = 8;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 dir = uv - center;
	vec3 c = vec3(0.0);
	int n = radial > 0.0 ? samples : 1;
	for (int i = 0; i < n; i++) {
		float k = 1.0 - radial * float(i) / float(max(n - 1, 1));
		vec2 u = center + dir * k;
		c.r += textureLod(screen_tex, u + dir * ca, 0.0).r;
		c.g += textureLod(screen_tex, u, 0.0).g;
		c.b += textureLod(screen_tex, u - dir * ca, 0.0).b;
	}
	c /= float(n);
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(step(0.25, l)), mono);
	c = mix(c, 1.0 - c, invert);
	COLOR = vec4(c, 1.0);
}
```

Fake beam (cone mesh under the spotlight): `CylinderMesh` top radius 0.15, bottom radius 1.6, height 7, no caps; `StandardMaterial3D` unshaded, alpha, blend Add, cull disabled, colour `(1.0, 0.8, 0.5, 0.12)`, proximity fade 0.5.

## Appendix B: scratch results (llvmpipe, Godot 4.8-stable, 1920×1080, median of 16 frames)

GPU ms as reported by `viewport_get_measured_render_time_gpu`; 81 draw calls and 178,118 triangles in every row (the canvas layer adds 1 draw call).

| Setup | GPU ms | Video memory |
|---|---|---|
| Linear (no effects) | 86.2 | 137 MB |
| Filmic / ACES / AgX | 88.7 / 86.5 / 89.9 | 137 MB |
| AgX + glow | 151.6 | 164 MB |
| AgX + adjustment + 3D LUT | 91.6 | 164 MB |
| AgX + SSAO / SSIL / SSR | 147.8 / 190.0 / 210.5 | 181 / 227 / 236 MB |
| AgX + volumetric fog | 118.7 | 246 MB |
| AgX + SDFGI | 341.3 | 595 MB |
| AgX + MSAA 4× | 142.9 | 262 MB |
| AgX + FXAA / SMAA / TAA | 105.8 / 128.2 / 164.9 | 143 / 179 / 190 MB |
| AgX + SSAA 1.5× / FSR1 0.77 | 151.1 / 108.7 | 211 / 146 MB |
| AgX + MSAA 4× + SMAA | 179.8 | 297 MB |
| AgX + canvas CA + radial blur (8 samples) | 181.7 | 158 MB |
| AgX + canvas invert | 117.8 | 158 MB |
| AgX + compositor invert (wrong result, HDR) | 95.4 | 158 MB |
| Obsidian preset (AgX, glow, SSR, MSAA 4×) | 330.2 | 372 MB |

Visual checks (screenshots kept in scratch only): Linear clips the floor hotspot to flat white, AgX rolls it off; SSR reflects characters and pillars but not the additive ring; compositor inversion before tonemap produces a grey screen with a black hole; ultimate preset with default light fog energies fills the room with orange haze, with sun/rim fog energy 0 it stays dark with a visible beam.

## Sources

All read 2026-12-14.

- [S1] Our repo `Mustafa-Abdelaal/gameboy` at `b11a3e6`: `game/battle/stage_builder.gd`, `game/battle/battle.gd`, `game/battle/battle.tscn`, `game/battle/effects_player.gd`, `game/battle/vfx_overlay.gdshader`, `game/battle/combatant_view.gd`, `game/content_types/stage_data.gd`, `content/stages/*.tres`, `content/presentation/vfx.tres`, `game/run_ui/hub_board_view.gd`, `project.godot`, `docs/art/target.md`, `docs/research/README.md`. https://github.com/Mustafa-Abdelaal/gameboy
- [S2] Brief 06 result, `docs/research/results/06-toon-shader-and-hsr-look.md` at `b11a3e6`.
- [S3] Godot class reference at `4.8-stable` (`6b1d9928d`): `doc/classes/Environment.xml`, `Light3D.xml`, `Viewport.xml`, `ProjectSettings.xml`, `RenderingServer.xml`. https://github.com/godotengine/godot/tree/4.8-stable/doc/classes
- [S4] Godot docs 4.8, "Environment and post-processing" (branch `4.8`, `c82889b`): https://github.com/godotengine/godot-docs/blob/4.8/tutorials/3d/environment_and_post_processing.rst (tonemapper descriptions; SSR "Transparent materials won't be reflected").
- [S5] `doc/classes/CompositorEffect.xml` at `4.8-stable`: `EFFECT_CALLBACK_TYPE_POST_TRANSPARENT` "before any built-in post-processing effects". https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/CompositorEffect.xml ; docs: https://github.com/godotengine/godot-docs/blob/4.8/tutorials/rendering/compositor.rst
- [S6] Official benchmark results, `godotengine/godot-benchmarks-results` at `5f47637`: files `2026-10-22_7782e7e21.md`, `2026-10-27_e810f3f7a.md`, `2026-11-08_c51ff06e8.md`, `2026-11-10_e6e2a8742.md`. https://github.com/godotengine/godot-benchmarks-results ; site https://benchmarks.godotengine.org
- [S7] Benchmark project `godotengine/godot-benchmarks` at `ff8e67a`. https://github.com/godotengine/godot-benchmarks
- [S8] `benchmarks/rendering/sponza.gd` in [S7] (test setup per effect).
- [S9] `servers/rendering/renderer_rd/effects/tone_mapper.cpp` and `.h` at `4.8-stable`. https://github.com/godotengine/godot/blob/4.8-stable/servers/rendering/renderer_rd/effects/tone_mapper.cpp
- [S10] Release notes data, `godotengine/godot-website` at `4a90bb0` (`_data/release_4_6/features.yml`, `release_4_7/features.yml`, `release_4_8/features.yml`): glow before tonemap PR #110671, SSR rework PR #111210, D3D12 default PR #113213 (4.6); HDR output, AreaLight3D PR #108219 (4.7). https://github.com/godotengine/godot/pull/110671 , https://github.com/godotengine/godot/pull/111210 , https://github.com/godotengine/godot/pull/113213 , https://github.com/godotengine/godot/pull/108219
- [S11] Godot docs 4.8, "Volumetric fog and fog volumes": https://github.com/godotengine/godot-docs/blob/4.8/tutorials/3d/volumetric_fog.rst
- [S12] Godot 4.8 release data in [S10]: screen-space contact shadows for directional lights, PR #118045 (and non-volumetric fog in sky reflections, PR #107958). https://github.com/godotengine/godot/pull/118045
- [S13] Godot docs 4.8, "3D antialiasing": https://github.com/godotengine/godot-docs/blob/4.8/tutorials/3d/3d_antialiasing.rst
- [S14] `doc/classes/Compositor.xml`, `CompositorEffect.xml` at `4.8-stable` (experimental notes).
- [S15] Official demo `godot-demo-projects/compute/post_shader` at `64e8cd6` (MIT): https://github.com/godotengine/godot-demo-projects/tree/master/compute/post_shader
- [S16] ItsKorin, Godot Post Process Plugin, `6c42c8d` (2025-06-05), MIT: https://github.com/ItsKorin/Godot-Post-Process-Plugin
- [S17] ItsKorin, PostFX, `7c28a27` (2025-05-12), MIT: https://github.com/ItsKorin/PostFX
- [S18] Full Screen Effects, Godot Asset Library 3534, MIT: https://godotengine.org/asset-library/asset/3534
- [S19] Juicee, Godot Asset Library 5218, MIT: https://godotengine.org/asset-library/asset/5218 ; https://github.com/Kelpekk/Juicee
- [S20] Compositor Lens Effects, Godot Asset Library 5292, MIT: https://godotengine.org/asset-library/asset/5292 ; https://github.com/ARez2/compositor-effect-lens-effects
- [S21] Scratch test project (not in repo): Godot 4.8-stable Linux build from the official release, llvmpipe (Mesa, LLVM 20.1.2), Vulkan 1.4.318; three runs on 2026-12-14.

# Digest: LOOK (effects, toon shading, lighting, post-processing)

> **Read this first**
> This page boils down three research results: result 05 (building combat effects in Godot), result 06 (toon shader and the Honkai: Star Rail look) and result 09 (render settings, post-processing and lighting). It also notes where other results overlap them.
> Main conclusion: the biggest look gain for the least work is one hour of render settings (a softer tonemap, edge smoothing, a higher glow threshold). The characters only look like HSR after the owner re-exports Welt with materials switched on, because today the repo has no light map, ramp or face map at all.
> One next step: apply the one-hour render settings (item 1), then ask the owner to re-export Welt with materials on (item 3).

Written 2026-12-14. Results were written against commits `22daed5`, `a1ad0d1` and `b11a3e6`. Repo HEAD was `7bbb109` plus unsaved work on a Welt basic-hit effect. Nothing here was run in Godot. I only read the results and checked the current files with grep.

Words used: **tonemap** is the curve that squeezes bright values into what a screen can show. **Glow threshold** is the brightness above which a pixel blooms. **Additive** means a layer only adds light, so it cannot hide anything. **Instance uniform** is a shader setting kept on one node so many nodes can share one material.

---

## 1. Build items

Sizes are hours of work, from the results' own estimates. "Welt re-export" means: a re-export of Welt on the owner's Windows PC with materials switched on.

| # | Name | What it does and why it matters | Files or tools | Depends on | Size (h) | Kind |
|---|---|---|---|---|---|---|
| 1 | Base render settings | Switch the battle from the default tonemap (which cuts bright values off flat white) to AgX, which rolls them off and keeps hues. Turn on 4x edge smoothing (MSAA), raise the glow threshold from 0.9 to 1.0, and give the stage's back light no shine so the floor gets no white streak. Then retune glowing colours by eye. | `project.godot`, `game/battle/stage_builder.gd`, `content/presentation/vfx.tres`, `game/content_types/stage_data.gd` | none | 1 to 2 | QUICK WIN |
| 2 | Measure frame time on the owner's PC | Read GPU and CPU time of a full battle and an ultimate with the built-in monitors. The number decides whether floor reflections (SSR) may be on by default. | `Performance.get_monitor`, `RenderingServer.viewport_get_measured_render_time_gpu`, the editor's Debugger Monitors tab | item 1 | 0.5 | OWNER STEP |
| 3 | Re-export Welt with materials on | Switch `exportMaterials` on in AnimeStudio and export Welt again with every texture (light map, both ramps, face map, material table). Without these the toon look cannot start. Also re-run the particle decoder from result 02 (15 min) so effect numbers stop being guesses. | owner's AnimeStudio folder, `tools/hsr/export_welt_effects.py` (add `Shader:None`) | none | 2 | OWNER STEP |
| 4 | Keep vertex colours and smoothed normals | `tools/pipeline/apply_textures.py` deletes the vertex colours on purpose, and Blender's export drops the tangents that hold the outline direction. Keep colours (our own shader will read them as shading data) and bake smoothed normals into the tangent slot. Check first whether the game's tangents are already smoothed. | `tools/pipeline/apply_textures.py`, `tools/blender/`, `assets/characters/welt/welt.glb` | Welt re-export | 2 to 3 | BUILD |
| 5 | Import settings for the new textures | Light map, ramps, face map and material table must import lossless, no mipmaps (ramps and table), "fix alpha border" off, "detect 3D" off. The wrong defaults silently corrupt the material numbers stored in the light map's alpha. | the new textures' `.import` files under `assets/characters/welt/` | Welt re-export | 1 | QUICK WIN |
| 6 | Body and hair toon shader plus ToonPreset | A ramp shader (flat, coloured shadow bands, highlights, glow on emissive parts) and a `ToonPreset` resource, picked by the skin, that lists each mesh's textures. This is "most of looks like HSR, not like a game model". | new `game/battle/toon_body.gdshader`, new `game/content_types/toon_preset.gd`, `toon_surface.gd`, `game/content_types/skin_data.gd`, `game/battle/combatant_view.gd`, a Welt preset `.tres` under `content/` | items 3, 4, 5 | 3 to 4 (plus one evening) | BUILD |
| 7 | Face shadow shader | A face shader using the face map, so the nose and cheek shadow looks drawn. A small script feeds it the head bone's forward and right directions every frame. Matters in close-ups (ultimates, camera push-ins), little at battle distance. | new face shader, `combatant_view.gd`, ToonPreset | item 6 | 2 to 3 | BUILD |
| 8 | Ink outline pass | A second pass on every toon material, pushed out along the smoothed normal, width painted per vertex. Separates the character from the dark obsidian stage at battle distance. Doubles character draw calls, shadow pass included. | new outline shader as `next_pass`, ToonPreset | items 4, 6 | 3 to 5 | BUILD |
| 9 | Stage lighting reaches the toon shader | The stage's rim colour, rim direction and ambient go to the shader as global values, and the stage's rim light is kept off characters with a light cull mask. Needed because the toon shader switches engine ambient off. | `game/battle/stage_builder.gd`, `project.godot` (`[shader_globals]`), `game/content_types/stage_data.gd` | item 6 | 2 | BUILD |
| 10 | Lighting presets as data | A `LightingPreset` resource (ambient, key and rim light, exposure, glow, saturation, floor glow) with a blend function. One owner for glow, so the stage file and `vfx.tres` stop overwriting each other. | new `game/content_types/lighting_preset.gd`, `content/stages/*.tres`, `content/presentation/vfx.tres`, `game/battle/battle.gd` (`_apply_stage`, `apply_glow` call) | item 1 (and item 9 for characters) | 4 | BUILD |
| 11 | Ultimate dim by lighting | Blend to a second preset during an ultimate: darker world, gold spotlight on the hero, a cone mesh as the light beam, other fighters dimmed through an instance uniform. The hero's effects stay bright, unlike today's 2D dim. | `effects_player.gd` (`ultimate_cinematic`), item 10's preset, `vfx_overlay.gdshader`, toon shader | items 6, 10 | 4 | BUILD |
| 12 | Impact-frame uniforms on the overlay | Add invert, black-and-white, chromatic aberration (colour fringing) and radial blur to the full-screen overlay shader. Result 10 argues the invert and black-and-white part should be a stencil two-quad build instead (see section 3). | `game/battle/vfx_overlay.gdshader`, `game/battle/effects_player.gd` | decide the impact-frame route (result 10) | 2 to 3 | BUILD |
| 13 | Graphics setting Low and High | Low: 2x MSAA or SMAA, no reflections. High: 4x MSAA, SMAA and floor reflections. So weak PCs still run. | `project.godot`, a settings screen | item 2 | 2 | BUILD |
| 14 | Effects as layered data | One resource per effect holding a list of layers (flash, arc, ring, pillar, sparks) on shared shaders, plus one palette file. Result 05 names them `VfxDef`, `VfxLayer`, `VfxPalette`, `VfxPlayer`. The repo's in-progress `SceneFx` work is a different, smaller version of this (see section 4). | new files under `game/battle` and `game/content_types`, `content/presentation/vfx/` | none (but reconcile with `SceneFx` first) | 8 to 24 | BUILD |
| 15 | Warm up every mesh and material pair | Draw each effect mesh with its material once, tiny, on the battle's loading frame so the first hit does not stall. A warm-up on a flat quad is not enough for an arc mesh. | `game/battle/battle.gd`, the effect player | item 14 | 2 | BUILD |
| 16 | Slash arc and shockwave ring shaders | Arc: a bright head sweeps along a crescent mesh. Ring: a flat ring on the floor that grows fast then slow. Shapes are generated, noise is procedural. | new `vfx_layer.gdshader` | item 14 | 6 | BUILD |
| 17 | Weapon trail on the cane | Godot 4.8's new `Trail3D` node with a brightness multiplier shader, switched on during the travel beat. | `game/battle/combatant_view.gd`, a trail shader | item 14 | 2 | BUILD |
| 18 | Effects section in the F10 panel and pose-cover test | F10 lists each layer of the last move's effects. A test takes three pictures of one frozen instant (everything, body only, mask only) and fails if more than about 30% of body pixels are washed out. | `game/battle/tuning_panel.gd`, a new test run through `tools/screenshot.sh` | item 14 | 8 | BUILD |
| 19 | Pillar and distortion layers | Light pillar for ultimates, one distortion ring for heavy hits. Result 05 did not test either. | effect player, `vfx_layer.gdshader` | items 14, 16 | 8 | BUILD |
| 20 | Sword user's effect dump | Result 05 has no real HSR numbers for slashes or pillars. A dump of one sword user's effects (for example Jingliu) with the same AnimeStudio recipe gives them. Optional. | owner's AnimeStudio, `docs/art/welt-effects-ingredients.md` as the model | none | 1 | OWNER STEP |

Gameplay-numbers rule: items 1, 6, 8, 10, 11 and 14 each carry look numbers (AgX contrast, glow threshold, ramp remap, outline width, light energies, palette). They must live in `.tres` files, not in code. Result 09 puts AgX in `stage_builder.gd` as a code line and result 06's shader files carry default values (ramp scale 0.85, outline width). Both need a data field (`StageData`, `ToonPreset`, `LightingPreset`) before they are acceptable. The unsaved `scene_fx.gd` also hard-codes a growth curve (`pow(1.0 - f, 2.0)`) and spark speed multipliers (0.4, 0.8, 1.6) with no `# tune-ok` mark.

---

## 2. How sure are we

Result 09 measured all of its frame times on a software renderer (llvmpipe, a processor pretending to be a graphics card). So its millisecond figures mean nothing for the owner's PC. Only its relative costs and the official Sponza benchmark numbers (an AMD RX 550 and an Intel UHD 730, both weak cards) are usable.

**1. Base render settings.** Verified by reading engine source and docs that Linear clips and AgX rolls off, and in a scratch arena that the floor hotspot turns flat white under Linear. Verified that the repo sets no tonemap and no edge smoothing (I re-checked, section 4). Guess: that existing glowing colours still look right after AgX; AgX is slightly less saturated. Check: apply the settings, run `tools/screenshot.sh` on the golden battle before and after, and compare the glow caps and the hit effects. Kill it if Welt's gold and violet effects look flat.

**2. Measure frame time.** The monitors exist (verified in scratch). Check: run a full battle plus an ultimate, note GPU milliseconds. If a battle is already near 16.7 ms, drop MSAA to 2x and skip reflections.

**3. Re-export Welt.** Verified from result 01 and 01b that `exportMaterials` is off by default and that today only the colour textures arrive. Medium: the exact config file name is a guess. Check: after the export, count the textures per material; you want a light map, two ramps and a face map, plus the material table for newer characters.

**4. Vertex colours and smoothed normals.** Verified: `welt.glb` has no colour, tangent or second UV set (read from its JSON), and `apply_textures.py` drops `COLOR_0` (I re-read lines 91 to 95). Guess: whether the game's tangent slot already holds smoothed normals (result 06 says two rebuilds bake their own anyway); and whether AnimeStudio flips the tangent X sign. Check: import the new file in a scratch scene and compare tangent with normal. A dot product above 0.9 means smoothed normals. Near 0 means real tangents, so bake your own.

**5. Import settings.** Verified in engine source and by a measurement: the default "VRAM compressed with high quality" (BC7) misreads 1,696 of 65,536 material IDs, while plain BC3 and lossless read zero wrong. Check: import the real light map lossless and compare a few material IDs with a version imported another way.

**6. Body and hair shader.** Verified that the shader compiles and renders in 4.8 on made-up textures (cast shadows land as ramp colours, cool and warm ramps differ). Not verified: how it looks on a real HSR texture set, since none exists in the repo. The ramp remap (0.85 and 0.15 against 0.75 and 0.25), the material-table rows and the warm/cool switch are reported or guessed. Check: put the shader on Welt's Body and Hair in a scratch scene with the real light map, take one battle-distance and one close-up capture, and have the owner say whether it reads as HSR. Also check whether the extra directional lights give only a soft band, as result 06 notes.

**7. Face shadow.** Verified in scratch: the shadow edge sweeps and mirrors correctly from -80 to +80 degrees of head turn. Guess: the head bone's forward and right axes (HSR's are rotated); the two community rebuilds mirror opposite ways. Check: turn Welt's head in a test scene and watch that the shadow stays on the correct cheek.

**8. Outline.** Verified: a pushed-out hull follows a bent skinned mesh when the smoothed normal sits in the tangent slot, breaks when it sits in the custom slot; draw calls and triangles double, shadow pass included (80 against 40 draws on ten cylinders). Not verified: how the "collapse in shadow maps" variant looks, and thin hair strands on real Welt. Check: capture Welt at battle distance with and without it; confirm the line is 1 to 2 pixels and hair tips are not fat.

**9. Stage lighting to toon shader.** Verified in scratch that updating global values dims the toon character together with the world. Not tested: the light cull mask that keeps the rim light off characters (neither result 06 nor 09 tested it). Check: set the cull mask on Welt's layer and see that the rim light's second shadow band is gone.

**10. Lighting presets.** Verified: the blend function works in 4.8 and changing light energies and global values rebuilt nothing (21 blend frames within noise, on the software renderer). Guess: the starting values (all of the "Obsidian Duel Stage" table) were tuned on capsules, not real characters. Check: blend the stage into a gold preset on Welt and watch for a frame hitch on the owner's PC.

**11. Ultimate dim.** Verified in scratch that a cone-mesh beam looks right at once, and that volumetric fog turned the whole room orange until the sun and rim fog energy were set to 0. Guess: how the spotlight band and the dimmed fighters look on the real toon shader. Check: run `--rehearse=welt --rehearse-move=ultimate` with the preset blend and look at the hero's effects against the dark room.

**12. Overlay uniforms.** Verified: all four effects work in one pass on the overlay shader (result 09). Result 10 also tested a canvas version and found a lit floor turns white (see section 3). Check: run the black-and-white threshold on Welt's crit and see whether the floor and pale skin go white. If they do, use result 10's stencil route for the invert and keep only the fringe and blur here.

**13. Low and High setting.** Costs are from the official benchmark: SSR adds 4.5 ms on the RX 550 and 10.4 ms on the UHD 730. Guess: how that maps to our lighter arena. Check: depends on item 2.

**14. Effects as layered data.** Verified in a scratch project (Godot 4.8, software renderer): slow motion and pause already slow and freeze shader effects and GPU particles; the F10 field filter lists 13 tunable fields from the layer class; three effects were built from four layer kinds. Guess: the 2 to 3 day estimate, and that the schema fits our cue player. Check: build `VfxLayer` and one `VfxDef`, run the repo's field filter on it, and confirm F6 and F7 slow and freeze it. Or first decide whether `SceneFx` (section 4) already covers the need.

**15. Warm-up.** Verified (counts, not times): reusing one material compiles nothing, a fresh shader object with identical code still recompiles, and a quad warm-up does not cover the arc mesh. Real-GPU stall times are unknown (254 ms was a software figure). Check: watch the pipeline-compile monitors stay flat on the first hit, on the Windows `Godot.exe`.

**16. Slash arc and ring.** The ring recipe rests on dumped Welt numbers (verified in `docs/art/welt-effects-ingredients.md`). The arc is a guess: Welt fights with a cane, so the dump has no slash. Check: build the arc in a scratch scene and run the pose-cover test (item 18).

**17. Weapon trail.** Verified in 4.8: it draws and freezes on pause. Guess: it looks right on the cane. Check: toggle it during frames 6 to 12 of the basic attack and look at one capture.

**18. F10 section and pose-cover test.** Verified: the test fails a deliberately bad effect (99.9% washed out) and passes three good ones (worst 24.7%). The 30% limit is a guess. Check: run it on the real Welt basic hit and have the owner judge one frame.

**19. Pillar and distortion.** Not tested at all. Distortion costs one full-screen copy per frame while visible, and cannot bend glows or other effects. Check: build one pillar and one ring on a heavy hit, check frame time with item 2's monitor.

**20. Sword user's dump.** Not run by anyone. Check: the dump yields layer lifetimes and sizes for a slash the way it did for Welt.

---

## 3. Where the results disagree or overlap

Inside this theme:

- **Glow threshold against HDR effects (result 09 and result 05).** Result 09 raises the glow threshold to 1.0 so only glowing things bloom. Result 05 says only colours above 1.0 bloom and fixes that with a palette `hdr_boost` of 2. The unsaved `scene_fx.gd` uses plain colours with alpha up to 1.0 and no boost, so after the threshold change the Welt hit's glows would stop blooming. Fix the effect first, or change both together.
- **Where the rim comes from (result 06 and result 09).** They agree: fresnel rim in the toon shader, stage values through global uniforms, stage rim light kept off characters, and result 09 adds that the rim light needs no shine. No contradiction, but nobody tested the light cull mask.
- **Rim by depth (result 06).** Result 06 lists a screen-depth rim as an optional extra pass, because reading depth turns the material see-through. Result 09 does not know this. Keep the fresnel rim only.
- **Result 09's own compositor claim.** It says compositor effects run before tonemap and are wrong for inversion. That is only a problem for effects that need the finished image.

With other results:

- **Impact frame: result 09 against result 10.** Result 09 builds the impact frame (invert, black and white) in the canvas overlay shader and says the compositor route is wrong because it sees the pre-tonemap HDR image. Result 10 tested three routes: canvas threshold (a lit floor turns white, +15 ms and a 113 ms first-show stall), stencil two-quad (recommended, solid fighter silhouettes, lines behind fighters) and compositor (cheapest, no stall, but no stencil). Result 10 calls the compositor a valid fallback, result 09 calls it wrong for inversion. Result 09 itself admits the canvas threshold made pale characters white and suggests a stencil mask, so both end up at stencil. Item 12 should wait for that decision. Result 10 also found a canvas left visible at amount 0 costs about 20 ms every frame, so the overlay must be hidden when idle.
- **White flash against glow and tonemap (result 10 against result 09).** Result 10 wants a pure white body flash (alpha 1.0 instead of today's 0.6) because 0.6 reads pale. After result 09's changes a flash of exactly 1.0 does not exceed the 1.0 glow threshold (so no bloom), and AgX maps 1.0 to a little under white. Neither result tested the two together. Test the flash after item 1.
- **Hit flash route (result 06 against result 10).** Result 06 keeps the existing `material_overlay` for the hit flash (an extra pass per mesh, +90 draws in its test). Result 10 prefers an instance uniform `hit_flash` in the toon shader with no extra pass. Pick result 10's route once item 6 exists. Result 10 also says the stencil write must sit on the body material, not the overlay.
- **Effect system (result 05 against result 12).** Result 05 plugs its effect library into `play_named_effect` through the cue player's `vfx` cue and plays hand-keyed set pieces as a `SCENE` layer. Result 12 builds ultimates from the cue player with new cue kinds (`overlay`, `dim`, `letterbox`, `stage`) and a per-hero `big_effect` key. The `big_effect` key points at what result 05 builds, but result 05 only plans basic hits, rings and pillars. Agree on one name for the effect id before either is built. Result 12's `dim` cue tweens the arena light energy to 0.35, while result 09 says a world dim must also update the toon shader's ambient and rim values. Result 12's `dim` should call result 09's preset blend, not tween one light.
- **Overlay shader edited by three results.** Result 09 adds invert, fringe and blur to `game/battle/vfx_overlay.gdshader`. Result 12 splits the overlay into on, off and flash cues and adds a second copy on a layer behind the hero. Result 10 adds a pure white flash. Do these in one session.
- **Texture compression (result 04 against result 06).** Result 04 suggests compressing all character textures (saves about 115 MB for three characters). Result 06 says the light map and ramps must stay lossless and keep alpha untouched. Apply result 04's setting only to the colour textures.
- **Tangents and colours (results 01, 01b, 04 and 06).** Result 01 wants an FBX straight into Godot (keeps colours and tangents), result 01b wants the Blender export fixed, result 06 wants `apply_textures.py` to keep colours and bake the tangent. All fix the same loss. Choose the route first (item 4 depends on it), because the FBX route skips `apply_textures.py`. Result 04 also warns the tangent sign may be flipped.
- **Shadows (result 04 against result 06).** Result 04 cuts the sun's shadow to two splits at 20 m (saves 470k shadow triangles). Result 06's outline doubles those. They add up well, but only if both are done.
- **Reflections and additive effects (result 09 and result 05).** Floor reflections show only opaque things, so additive rings, glows and sparks will not reflect. Expected, not a bug.
- **Cue-time hook (result 02, result 05 and the unsaved work).** Result 02 plans one scene per effect, played by a cue that spawns a `PackedScene`. Result 05 plans a data library. The unsaved work does a third thing: the effect style gets a `hit_scene`. See section 4.

---

## 4. Already stale?

I checked each cited path and line against the current tree (HEAD `7bbb109`, plus unsaved edits).

| Claim | Result | Status |
|---|---|---|
| `effects_player.gd` is 1,266 lines (05) | now 1,273 | Moved: the unsaved `hit_scene` block added 7 lines |
| `play_named_effect` calls an `EffectStyle` from `vfx.tres` `named_effects` (05) | `effects_player.gd:546`, uses `_vfx.named_effects` and `hit(style, ..., Weight.HEAVY, ...)` | Confirmed, moved from lines 539 to 543 (result 02's lines) |
| `apply_glow` (09) | `effects_player.gd:909` | Confirmed |
| `ultimate_cinematic` at line 599 (12) | now 606 | Moved by 7 lines |
| Glow values at `vfx.tres` lines 186 to 190: intensity 0.6, strength 0.9, bloom 0.06, threshold 0.9 (09) | exactly those lines and values | Confirmed |
| `battle.gd` calls `apply_glow` after `_apply_stage` (09) | `battle.gd:716` and `:717` | Confirmed |
| `stage_builder.gd` never sets a tonemap (09) | no `tonemap` or `agx` anywhere in `game/`, `content/`, `project.godot` | Confirmed |
| Stage rim at lines 15 to 20, ambient at 48 to 50, glow at 54 to 57 (06, 09) | same lines | Confirmed |
| No anti-aliasing in the battle; only the hub board uses MSAA 4x (09) | `project.godot` has none; `game/run_ui/hub_board_view.gd:44` | Confirmed |
| `apply_textures.py` lines 91 to 95 drop `COLOR_0` (06) | same lines | Confirmed |
| Welt has only three colour PNGs plus `welt.glb` (06) | `assets/characters/welt/` unchanged | Confirmed |
| `combatant_view.gd` tint at 107 and overlay at 122 (06) | `:107`, `:122` | Confirmed |
| Hit flash alpha 0.6 hard-coded (10) | `combatant_view.gd:602` `Color(_config.hit_flash_color, 0.6)  # tune-ok` | Confirmed (a code number, marked tune-ok) |
| Ten `EffectStyle` files under `content/presentation/styles/` (05) | 11 committed plus the new unsaved `welt_basic.tres` | Moved: count is higher now |
| Project has no shader globals (06) | no `[shader_globals]` in `project.godot` | Confirmed |
| The names `VfxDef`, `VfxLayer`, `VfxPalette`, `ToonPreset`, `LightingPreset` are free (05, 06, 09) | no file uses them | Confirmed, none built |
| `basic_melee.tres` has a `vfx` cue at contact, frame 12 (05) | the `vfx` cue sits at frame 0, scope 1, with no name (I did not read what scope 1 means, probably relative to each hit) | Not matching as written; the effect today comes from the style, not from `play_named_effect` |
| Result 05's planned `welt_basic_contact.tres` and `welt_basic_hold.tres` | do not exist; the unsaved work uses `welt_basic_hit_look.tres` and `welt_basic.tres` instead | Already done differently |

Nothing was found already fixed.

### How far the unsaved Welt basic-hit work covers result 05

It exists as: `game/battle/scene_fx.gd` (plays layers over time on game time, so slow motion and pause apply), `game/content_types/scene_fx_layer.gd` and `scene_fx_look.gd` (layer and effect data), `assets/effects/welt/welt_basic_hit.tscn`, `content/presentation/welt_basic_hit_look.tres` (8 layers: glows, a spark texture, lightning, an aura, a ripple mesh and a spark burst, using Welt's own extracted textures and mesh), `content/presentation/styles/welt_basic.tres`, and a `hit_scene` field on `EffectStyle` that `EffectsPlayer.hit()` plays on the target's chest. `tools/validate_content.gd` already checks it.

Against result 05's plan:

- **Done, in another shape:** layered effect as data, tunable numbers, follows game time, rebuilt Welt's basic contact hit, validator checks.
- **Not done:** a shared shader set (it makes a new `StandardMaterial3D` for every layer on every spawn; result 05 measured that a new additive `StandardMaterial3D` costs a compile once, then Godot shares it, so this is likely fine), a palette file (colours are per layer), arc, ring and pillar shaders (the ripple is an extracted mesh with a plain texture), warm-up, `Trail3D`, F10 section, pose-cover test.
- **Different hook:** it plays through `EffectStyle.hit_scene`, not `play_named_effect` and not a `VfxDef`. It also uses CPU particles, not GPU particles. Fine for 16 sparks.

So about one of five of result 05's steps (basic contact hit, with its own layer data) is started. I would not build item 14 as written; extend `SceneFxLayer` with the shapes and palette it lacks, or decide to replace it. That is the owner's call (question 1).

---

## 5. Questions for the owner

1. **Which effect system do we keep?** Result 05 plans a new `VfxDef` library; your unsaved work already has `SceneFx` with its own layers and the Welt basic hit built on it.
   - A: keep `SceneFx`, add a palette, ring, arc and pillar shapes to it. Least rework.
   - B: replace it with result 05's `VfxDef` (shared shaders, F10 section, pose test) and port the Welt hit.
   - C: keep both, `SceneFx` for hand-built hits and `VfxDef` later for ultimates.
   - Recommended: A. The Welt hit already works on it, and only the shapes missing from it need building.

2. **Do you accept AgX, which makes colours a little less saturated, as the battle's look?** It stops bright caps and effects clipping to flat white. The cost is that every glowing colour will need a retune by eye.
   - A: AgX. B: Filmic (similar roll-off, a bit more saturated). C: keep Linear.
   - Recommended: A. It is a one-hour change you can undo by flipping one value.

3. **Impact frame route.** Result 10 recommends a stencil two-quad build (needs one stencil line in the body shader and is marked experimental in Godot 4.8). Result 09 recommends the canvas overlay.
   - A: stencil (cleanest silhouettes). B: canvas overlay (no engine risk, but the lit floor turns white). C: skip impact frames for now.
   - Recommended: A, for crits and ultimates only. It needs the body shader from item 6 first, so do it after.

4. **How far to push the HSR look: is it worth the outline's doubled draw calls and a re-export?** Items 3 to 8 are 2 to 3 days of work and need your PC for the export. If you would rather keep Welt's current flat textured look through the golden battle, skip them and do only items 1, 9 to 11.
   - A: go for the toon shader, face and outline. B: skip toon, keep today's materials. C: toon body only (items 3 to 6), outline later.
   - Recommended: C. The body shader is the largest visible gain; the outline can wait until you see it.

5. **Floor reflections (SSR) by default.** It adds 4.5 ms on a weak desktop card and 10.4 ms on integrated graphics. Which PC must the game run on?
   - A: High setting only. B: always on. C: never.
   - Recommended: A, decided after item 2 gives a real number.

Skipped as routine (decided alone per the working mode): glow ownership move, MSAA level, rim light shine, import settings.

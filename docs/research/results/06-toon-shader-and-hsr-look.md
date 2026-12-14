# 06 · Make Godot characters look like HSR: toon shading, outlines, face shadow

> **Read this first**
> **Answer:** no existing Godot shader is a usable base. Write our own small set of three shaders: a ramp shader for body and hair, a face shader with a shadow map, and an outline drawn as a second pass. A `ToonPreset` resource picked by the skin drives them. The shaders are sketched in Appendix A and already compile and render in Godot 4.8. The real blocker is data: the repo has only the colour textures, and the pipeline throws away the vertex colours and tangents that the look needs.
> **Confidence:** high on how the HSR shading works and on the Godot 4.8 facts. Two independent rebuilds of the HSR shader agree, the engine facts were read in the 4.8 source, and the shaders were tested in 4.8 on made-up textures. Medium on the exact numbers. No real HSR character was rendered, because the light map, ramp and face map are not exported yet.
> **Next step (about 2 h, then one evening):** switch on `exportMaterials` and export Welt again with the light map, ramps and face map, keeping vertex colours. Then put Appendix A's body shader on Welt in a scratch scene (stage 1 of the plan in section 4).

Research for brief [`06-toon-shader-and-hsr-look.md`](../06-toon-shader-and-hsr-look.md). Written 2026-12-14 against repo `main` at `a1ad0d1`. The game code is the same as at `22daed5`; the newer commits only add research results. Engine: Godot **4.8-stable** (`6b1d9928d`, released 2026-12-10).

Nothing in the game, its tools or its content was changed. All tests ran in a scratch Godot 4.8 project outside the repo (`/root/scratch06/proj` on a cloud Linux machine, software Vulkan renderer "llvmpipe"). They used made-up textures and simple meshes. No game files, extracted textures or test images were added to the repo.

Everything named here is free. Godot is free, and every shader and repo listed is free to download. No paid tool is needed.

Marks used on every claim, with a source number [S#] from the list at the end:

- **verified**: I read it in the primary source (engine source at the `4.8-stable` tag, engine docs, the repo's own code, our repo) or ran it myself on 2026-12-14.
- **reported**: a secondary source says so, or a primary source says it but I could not check it against the game.
- **guess**: my own judgement, with the reason.

A note on "verified" for the HSR shading: the two community rebuilds [S24][S25] are not miHoYo code. Their comments say they were worked out from the game's compiled shaders. So "verified" in section 2.1 means "I read that the rebuild does this". How close it is to the game itself is **reported**.

## Words used here

- **Toon shading (cel shading):** shading in a few flat steps instead of a smooth gradient, like a cartoon.
- **Ramp:** a small strip image. The shader reads a colour from it by how lit the pixel is: darkest on the left, fully lit on the right. HSR stores one strip per material type, stacked as rows.
- **Light map (`_LightMap`):** HSR's per-character mask texture. Its four channels hold a highlight mask, ambient occlusion, a highlight shape value and a material number. This has nothing to do with Godot's baked `LightmapGI`.
- **Ambient occlusion (AO):** how hidden a spot is from light, such as armpits or under the collar.
- **Material ID:** a number 0 to 7 stored in the light map's alpha. It says which kind of surface this is (skin, cloth, metal…), so each kind can read its own ramp row and colours.
- **LUT (`_MaterialValuesPackLUT`):** an 8×8 table image. Each column is one material ID, and each row holds a value for it (highlight colour, outline colour, rim settings, bloom).
- **Face shadow map (SDF face map):** a greyscale image painted for the face. For each pixel it stores at which light angle that pixel turns dark. That gives the clean, drawn-looking nose and cheek shadow. SDF means signed distance field.
- **Rim light:** a thin bright edge on the side of the character, which separates it from the background.
- **Inverted hull outline:** the mesh drawn a second time, pushed out along its normals, with only its back faces showing. It reads as an ink line around the character.
- **Smoothed normal:** a normal averaged over all vertices at the same position, so the pushed-out copy has no gaps at hard edges.
- **Next pass:** Godot's `Material.next_pass`, a second material drawn right after the first on the same mesh.
- **Stencil:** a per-pixel number the GPU keeps beside depth. One material writes it and another reads it, for example "draw the eyes again only where the hair is".
- **Compositor effect:** Godot's way to add a full-screen step to the render, written in GDScript plus a GLSL compute shader.
- **Vertex colour:** a colour stored on each vertex of the mesh. In HSR it is not paint; it holds shading data.
- **`light()` function:** the part of a Godot spatial shader that runs once per light per pixel, where custom lighting goes.

---

## 1. What the brief gets wrong or already has

Read this first: one premise of the brief does not hold, and several pieces already exist.

1. **"The export gives us colour, light map, ramp and material LUT textures" is wrong today.**
   - The repo has only `*_Color.png` for each character. Welt has three of them, plus `welt.glb` [S5] **verified**.
   - Brief 01's result found that the pipeline keeps only the colour textures and that AnimeStudio's `exportMaterials` is off by default (its loss L3) [S7] **verified**.
   - `welt.glb` has no vertex colours, no tangents and no second UV set. Each mesh carries only position, normal, UV0, joints and weights. I read this from the file's JSON [S5] **verified**.
   - So step 0 of any toon work is getting the data out. Section 4 has it.
2. **The pipeline throws away the vertex colours on purpose, and the toon shader needs them.**
   - `tools/pipeline/apply_textures.py` (lines 91 to 95) drops `COLOR_0`. Its comment says Godot multiplied the colours into the albedo and turned Welt brown [S5] **verified**.
   - The cause is in Godot's glTF importer. When a mesh has vertex colours, it switches on "albedo from vertex colour" in the `StandardMaterial3D` it makes (`gltf_document.cpp` lines 1464 to 1473) [S14] **verified**.
   - With our own `ShaderMaterial` this does not happen: the shader decides what `COLOR` means. So once the toon shader is in, the colours can be kept. HSR uses red as an AO multiplier and alpha as outline width (section 2.1).
3. **The `hsr-export` skill is not in this repo.** The skill named in the brief lives in the owner's user folder (`~/.claude/skills/hsr-export/`, as brief 01 says) [S7]. I could not read it. Only `hsr-character-import` is in `.claude/skills`, and its "Not covered yet" list names the toon shader and the face shadow [S6] **verified**.
4. **Some look pieces already exist, and they shape the design:**
   - **Stage rim light:** `stage_builder.gd` adds a second `DirectionalLight3D` called "RimLight" from `StageData.rim_color`, `rim_energy` and `rim_angle_degrees` (lines 15 to 20). The marsh stage sets it to an ice-blue rim [S3] **verified**. A toon shader treats every directional light as a key light, so this light would add a second ramp shadow to the character instead of a rim. Section 2.4 routes its values into the shader instead.
   - **Glow (bloom):** the stage's `Environment` already turns on glow (lines 54 to 57) [S3] **verified**. So "emission + bloom" only needs the shader to output bright colour.
   - **Ambient light:** the stage sets a flat ambient colour (lines 48 to 50) [S3] **verified**. The toon shader switches engine ambient off for clean flat shadows, so the stage's ambient has to be passed in as a number (section 2.4).
   - **`material_overlay` is taken.** `combatant_view.gd` puts an unshaded, see-through material on every mesh for the hit flash and phase tints (lines 117 to 122 and 602 to 626) [S2] **verified**. So the outline cannot use `material_overlay`. It goes in the toon material's `next_pass`.
   - **Tinting:** `tint_model` (default `true`) duplicates each mesh's `StandardMaterial3D` (lines 107 to 113) [S2] **verified**. Welt's skin sets it to `false` [S4]. A toon skin should tint through a per-instance shader value instead, so materials are not duplicated.
5. **"Outline cost with 194 bones" is not a bone problem.**
   - In Godot 4.8, skinning runs once per mesh instance per frame, in a compute pass before drawing (`mesh_storage.cpp` `update_mesh_instances`, lines 1179 to 1283). It writes vertex, normal and tangent only (`skeleton.glsl` lines 289 to 291) [S13] **verified**.
   - Every pass on that mesh (body, outline, shadow) reads the already-skinned vertices, so 194 bones cost the same with or without an outline.
   - What the outline doubles is draw calls and triangles. I measured that in section 2.3.
6. **Stencil exists now.** Godot added stencil to spatial materials in 4.5 (PR #80710, merged 2025-06-11) [S22] **verified**. Some Godot ports still say Godot has none, for example the nahida-render README [S31]. Eyes showing through hair, as in HSR, is now possible. I tested it in 4.8 (section 2.3).

---

## 2. Findings

### 2.1 How HSR and Genshin character shading works (question 1)

**Sources.**

- **No first-party HSR rendering talk.** I searched in English and Chinese and found no public talk by HoYoverse on HSR character rendering [S26–S28] **verified** (searched 2026-12-14; absence not proven).
- **Two first-party talks on the same family.** One is Honkai Impact 3rd at Unite Tokyo 2018 [S26]: multi-row ramps for diffuse and highlight, vertex colour controlling outline width, and an outline needing continuous normals. The other is Genshin's console talk [S27]. **verified** from slide text.
- **The HSR details come from two independent community rebuilds:**
  - HoyoToon (GPL-3.0, commit `d9e5ca2`, 2026-08-10) [S24].
  - StarRailNPRShader (GPL-3.0-or-later, `bf44567`, 2025-02-12) [S25].
  - They agree on structure and differ in some constants. Where they differ, both values are given below.

**Textures and what each channel controls** (verified in both rebuilds unless noted [S24][S25]):

| Texture (HSR name) | Channel | What it controls | Colour space |
|---|---|---|---|
| Base colour `_MainTex` | RGB | colour | sRGB |
| | A | **emission mask** (glowing parts above a threshold). Also alpha-clip where used | (data) |
| Light map `_LightMap` (body, hair) | R | highlight mask, and **where rim light may appear** | linear |
| | G | **AO / shadow bias**: 0.5 neutral, below 0.05 always dark, above 0.95 always lit. Multiplied by vertex colour R | linear |
| | B | **highlight shape** (threshold: highlight where `pow(N·H, shininess)` passes `1 − B`) | linear |
| | A | **material ID** = `floor(8 × A)`, 0 to 7 | linear |
| Warm ramp `_DiffuseRampMultiTex` and cool ramp `_DiffuseCoolRampMultiTex` | RGB | shadow colour by light amount (U) and material (V). Body: 16 rows, 2 per material for 8 materials. Hair: 2 rows, one material | sRGB, clamp, no mipmaps |
| Material LUT `_MaterialValuesPackLUT` (newer characters) | 8×8 | column = material ID. Rows: 0 highlight colour, 1 shininess / roughness / strength, 2 outline colour, 4 rim type / softness / darkness, 5 rim-shadow colour, 6.z bloom strength, 7 bloom colour. Rows 1, 3 and 6.xy are uncertain (see below) | linear, read unfiltered |
| Face map `_FaceMap` (one per body type, shared) | A | **face shadow threshold (SDF)** | linear |
| | B | nose line mask | |
| | G | eye and brow mask (stencil for eyes through hair) | |
| | R | eye mask / eye glow | |
| Expression map `_FaceExpression` | R / G / B | blush / shy / darkening | linear |
| Stockings map | R / G / B | stocking area / lit strength / tiled detail | linear |

LUT row details: HoyoToon multiplies row 1 by (10, 2, 2) and calls this "not accurate to in-game code". It loads row 3 but does not use it [S24] **verified**. StarRailNPR (Feb 2025) does not support the LUT at all [S25] **verified**. So the LUT rows are **reported** at best.

**What each vertex carries:**

| Vertex data | HSR use |
|---|---|
| `TANGENT.xyz` | **smoothed normal for the outline**, not a real tangent. Both rebuilds extrude along it, and both bake it on import. HoyoToon's comment says game meshes ship this way: **reported** |
| `COLOR.r` | AO multiplier (`AO = lightmap.G × COLOR.r`) |
| `COLOR.g`, `COLOR.b` | face outline fixes (cheek, lips seen only from the side) |
| `COLOR.a` | **outline width** (0 = no line) |
| UV1 | back-face UV on double-sided parts. On some faces, the face map and eye-mask UV |

**The lighting, step by step** (Unity conventions; Godot needs the row flip in section 2.5):

1. **Shadow position.** `HL = N·L × 0.5 + 0.5`, `AO = lightmap.G × COLOR.r`, `u = min(1, 4 × HL × AO)` (the cast shadow is multiplied in). Then remap: `u × 0.85 + 0.15` (HoyoToon) or `u × 0.75 + 0.25` (StarRailNPR). StarRailNPR also forces `u = 0` when AO < 0.05 and `u = 1` when AO > 0.95.
2. **Ramp read.** Row = `(2 × ID + 1) / 16` for the body, row 0 for hair. Warm or cool ramp: HoyoToon always uses warm. StarRailNPR blends them with a per-character factor that defaults to warm. What switches it in the game is not documented **guess**: probably scene lighting.
3. **Diffuse.** `base × ramp × light colour`. Extra point lights get a soft band only (`smoothstep(0.5, 1, u)`), not the ramp.
4. **Highlight.** Blinn-Phong with a soft threshold: `smoothstep(t − r, t + r, pow(N·H, shininess))`, with `t = 1 − lightmap.B` (StarRailNPR: `1.03 − B`, and it also multiplies by lightmap.R). Shininess, roughness, strength and colour come per material ID from 8-slot property arrays or from LUT rows 0 and 1.
5. **Rim light.** Both rebuilds use a **screen-space depth rim**, not plain fresnel. They read the depth buffer a few pixels sideways, and where the depth jumps (the silhouette edge) they add the rim colour. It is scaled by lightmap.R and by `pow(1 − N·V, softness)`. This needs the camera depth texture.
6. **Rim shadow.** A soft darkening or tint toward edges, `pow(1 − N·V, …)`, multiplied over everything except the face.
7. **Emission.** Where base alpha is above a threshold, add `base × strength × tint`.
8. **Bloom push.** Multiply the colour by `1 + bloom colour × bloom strength`, per material, so bright parts cross the glow threshold.

These steps are in [S24] (HoyoToonStarRail-common.hlsl lines 104 to 168 and -program.hlsl lines 361 to 934) and [S25] (CharRenderingHelpers.hlsl lines 145 to 325). **verified** as rebuild code.

**Face shadow (SDF).**

- Flatten the light direction onto the head's horizontal plane. Pick the face map's U or its mirror (`1 − U`) depending on which side the light is on. Then compare `dot(head forward, light) × 0.5 + 0.5` with `1 − faceMap.A`. Lit above, shadow colour below, with a small soft band.
- The head's forward and right vectors come from the head bone every frame. StarRailNPR notes that the game's head bone is rotated: forward is its +Y and right its −Z [S25].
- The two rebuilds mirror on opposite sides because they use opposite default right vectors [S24][S25] **verified**.
- The face does not use N·L or the ramp.

**Outline in the game.**

- An inverted hull: back faces only, pushed out along the smoothed normal from TANGENT.
- Width = vertex colour alpha × a width value, scaled by distance and field of view and clamped. It is pushed slightly away from the camera so inner lines hide.
- Colour per material ID, or from LUT row 2.
- The face hides lip and cheek lines unless seen from the side, using vertex colour G and B.

Sources: [S24] -program.hlsl lines 99 to 219 and 1175 to 1209; [S25] CharOutline.hlsl lines 62 to 106. **verified** as rebuild code.

**Eyes through hair.** The face writes an eye stencil value. The hair is drawn normally where the stencil is not set, and again, see-through, where it is. The see-through alpha grows as the head turns. Both rebuilds use the same angle constants, 0.658 = 1 − cos 70° and 0.293 = 1 − cos 45° [S24][S25] **verified**. That they match the game is **reported**: they were reached independently but are not proven.

**Genshin, where it differs** (HoyoToon's Genshin shader, same commit [S24], **verified**):

- 5 material IDs chosen by alpha ranges, not 8.
- One ramp image with day and night halves (10 rows).
- A hard-step highlight.
- A metal path through a sphere texture (matcap).
- The face map's B channel scales outline width.

So a Genshin shader (like nahida-render) has the same structure. The ramp row maths, ID decoding and highlight differ.

### 2.2 Open-source Godot 4 toon shaders (question 2)

I cloned and read every candidate below. The shaders were not run, except my own (section 2.3). "Compiles on 4.8" is a reading against the 4.8 token list: the Godot 3 hints `hint_albedo` and `hint_color` are gone, `source_color` replaces them [S11] **verified**.

| Shader (commit, date) | Licence | Godot | What it has for the HSR look | Verdict |
|---|---|---|---|---|
| **DearIcer/nahida-render** (`088488a`, 2026-07-29) [S31] | **none** (no licence file: all rights reserved) | 4.7 | The most complete port: Genshin ramp rows by material ID, light map, face SDF, highlight and metal, emission, fresnel rim plus a separate depth-rim pass, inverted hull from smoothed normals in `CUSTOM0` with vertex-colour width and per-ID colours, brows through hair, compositor bloom | **Best reference to read, not to copy.** Its source, kaze-mio's Unity project, is MIT [S32] **reported**. Its hull uses `CUSTOM0`, which **breaks on skinned meshes** (section 2.3). All lighting is done in `fragment()` from one global light direction, so no shadows from other objects |
| **evident0/Godot_StarRail_Shader_Demo** (`1cc249d`, 2025-08-21) [S33] | MIT | 4.4 | `light()`-based two-tone shading (no ramp), light map read, face shadow map, screen-space contact shadows, screen-space edge outline | Good MIT reference for the face SDF in `light()`. Reads the depth texture, so the whole body becomes a transparent-pass material (section 2.5). No ramp, rim or hull |
| **evident0/Face_Toon_Shader** (`bb2a3bf`, 2025-07-16) [S34] | MIT | 4.4 | Face SDF plus a GDScript that feeds head forward and right each frame | Small, clean MIT building block for the face |
| **eldskald/godot4-cel-shader** (`8129cec`, 2025-11-04) [S35] | MIT | 4.5 | Ramp from one global texture, `light()` with shadows, toon highlight, fresnel rim, many optional modules, clip-space hull outline as next pass | Best-maintained general cel shader. No light map, face SDF, per-material ramp rows or vertex-colour width. Good skeleton to learn from |
| **V-Sekai/Godot-MToon-Shader** (`7aaabd2`, 2026-07-08) [S36] | MIT | 4.x | VRM's MToon model: shade colour, rim, matcap, emission, outline width modes | Mature, but a different shading model. Good outline and rim reference |
| **dmlary stencil outline** (`fe0482e`, 2025-09-19) [S37] | MIT | 4.5 | Compositor effect: stencil mask plus jump-flood wide outline | For selection or glow outlines, not the HSR ink line |
| **pink-arcana distance-field outlines** (`815fe19`, 2024-07-26) [S38] | MIT (code) | 4.3 | Jump-flood outlines as a compositor effect | Same as above |
| albanogiovanni/godot-anime-sdf-shader (`28d2703`) [S39] | MIT | 4.x | Face "SDF" with no head direction (breaks when the character turns), usable hull outline | Hull shader only |
| lrplrplrp/Godot-ToonShader (`59f9b10`) [S40] | MIT | 4.6 | Copy of evident0's face code, two-tone shading | Nothing over evident0 |
| CaptainProton42/FlexibleToonShaderGD (`dacf9a4`, 2021) [S41]; nekotogd BoTW (`b834647`, 2022) [S42] | MIT; CC0 | **3.x** | Bands, rim | Do not compile on 4.x |
| Gartchen/Godot_ZZZToonshader (`bb43a6d`) [S43]; frankschoeman ComicShader (`d8b86b3`) [S45] | none | 4.7 | ZZZ importer / comic look | No licence; not HSR |
| hiinaspace/liltoon-godot (`4c3c5ed`) [S44] | MIT | 4.6 | lilToon port, alpha quality, no emission | Not HSR |

godotshaders.com has only fragments of this. The "Genshin" entry is Godot 3 code; the Godot 4 entries are copies of evident0's work or simple two-tone shaders [S46] **reported** (page text read through a summariser).

**Unity HSR shaders whose code could be ported** (none are Godot):

| Shader | Licence | Notes |
|---|---|---|
| HoyoToon [S24] | GPL-3.0 | Most complete HSR rebuild, with LUT support |
| StarRailNPRShader [S25] | GPL-3.0-or-later | Cleanest code, with the face and hair stencil passes |
| Gaolingx/HonkaiStarRailToonShader (`c9b9f8d`, 2025-05-28) [S29] | says MIT | **Not a clean MIT source.** Several of its files carry StarRailNPRShader's GPL header, and its README says to install StarRailNPRShader as a required package **verified** |
| entropy622/Unity-URP-Shader-For-Starrail-Characters (`f33aed0`, 2026-05-06) [S30] | MIT | Shaders ship inside `.unitypackage` files, not as readable source. Not inspected |

**Verdict.** No Godot shader implements the HSR model: ramp rows by material ID, light map AO and highlight, face SDF, and a hull outline with vertex-colour width and smoothed normals that survive skinning. The closest, nahida-render, has no licence, targets Genshin and uses the outline channel that breaks on skinned meshes. The full HSR maths exists only in GPL Unity code.

Copying GPL code into this public repo would make those files GPL. The brief puts licences out of scope for borrowed characters, but code is a separate choice for the owner. Writing our own avoids the question, and it is small: Appendix A is about 200 lines **guess** on effort. So the base is **our own clean-room shaders**. "Clean-room" means written from the maths in section 2.1, not copied from any file. Use eldskald's and evident0's MIT code as Godot structure references, and the GPL rebuilds only to read the maths.

### 2.3 Outline techniques in Godot 4.8 compared (question 3)

What I ran in Godot 4.8 (scratch project, made-up meshes and textures, 2026-12-14) **verified**:

- **Hard normals break the hull.** On a cube, an outline pushed along `NORMAL` splits open at every corner. Pushed along a smoothed normal stored in `TANGENT`, it is closed.
- **`TANGENT` survives skinning; `CUSTOM0` does not.** I bent a 2-bone cylinder by 90°:
  - The `TANGENT` outline follows the bend.
  - The `CUSTOM0` outline is wrong on the bent half: missing on one side, with a stray line across the middle. Godot skins only vertex, normal and tangent [S13].
  - So the smoothed normal must go in `TANGENT`, as in HSR, or be stored relative to the surface and rebuilt with the skinned normal and tangent.
- **The cost doubles, shadow pass included.** Ten skinned cylinders with one shadowed sun:

| Setup | Draw calls | Triangles | Of which shadow draws | Shadow triangles |
|---|---|---|---|---|
| Toon body only | 40 | 71,680 | 30 | 53,760 |
| + outline as `next_pass` | 80 | 143,360 | 60 | 107,520 |
| + outline + see-through overlay (like our hit flash) | 90 | 215,040 | 60 | 161,280 |
| Outline as `material_overlay` instead | 80 | 143,360 | 60 | 107,520 |
| Outline that collapses to the body in shadow maps | 80 | 143,360 | 60 | 107,520 |

  - The hull pass is also drawn into the shadow map, even with `shadows_disabled`, which only stops it *receiving* shadows. That doubles the shadow cost too.
  - The collapse variant (`if (PROJECTION_MATRIX[3][3] == 1.0) width = 0;`, true only for orthographic projections, which here means the sun's shadow map) stops the fat hull from widening the shadow. It does not save draws. I did not check how its shadow looks.
  - Brief 04 measured 37 draws for 9 characters plus 92 shadow draws [S8]. Doubling the character part is small on a desktop GPU **guess**: the absolute numbers stay in the hundreds.
- **The stencil Outline preset works, but only around the silhouette.**
  - What it is: `StandardMaterial3D.stencil_mode = Outline` is a grow hull masked by stencil (`material.cpp` lines 3209 to 3221 [S12]).
  - What it draws: in 4.8 it drew a clean outer silhouette with no inner lines.
  - Why that misses: HSR keeps inner lines (sleeves over the body, hair over the face).
  - Limits: it exists only on `BaseMaterial3D`, draws in the transparent pass and is marked experimental [S20].
- **Stencil eyes through hair work in 4.8.** An eye writing stencil 2, opaque hair writing 4, and an eye `next_pass` with `stencil_mode read, compare_equal, 4;` drawn see-through: the eye shows through the hair.
  - The docs spell the write-when-depth-fails option `write_if_depth_fail`, but the 4.8 parser only accepts `write_depth_fail` [S10][S19] **verified**.
  - Stencil can only be read in the transparent pass [S19] **verified**.

| Option | What it gives us | Cost | Artefacts / risk |
|---|---|---|---|
| **A. Inverted hull, own shader as `next_pass`** (width in pixels, × `COLOR.a`, smoothed normal from `TANGENT`, colour per material ID) | The HSR line: inner lines, per-material colour, artist-controlled width (0 = none, for thin hair tips) | ×2 draws and triangles for characters, shadow pass included (measured) | Needs smoothed normals baked into `TANGENT` and kept vertex colours. Gaps at hard edges without them. Thin hair strands: the line can be thicker than the strand unless `COLOR.a` thins it there. Lines can poke through near surfaces, which a small push away from the camera fixes. Shadows widen unless collapsed |
| B. `BaseMaterial3D` "grow" + next pass, or `Mesh.create_outline()` [S20] | Quick test outline with no code | Same as A | Grows along the real normals (gaps at hard edges), width in metres (changes with distance), one colour. `create_outline` makes a separate mesh, which I did not check with skinning **guess**: it likely would not follow bones |
| C. Stencil "Outline" preset (4.5+) | Clean silhouette, no self-overlap | Same as A, but in the transparent pass | Silhouette only, `BaseMaterial3D` only, experimental. Not the HSR look |
| D. Compositor screen-space edges (depth / normal / jump flood) [S21][S37][S38] | Even width at any distance, no mesh prep | One full-screen compute pass (cost not measured here) | No per-material colour or width without an extra ID buffer. Picks up the stage unless masked. Inner hair lines are hard to control. `CompositorEffect` is experimental. Hard to make look like HSR |

**Pick A**, because it is the only option that gives HSR's line (inner lines, per-material colour, width painted per vertex). Our test shader is in Appendix A. Keep D in mind later for a wide glow line on the active character, which is a selection effect, not the ink line.

### 2.4 One shader set across a character's materials, chosen by the skin (question 4)

Facts this design rests on (Godot 4.8, **verified** [S10][S19] and by test):

- `light()` can write `DIFFUSE_LIGHT` and `SPECULAR_LIGHT` and read `ATTENUATION`, so cast shadows arrive as the ramp's dark colour, not black. It also reads `LIGHT_IS_DIRECTIONAL` and `LIGHT_COLOR` (which includes π). Varyings carry values from `fragment()` into `light()`.
- **Instance uniforms** (`instance uniform`, set with `GeometryInstance3D.set_instance_shader_parameter`) give each character its own value without copying the material. The limits are 16 per shader and no textures. My face test read them inside `light()`.
- **Global uniforms** (`global uniform`) hold one value for the whole scene, good for the stage's rim direction and colour.
- Welt's meshes are named `Body`, `Face`, `Face_Mask` and `Hair`, and their materials are named after the colour textures [S5] **verified**. So surfaces can be matched by mesh name.

Design (a plan, not built):

```gdscript
# game/content_types/toon_preset.gd  (new)
class_name ToonPreset extends Resource
## How one skin is shaded. Picked by SkinData.toon_preset; null keeps today's materials.
@export var surfaces: Array[ToonSurface] = []   # one per mesh / material of the character
@export var head_bone: StringName                # for the face shadow
@export var head_forward_axis := Vector3(0, 1, 0)   # HSR head bones are rotated: forward is +Y
@export var head_right_axis := Vector3(0, 0, -1)
@export var outline_width_px := 1.5
@export var warm_amount := 1.0                   # 1 warm ramp, 0 cool ramp

# game/content_types/toon_surface.gd  (new)
class_name ToonSurface extends Resource
@export var mesh_name: String                    # "Body", "Hair", "Face", "Face_Mask"
@export_enum("Body", "Hair", "Face") var kind := 0
@export var base: Texture2D
@export var light_map: Texture2D
@export var ramp_warm: Texture2D
@export var ramp_cool: Texture2D
@export var material_lut: Texture2D              # optional
@export var face_map: Texture2D                  # face only
@export var outline_colors: PackedColorArray     # 8, by material ID (empty = one colour)
@export var params: Dictionary = {}              # any other uniform by name, e.g. {"spec_intensity": 0.4}
```

How it is applied:

1. `SkinData` gets `@export var toon_preset: ToonPreset`. That keeps the data in `.tres` files, as the project rule asks.
2. `combatant_view._setup_model` builds one `ShaderMaterial` per surface the first time a preset is used. It caches them in a dictionary keyed by preset, so two Welts share materials. Then it calls `MeshInstance3D.set_surface_override_material(i, mat)`, and sets the outline material as that material's `next_pass`.
3. Per-character values go through instance uniforms, not material copies:
   - the face's `head_forward` and `head_right`, set every frame from `Skeleton3D.get_bone_global_pose(head)` and the skeleton's global transform;
   - a `tint` colour and strength, replacing `tint_model`'s material copies;
   - optionally a per-character `warm_amount`.
4. `stage_builder.gd` writes the stage's rim colour, energy and direction, and its ambient colour, into global uniforms (`toon_rim_dir`, `toon_rim_color`, `toon_ambient`). It keeps the RimLight off the characters by giving them their own visual layer and leaving that layer out of the RimLight's `light_cull_mask` (a standard `Light3D` property; I did not test it here). The toon shader then draws the rim itself, from the same `StageData` numbers, so a stage still sets its rim in its `.tres`. Global uniforms must be declared in `project.godot` under `[shader_globals]`, or added at start with `RenderingServer.global_shader_parameter_add` [S19] **verified**.
5. The hit-flash overlay stays as it is. It adds one see-through pass per mesh; that is the "+ overlay" row in section 2.3.

A tool can fill the preset. Once `exportMaterials` writes each material's settings as JSON (brief 01, option E [S7]), a small script can map texture roles (`_LightMap`, `_DiffuseRampMultiTex`, `_FaceMap`…) into a `ToonPreset.tres`. The JSON format is not known yet **guess**, so the first preset can be made by hand.

One open check: whether instance uniforms also work inside a `next_pass` material **guess**. The design does not need it, because the outline takes no per-instance values.

### 2.5 Import settings for ramp, LUT and light map (question 5)

Facts (Godot 4.8 source, **verified** [S15][S16][S17]):

- **"Detect 3D" changes the texture behind your back.** A new PNG imports as Lossless with no mipmaps, but `detect_3d/compress_to = 1`. The first time any 3D material uses it, including a `ShaderMaterial`, the editor re-imports it as VRAM Compressed **with mipmaps on** (`resource_importer_texture.cpp` lines 125 to 170; `material_storage.cpp` line 1005). Our Welt `.import` files are in this state [S5]. Brief 04 noted the same [S8].
- **VRAM Compressed** means S3TC/BC (BC3 for RGBA) on desktop. With `compress/high_quality` on, it means BPTC (BC7).
- **"Fix Alpha Border" rewrites colour under low alpha.** It is on by default for these presets (line 288). `Image::fix_alpha_edges` (`image.cpp` lines 4490 to 4552) replaces the RGB of every pixel with alpha below 20/255 by the nearest pixel with more alpha, within 4 pixels. In a light map, alpha is the material ID, and ID 0 covers alpha 0 to 31/255. So every ID-0 pixel with alpha under 20 that lies within 4 pixels of another material would get that material's highlight mask, AO and highlight shape: a wrong band along ID-0 borders.
  - For Welt's existing colour textures it barely matters today. The body and hair have alpha 224 or more everywhere. The face is 99.3% alpha below 20, but only 1,816 pixels (0.17%) sit near opaque ones and would change. Measured on the committed PNGs.
- **Filter and repeat come from the shader.** For a `ShaderMaterial`, the uniform's hint sets filtering and wrapping (`filter_nearest`, `repeat_disable`…), not the import. `source_color` makes the shader read the sRGB view (`material_storage.cpp` lines 992 to 1000).

Measured in Godot 4.8 (made-up 256×256 light map, alpha = 8 IDs, random RGB, 2026-12-14) **verified**:

| Compression of the light map | Pixels that read a wrong material ID (of 65,536) | Max alpha error |
|---|---|---|
| Lossless / VRAM Uncompressed | 0 | 0 |
| VRAM Compressed (S3TC / BC3, the default) | 0 (IDs at band centres and at band edges) | not recorded |
| VRAM Compressed with "high quality" (BPTC / BC7) | **1,696** (centres), **2,612** (edges) | 0.133 |

Settings to use (filter, repeat and sRGB live in the shader uniform; the rest in the `.import` file):

| Texture | Import: compress | Mipmaps | Detect 3D | Fix alpha border | Shader uniform hint |
|---|---|---|---|---|---|
| Base colour (alpha = emission mask) | VRAM Compressed (BC3) is fine for size, as brief 04 suggests | on | either | **off** (alpha is data) | `source_color`, linear mipmap filter |
| Light map | **Lossless**, or VRAM Compressed without "high quality" (never BC7) | on is fine for R/G/B; read the ID with a nearest sample | **off** (0) | **off** | no `source_color` |
| Ramps (warm, cool) | **Lossless** (small: 256×16 is about 16 KB) | **off** | **off** | **off** | `source_color, filter_linear, repeat_disable` |
| Material LUT (8×8) | **Lossless** | **off** | **off** | **off** | no `source_color`, `filter_nearest`, read with `texelFetch` |
| Face map | Lossless | **off** | **off** | **off** | no `source_color`, `filter_linear, repeat_disable` |

Other notes:

- **Row flip.** Unity's V = 0 is the bottom of an image and Godot's UV.y = 0 is the top. So the ramp row is `1 − (ID + 0.5) / rows`, and the LUT row for `texelFetch` is `7 − row`. Appendix A does both. Check this once against a real LUT **guess** (convention-based; no real LUT tested).
- **Vertex colours** come through glTF as raw numbers, with no sRGB conversion (`gltf_document.cpp` lines 1637 to 1638) [S14] **verified**. nahida-render applies `pow(x, 1/2.2)` to them [S31], which suggests some route converts them. For the FBX route (brief 01's option C), I did not check. Compare one known AO value after import before trusting `COLOR.r`.
- **Memory.** A 2048² RGBA texture is 16 MiB uncompressed (about 21 MiB with mipmaps) and 4 MiB as BC3 (arithmetic). Welt's colour textures are 1024², so a light map of the same size is about 4 MiB uncompressed **guess** (that light maps match the colour size).

### 2.6 What the shading pieces cost (for the plan)

- **Depth rim (the game's rim).** Reading the depth texture makes Godot treat the whole material as see-through (`scene_shader_forward_clustered.cpp` lines 255 to 256: screen, depth or normal reads set `has_read_screen_alpha`) [S18] **verified**. So the body loses the depth prepass and gets sorted. nahida-render puts its depth rim in a separate additive pass for this reason [S31]. Plan: start with a fresnel rim from the stage direction (in Appendix A, tested). Add a depth rim only as an extra pass if the fresnel rim looks wrong.
- **Engine ambient.** It is switched off in the toon shader (`ambient_light_disabled`) so shadows stay flat colour. The stage ambient comes back as a uniform.

---

## 3. Recommendation

**Build our own three-shader set (Appendix A), driven by a `ToonPreset` resource on the skin. First fix the data pipeline so the textures, vertex colours and smoothed normals reach Godot.**

Why:

1. **No base exists.** No Godot shader does the HSR model, and the best port has no licence and uses an outline channel that breaks with skinning (section 2.2).
2. **The engine supports what we need.** `light()` lets cast shadows land as ramp colours. Instance uniforms feed the face from the head bone without copying materials. Stencil allows eyes through hair. All of these were tested in 4.8 (sections 2.3 and 2.4).
3. **It fits the project's rules.** Everything is GDScript, plain resources and `.tres` data, so a skin can switch looks in data.

What to try first: stages 0 and 1 below, about 2 hours plus one evening.

---

## 4. Staged plan

Times are my estimates for the owner working with Claude Code. The "gain" column is my judgement of how much closer each stage gets to HSR **guess**, at the battle camera, where brief 04 found a character is about 250 pixels tall [S8].

| Stage | What | Time | Visual gain |
|---|---|---|---|
| **0. Get the data** | In AnimeStudio set `exportMaterials` to true and export Welt again with every texture (light map, both ramps, face map, LUT if present) (brief 01 option E [S7]). In `apply_textures.py` keep `COLOR_0`; the brown tint only happens with Godot's own material. Check in a scratch scene that the imported mesh has colours, and whether the game's TANGENT already holds smoothed normals. To check, compare TANGENT with NORMAL: smoothed normals point almost the same way as the normal (dot above 0.9), real tangents are at right angles to it (dot near 0). Brief 01 says AnimeStudio flips tangent X [S7]; flip it back. Set the import options of section 2.5 | ~2 h | none by itself; it unblocks everything |
| **1. Minimum toon look (one evening)** | Body/hair shader from Appendix A on Welt's Body and Hair, light map, warm ramp, highlight, emission. Leave the face on the body shader for now. Make the `ToonPreset` by hand. Exclude Welt from the RimLight and use the shader's fresnel rim with the stage's rim colour | 3 to 4 h | **largest**: flat, coloured shadows in HSR's palette, highlights on metal and hair, glow on emissive parts. Most of "looks like HSR, not like a game model" |
| **2. Face shadow** | Face shader with the face map. A small script sets `head_forward` and `head_right` from the head bone every frame; find the axes once by turning the head in a test scene. Face_Mask mesh on the face shader | 2 to 3 h | **large in close-ups** (ultimates, camera punch-ins): the clean drawn nose and cheek shadow is the most recognisable anime-face cue. Small at the normal battle distance |
| **3. Outline** | Outline shader as `next_pass` of every toon material, `TANGENT` normal, width × `COLOR.a`, colour per material ID or LUT row 2. If TANGENT is not already smoothed, bake it in the pipeline: average normals over vertices at the same position, then write them into TANGENT. Collapse it in shadow maps | 3 to 5 h | **large at battle distance**: a 1 to 2 pixel ink line separates the character from the dark obsidian stage. Pairs with the rim light the art target asks for [S9] |
| **4. Polish** | Each item is about 1 to 4 h | 1 to 3 days in all | each is smaller; together they close the gap |

Stage 4's items:

1. Move tint and per-character values to instance uniforms, and wire `ToonPreset` into `SkinData` and `combatant_view`.
2. Set the stage's rim and ambient through global uniforms.
3. Read highlight, outline and bloom values from the material LUT.
4. Add a bloom push per material.
5. Add eyes and brows through hair with stencil.
6. Add the nose line and the expression map (blush).
7. Add rim shadow.
8. Add a depth rim as a separate pass, if the fresnel rim is not enough.
9. Add a warm or cool ramp switch for ultimates, matching the art target's "theatrical ultimate dimming" [S9].

Check after each stage with the invisible capture route (`tools/screenshot.sh`): one close-up and one battle-distance shot.

---

## 5. What I could not verify or test

- **No real HSR textures or meshes were rendered.** The repo has none, and the coordinator asked me not to add any. Every test used made-up textures on simple meshes, on a software renderer. So nothing here says how close the result looks to HSR, and GPU timings were not measured. Draw and triangle counts were measured.
- **How exact the rebuilds' constants are**: the ramp remap (0.85/0.15 vs 0.75/0.25), the LUT rows and scales, and what drives the warm/cool switch in the game.
- **Whether game meshes already carry smoothed normals in `TANGENT`.** HoyoToon's comment says so, but both rebuilds also bake their own.
- **Vertex colour colour space** on the FBX route, and AnimeStudio's tangent sign after Godot's FBX import.
- **The visual effect of the shadow-collapse outline variant**, and whether instance uniforms work in a `next_pass`.
- **`Light3D.light_cull_mask`** for keeping the RimLight off the characters: standard property, not tested here.
- **First-party HSR talks**: none found. The GDC 2021 Genshin talk [S28] was checked by abstract only.
- **Repos only read, not run**: none of the candidate shaders in section 2.2 was run. Their star counts and some licences came from the GitHub search API. entropy622's shaders are inside `.unitypackage` files and were not opened.

---

## Appendix A · Scratch shaders tested in Godot 4.8

Written for this research from the maths in section 2.1, not copied from any repo. They compiled and rendered in Godot 4.8-stable on 2026-12-14 [S47].

What the test showed:

- The ramp shading with cast shadows works.
- Cool and warm ramps differ.
- The face terminator sweeps and mirrors correctly over head turns of −80° to +80°.
- The outline is closed and follows a skinned bend.

The LUT branch compiled but was not checked against real data. They are starting points, not game code.

`toon_body.gdshader` (body, hair, clothes):

```glsl
shader_type spatial;
render_mode ambient_light_disabled, cull_back;

uniform sampler2D base_tex : source_color, filter_linear_mipmap, hint_default_white; // rgb colour, a = emission mask
uniform sampler2D light_map : filter_linear_mipmap, hint_default_white;              // r spec mask, g AO, b spec threshold, a material id
uniform sampler2D ramp_warm : source_color, filter_linear, repeat_disable;
uniform sampler2D ramp_cool : source_color, filter_linear, repeat_disable;
uniform sampler2D material_lut : filter_nearest, repeat_disable;                     // 8x8

uniform bool single_material = false;        // hair: one material (2 rows)
uniform float warm_amount : hint_range(0.0, 1.0) = 1.0;
uniform float ramp_scale = 0.85;             // HoyoToon 0.85/0.15, StarRailNPR 0.75/0.25
uniform float ramp_offset = 0.15;
uniform float vertex_ao_amount : hint_range(0.0, 1.0) = 1.0; // AO x vertex colour red
uniform float shadow_receive : hint_range(0.0, 1.0) = 1.0;
uniform vec3 ambient_floor = vec3(0.0);      // flat extra light, since engine ambient is off
uniform bool use_lut = false;
uniform vec3 lut_spec_scale = vec3(10.0, 2.0, 2.0); // HoyoToon's scale for LUT row 1; it calls this "not accurate"
uniform vec4 spec_color : source_color = vec4(1.0);
uniform float spec_shininess = 10.0;
uniform float spec_roughness = 0.02;
uniform float spec_intensity = 0.5;
uniform float emission_threshold : hint_range(0.0, 1.0) = 0.5;
uniform float emission_strength = 0.0;
uniform vec4 emission_tint : source_color = vec4(1.0);
uniform float bloom_boost = 0.0;
global uniform vec3 toon_rim_dir;            // world direction the stage rim light comes FROM
global uniform vec4 toon_rim_color;          // rgb, a = strength
uniform float rim_width : hint_range(0.0, 1.0) = 0.35;
uniform float rim_softness : hint_range(0.001, 0.5) = 0.05;

varying flat int v_id;
varying float v_ao;
varying float v_spec_mask;
varying float v_spec_thr;

vec2 ramp_uv(float u, int id) {
	float rows = single_material ? 1.0 : 8.0;
	float v_unity = (float(id) + 0.5) / rows;
	return vec2(clamp(u, 0.0, 1.0), 1.0 - v_unity);   // Unity v=0 is the bottom row
}

vec4 lut(int id, int row) {
	return texelFetch(material_lut, ivec2(id, 7 - row), 0);
}

void fragment() {
	vec4 base = texture(base_tex, UV);
	vec4 lm = texture(light_map, UV);
	ALBEDO = base.rgb;
	v_id = single_material ? 0 : clamp(int(floor(lm.a * 8.0)), 0, 7);
	v_ao = lm.g * mix(1.0, COLOR.r, vertex_ao_amount);
	v_spec_mask = lm.r;
	v_spec_thr = lm.b;

	vec3 emit = vec3(0.0);
	if (base.a > emission_threshold && emission_strength > 0.0) {
		float e = (base.a - emission_threshold) / max(0.001, 1.0 - emission_threshold);
		emit += base.rgb * e * emission_strength * emission_tint.rgb;
	}
	vec3 rim_dir_view = normalize((VIEW_MATRIX * vec4(toon_rim_dir, 0.0)).xyz);
	float fres = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float band = smoothstep(1.0 - rim_width - rim_softness, 1.0 - rim_width + rim_softness, fres);
	float side = clamp(dot(NORMAL, rim_dir_view) * 2.0 + 0.5, 0.0, 1.0);
	emit += toon_rim_color.rgb * toon_rim_color.a * band * side * lm.r;
	emit += base.rgb * ambient_floor;
	EMISSION = emit * (1.0 + bloom_boost);
}

void light() {
	float hl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float shadow = mix(1.0, ATTENUATION, shadow_receive);
	float u = min(1.0, 4.0 * hl * v_ao * shadow);
	u = max(0.001, u) * ramp_scale + ramp_offset;
	if (v_ao < 0.05) { u = 0.0; }
	if (v_ao > 0.95) { u = 1.0; }
	if (LIGHT_IS_DIRECTIONAL) {
		vec2 ruv = ramp_uv(u, v_id);
		vec3 ramp = mix(texture(ramp_cool, ruv).rgb, texture(ramp_warm, ruv).rgb, warm_amount);
		DIFFUSE_LIGHT += ramp * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += smoothstep(0.5, 1.0, u) * ATTENUATION * LIGHT_COLOR / PI;
	}
	vec3 sc = spec_color.rgb;
	float shin = spec_shininess;
	float rough = spec_roughness;
	float inten = spec_intensity;
	if (use_lut) {
		sc = lut(v_id, 0).rgb;
		vec3 sv = lut(v_id, 1).rgb;
		shin = sv.x * lut_spec_scale.x;
		rough = sv.y * lut_spec_scale.y;
		inten = sv.z * lut_spec_scale.z;
	}
	vec3 h = normalize(VIEW + LIGHT);
	float s = pow(max(dot(NORMAL, h), 0.01), shin) * shadow;
	float t = 1.0 - v_spec_thr;
	float r = max(rough, 0.001);
	float spec = smoothstep(t - r, t + r, s) * v_spec_mask * inten;
	SPECULAR_LIGHT += sc * ALBEDO * spec * LIGHT_COLOR / PI;
}
```

Note for a fallback: without a light map, `hint_default_white` gives AO = 1, which counts as "always lit". Give characters without a light map a flat texture with G = 0.5 instead.

`toon_face.gdshader`:

```glsl
shader_type spatial;
render_mode ambient_light_disabled, cull_back;

uniform sampler2D base_tex : source_color, filter_linear_mipmap, hint_default_white;
uniform sampler2D face_map : filter_linear, repeat_disable; // a = SDF threshold (linear data)
uniform vec4 shadow_color : source_color = vec4(0.75, 0.62, 0.66, 1.0);
uniform float softness : hint_range(0.0, 0.2) = 0.01;
uniform bool flip_convention = false;  // the two rebuilds mirror on opposite sides
uniform vec3 ambient_floor = vec3(0.0);
instance uniform vec3 head_forward = vec3(0.0, 0.0, 1.0); // set every frame from the head bone
instance uniform vec3 head_right = vec3(1.0, 0.0, 0.0);

void fragment() {
	vec4 base = texture(base_tex, UV);
	ALBEDO = base.rgb;
	EMISSION = base.rgb * ambient_floor;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 L = normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz); // world space
		vec3 f = normalize(head_forward);
		vec3 r = normalize(head_right);
		vec3 up = normalize(cross(f, r));
		vec3 lp = normalize(L - dot(L, up) * up + vec3(1e-5));
		bool right_side = dot(lp, r) > 0.0;
		if (flip_convention) { right_side = !right_side; }
		vec2 fuv = right_side ? vec2(1.0 - UV.x, UV.y) : UV;
		float thr = texture(face_map, fuv).a;
		float fdl = dot(f, lp) * 0.5 + 0.5;
		float lit = smoothstep(1.0 - thr - softness, 1.0 - thr + softness, fdl) * ATTENUATION;
		DIFFUSE_LIGHT += mix(shadow_color.rgb, vec3(1.0), lit) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += 0.5 * ATTENUATION * LIGHT_COLOR / PI;
	}
}
```

`toon_outline.gdshader` (set as `next_pass` of each toon material):

```glsl
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform int normal_source = 1;            // 0 NORMAL, 1 TANGENT (smoothed normal, like HSR), 2 CUSTOM0 (breaks when skinned)
uniform float width_px = 2.0;             // width in pixels at ref_distance
uniform float ref_distance = 4.0;
uniform vec2 width_clamp = vec2(0.5, 1.5);
uniform float z_push = 0.0;               // metres away from the camera, hides inner lines
uniform vec4 outline_color : source_color = vec4(0.05, 0.03, 0.05, 1.0);
uniform sampler2D light_map : filter_nearest, hint_default_white;
uniform vec4 colors_by_id[8];             // per material id; alpha 0 = use outline_color

void vertex() {
	vec3 n = NORMAL;
	if (normal_source == 1) { n = TANGENT; }
	if (normal_source == 2) { n = CUSTOM0.xyz; }
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 view_n = normalize((MODELVIEW_MATRIX * vec4(n, 0.0)).xyz);
	view_pos.z -= z_push;
	vec4 clip = PROJECTION_MATRIX * view_pos;
	vec2 dir = normalize((PROJECTION_MATRIX * vec4(view_n, 0.0)).xy + vec2(1e-6));
	float dist_scale = clamp(ref_distance / max(-view_pos.z, 0.01), width_clamp.x, width_clamp.y);
	float w = width_px * dist_scale * COLOR.a;  // vertex colour alpha = width (HSR)
	// Optional: no fat hull in the sun's shadow map (orthographic). Only valid with a perspective game camera.
	// if (PROJECTION_MATRIX[3][3] == 1.0) { w = 0.0; }
	clip.xy += dir * w * 2.0 / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}

void fragment() {
	int id = clamp(int(floor(texture(light_map, UV).a * 8.0)), 0, 7);
	vec4 c = colors_by_id[id];
	ALBEDO = c.a > 0.0 ? c.rgb : outline_color.rgb;
}
```

Eyes through hair (stage 4), as tested:

- **Eye material:** `stencil_mode write, compare_always, 2;`.
- **Hair material:** `stencil_mode write, compare_always, 4;`.
- **Eye `next_pass`:** see-through, with `render_mode depth_test_disabled;` and `stencil_mode read, compare_equal, 4;` and `ALPHA` about 0.5.
- **Later:** drive the alpha from the head angle with the 70° and 45° constants in section 2.1.

---

## Sources

All read or run on 2026-12-14.

Our repo (`main` at `a1ad0d1`; game code as at `22daed5`):

- [S1] Brief: `docs/research/06-toon-shader-and-hsr-look.md`.
- [S2] `game/battle/combatant_view.gd` (`_setup_model`, lines 99 to 125; overlay use, lines 602 to 626).
- [S3] `game/battle/stage_builder.gd` (lines 8 to 57); `content/stages/marsh.tres` (rim lines 583 to 585).
- [S4] `game/content_types/skin_data.gd`; `content/skins/welt_default.tres`.
- [S5] `tools/pipeline/apply_textures.py` (lines 86 to 96); `assets/characters/welt/` (`welt.glb` JSON read directly; the `*_Color.png.import` files; alpha measured on the PNGs).
- [S6] `.claude/skills/hsr-character-import/SKILL.md` ("Not covered yet", lines 116 to 121).
- [S7] `docs/research/results/01-extract-models-and-animations.md` (commit `bb6e151`): losses L2 and L3, options C and E, AnimeStudio tangent X flip.
- [S8] `docs/research/results/04-godot-import-quality-and-cost.md` (commit `21c13a4`): draw and shadow counts, texture compression, character size on screen.
- [S9] `docs/art/target.md`.

Godot 4.8-stable source, tag `4.8-stable`, commit `6b1d9928daae3867beddb1110a99468b4b09cf34` (https://github.com/godotengine/godot/tree/4.8-stable):

- [S10] `servers/rendering/shader_types.cpp`: spatial `light()` built-ins (about lines 196 to 240), render modes, and `stencil_mode` tokens (lines 264 to 267).
- [S11] `servers/rendering/shader_language.cpp`: hint token table (`source_color`, no `hint_albedo`; about line 380).
- [S12] `scene/resources/material.cpp`: `grow`, and the stencil Outline preset (lines 3209 to 3221).
- [S13] `servers/rendering/renderer_rd/storage_rd/mesh_storage.cpp` (`update_mesh_instances`, lines 1179 to 1283); `servers/rendering/renderer_rd/shaders/skeleton.glsl` (lines 289 to 291).
- [S14] `modules/gltf/gltf_document.cpp`: vertex colour flag (lines 1464 to 1473), custom attributes (lines 1576 to 1634), raw colour decode (lines 1637 to 1638), tangent generation (line 1763).
- [S15] `editor/import/resource_importer_texture.cpp`: detect 3D (lines 125 to 170), fix alpha border default (line 288), high quality = BPTC (lines 739 to 963).
- [S16] `core/io/image.cpp`: `fix_alpha_edges` (lines 4490 to 4552).
- [S17] `servers/rendering/renderer_rd/storage_rd/material_storage.cpp`: sRGB view for `source_color` (lines 992 to 1000), 3D-use import callback (line 1005).
- [S18] `servers/rendering/renderer_rd/forward_clustered/scene_shader_forward_clustered.cpp`: depth/screen reads force alpha (lines 255 to 256); stencil wiring (lines 158 to 170).
- [S19] Godot docs (`godot-docs` master, published at https://docs.godotengine.org/en/latest/): `tutorials/shaders/shader_reference/spatial_shader.rst` (stencil section, lines 103 to 138, `write_if_depth_fail` spelling); `tutorials/shaders/shader_reference/shading_language.rst` (varyings line 761, instance uniforms lines 1086 to 1179, global uniforms).
- [S20] Godot docs: `classes/class_basematerial3d.rst` (grow, stencil properties, Experimental); `tutorials/3d/standard_material_3d.rst` (grow outline recipe, lines 733 to 742; stencil in the transparent pass, lines 857 to 859); `classes/class_mesh.rst` (`create_outline`, lines 851 to 857).
- [S21] Godot docs: `tutorials/rendering/compositor.rst`; `classes/class_compositoreffect.rst` (Experimental).
- [S22] Stencil PR: https://github.com/godotengine/godot/pull/80710 (merged 2025-06-11); release notes https://godotengine.org/releases/4.5/.
- [S23] Godot 4.8-stable Linux build used for tests: https://github.com/godotengine/godot/releases/tag/4.8-stable (`Godot_v4.8-stable_linux.x86_64.zip`; SHA-512 matched the release's `SHA512-SUMS.txt`).

HSR and Genshin shading references:

- [S24] HoyoToon, https://github.com/Hoyotoon/HoyoToon, commit `d9e5ca2f312bf16fba89dee67d32c08b482dcda4` (2026-08-10), GPL-3.0. Files: `Shaders/Honkai Star Rail/HoyoToonStarRail.shader`, `Includes/HoyoToonStarRail-program.hlsl`, `-common.hlsl`, `-inputs.hlsli`, `Scripts/Editor/Manager/HoyoToonManager.json`, `Meshes/HoyoToonMeshManager.cs`; Genshin `HoyoToonGenshin-program.hlsl`, `-common.hlsl`.
- [S25] StarRailNPRShader, https://github.com/stalomeow/StarRailNPRShader, commit `bf44567f389834b8be5e3095e5ff507caa8764fb` (2025-02-12, v2.10.3), GPL-3.0-or-later. Files: `Shaders/Character/Shared/CharRenderingHelpers.hlsl`, `CharBodyCore.hlsl`, `CharFaceCore.hlsl`, `CharHairCore.hlsl`, `Shared/CharOutline.hlsl`, `CharBodyMaterials.hlsl`, `CharBody.shader`, `CharFace.shader`, `CharHair.shader`, `CharEyeShadow.shader`, `Presets/*.preset`, `Runtime/Utils/NormalUtility.cs`.
- [S26] Jack He (miHoYo), "『崩壊3rd』開発者が語るアニメ風レンダリングの極意", Unite Tokyo 2018: https://docswell.com/s/UnityJapan/KWLQP5-unite-tokyo-20183rd (slide text).
- [S27] Zhenzhong Yi (miHoYo), "From Mobile to Console: Genshin Impact's rendering technology on Console", Unite Seoul 2020 / Unity Dojo 2021: https://www.docswell.com/s/UnityJapan/KWRPQ5-210617-unity-dojo20211mihoyozhenzhongyi (slide text).
- [S28] Hugh Cai, "'Genshin Impact': Crafting an Anime Style Open World", GDC 2021: https://gdcvault.com/play/1027538/-Genshin-Impact-Crafting-an (abstract only).
- [S29] Gaolingx/HonkaiStarRailToonShader, https://github.com/Gaolingx/HonkaiStarRailToonShader, commit `c9b9f8d41f75a01664365ab91228fea8ec9dee79` (2025-05-28): MIT licence file, but GPL StarRailNPRShader headers in `Shaders/Character/ShaderLibrary/*` and README line 17.
- [S30] entropy622/Unity-URP-Shader-For-Starrail-Characters, https://github.com/entropy622/Unity-URP-Shader-For-Starrail-Characters, commit `f33aed0a5c0e7d880fff497307c8f05892ee8781` (2026-05-06), MIT; shaders inside `.unitypackage` files.

Godot shader candidates (each cloned at the commit shown):

- [S31] https://github.com/DearIcer/nahida-render `088488a6` (2026-07-29), no licence: `shaders/toon.gdshader`, `toon_common.gdshaderinc`, `outline.gdshader`, `rim.gdshader`, `tools/smooth_normal_import.gd`, README.
- [S32] https://github.com/kaze-mio/NahidaRenderProject and https://github.com/kaze-mio/UnityGenshinToonShader: MIT per GitHub search API (reported, not cloned).
- [S33] https://github.com/evident0/Godot_StarRail_Shader_Demo `1cc249d7` (2025-08-21), MIT: `sss_shader/sssToon.gdshader`, `toonShadowMap.gdshader`, `outline.gdshader`.
- [S34] https://github.com/evident0/Face_Toon_Shader `bb2a3bf9` (2025-07-16), MIT: `face.gd`, `toonShadowMap.gdshader`.
- [S35] https://github.com/eldskald/godot4-cel-shader `8129cec4` (2025-11-04), MIT: `src/includes/base-cel-shader.gdshaderinc`, `src/cel-shader-base.gdshader`, `src/outline.gdshader`.
- [S36] https://github.com/V-Sekai/Godot-MToon-Shader `7aaabd21` (2026-07-08), MIT.
- [S37] https://github.com/dmlary/godot-stencil-based-outline-compositor-effect `fe0482e2` (2025-09-19), MIT.
- [S38] https://github.com/pink-arcana/godot-distance-field-outlines `815fe196` (2024-07-26), MIT (code).
- [S39] https://github.com/albanogiovanni/godot-anime-sdf-shader `28d2703e` (2026-06-10), MIT.
- [S40] https://github.com/lrplrplrp/Godot-ToonShader `59f9b101` (2026-05-30), MIT.
- [S41] https://github.com/CaptainProton42/FlexibleToonShaderGD `dacf9a41` (2021-05-20), MIT; Godot 4 port https://godotshaders.com/?p=5115 (reported).
- [S42] https://github.com/nekotogd/Godot_BoTW_Toon_Shader `b834647e` (2022-07-16), CC0.
- [S43] https://github.com/Gartchen/Godot_ZZZToonshader `bb43a6de` (2026-11-26), no licence.
- [S44] https://github.com/hiinaspace/liltoon-godot `4c3c5ed5` (2026-05-27), MIT.
- [S45] Also read:
  - https://github.com/frankschoeman/Godot-ComicShader `d8b86b34`, no licence;
  - https://github.com/EMBYRDEV/godot-toon-outline `eb5c63fc`, MIT;
  - https://github.com/DevPoodle/godot-compositor-outline `8557c25f`, MIT;
  - https://github.com/L0UARN/godot-outlines `0a45038e`, MIT, C#, excluded;
  - https://github.com/anunknowperson/Godot4SimpleOutline `47884939`, MIT;
  - https://github.com/D3ZAX/SimpleToonHair-Godot `82a7f079`, CC0.
- [S46] godotshaders.com pages: https://godotshaders.com/shader/toon-shader-inspired-of-genshin-impact/ , https://godotshaders.com/shader/anime-style-face-shader/ , https://godotshaders.com/shader/toon-shader-contact-shadows/ , https://godotshaders.com/shader/outline-shader-for-stylized-games/ , https://godotshaders.com/shader/ultimate-toon-shader/ , https://godotshaders.com/shader/anime-stylized-skin-hairs-clothes/ (licences as each page states).

Tests:

- [S47] Scratch Godot 4.8 project (`/root/scratch06/proj`, outside the repo, made-up textures and meshes). Cases run:
  - body ramp shading with cast shadows;
  - face SDF at five head turns;
  - cube outline (NORMAL vs TANGENT);
  - skinned 2-bone bend (TANGENT vs CUSTOM0);
  - stencil eyes through hair;
  - stencil Outline preset;
  - draw and triangle counters for 10 skinned meshes;
  - BC3 and BC7 compression of an 8-ID light map.

  Software Vulkan (llvmpipe) under a virtual display.

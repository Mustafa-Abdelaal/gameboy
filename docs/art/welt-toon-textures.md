# Welt toon textures (item B14)

> **Read this first**
> - The toon-shading pictures for Welt are now in `assets/characters/welt/` with import settings that never touch alpha (alpha holds data).
> - Face shadow map found: the shared 180 cm adult male one, `welt_M_180_Male_FaceMap_00.png` (one of two, see below).
> - The FBX tangents are smoothed normals (mostly yes), the FBX is 100 times too small, and its vertex colours carry data.

## Files and what they are for

All names start with `welt_`. Source: the owner's local HSR export (hsr-export skill), copied byte for byte.

| File (after `welt_Avatar_Welt_00_`) | Size | What it is |
|---|---|---|
| `Body1_LightMap`, `Body2_LightMap`, `Hair_LightMap`, `Weapon_LightMap` | 1024 x 1024 | Light maps. R = specular mask, G = ambient occlusion, B = specular threshold, A = material ID (0 to 7). |
| `Body_Warm_Ramp`, `Body_Cool_Ramp` | 256 x 16 | Shadow colour strips for the body, one row per material ID. Warm is the normal light, cool is the cool-light variant. |
| `Hair_Warm_Ramp`, `Hair_Cool_Ramp` | 256 x 2 | The same for hair (only two rows). |
| `Weapon_Ramp` | 256 x 16 | Shadow colours for the cane. |
| `Body2_Color`, `Weapon_Color` | 1024 x 1024 | Colour textures (Body1, Face, Hair colour were already there). Alpha is an emission mask. |
| (file names are `welt_MaterialIDValuesLUTWelt_00_Mat_Body1_D`, `_Body1_S`, `_Body2`, `_Weapon`, no Avatar part) | 8 x 8 | Material tables: one row per material ID with shading values. Read with nearest filtering. |
| (file name is `welt_M_180_Male_FaceMap_00`) | 1024 x 1024 | Face shadow map (see below). |

## Import settings and why

Rules come from `docs/research/results/06-toon-shader-and-hsr-look.md` section 2.5. "Detect 3D" set to 1 makes the editor quietly re-import a texture as compressed with mipmaps the first time a 3D material uses it, so it is 0 for data textures. "Fix alpha border" rewrites colour under low alpha, which would corrupt the material ID, so it is off everywhere. Premultiplied alpha is off.

| Group | compress/mode | mipmaps | detect_3d | fix_alpha_border |
|---|---|---|---|---|
| Light maps | 0 (lossless) | off | 0 | false |
| Ramps | 0 | off | 0 | false |
| Material tables | 0 | off | 0 | false |
| Face map | 0 | off | 0 | false |
| Colour textures (Body1, Body2, Face, Hair, Weapon) | 2 (VRAM compressed, from B05) | on | 1 | false |

Light maps have mipmaps off (the section allows on; off is safer for reading the ID with a nearest sample, switch it on only if distance shimmer shows). The three older colour imports had fix_alpha_border on; I set it to false. Body2 and Weapon colour use the same params as Body1. The final `.import` values were re-read after the last import and match.

## Face shadow map search

There is none in Welt's own folder. I scanned the asset map for texture names with FaceMap, Face_Map, FaceShadow or SDF (377 hits). Face maps are shared per body type under `characters/avatar/00_common/textures/face_maps/`: `m_180_male`, `m_170_lad`, `m_150_boy`, `w_170_lady`. Welt is the tallest adult male, so `m_180_male` is the likely match. It has `M_180_Male_FaceMap_00`, `M_180_Male_FaceMap_01` (another block, not exported) and `M_180_Male_Face_ExpressionMap_00` (not exported). I exported only `FaceMap_00`. If the shadow looks wrong, try `_01` or `M_170_Lad_FaceMap_00`. Not confirmed against Welt's face material.

## FBX probe (opened straight in Godot 4.8, headless)

Scratch project outside the repo (`/mnt/f/scratch/b14-fbx/`). Compared with `welt.glb`.

| Item | Original FBX | `welt.glb` |
|---|---|---|
| Skeleton bones | 194 | 194 |
| Meshes (surfaces) | Body, Face, Face_Mask, Hair (1 each) | the same four |
| Vertices Body / Face / Face_Mask / Hair | 15604 / 2730 / 76 / 4116 | 15650 / 2797 / 76 / 5380 |
| Blend shapes | Body has 4: `Elbow_front_120_L`, `Elbow_front_120_R`, `Knee_back_120_L`, `Knee_back_120_R`; others 0 | 0 |
| Arrays | NORMAL, TANGENT, COLOR, UV, bones, weights | NORMAL, TANGENT (Godot made them), UV, bones, weights; no COLOR |
| UV2, CUSTOM0 to 3 | none | none |
| Height | Skeleton 0.0176 units, body 0.0169: 100 times too small (so about 1.76 m after x100) | body 1.69 units |

Tangent test: average of `abs(dot(normal, tangent.xyz))` per mesh, as read by Godot.

| Mesh | Average | Vertices over 0.9 | Average with tangent X negated | Over 0.9 with X negated |
|---|---|---|---|---|
| Body | 0.83 | 8033 of 15604 | 0.59 | 2977 |
| Face | 0.91 | 2175 of 2730 | 0.59 | 432 |
| Face_Mask | 0.87 | 46 of 76 | 0.79 | 34 |
| Hair | 0.60 | 1010 of 4116 | 0.52 | 450 |
| welt.glb Body (Godot-made tangents, for contrast) | 0.00 | 0 of 15650 | 0.41 | 759 |

Body distribution of the dot (buckets 0-0.2, 0.2-0.4, 0.4-0.6, 0.6-0.8, 0.8-1): 336, 444, 988, 3688, 10148. Tangent W is 1 everywhere.

Vertex colours (0 to 1):

| Mesh | R | G | B | A |
|---|---|---|---|---|
| Body | 0 to 1, mean 0.996 | 0.502 flat | 0.502 flat | 0 to 1, mean 0.33 |
| Face | 0 to 1, mean 0.76 | 0 to 1, mean 0.15 | 0 to 0.5, mean 0.03 | 0 to 0.6, mean 0.16 |
| Face_Mask | 1 flat | 0.502 flat | 0.502 flat | 0 flat |
| Hair | 0 to 1, mean 1.0 | 0 to 0.502, mean 0.50 | 0 to 1, mean 0.51 | 0 to 1, mean 0.18 |

The 0.502 values are 128 out of 255 (a neutral value). Body and hair colours vary, so they are real data (likely AO and outline weights); what each channel means is not decided here.

`Model_Others.fbx` (cane): 2 bones, one Weapon mesh with 1424 vertices, colour R 1, G and B 0.502, A 0 to 1; tangent dot average 0.90.

**Verdict: are the FBX tangents smoothed normals: yes, mostly.** Most body and face vertices are almost parallel to the normal (average 0.83 and 0.91). Hair is weaker (0.60) and the X-negated numbers are lower, so the tangent seems to hold the smoothed outline normal as Godot reads it without negating X. The glb has no such data, so the FBX is the only source for outline normals. It needs a x100 scale on import.

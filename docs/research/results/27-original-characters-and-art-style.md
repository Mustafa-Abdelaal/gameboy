# 27 · Our own original anime characters: concept, model, rig, toon skin

> **Read this first**
> **Answer:** build the body in **VRoid Studio** (free), export **VRM 1.0**, and feed it to the pipeline we already have as a plain `.glb`. It retargets our animation clips cleanly in Godot 4.8. Use Blender only for fixes, AI image-to-3D only for props, and a freelancer only for a later polish pass.
> **Confidence:** high on the Godot side (tested in 4.8 on two real VRoid-made files). Medium on look quality, because the toon shader from report 06 is not built yet. Prices are as published on 2026-12-14.
> **Next step (about 3 to 4 hours, $0):** install VRoid Studio on Windows, make a rough test character, export VRM 1.0, and run the steps in section 5.1 on it in a scratch copy of the game.

Research for brief [`27-original-characters-and-art-style.md`](../27-original-characters-and-art-style.md). Written 2026-12-14 against repo `main` at `8188cbd`. Engine: Godot **4.8-stable** (`6b1d9928d`), Linux build, run headless and under a virtual screen with the OpenGL ("Compatibility") renderer on a software GPU (llvmpipe). Blender **5.3.1** as the `bpy` Python package from PyPI, because the Blender download site was blocked from my machine.

Nothing in the game, its tools or its content was changed. Every test ran in a scratch folder outside the repo (`/root/scratch27`). The two VRM test models are public samples (section 8, S29) and were **not** added to the repo. The only files added are this report and my own small scripts in [`27-tools/`](27-tools/).

Marks used on every claim, with a source number from section 8:

- **verified**: I read it in the primary source (the tool's own site, licence or docs, engine class data, our repo) or ran it myself, on 2026-12-14 unless another date is given.
- **reported**: a news site, a review, a single seller page, or a primary page that I could only read in a cached copy.
- **guess**: my own judgement, with the reason.

## Words used here

- **Base mesh:** a plain, neutral body shape you start from and change, instead of modelling from nothing.
- **Rig / skeleton / bones:** the invisible joints inside a model that animations move. **Skinning** (or weights) says how much each bone moves each part of the surface.
- **Humanoid bone map:** a list that says which of the file's bones is the hips, the left knee, and so on. Godot uses it to play one animation on many different skeletons ("retargeting"). Godot's standard list (`SkeletonProfileHumanoid`) has 56 bones [S26, verified].
- **Rest pose:** the pose the skeleton is in with no animation. **T-pose** has the arms straight out; **A-pose** has them angled down.
- **VRM:** a free file format for anime-style avatars. It is a normal glTF file (`.glb`) with extra data: its own humanoid bone map, toon material settings (**MToon**), spring bones for hair and cloth, and licence info.
- **VRoid Studio:** pixiv's free app that builds VRM anime characters with sliders and painting, no modelling.
- **Rigify:** Blender's built-in rig generator.
- **Toon shader, outline, face shadow map:** as defined in report 06. The outline is drawn by pushing a copy of the mesh outwards along a **smoothed normal** (a surface direction averaged over sharp edges), which we store in the mesh's **tangent** slot.
- **LoRA:** a small add-on file that teaches an image AI one character or style.
- **Draw call:** one request from the game to the GPU to draw one piece of a model. More draw calls cost more frame time.
- **Surface:** one piece of a mesh with its own material. Each visible surface is at least one draw call.

## 1. What the brief gets wrong or what the repo already has (read this before section 2)

1. **Most of the pipeline already exists.** `tools/pipeline.sh` already takes a rigged `.glb`, guesses the bone map, imports with Godot's retargeting, and wires a character and its skins [R4, R16, verified]. `add-skin` already gives one character many looks [R4 L894, verified]. So "get a model into our pipeline" is mostly done. The gap is the toon look, which report 06 and build items B14 to B17 already plan [R9, R15, verified].
2. **The pipeline's bone map guess fails on VRoid and Rigify skeletons.** I ran `tools/pipeline/propose_bonemap.py` (the one `pipeline.sh bonemap` calls, L518 [R4, verified]) on a real VRoid export: 21 bones right, 23 wrong, 10 missing out of 54. It picked hair and skirt bones as upper arms and upper legs, and shifted every finger by one [T1, verified]. On Seed-san, a Rigify-named VRM sample, it found 0 bones, because it reads only the first skin in the file, which held 23 hair bones [T1, verified]. On a Rigify export it missed Hips, Spine, Neck and Head [T2, verified]. A person would catch this at the pipeline's "stop for a human check", but only if they know the right answer.
3. **The fix is already half built.** `tools/anim/match_bonemap.py` matches whole skeletons against templates in `tools/anim/bonemaps/*.json`, with sanity checks [R6, verified]. It is used by `port_pack.py` but not by `pipeline.sh bonemap` [R4, R6, verified]. A `vroid.json` template made it match the VRoid file perfectly (54 bones, checks passed) [T1b, verified]. Better still, a VRM file **carries its own exact bone map**, so no guessing is needed at all: my 56-line reader [`27-tools/vrm_bonemap.py`](27-tools/vrm_bonemap.py) read 54 and 51 bones from the two samples, including Seed-san, which no template matched [T6, verified].
4. **A `.vrm` file opens in Godot 4.8 as a plain `.glb`.** I copied the VRoid sample to `vroid.glb` and Godot imported it with all 154 bones, 3 meshes, 13 surfaces, 57 blend shapes (face expressions) and tangents [T4, verified]. No add-on is needed. What is lost is the MToon material and the spring bone settings, which we replace anyway with our own toon shader (06) and Godot's `SpringBoneSimulator3D` (07).
5. **Disagreements with sibling reports.**
   - **Report 04** says converting to VRM is "an extra step for no gain" [R10, verified that it says this]. That is right for borrowed models, which are not VRM. For our own characters it is wrong: VRoid's native output is VRM, and VRM is the one format that brings an exact humanoid bone map. I agree with 04 that the VRM add-on itself is not needed (point 4).
   - **Report 06** stores the smoothed normal in the tangent slot, and I confirm that Godot 4.8 keeps it exactly (cube test, section 4.2). But averaging **all** normals at one position fails on VRoid models: half the cloth is double-sided, and opposite normals cancel. Averaging only normals that face the same way fixed it (0.00% inward, section 4.2). If the bake planned in build item B14/look item 4 averages everything, it needs this rule.
   - **Report 14** lists VRoid tools only as a source of VRMA clips, which `import_clip.sh` refuses [R13, verified]. Nothing here changes that: VRoid is a model source, not an animation source.
   - **Report 03 and `docs/assets.md`** flag that HSR files marked "not for distribution" sit in this public repo [R14, R3, verified]. Original characters are the long-term fix: `docs/product/vision.md` already says anything shown publicly must be original or licensed [R2, verified].
6. **Raw Rigify is not a drop-in game rig**, though the brief lists it as a route. Exported straight from Blender, its deform bones lose their parents (the upper arm and thigh float free), so a pose explodes. After reparenting and turning on Godot's "fix silhouette" for the A-pose, the T-pose was right but a sword swing still twisted the torso and crossed the legs [T2, verified; cause not found]. VRoid's rig and the Mixamo rig the pipeline already uses had none of these problems [T3, verified].

## 2. Findings

### 2.1 Question 1: ways to make an original stylised humanoid with little modelling skill

#### VRoid Studio

- **What it is.** Free character maker for anime humanoids: sliders for body and face, hair drawn as strokes, outfits and textures painted in the app [S1, S2]. Windows, macOS and iPad [S2, reported]. Version 2.10.0 (2026-01-29) added custom accessory items you can export, import and reuse across characters [S2, reported]. Version 2.14.0 (2026-06-29) added ads to the **iPad** app and an ad-removing "VRoid Plus" subscription; the article still calls the app free software and says nothing about ads on PC [S3, reported]. **Cost: $0** on Windows (guess, from S3: the change is iPad only).
- **Licence** (guidelines page "Edited December 21st, 2023", read 2026-12-14) [S1, verified]:
  - "You can sell the model data exported from VRoid Studio." Images and videos of your models can earn money in "games, applications".
  - No credit line is required (the page asks for none).
  - Preset items (built-in hair, clothes) belong to pixiv and are not CC0; follow any item's own terms.
  - **Limit that matters for us:** "You cannot create an application that can generate or output 3D models, avatars, or items" made from VRoid Studio meshes and textures without a separate pixiv licence. So an **in-game character creator** built from VRoid parts is not allowed. Shipping fixed characters that we made in VRoid is.
- **Export.** VRM 0.0, and VRM 1.0 since v1.20.2 (2023-03-08); the notice warns that VRM 1.0 files do not work in apps that only read VRM 0.0 [S27, verified]. The export menu has "reduce polygons" (per-part sliders, "delete transparent meshes") and "reduce materials" (merge hair meshes, fewer materials) [S4, reported].
- **What arrives in Godot 4.8** (VRoid-made sample, `VRM1_Constraint_Twist_Sample.vrm` from pixiv's three-vrm repo) [T4, verified]: 154 bones (54 humanoid `J_Bip_*`, plus `J_Sec_*` hair and skirt spring bones, `J_Adj_*` helpers), 36,470 triangles, 3 meshes, 13 surfaces, 57 blend shapes, tangents on every surface. All of Godot's humanoid bones map except the optional "Root".
- **Retargeting:** the pipeline's own Universal Animation Library clip (`UAL1_Standard`, CC0) played on it with hands matching the source mannequin, checked by numbers and a screenshot [T3, verified].
- **Toon quality.** VRoid's own MToon look is lost on import (point 4 in section 1). What we keep: base colour textures, a shade colour per material (for our ramp), and clean anime faces with expressions. What VRoid does not give: HSR-style light maps and a face shadow map. Section 4 covers making them.
- **Risk.** VRoid characters look like VRoid characters unless you paint your own textures and hair; the default faces are recognisable (guess, from the preset look). Proportions are adult or teen; very chibi bodies are not possible (guess).

#### Blender workflows (base mesh, sculpt, Rigify)

- **Cost: $0.** Blender 5.3.1 exists and installs as the `bpy` package [S6, verified].
- **Base meshes:** Blender Studio's Human Base Meshes bundle is CC0, 17 meshes including **stylised** male and female bodies and heads, quad topology, closed volumes, Blender 3.2 or later [S5, reported; the bundle page lists the stylised meshes, verified]. They are not anime-styled and do not include rigs (reported: neither source mentions a rig).
- **Rigging:** Rigify is built in and I generated a full human rig from Python: 706 bones, 160 that deform the mesh [T2, verified]. As section 1 point 6 says, it needs a game-rig clean-up before Godot. Report 13 names the GPL "Retarget" add-on (Blender 5.0+) with VRoid and Rigify presets [R12, reported there].
- **Risk:** high for someone new to modelling. Sculpting, retopology (rebuilding a clean low-poly surface), UVs and weight painting are each a skill (guess, from common practice). My own automatic-weights test failed on a quick body (0 vertices weighted) [T2, verified], which is typical of beginner meshes.
- **Where Blender fits:** fixing a VRoid model (merging materials, adding a weapon bone, painting light maps), not making characters from nothing.

#### Character Creator 5 (Reallusion) and similar

- **Price:** $299 perpetual; $499 "Deluxe" with ActorMIXER Pro and HD morphs [S7, reported; Reallusion's own page shows no price in my reads, S10]. Reallusion added subscriptions in January 2026, with an entry example of "around $8.30 per month" [S9, reported]. Windows 10+ [S7, reported].
- **Licence:** the software EULA grants "The right to export generated models and/or animations to external software and include them in your games" and allows distribution "embedded within games" [S8, verified]. Content falls under a separate Content EULA I did not read [S8]. Selling a model made from CC's base model on a third-party marketplace is not allowed [S8, verified] (does not affect a game).
- **Fit:** CC5 is built for realistic humans with Unreal and MetaHuman links [S7, reported]. Anime style needs paid add-ons or third-party bases (guess). Its skeleton is a standard one Godot can map.
- **Verdict:** good tool, wrong style and cost for us. Skip unless the art direction moves to realistic.

#### AI image-to-3D with clean-up

| Tool | Price | Licence of what you make | What it does for characters |
|---|---|---|---|
| **Meshy** | Free: 100 credits a month. Pro $20 a month (or $12 a month billed yearly, a first-year sale) for 1,000 credits [S13, S14, verified] | Free plan: **CC BY 4.0**, credit needed. Paid: private, you own it [S13, verified] | Image to 3D costs 20 to 25 credits; rigging and remesh cost 0 [S13, verified] |
| **Tripo** | Free: 200 credits. Starter $5 a month (750), Professional $13 to $20 a month [S15, verified] | Free plan: commercial use with credit, but **"IP belongs to Tripo"**. Paid: you own it when the model is private [S15, verified] | Model 15 to 30 credits; rigging 20; retopology 5 to 10, "Smart Mesh" 35 to 100 [S15, verified] |
| **Hunyuan3D 2.1** (Tencent, run yourself) | $0, needs your own GPU (VRAM not stated on the page) [S16, verified] | Tencent claims no rights in outputs, but the licence territory **excludes the EU, UK and South Korea**, and over 1 million monthly users needs permission [S17, verified]. Egypt is inside the territory | Shape plus PBR texture [S16, reported] |
| **UniRig** (auto-rig research code) | $0, 8 GB+ GPU [S18, verified] | Licence not stated in the README [S18] | Released weights were not trained on VRoid; the VRoid-trained ones are "planned" [S18, verified] |
| **StdGEN** (anime character from one image, CVPR 2025) | n/a | n/a | Body, clothes and hair as separate parts in about 3 minutes; paper only on the page I read [S19, reported] |

- **Risk:** high for heroes. These tools give one fused mesh with messy topology, baked lighting in the texture, and no clean face for expressions (guess, from the outputs these tools advertise and from S13 offering remesh as a separate step). A hero needs a face that animates, separate hair for springs, and shading data. They are fine for **props, weapons and enemies** seen at battle distance.
- **Licence traps:** Tripo's free tier gives the IP to Tripo; Meshy's free tier needs a credit line; Hunyuan3D outputs are unlicensed for EU or UK players [S15, S13, S17, verified].

#### Hiring a freelancer

- A VRoid model reworked by an artist with custom textures and outfits: "tens to a few hundred dollars" [S20, reported].
- A custom 3D anime model from scratch with topology, UVs, textures, blend shapes and rig: from about $1,500, $5,000 realistic, up to $5,000 to $10,000 [S20, reported].
- One Fiverr seller of VRoid and VRChat models: $100 basic (one outfit, FBX, no rig); rigging and VRM only in the premium package, price not shown in my read [S21, reported; one listing only].
- **Risk:** cost and the brief's "no subscription unless the saving is large" rule; also you must get the rights in writing and ask for the source files (guess, from common commission practice).

### 2.2 Question 2: a consistent roster style with AI concept art

- **What works** (guess, from how these tools are built): lock the style with a written style sheet (head-to-body ratio, eye shape, line weight, the palette from `docs/art/target.md`: obsidian, ice white, gold, crimson), then make each character's **front and side turnaround** at the same scale. VRoid then copies the turnaround, which makes the 3D step, not the AI, the thing that keeps the roster consistent: same VRoid body base, same eye and hair texture style, same shader.
- **Models:** anime image models such as Illustrious XL are fine-tuned on Danbooru images [S22, verified]. Illustrious uses the "Fair AI Public License 1.0-SD": it does not restrict sharing outputs and claims no rights in them, but derivative models must stay open [S22, verified]. **NoobAI-XL**, built on Illustrious, adds "We prohibit any form of commercialization", naming "model-generated products" [S23, verified]. So **do not use NoobAI (or merges of it) for anything that might ship**, even concept art.
- **Copyright:** the US Copyright Office (2025-01-29) says prompts alone do not make you the author of an AI image; your own creative changes or arrangements can be protected [S24, verified]. A 3D model you build by hand in VRoid from an AI sketch is your own work; the AI sketch itself may belong to nobody (reported reading of S24). Keep AI images as **private references**, not shipped art.
- **LoRA training** to keep one character on-model across many images is possible but is days of trial and a GPU (guess). For a roster of 4 to 8 heroes, a hand-cleaned turnaround per hero is cheaper than training a LoRA per hero (guess).
- **Not tested:** I did not generate any images. Nothing in this section was run.

### 2.3 Question 3: into our pipeline with toon shader, outline, face shadow and humanoid bones

Tested steps, in order, all on Godot 4.8 [T3 to T6, verified unless marked]:

1. **Bones:** VRoid's `J_Bip_*` names are standard. A `vroid.json` template for `match_bonemap.py`, or `vrm_bonemap.py` reading the VRM's own list, gives the full map with no human check. The pipeline's `import_template` copies `kiana_rigged.glb.import`, which has no rest-fixer setting, so Godot's defaults apply [R4 L585 to 589, R8, verified]. The VRoid sample is in T-pose and needed nothing more [T3, verified]. An A-pose model (Rigify) needed `"retarget/rest_fixer/fix_silhouette/enable": true` before arms reached the T-pose [T2, verified].
2. **Facing:** all test models faced +Z with the left arm on +X after import [T3, verified]. VRM 0.0 files are said to face the other way (guess, from VRM 0.0 tooling habits; not tested), so **export VRM 1.0**.
3. **Outline direction:** baking the smoothed normal into the tangent slot works and survives import exactly (section 4.2).
4. **Toon data:** report 06's contract needs base colour, a light map (shadow mask, AO, specular shape, material ID), warm and cool ramps, a face shadow map, vertex colours (AO, outline width) and the smoothed normal [R9, verified]. From VRoid we get only base colour and per-material shade colours. The rest is ours to author once per character (section 4).
5. **Face shadow map:** my tool [`27-tools/face_sdf_from_masks.py`](27-tools/face_sdf_from_masks.py) turns 5 to 7 hand-painted black and white masks into a smooth threshold map. Self-test: mean error 0.0023, worst 0.0077 on a 0 to 1 scale, 0.2 s at 128 px [T5, verified]. On a curved face test, 2.61% of pixels near the face outline went the wrong way, because distance is also measured from the face edge [T5, verified]. Fix: paint masks a little past the face edge, or mask the result with the face area (guess).

### 2.4 Question 4: skins as data, and their cost

What the repo already has: `SkinData` holds the model scene, tints, scale, weapon scene and offsets, hand bone, animations, sounds, effects and skirt physics per skin [R7, verified]. `add-skin` imports another model **and refuses it if its bones differ from the base** [R4 L894 to 930, verified]. Report 06 adds a `ToonPreset` per skin (planned) [R9, R15].

Ways to vary a look, measured on 4 copies of the VRoid sample in Godot 4.8 (Compatibility renderer) [T7, verified]:

| Technique | How | Draw calls (4 characters) | Cost to switch |
|---|---|---|---|
| Base | 13 surfaces each | 52 | n/a |
| **Outfit meshes, hidden** | 2 extra outfit meshes per character, `visible = false` | **52 (no change)**; video memory +2.6 MB for 8 hidden meshes | 22 microseconds to show all 8 |
| Outfit meshes, all shown | worst case | 108 | |
| **Colour variant, duplicated material** | one material copy per character | 52 | 6 ms to duplicate and assign 52 surfaces |
| **Colour variant, instance uniform** | one shared shader, `instance uniform vec4 tint` | 52 | 0.2 ms to set 4 tints |

- **Takeaways:** hidden parts cost memory, not draw calls. **Surface count is what costs**, and report 06's outline doubles it [R9]. Use VRoid's "reduce materials" on export [S4] and merge in Blender, aiming for about 4 to 6 surfaces per hero (guess: body, face, hair, outfit, eyes).
- **Instance uniforms** are scalar and vector only, no textures, up to 16 per shader [S25, verified]. Good for tint, glow and phase colours; not for swapping textures.
- **Recommended skin data** (guess, fits `SkinData` and `add-skin`):
  - **Outfit swap:** export each outfit from VRoid as its own VRM of the same character (same skeleton) and add it with `add-skin`. VRoid keeps the bone names, so the bone check passes (guess; I tested one VRoid file, not two outfits of one character).
  - **Colour variant:** a `ToonPreset` with different ramps or a tint as an instance uniform. No new model.
  - **Accessory:** a separate scene on a bone with `BoneAttachment3D`, the same way `SkinData.weapon_scene` and `hand_bone` already work [R7, verified].
- **Not measured:** Forward+ (the game's renderer) could not run on my machine (no Vulkan). Draw call counts do not depend on the renderer for plain meshes (guess), but frame times do; I give none.

## 3. Options table

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| **A. VRoid Studio + our pipeline** | Anime body, face expressions, hair, outfits; exact bone map; retargets our clips | $0 | Same-looking faces unless we paint our own; no light maps (we make them); no in-game creator allowed |
| B. Blender from a CC0 base mesh + Rigify | Full control of style and shape | $0 | Weeks of learning; Rigify needs game-rig clean-up (tested broken raw) |
| C. Character Creator 5 | Fast humans, good skeleton, game export allowed | $299 perpetual, $499 Deluxe, or a subscription from about $8.30 a month | Realistic style; Windows; anime needs more paid content |
| D. AI image-to-3D (Meshy, Tripo, Hunyuan3D) + clean-up | Quick props and enemies | $0 to $20 a month | Fused meshes, no face rig; licence traps on free tiers and in the EU or UK |
| E. Freelancer | A finished hero | About $100 to a few hundred for VRoid work, $1,500 to $5,000+ from scratch (reported) | Cost, rights paperwork, waiting |
| F. Mix: A for heroes, D for props, E later for polish | Best value per hour | $0 now, optional $20 for a month of Meshy | Two tools to learn |

## 4. Toon skin on an original character

### 4.1 What to make once per character (guess, following report 06's contract)

1. **Ramps:** take VRoid's base and shade colour per material and paint one warm and one cool ramp row each.
2. **Light map:** start with a flat one (no extra highlight, AO from vertex colour, material ID per surface). Add painted highlight shapes on hair and metal later.
3. **Face shadow map:** paint 5 to 7 masks of the face lit from the front round to the side, then run `face_sdf_from_masks.py`.
4. **Smoothed normals:** run [`27-tools/bake_smooth_normals.py`](27-tools/bake_smooth_normals.py) on the `.glb` before import.
5. **Spring bones:** VRoid's `J_Sec_*` chains for hair and skirt feed Godot's `SpringBoneSimulator3D` as report 07 describes [R11].

### 4.2 Smoothed normals, tested

- **Cube test:** after baking and importing in Godot 4.8, the worst match between the stored direction and the true corner direction was 1.0000 (perfect); without the bake it was -0.5774 [T3, verified]. Godot keeps a glTF tangent exactly.
- **VRoid model, 24,951 vertices after import** [T8, verified]:
  - VRoid's own tangents are real tangents, not smoothed normals: 49.85% point inwards.
  - Bake averaging every normal at a position: 0.37% point inwards, 22.72% more than 60 degrees off.
  - Bake averaging only normals that face the same way (the fixed script): **0.00% inwards, 0.14% more than 60 degrees off**.

## 5. Recommendation

**Use option F: VRoid Studio for every hero, our existing pipeline with two small additions, AI image-to-3D only for props, and a freelancer only if a finished hero is still not good enough.**

Reason: it is the only route that is free, needs no modelling skill, and was **tested end to end** into Godot 4.8 with our own animation clips. VRM's built-in bone map removes the pipeline's weakest step, and VRoid's licence allows shipping the models in a game.

### 5.1 First step (about 3 to 4 hours, $0)

1. Install VRoid Studio on Windows (vroid.com or Steam).
2. Make a rough character from presets in about an hour. Export VRM 1.0 with "reduce materials" on.
3. Copy the `.vrm` to a scratch folder as `<name>.glb`.
4. Run `python3 -I docs/research/results/27-tools/vrm_bonemap.py <name>.glb <id> --out pipeline/<id>/bonemap.json` to get the bone map, then the usual `pipeline.sh` steps in a **scratch copy** of the repo.
5. Play one UAL clip on it in the editor. Success: no twisted limbs, hands where the mannequin's are.

### 5.2 First original character in 2 weeks (evenings, about 2 hours a day; guess at hours)

| Days | Step | Tool | Price |
|---|---|---|---|
| 1 to 2 | Style sheet and one turnaround (front and side). Hand sketch, or Illustrious-based images kept as private reference | Paper, or a free image model | $0 |
| 3 to 6 | Build the character in VRoid: body, face, hair, one outfit, own texture paint | VRoid Studio | $0 |
| 7 | Export VRM 1.0, cut materials, check triangle count | VRoid Studio | $0 |
| 8 | Import through the pipeline with the VRM bone map; play the stock clips | Godot 4.8, our scripts | $0 |
| 9 to 10 | Ramps, flat light map, face masks and face map, smoothed normal bake. Needs report 06's shader (build items B15 to B16) | Krita or GIMP, our scripts | $0 |
| 11 to 12 | One colour variant (ToonPreset or tint) and one weapon on `BoneAttachment3D`; second outfit through `add-skin` | VRoid, Godot | $0 |
| 13 | Battle-distance and close-up captures for your review | Godot | $0 |
| 14 | Spare day | | $0 |
| Optional | Weapon or enemy props from AI | Meshy Pro, one month | $20 (Free tier works with a credit line) |
| Optional | Polish by a VRoid artist | Freelancer | about $100 to a few hundred (reported) |

**Pipeline additions to schedule (for a build session, not done here):**

1. Make `pipeline.sh bonemap` read a VRM's own bone list when the file has one, then try `match_bonemap.py` templates, and only then guess (from `27-tools/vrm_bonemap.py` and the `vroid.json` template). About 1 to 2 hours (guess).
2. Use the same-facing rule in whatever smoothed-normal bake build item B14 adds. About 30 minutes (guess).

## 6. Tested and not tested

**Tested on 2026-12-14** (scratch scripts in [`27-tools/`](27-tools/)):

- T1 `propose_bonemap.py` on two VRM samples. T1b `match_bonemap.py` with new `vroid` and `rigify` templates.
- T2 Rigify human rig generated in Blender 5.3.1, exported, imported and retargeted in Godot 4.8 (raw, reparented, with fix silhouette).
- T3 Retargeting a UAL clip on VRoid, Rigify and the source mannequin, with facing checks; the cube tangent test.
- T4 Plain-glTF import of a `.vrm` in Godot 4.8.
- T5 Face shadow map tool self-tests.
- T6 VRM bone map reader on both samples.
- T7 Skin technique draw calls and switch times (Compatibility renderer).
- T8 Smoothed-normal bake on the VRoid model, before and after the same-facing fix.

**Not tested:**

- VRoid Studio itself (it runs on Windows, macOS and iPad, not on my Linux machine). The VRoid model was pixiv's published sample.
- The toon shader on an original character (report 06's shader is not in the game yet).
- Two outfits of one VRoid character through `add-skin`.
- Forward+ frame times; any AI image or AI 3D generation; CC5; AccuRIG; UniRig.
- The cause of the remaining torso twist on the reparented Rigify rig.

## 7. Other tools checked, not recommended

- **Mixamo:** free with an Adobe ID, royalty-free for games, humanoid auto-rig only; not for Enterprise or Federated IDs [S11, verified]. Already the pipeline's route for unrigged models; not needed for VRoid models, which come rigged.
- **AccuRIG 2.0:** free auto-rigger, Windows 8+, 19 body joints plus fingers, FBX and USD export, needs a free ActorCore account to export [S12, reported]. Licence not confirmed. A fallback for AI-made props or enemies with a body.
- **VRM Importer & MToon Shader add-on 2.6.1** (MIT, Godot 4.3+) [S28, verified]: not needed (section 1 point 4); worth a look only if you want MToon's look instead of report 06's.

## 8. Sources

Repo (read at `8188cbd`, verified 2026-12-14):

- R1 `docs/research/27-original-characters-and-art-style.md` (the brief)
- R2 `docs/product/vision.md` (borrowed models private only; public art original or licensed)
- R3 `docs/assets.md` (HSR rows "local learning use only, not for distribution")
- R4 `tools/pipeline/pipeline.py`: `cmd_bonemap` L505 to 518, `import_template` L585 to 589, `cmd_add_skin` L894 to 930
- R5 `tools/pipeline/propose_bonemap.py`
- R6 `tools/anim/match_bonemap.py`, `tools/anim/bonemaps/*.json`, `tools/anim/port_pack.py`
- R7 `game/content_types/skin_data.gd`
- R8 `assets/characters/kiana_rigged.glb.import`
- R9 `docs/research/results/06-toon-shader-and-hsr-look.md`
- R10 `docs/research/results/04-godot-import-quality-and-cost.md` (VRM row)
- R11 `docs/research/results/07-cloth-hair-and-physics-bones.md`
- R12 `docs/research/results/13-animation-quality-and-retargeting.md`
- R13 `docs/research/results/14-animation-sources-and-motion-generation.md`
- R14 `docs/research/results/03-extract-audio-and-voice.md`
- R15 `docs/research/digest/look.md`, `docs/research/BUILD-ORDER.md` (B14 to B17)
- R16 `docs/pipeline/README.md`, `.claude/skills/character-pipeline/SKILL.md`

Web (date read is 2026-12-14 unless given):

- S1 pixiv, VRoid Studio guidelines, "Edited December 21st, 2023". https://vroid.com/en/studio/guidelines (verified)
- S2 CGWORLD, VRoid Studio 2.10.0 news, release 2026-01-29, article 2026-02-11. https://cgworld.jp/flashnews/01-202602-VRoidStudio.html (reported)
- S3 MoguLive, VRoid Studio v2.14.0, article 2026-07-01. https://www.moguravr.com/vroid-studio-v2-14-0-ipad-ads-vroid-plus-en/ (reported)
- S4 "Optimising a VRoid Model for VRChat" (undated guide). https://knbyo.neocities.org/posts/vroid-vrchat-optimisation-guide (reported)
- S5 CG Channel, Blender Studio Human Base Meshes, 2023-06-28. https://www.cgchannel.com/2023/06/download-blender-studios-free-human-base-meshes (reported); bundle page https://wiki.blender.org/features/asset_system/asset_bundles/human_base_meshes/ (verified for the mesh list)
- S6 `bpy` 5.3.1 on PyPI, installed and run. https://pypi.org/project/bpy/ (verified)
- S7 CG Channel, "Reallusion releases Character Creator 5", 2025-08-28. https://www.cgchannel.com/2025/08/reallusion-releases-character-creator-5/ (reported)
- S8 Reallusion Software EULA. https://www.reallusion.com/Content/EULA/AP/EULA_AP.htm (verified)
- S9 Digital Production, "Reallusion expands licences for iClone and Character Creator", 2026-01-14. https://digitalproduction.com/2026/01/14/reallusion-expands-licences-for-iclone-and-character-creator/ (reported)
- S10 Reallusion, Character Creator 5 perpetual page (no price shown). https://www.reallusion.com/plan-and-pricing/individual/perpetual/character-creator-5-3101 (verified that no price is shown)
- S11 Adobe, Mixamo common questions. https://helpx.adobe.com/au/creative-cloud/faq/mixamo-faq.html (verified, cached copy)
- S12 CG Channel, AccuRIG 2.0, 2025-07-17. https://www.cgchannel.com/2025/07/rig-and-animate-3d-characters-for-free-with-accurig-2-0/ (reported)
- S13 Meshy docs, pricing and licence. https://docs.meshy.ai/en/webapp/pricing (verified)
- S14 Meshy pricing page (shows a seasonal sale). https://www.meshy.ai/pricing (verified)
- S15 Tripo, pricing and credits. https://www.tripo3d.ai/product-doc/getting-started/pricing-credits (verified)
- S16 Tencent, Hunyuan3D 2.1 model page. https://huggingface.co/tencent/Hunyuan3D-2.1 (verified, cached 2026-12-12)
- S17 Tencent Hunyuan 3D 2.1 Community License. https://raw.githubusercontent.com/Tencent-Hunyuan/Hunyuan3D-2.1/main/LICENSE (verified, cached 2026-11-16)
- S18 VAST-AI, UniRig README. https://raw.githubusercontent.com/VAST-AI-Research/UniRig/main/README.md (verified, cached 2026-12-13)
- S19 He et al., StdGEN, arXiv 2411.05738 v2 2025-03-05. https://arxiv.org/abs/2411.05738 (reported)
- S20 Nerdbot, "How much does a VTuber model cost in 2026", 2026-11-10. https://nerdbot.com/2026/11/10/how-much-does-a-vtuber-model-cost-in-2026-2d-3d-and-rigging-prices-compared/ (reported)
- S21 Fiverr listing "create 3D anime character models for VRoid, VRChat with rigging". https://www.fiverr.com/akibazastudio/create-3d-anime-character-models-for-vroid-vrchat-with-rigging (reported)
- S22 OnomaAI, Illustrious XL early release v0 model card. https://huggingface.co/OnomaAIResearch/Illustrious-xl-early-release-v0 (verified, cached 2026-12-06)
- S23 Laxhar, NoobAI-XL 1.0 model card. https://huggingface.co/Laxhar/noobai-XL-1.0 (verified, cached 2026-12-13)
- S24 US Copyright Office, NewsNet 1060, Part 2 of the AI report, 2025-01-29. https://copyright.gov/newsnet/2025/1060.html (verified)
- S25 Godot blog, "Godot 4.0 gets global and instance shader uniforms", 2020. https://godotengine.org/article/godot-40-gets-global-and-instance-shader-uniforms (verified; old article, limits checked against nothing newer)
- S26 Godot 4.8-stable class data from `--doctool` (`SkeletonProfileHumanoid`: 56 bones, root "Root", scale base "Hips"; `GeometryInstance3D.set_instance_shader_parameter`). (verified)
- S27 pixiv, "[v1.20.2] Re-enabled the VRM export feature supporting VRM1.0", 2023-03-08. https://vroid.com/en/studio/notice/62qSFvhlfsQMgFY7xzqeIH (verified)
- S28 Godot Asset Library, "VRM Importer & MToon Shader" 2.6.1. https://www.godotengine.org/asset-library/asset/5222 (verified)
- S29 Test models (not committed): `Seed-san.vrm` from https://github.com/vrm-c/vrm-specification (VRM Public License 1.0) and `VRM1_Constraint_Twist_Sample.vrm` from https://github.com/pixiv/three-vrm (VRoid export by pixiv Inc., VRM Public License 1.0, redistribution allowed). (verified from the files' own metadata)

## 9. Self-review

- **Weakest claims:** VRoid's look quality in our shader (not rendered), hours in the 2-week plan (guess), freelancer prices (one article and one listing), CC5 price (news sites, not Reallusion's page).
- **Possible omissions:** I did not test the VRoid app, Daz or MetaHuman (MetaHuman is Unreal-centred and realistic; skipped as off-style). I did not read Reallusion's Content EULA or Tripo's full terms page (it failed to load).
- **Outdated risk:** AI tool prices change monthly; Meshy's page showed a seasonal sale. Re-check before paying.
- **Missed opportunity worth a later brief:** a small in-game outfit editor is ruled out with VRoid parts (S1), but not with parts we model ourselves.

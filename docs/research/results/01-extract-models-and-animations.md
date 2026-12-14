# Result 01: Get full models and animations out of the game files, faster and with nothing lost

> **Read this first.**
> **Answer:** keep AnimeStudio, because no other tool can open current HSR files. Most of the loss happens after the export, in our own Blender hop and clip converter (outline normals, vertex colours, second UV set, blend shapes, four kinds of clip curves), and the face expression clips are never exported at all.
> **Confidence:** high on what is dropped (read in code and tested in scratch); medium on the fixes, because none was run on real game files here.
> **Next step:** run the 15-minute "does it hold" check in section 7 on Welt's export, then build the one-command `hsr_character` script around a manifest (section 3.3).

- Brief: [`docs/research/01-extract-models-and-animations.md`](../01-extract-models-and-animations.md)
- Written: 2026-12-14, against repo commit `1f3f14e` (main), AnimeStudio commit `76234e9`, Godot **4.8-stable** (`6b1d9928d`), Blender **5.3.1** (scratch test)
- Source marks: **verified** = I read the primary source (code, docs) myself; **tested** = I ran it in a scratch folder (`~/scratch`, outside the repo); **reported** = a secondary source or a user in an issue said it; **guess** = my inference. Every source is listed with its date in section 9, and `[S#]` points there.
- No game files were available in this research environment (the game is on the owner's PC). So nothing here was run on real HSR blocks. Everything marked *tested* used public test files or Welt's model that is already in the repo.

## Words used here

- **Block**: one HSR game data file (`*.block` in `StarRail_Data/.../Asb/Windows`). It holds many Unity asset bundles, encrypted and compressed in HoYoverse's own way.
- **Asset map**: AnimeStudio's index from asset name or container path to the block that holds it (our `hsr_map.map`).
- **Clip**: one animation (for example `Ani_Skill01`). **Curve** or **track**: one animated value inside a clip, such as a bone rotation.
- **Blend shape** (Godot) = **morph target** (glTF) = **shape key** (Blender): a stored shape of the mesh that can be faded in, used for faces.
- **In-between shape**: a blend shape stored as several steps (for example 50 % and 100 %). Unity calls these "blend shape frames" [S21].
- **Outline normal**: a smoothed normal stored in the mesh's tangent slot. The toon outline pushes vertices out along it.
- **ACL**: the "Animation Compression Library". HSR stores most clip motion ACL-compressed.
- **Muscle curve**: Unity's way of storing humanoid motion as named muscle values instead of bone rotations.

---

## 1. First: what the brief gets wrong, or what is already solved

1. **"Our importer copied only 23 humanoid tracks" is already fixed.** Since 2026-12-13, `import_clip.gd` has a same-skeleton mode, and Welt's 22 `Ani_*` clips carry 195 tracks each at 60 fps (`docs/pipeline/welt-journey.md`, log entry "motion fix") [S25]. **Verified.** The brief's open question, "what else may we be dropping", is still the right one. Sections 2 and 3 answer it.
2. **Our AnimeStudio build is the newest there is.** Commit `76234e9` (2026-11-14, "fix/hsr-animationclip-index-array") is the HEAD of `master` on Escartem/AnimeStudio. It already holds the fix for HSR 4.5+ clips [S1, S2]. **Verified.** No upgrade is waiting.
3. **"No tool reads HSR except AnimeStudio" is true.** This is not a gap we can close by switching tools (section 4).
4. **The face is not a mystery.** Welt's model in the repo already holds the full face bone rig: `joint_face` with **72 bones** under it (eyes, eyelids, brows, lips, jaw, tongue, teeth). It also has 71 `*_JNT` cloth, hair, belt, glasses and prop bones. It has **zero** blend shapes [S25, tested by reading `assets/characters/welt/welt.glb`]. HSR drives faces mainly with bones, from separate `Emo_<Name>_*` expression clips, and we never export those clips (section 2, L5).
5. **The baked camera cut at 4.83 s is in the body clip, not in a camera track.** Our converter already skips whole clips with "camera" in the name (`unity_anim_to_glb.py`, `--skip`) [S25]. A cut shows up as a one-frame hip turn, which `tools/anim/hip_scan.gd` already finds. Nothing new is needed beyond the existing `trim` table.

---

## 2. What we lose today, step by step (this is the main finding)

The data loss happens **after** the export: in the Blender conversion, in `apply_textures.py` and in `unity_anim_to_glb.py`. The table lists each loss, where it happens and how sure I am.

| # | What is lost | Where | Evidence | Mark |
|---|---|---|---|---|
| L1 | **Outline normals** (HSR stores smoothed normals in the mesh tangent; HoyoToon's outline pass offsets along `v.tangent.xyz` [S12]) | Blender's glTF exporter: `export_tangents` defaults to `False` [S19], and `tools/blender/convert_to_glb.py` does not turn it on | `welt.glb` has no `TANGENT` attribute. A scratch round trip FBX → Blender 5.3.1 → glb with our exact export flags also gave no `TANGENT` | verified + tested |
| L2 | **Vertex colours** (R = ambient occlusion, A = outline width, G/B = face outline fixes [S12, S13]) | `tools/pipeline/apply_textures.py` deletes `COLOR_0` on purpose, because Godot's default material tinted Welt brown | Code comment in `apply_textures.py`; `welt.glb` has no `COLOR_0` | verified |
| L3 | **Second UV set (UV1)**: back faces of coats and skirts, and the face shadow map on game models [S12, S13] | Somewhere in the FBX → Blender → glb hop (AnimeStudio exports UV0 and UV1 by default [S1 `App.config` line 27]) | `welt.glb` has only `TEXCOORD_0` | verified (that it is gone); the exact step is a **guess** |
| L4 | **Every blend shape on a mesh that has even one in-between shape** | Blender's FBX importer raises "FBX in-between Shapes are not currently supported" [S18, still in Blender `main` 2026-12]. Our patch `allow_fbx_without_inbetween_shapes()` catches it and returns `{}`, so that mesh keeps **no** shapes and no shape animation | Scratch test with ufbx's public `maya_blend_inbetween_7500_binary.fbx` [S23]: stock Blender 5.3.1 raises; with our patch the mesh has `shape keys: None`. The same file in **Godot 4.8's own FBX importer keeps both channels and the blend-shape animation track** (section 6, test T2) | tested |
| L5 | **Face expression clips** (`Emo_<Name>_Brow/Eye/Mouth_*`, blinks `Close01_Eye`, mouth shapes `Mouth_00_A/E/I/O/U`) | Not in our export: Welt's 83 clips are 22 `Ani_*` + 61 `Adv_Ani_*`, with no `Emo_*`. Community tools take them from the game's `emotion/` folder and root them at `joint_face` [S14, S15, S17] | Clip list in the brief and `welt-journey.md`; Emo naming read in Hoyo2VRC, gacha-setup, CatCakes code | verified (they exist in the game per community code); that the hsr-export skill skips them is a **guess** (the skill lives outside the repo, in `~/.claude/skills/hsr-export/`, so I could not read it) |
| L6 | **Float curves** in clips: blend-shape weights (`blendShape.*`), material values (`material._*`), on/off switches (`m_IsActive`) and **humanoid muscle curves** | `unity_anim_to_glb.py` parses only `m_RotationCurves`, `m_PositionCurves`, `m_ScaleCurves`. AnimeStudio writes all of these to the `.anim` file [S1 `AnimationClipExtensions.cs` L151–202] | Scratch test T1: a synthetic clip with a blend-shape curve, an Euler curve and an event came out with 1 track and no warning | tested |
| L7 | **Euler curves** (`m_EulerCurves`) | Same converter | T1 | tested |
| L8 | **Animation events** (`m_Events`: name and time of each event in the clip) | Same converter. AnimeStudio exports them [S1] | T1 | tested. Whether HSR puts hit timing in them is a **guess**; check in section 7 |
| L9 | **Short spikes when resampling down** | `resample()` keeps "about one key per 1/fps" by *dropping* keys, not by interpolating. If the drop leaves a track flat, it collapses to 2 keys | T1: a 60° one-frame spike at frame 7 of a 60 Hz clip survived at `--fps 60` and vanished (0°) at `--fps 30` | tested. At our current `--fps 60` this only matters if the source rate is above 60 |
| L10 | **`prop_JNT` and `dagger_All_JNT`** (the game's weapon carry bones) plus the 7 `Cloth*5_JNT` chain ends and `HairT2_JNT` | They are nodes in `welt.glb` but **not** in the skin's joint list, so they never become bones in Godot's `Skeleton3D` (194 bones) | `welt.glb`: `prop_JNT` is a child of `Root_M`, not a skin joint | verified. Whether the `Ani_*` clips key `prop_JNT` is unknown (one grep, section 7). If they do, the cane can ride that bone instead of a hand-tuned offset (welt-journey step 6 already guessed this) |
| L11 | **Material settings** (outline colour per material, specular and rim values, expression colours, `_UseUVChannel2`) | AnimeStudio's `exportMaterials` is `False` by default [S1 `App.config` L13]. When on, it writes `Materials/*.json` | Read in code. HoyoToon, the Blender Setup Wizard and StarRailNPRShader all build materials from these JSONs [S12, S13, S15] | verified |
| L12 | **Shared face textures**: `W_160_Maid_FaceMap_00`-style SDF face-shadow maps and `*_Face_ExpressionMap_00` are shared per body type, not per character | Probably not in a per-character export | HoyoToonManager.json lists them per body type [S12] | verified (that they are shared); that we miss them is a **guess** (no `FaceMap` file is in the repo) |
| L13 | **UV2–UV7** | AnimeStudio turns them off by default [S1 `App.config` L27] | Read in code | verified that they are off; whether HSR meshes have data there is unknown |
| L14 | **Story clips' body motion** (`Adv_Ani_*`) | Our notes say these "key only cloth and hair, not the body" and come out "barely moving" [S25]. Likely cause: the body is stored as **humanoid muscle curves**, which AnimeStudio writes as float curves with `classID: 95` [S1 `AnimationClipConverter.cs` L464] and which our converter ignores (L6) | — | **guess**; a 1-minute grep settles it (section 7) |

What we do **not** lose (verified): bone rotations, positions and scales for all 194 skinned bones at the source's own key times; textures; skin weights (4 per vertex [S1]); the bone names (CRC32 `path_<n>` names are resolved by our converter, which hashes every ancestor suffix) [S25].

---

## 3. Answers to the six questions

### 3.1 Every tool that can read these files (question 1)

Only the Razmoth → AnimeStudio family has HoYoverse's "Mr0k" decryption, the "ENCR" multi-bundle `.block` reader, HSR's Oodle compression and the HSR-specific ACL decoder [S1 `GameManager.cs`, `BundleFile.cs`, `AnimeStudio.ACL.SR`]. Every general Unity tool stops at the encryption.

| Tool | Opens HSR blocks? | Skinned mesh + weights | Blend shapes | Clips | Materials | Particles | Runs headless / on Linux | Status |
|---|---|---|---|---|---|---|---|---|
| **AnimeStudio** (Escartem) [S1, S2] | **Yes** | Yes (FBX, 4 weights) | Yes (FBX, multi-frame, plus shape curves) | Yes: `.anim` with every ACL sample at the clip's own rate; or FBX (converted to Euler angles) | JSON, off by default | Raw or JSON dump only, no converter | CLI has no window, so headless. **Windows x64 only** (`net9.0-windows;net10.0-windows`, `win-x64`, Windows-only native DLLs; README L18). Runs from WSL as a `.exe` (our setup). Wine reported to work (#75) | Active, HEAD 2026-11-14 |
| RazTools/Studio (original) [S3] | Older HSR only | FBX | FBX | Old ACL | — | No | Windows | **Archived** 2024-05-11 |
| YarikStudio, AnimeStudio-Manashiku [S3] | Older HSR | same as AnimeStudio | same | same | same | No | Windows | Folded into Escartem's fork |
| Perfare/AssetStudio [S5] | **No** | FBX | FBX | FBX, no ACL | — | No | Windows | Archived 2023-01-21 |
| aelurum/AssetStudio (AssetStudioMod) [S4] | **No**: its README says UnityCN is "Detection only … please use Razmoth's Studio or Escartem's AnimeStudio" | FBX | FBX | FBX, no ACL | JSON | No | **Native Linux CLI** | Active (v0.20.0.0, 2026-11-01) |
| AssetRipper [S6] | **No**: only None/LZMA/LZ4/LZ4HC/zstd; other bundles fail with "likely encrypted or using a custom compression" | Unity project export; its glTF export has rigid meshes only, no skin | (not in glTF) | Unity `.anim`, no HoYo ACL | Unity materials | In a Unity project | Linux, `--headless` | Active; GPLv3; a paid "Premium" tier is sold through donation sites, and no price is shown on its features page |
| UABEA / AssetsTools.NET [S7] | **No** | No mesh export | No | No | No | No | Linux nightly; the library is headless | Active |
| UnityPy [S8] | **No**: UnityCN AES only | `.obj` only | No | No | No | No | Python, headless | Active |
| SRMI / XXMI (3DMigoto GPU frame dumps) [S9] | Captures the running game, not files | Vertex buffers with **numbered** weight groups, no bone names | Partial | **None** (one pose from a buffer at most) | No | No | Windows | Active. The SRMI README warns of a "high risk of being banned" on official servers |

**Conclusion (verified):** no replacement exists. The useful moves are (a) use AnimeStudio's export more fully, and (b) stop losing data after it. A Linux-native AnimeStudio CLI looks possible but is unproven. aelurum's fork ships Linux builds of the same FBX and Oodle native layers with matching function names (63 of 64 FBX exports match), but the HSR ACL DLL and the texture decoder would need porting [S1, S4; **guess** on effort]. It would gain us little, because the `.exe` already runs fine from WSL.

### 3.2 How the rip communities get complete characters (question 2)

The communities that make HSR characters look right in Blender (HoyoToon, Festivity's StellarToon), Unity (HoyoToon, StarRailNPRShader), VRChat (Hoyo2VRC) and MMD all start from the **AnimeStudio FBX and textures**, like us. They also keep these extra pieces [S12–S17]:

| Extra data | What it does | Where it comes from | We keep it? |
|---|---|---|---|
| Tangent = smoothed outline normal | Outline direction without cracks at hard edges. HoyoToon and StarRailNPRShader also *recompute* it at import (weld by position, weight by angle, store in tangent) | Mesh | **No** (L1) |
| Vertex colour RGBA | R = AO multiplier, A = outline width (outline cut where A < 0.05), G/B = face outline and lip fixes | Mesh | **No** (L2) |
| UV1 | Back-face UVs for coats and skirts; face map UVs on game models (`_UseUVChannel2`) | Mesh | **No** (L3) |
| LightMap (R spec/rim mask, G AO and shadow threshold, B spec strength, A material ID = `floor(8 * a)`) | Toon shading per material zone | Texture | Exported, not used yet (brief 06) |
| Warm and cool ramps (8 materials × 2 rows) | Shadow colour per material | Texture | Exported, not used yet |
| `MaterialValuesPackLUT` | Spec, rim, outline colours per material ID | Texture | Exported ("material LUT"), not used yet |
| **FaceMap (SDF)** and **Face ExpressionMap**, shared per body type (`W_160_Maid_*`, `M_180_Male_*`, …) | Face shadow shape; cheek blush and shy shading | Texture, **separate shared asset** | Probably not (L12) |
| Material JSON (`m_SavedProperties`) | Outline colour ×8, specular ×8, rim, `_ExCheekColor`, nose line, stencil refs, UV channel flags | Material → JSON | **No** (L11) |
| Head forward/right/up vectors | Turns the face shadow with the head. StarRailNPRShader reads them from the head's model matrix: in Unity bone space, "+Y is forward, −Z is right, −X is up" | Computed at runtime from `Head_M` | Not needed yet (brief 06) |
| `Emo_*` face clips; Hoyo2VRC bakes each into a shape key | Expressions, blinks, mouth shapes | Animation (emotion folder) | **No** (L5) |
| Full skeleton incl. face, `*Part1` twist bones, `*_JNT` chains | Faces, deformation, cloth | Skeleton | Yes (194 bones), except prop/end bones (L10) |
| Delete `EffectMesh`, `EyeStar`, `Weapon_L/R`, `*_Low`, `AO_Bip` | Clean-up | Mesh names | Partly (our `drop_nodes`) |

**The official MMD route (reported):** HoYoverse publishes official MMD (PMX) models of HSR characters on aplaybox, account 516827875 [S24]. I could not open that site from here, so I could not read the model list or the readme terms. StarRailNPRShader's docs say "MMD models lack some detailed information, so the rendering may not be as good as ripped models" [S13]. MMD models have no lightmap, ramps, UV1 or vertex-colour data, and use a different face rig. So they are **not** a better source for us, apart from reference morphs. HSR's fan-creation guideline (via a repost) forbids selling extracted models [S24]. That is outside this project's scope, which is a private hobby build.

### 3.3 One command with a manifest (question 3)

Today's route takes about 5 manual hops: hsr-export → copy into `inbox/` → `pipeline.sh all` up to the bone-map stop → textures, rescale and import → `port_pack` with flags → `make_reset` → skin and data. Each hop has its own flags. A single `tools/hsr/hsr_character.py <id>` can drive all of them from **one manifest**. Everything below except the new sections already exists as a flag somewhere.

```jsonc
// pipeline/<id>/hsr.json  (new; small, can be committed; holds no game data)
{
  "id": "welt",
  "game_name": "Welt",                    // used in name/container filters
  "avatar_prefix": "Avatar_Welt_00",
  "game_version": "4.6.0",                // written by the tool, compared on next run
  "blocks": {                              // filled in by the tool from the asset map
    "model": ["<md5>.block"], "clips": ["…"], "emo": ["…"], "shared_face": ["…"]
  },
  "export": {
    "model": true, "materials_json": true, "uvs": [0, 1, 2, 3],
    "clips": "^Avatar_Welt_00_Ani_",       // battle set
    "emo_clips": "^Emo_Welt_00_",          // face set (new)
    "shared_textures": ["M_180_Male_FaceMap_00", "M_180_Male_Face_ExpressionMap_00"],
    "skip_types": ["Shader"]               // avoids the shader-parse blow-up
  },
  "import": { "route": "fbx-direct", "fps": 60, "fingers": true, "no_clearance": true },
  "bonemap_template": "hsr_unity",
  "root_motion": {}, "in_place": [], "trim": {}, "exclude_bones": [],
  "spring_chains": [{"root": "ClothBack1_JNT", "end": "ClothBack4_JNT", "keyed_rest": true}],
  "weapon": {"bone": "prop_JNT"},          // or hand + offset as today
  "outputs": {                              // written by the tool: what it produced, with hashes
    "fbx_sha1": "", "clips": {"Ani_Skill01": {"tracks": 0, "sample_rate": 0, "events": 0}}
  }
}
```

What the command does, in order (✓ = exists today, + = new):
1. + Check the asset map is current (section 3.5) and look up the blocks for the filters above.
2. ✓ Run AnimeStudio CLI. + In the **same run**, load the Avatar/Animator together with the clips, so curve paths, `blendShape.*` and `material.*` names resolve. AnimeStudio's CLI loads one file at a time and clears between files (`Program.cs` L185–192), and names stay `path_<crc>` unless the Avatar or Animator is loaded too [S1, S2 wiki]. Copying or linking the 2–4 needed blocks into one temp folder is a **guess** at how to get them into the same pass.
3. + Write a **drop report**: for each clip, the count of rotation, position, scale, Euler, float (blend shape, material, muscle) and PPtr curves and events, and `m_SampleRate`. Fail loudly if a kind is present that the next step would drop.
4. ✓ Convert the clips (`unity_anim_to_glb.py`, extended per section 2) and import them (`port_pack` with the manifest's flags), plus + the `Emo_*` clips into a separate `face` library.
5. ✓ `make_reset`, `ready_check`, sheets.
6. + Write `outputs` back into the manifest, so the next run can skip unchanged work (section 3.5).

### 3.4 Real keyed motion versus baked physics or runtime-driven motion (question 4)

- **ACL makes every track look the same.** HSR's decoder writes one key per sample for every bone, whether an animator keyed it or a physics bake produced it: `for sample_index < num_samples … sample_time = sample_index * (1/sample_rate)` [S1 `AnimeStudio.ACL.SR/dllmain.cpp` L86–123]. So **key density cannot tell them apart**. **Verified.**
- **What other projects do:**
  - **Name lists.** Hoyo2VRC uses keyword lists such as `"hair","cloth","skirt"` and sets up no physics itself [S14]. **Verified.**
  - **Keep the keys as the spring's moving rest pose.** VRChat PhysBones' "Is Animated" setting updates the rest position from the animation every frame instead of discarding it [S22]. **Verified.** This would fix Welt's ClothBack: today we *exclude* the chain and re-simulate from the bind pose. That loses the deliberate swing the animator put into Skill01 and Skill03.
- **An automatic test we can run, from our own data (guess, untested):** for each chain (`Cloth*`, `Hair*`, `Belt*`, `*_JNT`), compute:
  1. the angle from rest (Welt's ClothBack sits 80–96° off rest [S25]);
  2. the lag correlation between the chain's swing and its parent's angular speed (physics trails its parent by a few frames; keyed motion usually doesn't);
  3. high-frequency energy (simulated wobble).
  Flag chains that score high on all three for spring simulation with keyed rest. Use `hip_scan.gd` as a model for the tool.
- **Runtime-driven, not in clips at all:** face shadow direction (from the head matrix), expression shading (`_ExCheekIntensity`, `_ExShyIntensity`), dither fade and model scale. StarRailNPRShader drives them from a script [S13]. Whether HSR also keys them as material curves inside `Emo_*` clips is open. The drop report in 3.3 step 3 would show `material._Ex*` curves if they exist.
- **The real physics components** (HSR's own hair and cloth MonoBehaviour classes and their bone lists) were not found in any primary source. A way to find them (**guess**): AnimeStudio `--types MonoScript MonoBehaviour --export_type JSON` on the character's blocks, then match their object references to the `*_JNT` transforms. Brief 07 (cloth and hair) is the place to follow this up.
- **Godot side (tested that it exists):** Godot 4.8 has `SpringBoneSimulator3D` (`ClassDB.class_exists` is true in 4.8-stable). Whether it can take an animated rest pose per frame is for brief 07.

### 3.5 Detecting a game update without a full rebuild (question 5)

- **The block file name is the MD5 of its content.** Collapse Launcher (an open-source HoYo launcher with an HSR repair tool) builds each block's name from the MD5 stored in HSR's `BlockV` index: `Filename = $"{HexTool.BytesToHexUnsafe(md5Buffer)}.block"` [S10]. Its repair check hashes the local file with MD5 and compares it with that value (`StarRailRepairV2.Check.cs` L128). Hi3Helper.EncTool does the same independently (`assetName = $"{hashName}.block"`) [S11]. **Verified.** So a block whose content did not change **keeps its name** across updates, and a changed block gets a **new** name.
- **There are two block folders.** HSR keeps blocks in `StreamingAssets/Asb/Windows` **and** `Persistent/Asb/Windows`, and a flag bit marks persistent ones [S10]. **Verified.** A map built from StreamingAssets alone may miss hot-update blocks or point at stale ones. The persistent folder also holds local copies of the `BlockV` and `Start_BlockV` index files. **Guess:** the Persistent copy should win when both exist.
- **What an asset-map entry holds:** each asset-map entry is Name, Container, Source (the block path), PathID, Type, a hash and an Offset [S1 `AssetMap.cs`]. Loading the map returns **whole block files** that match the filters [S1 `AssetsHelper.cs`]. AnimeStudio has **no incremental or append build** [S1]. **Verified.**
- **Method (guess, built on the verified facts above):**
  1. Store the sorted list of block names from both folders next to the map (`hsr_map.blocks.txt`).
  2. After an update, list again. New names are new or changed blocks; missing names are removed ones. No hashing is needed.
  3. Build a small AnimeStudio map from **only the new blocks** (copy or hard-link them into a temp folder; the CLI takes a folder).
  4. Merge with a short MessagePack script: load the old entries, drop entries whose Source is gone, add the new entries, write `[GameType, entries]`.
  5. Re-export only characters whose `blocks` in the manifest (3.3) changed name.
- **Expected cost:** proportional to the changed blocks. A typical patch changes a fraction of the files, but I could not measure that here. Keep a full rebuild for when AnimeStudio itself updates or the merge looks wrong (entry counts differ by more than expected).
- **Changed ids:** path IDs live inside blocks. Because the manifest stores names and containers, not path IDs, a re-export after the merge finds the assets again by name.

### 3.6 Ranked changes

**Quality (most gain first):**
1. **Skip Blender for HSR models: import AnimeStudio's FBX directly with Godot 4.8's FBX importer.** In 4.8-stable's `fbx_document.cpp`: tangents from the file are kept and only generated when missing (L616–631, L753–761), UV1 becomes `UV2`, UV2–UV7 become `CUSTOM0–2` (L640–692), vertex colours are kept, and every blend-shape channel is kept, using its last (100 %) step (L496–508, L779) [S20]. This stops L1–L4 together. **Verified in code, tested on public FBX files**, not yet on a real HSR export. The vertex-colour tint that made us strip `COLOR_0` goes away once the toon shader (brief 06) reads the colour as data instead of the default material multiplying it.
2. **Export and import the face (`Emo_*` clips, plus the shared FaceMap and ExpressionMap).** The 72-bone face rig is already in the model and today it never moves. Blinks and mouth shapes give the most "alive" gain per hour. Our converter's suffix hashing already resolves `joint_face`-rooted CRC paths (read in `unity_anim_to_glb.py`).
3. **Extend `unity_anim_to_glb.py`:**
   - read `m_FloatCurves` (blend shapes as glTF morph weights ÷ 100; material curves into a side file), `m_EulerCurves` and `m_Events`;
   - read `m_SampleRate` instead of assuming it;
   - interpolate when resampling;
   - print the drop report.
   This stops L6–L9 and shows whether `Adv_*` clips are muscle clips (L14).
4. **Turn on `exportMaterials` and UV2–UV3** in `AnimeStudio.CLI.dll.config`, and keep the JSONs in `inbox/<id>/`. This feeds brief 06's shader with real outline colours and per-material values (L11, L13).
5. **Cloth chains: keep the keyed pose as the spring's rest target** instead of excluding the chain. Mount the cane on `prop_JNT` if the clips key it (L10).

**Speed (most gain first):**
1. **One command with a manifest** (3.3). It removes about 5 manual hops and the flag-copying between them. That is the biggest time sink in the journey logs, more than the 90 s export.
2. **Incremental map update from block-name diffs** (3.5) instead of a full rebuild after each patch.
3. **Export with the Avatar and Animator in the same run and with Shader parsing off.** This gives resolved names the first time (no `path_<crc>` and `blendShape.<crc>` puzzles). Turning off shaders cuts memory and probably avoids the stuck block. The CLI seeds types from `App.config`, where `"Shader":{"Item1":true,"Item2":true}` (parse and export) [S1 `App.config` L28]. `--types AnimationClip` alone does **not** turn shader parsing off, because unlisted types keep their config values [S1 `TypeFlags.cs`]. The fix is to set Shader to `{"Item1":false,"Item2":false}` in the config, or pass `--types … Shader:None`. **Verified in code, untested on the bad block.** AnimeStudio's own map builder already skips full shader parsing because "HSR ships individual shaders >100MB" (`AssetsHelper.cs` L618–619).
4. **Drop the Blender hop** (same change as quality #1). This also removes `convert`, `apply_textures` and possibly `rescale_mesh`. ufbx converts units for Godot, but whether the ×100 fix becomes unnecessary is a **guess**: test it.
5. **Skip unchanged work by hash:** store the block names and output hashes in the manifest's `outputs`; re-run only clips whose source block changed, and skip `Adv_*` clips unless the drop report shows body motion in them.

---

## 4. Options compared

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| A. Keep AnimeStudio, fix our side (Godot-direct FBX, converter curves, Emo clips, materials JSON, manifest script) | Everything in L1–L14 that the game actually has; one command | About 3–5 working sessions; free | Low. Each piece can be checked against Welt |
| B. AnimeStudio FBX with the clips inside (Animator export, `collectAnimations` on by default) | Model and clips in one file, names resolved | Free | Medium. It converts to Euler angles with an "unroll" filter [S1], and issue #125 reports a tangled armature for HSR clips in Blender [S2]. We would lose our exact quaternion path |
| C. Switch tool (AssetRipper, AssetStudioMod, UnityPy) | Linux-native and headless | Free (AssetRipper Premium is paid; price not listed) | **Does not work**: none opens HSR blocks |
| D. Linux-native AnimeStudio build | No WSL-to-Windows hop | Days of porting native DLLs | High, and little gain |
| E. Official MMD models | Clean licence-friendly files, morphs | Free download | Missing all game shading data; different rig; no battle clips |
| F. GPU frame dumps (XXMI) | Exact in-game mesh buffers | Free | No skeleton names, no clips; ban risk |

**Recommendation: option A.** The losses are ours, they are cheap to stop, and Welt is already on disk to check each fix against.

**What to try first, and how long:**
1. The 15-minute check in section 7 on Welt's existing export. It answers sample rate, events, muscle curves, `prop_JNT` and the in-between shapes.
2. Then **Godot-direct FBX for Welt** in a scratch copy of the project. Import `Avatar_Welt_00_Model_Chara.fbx` with Godot 4.8 and the bone map, and compare with `welt.glb`: attributes, blend shapes, size, facing. About 1–2 hours. If it holds, it replaces 3 pipeline steps.
3. Then the converter curve work and `Emo_*` clips (one session), then the manifest script (one to two sessions).

---

## 5. Tests I ran (scratch folders under `~/scratch`, outside the repo; nothing added to the repo)

- **T1, our clip converter, synthetic clip.** A 60 Hz, 1 s Unity YAML clip on a 4-node test rig. It had a rotation curve with a 60° spike at frame 7, an Euler curve, a `blendShape.Mouth_A` float curve and one event. Result with a copy of `tools/anim/unity_anim_to_glb.py`: `Ani_Spike 1.00s 1 tracks` at both `--fps 30` and `--fps 60`, with no warning about the dropped curves or event. Peak kept: 60.0° at 60 fps and **0.0° at 30 fps** (the track collapsed to 2 keys). **Tested** 2026-12-14.
- **T2, blend shapes with in-betweens.** Test files are public ufbx data at commit `29903ab` [S23]:
  - Blender 5.3.1 (`bpy` from PyPI):
    - `maya_blend_inbetween_7500_binary.fbx`: the stock importer raises the in-between error, and with our tolerant patch the mesh has **no** shape keys.
    - `maya_blend_shape_cube_7700_binary.fbx` (no in-betweens): both shapes and their animation are kept.
  - Godot **4.8-stable** headless, runtime `FBXDocument`:
    - The in-between file loads with **both** channels (`KeyBlend.LiftTop`, `KeyBlend.MoveToSide`), tangents present, and a blend-shape animation track (`TYPE_BLEND_SHAPE`).
  - **Tested** 2026-12-14.
- **T3, Blender → glb with our exact export flags** (`export_skins=True, export_animations=False, export_apply=False`). Output attributes: `COLOR_0, COLOR_1, NORMAL, POSITION, TEXCOORD_0` and 2 morph targets, with **no `TANGENT`**. **Tested.**
- **T4, Welt's committed model** (`assets/characters/welt/welt.glb`, read only):
  - 210 nodes, a 194-joint skin.
  - Meshes Body, Face, Face_Mask and Hair have only `JOINTS_0, NORMAL, POSITION, TEXCOORD_0, WEIGHTS_0` and 0 morph targets.
  - 72 bones under `joint_face`.
  - `prop_JNT`, `dagger_All_JNT`, 7 `Cloth*5_JNT` ends and `HairT2_JNT` are nodes that are not joints.
  - **Tested.**
- **Godot 4.8 class check:** `SpringBoneSimulator3D`, `FBXDocument`, `RetargetModifier3D`, `BoneConstraint3D` and `LookAtModifier3D` all exist. **Tested.**

The Godot probe script (paste into a scratch Godot project next to an FBX, run with `Godot --headless --path . --script res://probe.gd`):

```gdscript
extends SceneTree
func _init():
	for f in ["Avatar_Welt_00_Model_Chara.fbx"]:
		var doc := FBXDocument.new()
		var st := FBXState.new()
		if doc.append_from_file(ProjectSettings.globalize_path("res://" + f), st) != OK:
			print(f, " failed"); continue
		var root := doc.generate_scene(st)
		for n in root.find_children("*", "MeshInstance3D", true, false):
			var m: ArrayMesh = n.mesh
			var shapes := []
			for i in m.get_blend_shape_count(): shapes.append(m.get_blend_shape_name(i))
			var a := m.surface_get_arrays(0)
			print(n.name, " shapes ", shapes, " tangent ", a[Mesh.ARRAY_TANGENT] != null,
				" colour ", a[Mesh.ARRAY_COLOR] != null, " uv2 ", a[Mesh.ARRAY_TEX_UV2] != null)
		root.free()
	quit()
```

## 6. What I could not verify or test

- Nothing ran on real HSR blocks: no game install here.
- The `Shader:None` fix for the 8 GB block is untested.
- Incremental map merge is a design, not run code.
- Godot-direct import of a real HSR FBX (scale, facing, bone orientation, tangent sign) is untested. AnimeStudio negates tangent X on export [S1 `ModelConverter.cs` L401], so the outline direction needs one visual check.
- HSR's real clip sample rate (30 or 60) and whether ACL clips have scale curves (HSR's ACL decoder has scale decoding commented out [S1]). AnimeStudio reads and **discards** an extra SR block of `m_AclClipData` and `m_AclBindings` at the clip's top level (`AnimationClip.cs` L2262–2267). What it holds is unknown and may be more lost curves.
- Whether HSR's Face mesh has its own blend shapes. Our Blender patch says "facial morph targets (Honkai: Star Rail exports)", so the FBX had at least one in-between channel. Community tools build faces from bones. Both can be true; section 7 settles it.
- The hsr-export skill itself (it lives in `~/.claude/skills/`, not in the repo).
- The official MMD downloads and their terms (aplaybox would not load here).
- HSR's runtime cloth and hair component class names.

## 7. The 15-minute check on Welt's existing export (run on the owner's PC; read only)

From the folder that holds Welt's `.anim` files (`inbox/welt/hsr_export/avatar_00/anim`):

```bash
grep -h "m_SampleRate" *.anim | sort | uniq -c                      # real clip rate
grep -l "classID: 95" Avatar_Welt_00_Adv_Ani_*.anim | wc -l           # muscle (humanoid) curves in story clips? (L14)
grep -c "attribute: blendShape\." *.anim | grep -v ":0"              # blend-shape curves in clips (L6)
grep -c "attribute: material\." *.anim | grep -v ":0"                # material curves (L6)
grep -A3 "m_Events:" Avatar_Welt_00_Ani_Skill01.anim                  # hit events? (L8)
grep -c "prop_JNT" Avatar_Welt_00_Ani_*.anim | grep -v ":0"          # weapon bone keyed? (L10)
grep -A1 "m_EulerCurves:" *.anim | grep -c "curve:"                  # >0 means some clip has Euler curves (L7)
```

Then run the probe script above on `Avatar_Welt_00_Model_Chara.fbx` to see the blend shapes, tangents, colours and UV2 that Godot keeps.

---

## 8. Self-review

- **Over-claims removed:** I do not claim HSR puts hit timing in events or that `Adv_*` clips are humanoid; both are marked guess with a check. I do not claim the Godot-direct route is finished; it is tested only on public files.
- **Possible omission:** audio and effects extraction are out of scope (briefs 02 and 03). Shader use of the extra data is brief 06. Cloth simulation detail is brief 07.
- **Staleness:** every tool version and date above was read on 2026-12-14. AnimeStudio and Godot move fast, so recheck `git ls-remote https://github.com/Escartem/AnimeStudio` before acting.

## 9. Sources (all read 2026-12-14)

- [S1] Escartem/AnimeStudio at commit `76234e9f6f5a839504f41f9612719529fe2309a5` (2026-11-14). Read: https://github.com/Escartem/AnimeStudio/tree/76234e9f6f5a839504f41f9612719529fe2309a5. Mark: verified.
  - `README.md` L18 ("Both builds are Windows x64 only"), L52–57.
  - `AnimeStudio.CLI/AnimeStudio.CLI.csproj` L4, L7.
  - `AnimeStudio.CLI/App.config`: L13 `exportMaterials False`, L19 `exportBlendShape True`, L27 `uvs`, L28 `types`.
  - `AnimeStudio.CLI/Program.cs` L156–192. `AnimeStudio.CLI/Settings.cs` L47. `AnimeStudio.CLI/Components/CommandLine.cs`.
  - `AnimeStudio/AssetsHelper.cs` L618–619 and L702. `AnimeStudio/AssetMap.cs` (entry keys 0–6). `AnimeStudio/BundleFile.cs` (L44 `OodleHSR`, L146 `ENCR`). `AnimeStudio/GameManager.cs`. `AnimeStudio/TypeFlags.cs`.
  - `AnimeStudio/Classes/AnimationClip.cs` L2262–2267.
  - `AnimeStudio.Utility/YAML/AnimationClipConverter.cs` L262–283, L464. `AnimeStudio.Utility/YAML/AnimationClipExtensions.cs` L151–202. `AnimeStudio.Utility/YAML/CustomCurveResolver.cs` L25, L68.
  - `AnimeStudio.Utility/ModelConverter.cs` L191, L401. `AnimeStudio.ACL/AnimeStudio.ACL.SR/dllmain.cpp` L86–123.
- [S2] AnimeStudio tracker. Mark: reported (some pages were cached copies; the dates of those copies are in brackets).
  - Issues https://github.com/Escartem/AnimeStudio/issues/75, /issues/99, /issues/122 (cache 2026-09-27), /issues/125 (cache 2026-09-27).
  - Pull requests /pull/100, /pull/139.
  - Wiki https://github.com/Escartem/AnimeStudio/wiki/Common-Issues (cache 2026-10-08).
- [S3] Razmoth lineage. Mark: verified.
  - https://github.com/RazTools/Studio (archived 2024-05-11, README "Project has been temporarily suspended").
  - https://github.com/yarik0chka/YarikStudio
  - https://github.com/hengtek/AnimeStudio-Manashiku
- [S4] https://github.com/aelurum/AssetStudio (README UnityCN note; v0.20.0.0, 2026-11-01). Mark: verified.
- [S5] https://github.com/Perfare/AssetStudio (archived 2023-01-21). Mark: verified.
- [S6] AssetRipper. Mark: verified.
  - https://github.com/AssetRipper/AssetRipper (master 2026-12-13: `Arguments.cs` `--headless`; compression types; `GlbLevelBuilder` rigid meshes only).
  - https://assetripper.com/guide/prevention/asset-bundles.html
  - https://assetripper.com/premium/features/index.html
- [S7] https://github.com/nesrak1/UABEA and https://github.com/nesrak1/AssetsTools.NET. Mark: verified.
- [S8] https://github.com/K0lb3/UnityPy (1.26.0, commit 2026-12-11). Mark: verified.
- [S9] GPU frame-dump tools. Mark: verified.
  - https://github.com/SilentNightSound/SR-Model-Importer (README ban warning)
  - https://github.com/leotorrez/XXMI-Tools
  - https://github.com/SpectrumQT/XXMI-Launcher
- [S10] CollapseLauncher/Collapse at `15fdeb1c64f03d9b8994d8660cbf68fd627f15e4` (2026-12-11). Mark: verified.
  - `CollapseLauncher/Classes/RepairManagement/StarRailV2/Struct/Assets/StarRailAssetBlockMetadata.cs` L135–145.
  - `.../Struct/Assets/StarRailAssetGenericFileInfo.cs` L24.
  - `.../StarRailV2/StarRailPersistentRefResult.cs`, `.../StarRailV2/StarRailRepairV2.Check.cs` L128.
  - Read: https://github.com/CollapseLauncher/Collapse/tree/15fdeb1c64f03d9b8994d8660cbf68fd627f15e4
- [S11] Hi3Helper libraries. Mark: verified.
  - CollapseLauncher/Hi3Helper.EncTool at `3835f87858bced42e857fd88c41429f98d5f5682`: `Parser/SRMetadata/SRMetadataReader/Asb/SRAsbMetadata.cs` L109.
  - CollapseLauncher/Hi3Helper.Sophon at `6598c16cb886f92b4c9737d9544f667df31d7c2c`: `Protos/SophonManifestProto.proto`, `Protos/SophonPatchProto.proto`.
- [S12] Hoyotoon/HoyoToon at `d9e5ca2f312bf16fba89dee67d32c08b482dcda4` (2026-08-10). Mark: verified.
  - `Shaders/Honkai Star Rail/Includes/HoyoToonStarRail-program.hlsl` L199, L213, L219, L361.
  - `HoyoToonStarRail-inputs.hlsli`, `HoyoToonStarRail-common.hlsl`, `HoyoToonManager.json`, `Scripts/Editor/Manager/Meshes/HoyoToonMeshManager.cs`.
- [S13] stalomeow's StarRailNPRShader (archived). Mark: verified.
  - https://github.com/stalomeow/StarRailNPRShader at `bf44567f389834b8be5e3095e5ff507caa8764fb` (character shaders, `NormalUtility.SmoothAndStore`, `Presets/AvatarModel.preset`).
  - Docs: https://github.com/stalomeow/StarRailNPRShaderDocs
- [S14] Hoyotoon/Hoyo2VRC at `8988b8e54307df8ba22a70d833b89267fc8cc33f` (archived): `functions/model.py` L627 `face_rig_to_shapekey`, `functions/converter.py`, `functions/armature.py`. Mark: verified.
- [S15] Blender Setup Wizard and fork. Mark: verified.
  - https://github.com/michael-gh1/Addons-And-Tools-For-Blender-miHoYo-Shaders (HSR import, material JSON importer, head driver)
  - https://github.com/PaoloESAN/gacha-setup (HSR face rig and Emo families, 2026-12-11)
- [S16] https://github.com/stalomeow/StarRailMotionCapture (README: face capture needs "models with facial skeleton"). Mark: verified.
- [S17] https://github.com/jinghangyan/StarRail_CatCakesDesktopPet `tools/anim2clip.py` (Emo clips rooted at `joint_face`, CRC32 paths). Mark: verified.
- [S18] Blender FBX importer, `main` at `19b49268ac05cb5f3acdecb16927c0342a6836f8`: https://raw.githubusercontent.com/blender/blender/main/scripts/addons_core/io_scene_fbx/import_fbx.py L1962 (`raise RuntimeError("FBX in-between Shapes are not currently supported")`). Same in `blender-v4.5-release` L1954. Mark: verified, and tested with bpy 5.3.1.
- [S19] glTF-Blender-IO `main`: https://raw.githubusercontent.com/KhronosGroup/glTF-Blender-IO/main/addons/io_scene_gltf2/__init__.py (`export_tangents` default `False`, `export_morph` default `True`). Mark: verified, and tested.
- [S20] Godot `4.8-stable` (`6b1d9928daae3867beddb1110a99468b4b09cf34`): https://raw.githubusercontent.com/godotengine/godot/4.8-stable/modules/fbx/fbx_document.cpp L496–508, L616–631, L640–692, L753–761, L779. Mark: verified, and tested with the 4.8-stable Linux build.
- [S21] Unity 2019.4 manual and scripting reference. Mark: verified.
  - https://docs.unity3d.com/2019.4/Documentation/ScriptReference/Mesh.AddBlendShapeFrame.html
  - https://docs.unity3d.com/2019.4/Documentation/ScriptReference/EditorCurveBinding.html
  - https://docs.unity3d.com/2019.4/Documentation/ScriptReference/AnimationClip-frameRate.html
  - https://docs.unity3d.com/2019.4/Documentation/Manual/GenericAnimations.html
  - https://docs.unity3d.com/2019.4/Documentation/Manual/ExecutionOrder.html
- [S22] VRChat PhysBones, "Is Animated": https://creators.vrchat.com/common-components/physbones. Mark: verified.
- [S23] ufbx test data at `29903ab594e6c569e41ec1bf683aff23a5356116`: https://github.com/ufbx/ufbx (`data/maya_blend_inbetween_7500_binary.fbx`, `data/maya_blend_shape_cube_7700_binary.fbx`). Mark: used in tests.
- [S24] Official MMD models and fan guideline. Mark: reported.
  - Official HSR MMD account https://www.aplaybox.com/u/516827875 (linked from [S13] docs; the page did not load here).
  - HoYoLAB reposts https://www.hoyolab.com/article/18751219 and https://www.hoyolab.com/article/24295627.
  - HSR fan-creation guideline V2.0 via repost: https://news.17173.com/content/04192024/103004417.shtml
- [S25] This repo at `1f3f14e` (all read only):
  - `docs/pipeline/welt-journey.md`, `archer-journey.md`, `mydei-journey.md`, `porting.md`, `README.md`
  - `.claude/skills/hsr-character-import/SKILL.md`
  - `tools/anim/unity_anim_to_glb.py`, `tools/blender/pipeline_common.py`, `tools/blender/convert_to_glb.py`, `tools/pipeline/apply_textures.py`
  - `tools/hsr/README.md`, `pipeline/welt/manifest.json`, `assets/characters/welt/welt.glb`

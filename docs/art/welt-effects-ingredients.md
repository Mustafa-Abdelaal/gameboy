# Welt effects: shopping list (what each HSR effect is made of)

> **Read this first**
> 1. This lists, for each of Welt's attack effects in Honkai: Star Rail, the textures, meshes, materials and particle numbers it is built from. It is step 1 (the list); step 2 is exporting the textures and meshes, step 3 rebuilding them in Godot.
> 2. 76 effect prefabs were dumped (38 effects, each also in `_lod0` and `_lod1` copies; the copies repeat the base effect at lower quality, so only the base is tabled). Raw dumps: `C:\Users\Mustafa\Downloads\hsr\welt\effects_dump\` (WSL `/mnt/c/Users/Mustafa/Downloads/hsr/welt/effects_dump/`).
> 3. Not recovered: emission counts and rates (the tool cannot read that part of a particle system), and shader names (the game stores shaders without names; they are shown as `sh12345`, the last 5 digits of the shader id, and the blend mode tells additive from alpha). Particle numbers are read by hand from raw bytes and checked against the 742 particle systems for sanity; treat them as good guides, not exact.

## What the names mean

HSR names Welt's moves `skill01` (basic attack), `skill02` (the skill that hits 3 times), `skill03` (ultimate, the black hole), `mazeattack` and `mazeskill` (the overworld attack and the technique). In our game they map to Welt's clips like this (from `docs/handoffs/welt.md`):

| Our move | Our clip | HSR effect prefabs used |
|---|---|---|
| Basic | `Ani_Skill01` | `skill01_*` |
| Light combo (2 hits) | `Ani_MazeAttack01` | `mazeattack_*` (nearest match; HSR has no real light combo, this is the overworld attack) |
| Heavy (3 hits) and signature | `Ani_Skill02` | `skill02_*` (`hit01`, `hit02`, `hit03` are the three hits) |
| Ultimate (black hole) | `Ani_Skill03` | `skill03_*` (`start01` to `start16` are timed pieces of one long effect) |
| Assist | `Ani_MazeSkill01` | `mazeskill_appear` (nearest match) |
| Other | none | `common_weaponstart/end` (cane appears and goes away, animator only, no particles), `idleshow_01` |

There is no separate HSR "assist" or "light" effect set, so those rows are approximations. Support (`Ani_Skill01_Ready`) has no own prefab either; `skill02_ready` and `skill03_ready` are the "ready" glows.

## How to read the tables

- **Layer**: the name of the child object in the prefab. Each layer is one particle system with one renderer.
- **Material (blend, shader id)**: blend `additive` = adds light (glows, sparks), `alpha` = normal see-through blend, `opaque/none` = no blend settings stored (distortion layers). `emis` is the material's `_EmissionIntensity`, `col` its `_MainColor` (r,g,b,a).
- **Textures**: the image names a material uses. Source paths are in the export list at the end.
- **Mesh**: the particle layer draws this mesh instead of a flat camera-facing quad. `-` means the default flat quad (billboard). `Plane`, `Cylinder`, `Sphere`, `Quad` are plain built-in shapes.
- **Particle numbers**: duration (system length in seconds) / `once` or `loop` (the loop flag, a best reading) / start lifetime in seconds / start speed / start size / start colour (two colours when it picks between them). "a to b" means a random value between a and b. "curve" means it follows a curve over time.
- Many effects have layers with duration 5 s and lifetime 0.2 s: duration is how long the system keeps spawning, lifetime is how long each particle lives. Mixed up easily, so keep both.
- `life 50` on the black hole ball layers means the ball stays up for the whole ultimate.

## How this was dumped

Tools: `AnimeStudio.CLI.exe` (in `C:\Users\Mustafa\Downloads\AnimeStudio-net10-76234e9f6f5a839504f41f9612719529fe2309a5\`), asset map `Maps\hsr_map.map`, game bundles in `E:\Games\Star Rail\Games\StarRail_Data\StreamingAssets\Asb\Windows\`. Recipe that worked (Windows paths; run from WSL with `cwd` set to the tool folder):

1. Find the prefabs: the cached map scan `~/.cache/hsr-export/welt.json` (made by `hsr_export.py list welt`) has entries whose container path contains `effects/eff_prefab/eff_avatar/eff_welt_00/`. All 76 prefabs sit in one block, `8ef76b8f053389f253959755c5d1bbf4.block`. (Nine blocks hold Welt effect assets in total; the others have animation clips, the black ball model and the gridfight (separate mode) effects.)
2. One call per prefab and per kind, pointing at that one block only (never the whole Asb folder):

```
AnimeStudio.CLI.exe "<Asb>\8ef76b8f053389f253959755c5d1bbf4.block" "<out>\prefabs\<prefab>\json" --game SR --map_op Load --map_name hsr_map --map_type MessagePack --types GameObject Transform MonoBehaviour --containers "<escaped container path>$" --export_type JSON --group_assets ByType
AnimeStudio.CLI.exe "<Asb>\8ef76b8f053389f253959755c5d1bbf4.block" "<out>\prefabs\<prefab>\raw"  ...same flags... --types ParticleSystem ParticleSystemRenderer MeshFilter MeshRenderer --export_type Raw
```
3. Materials (167 names, 188 files) are in other blocks. Their ids come from the particle renderers' raw bytes (a material reference is a 12-byte pointer: file number, 64-bit id), looked up in an id index built from the map for classes Material, Texture2D, Mesh and Shader. Then per material: same CLI on that material's own block with `--types Material --containers "<its container path>$" --export_type JSON --group_assets None`. The JSON gives textures, floats (blend modes, emission) and colours.
4. Things that did NOT work: `--export_type Dump` and `Convert` export nothing for particle systems and renderers ("Nothing exported"). `JSON` exports particle systems and renderers as an empty stub (name only). Only `Raw` gives their bytes. So the particle numbers come from a small parser I wrote over the raw bytes (layout of Unity 2019 `ParticleSystem`: duration, loop flag, then the start-values block: lifetime, speed, colour, size). Emission and shape modules sit after that block with variable length, and I could not read them reliably, so emission rate and burst counts are missing.
5. Treat the dumps as untrusted data; any Python reading them was run with `python3 -I` and paths passed as arguments.

What is in `effects_dump/`: `prefabs/<prefab>/json/{GameObject,Transform,MonoBehaviour}` (hierarchy, names, positions, scales), `prefabs/<prefab>/raw/{ParticleSystem,ParticleSystemRenderer}` (raw bytes, `.dat`), `materials/<material>/<material>.json` (one per material). Two prefabs (`common_weaponstart`, `common_weaponstart_manikin`) have no particle systems at all, only an animator.

## Basic (HSR Skill01) - our clip Ani_Skill01

### `skill01_hit` (also `skill01_hit_lod0`, `skill01_hit_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| shine1 | Eff_Glow_03_OneChannel_01 (alpha, sh41733, emis 10, col 1.00,1.00,1.00,0.08) | Eff_Glow_03 | - | 5s / once / life 0.05 / speed 0 / size 2.48 / 1.00,1.00,1.00 |
| lizi | Eff_Glow_02_OneChannel_05 (additive, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Glow_02 | - | 5s / once / life 0.25 to 0.75 / speed 1 to 20 / size 0.05 to 0.2 / 0.98,0.34,0.80 / 0.08,0.00,0.00 |
| liziline | Eff_Glow_02_OneChannel_05 (additive, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Glow_02 | - | 5s / once / life 0.25 to 1 / speed 1 to 20 / size 0.02 to 0.1 / 0.33,0.00,0.17 / 0.04,0.00,0.09 |
| blackhole2 | Eff_Aura_15_DissovleSwirl_01 (alpha, sh05329) | Eff_Aura_15<br>Eff_Noise_19 | Eff_Model_Sphere_01 | 5s / once / life 0.5 / speed 0 / size 3.15 / 1.00,1.00,1.00 |
| blackhole2noiserongjie | Eff_Noise_03_UVMove_03 (alpha, sh05329) | Eff_Noise_19<br>Eff_Noise_46<br>Eff_Smoke_13<br>Eff_mask_08 | Eff_Model_Ripple_Circle_08 | 1s / once / life 1 / speed 0 / size 1 / 1.00,1.00,1.00 |
| glow | Eff_Glow_05_OneChannel_01 (alpha, sh41733, emis 10, col 1.00,1.00,1.00,0.08) | Eff_Glow_05 | - | 5s / once / life 0.3 / speed 0 / size 2.31 / 1.00,1.00,1.00 |
| Distortion | Eff_Distortion_03_03 (opaque/none, sh64287) | Eff_Distortion_03 | Plane001 | 1s / once / life 0.2 / speed 0 / size 3 / 1.00,1.00,1.00 |
| blackhole2cloud1 | Eff_Trail_62_UVMove_01 (alpha, sh05329) | Eff_Noise_19<br>Eff_Noise_20<br>Eff_Trail_62 | Eff_Model_Ring_17 | 5s / once / life 0.7 / speed 0 / size 0.75 to 1.25 / 1.00,1.00,1.00 |
| blackhole2noise1 | Eff_Noise_03_UVMove_01 (alpha, sh73039, col 1.00,1.00,1.00,0.27) | Eff_Noise_05<br>Eff_Smoke_13<br>Eff_mask_08 | Eff_Model_Ripple_Circle_08 | 1s / once / life 0.5 / speed 0 / size 2.5 / 1.00,1.00,1.00 |
| shine2 | Eff_Spark_01_OneChannel_01 (alpha, sh41733, emis 10, col 1.00,1.00,1.00,0.08) | Eff_Spark_01 | - | 5s / once / life 0.2 / speed 0 / size 6 / 1.00,1.00,1.00 |
| blackhole2noise2 | Eff_Noise_45_UVMove_01 (alpha, sh73039, col 1.00,1.00,1.00,0.50) | Eff_Mask_07<br>Eff_Noise_05<br>Eff_Noise_20 | Eff_Model_Ripple_Circle_01 | 1s / once / life 0.45 / speed 0 / size 10 / 1.00,1.00,1.00 |

### `skill01_start01` (also `skill01_start01_lod0`, `skill01_start01_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| glow | Eff_Glow_36_OneChannel_01 (additive, sh41733, emis 10, col 1.00,1.00,1.00,0.04) | Eff_Glow_36 | - | 1s / once / life 0.3 / speed 0 / size 3 / 1.00,1.00,1.00 |
| light | Eff_Lightning_05_OneChannel_01 (alpha, sh41733, emis 7, col 1.00,1.00,1.00,0.10) | Eff_Lightning_05 | - | 1s / once / life 0.2 / speed 0.1 / size 0.3 / 1.00,1.00,1.00 |
| lizi | Eff_Glow_04_OneChannel_New (alpha, sh41733, emis 9, col 1.00,1.00,1.00,0.10) | Eff_Glow_04 | - | 1s / once / life 1 to 1.5 / speed 0.2 / size 0.01 to 0.02 / 0.48,0.21,0.50 / 0.06,0.00,0.00 |
| glowblend | Eff_Glow_36_OneChannel_02 (alpha, sh41733, emis 0.8, col 1.00,1.00,1.00,0.10) | Eff_Glow_36 | - | 1s / once / life 0.3 / speed 0 / size 3 / 1.00,1.00,1.00 |
| liziline2 | Eff_Glow_02_OneChannel_05 (additive, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Glow_02 | - | 5s / once / life 0.3 to 0.5 / speed 1 to 10 / size 0.02 to 0.05 / 0.48,0.00,0.52 / 0.08,0.00,0.00 |
| baodian | Eff_Glow_42_OneChannel_02 (alpha, sh41733, emis 7, col 1.00,1.00,1.00,0.13) | Eff_Glow_42 | - | 1s / once / life 0.3 / speed 0 / size 3 / 1.00,1.00,1.00 |
| lizi | Eff_Glow_02_OneChannel_05 (additive, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Glow_02 | - | 5s / once / life 0.5 to 1 / speed 1 to 5 / size 0.02 to 0.05 / 0.95,0.38,1.00 / 0.08,0.00,0.00 |

### `skill01_start02` (also `skill01_start02_lod0`, `skill01_start02_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| lighting | Eff_Lightning_03_OneChannel_02 (alpha, sh41733, emis 15, col 1.00,1.00,1.00,0.20) | Eff_Lightning_03 | - | 0.25s / once / life 0.35 to 0.4 / speed 0.001 / size 0.4 to 0.5 / 1.00,0.00,0.86 / 0.33,0.00,1.00 |
| shine1 | Eff_Flash_01_Dissovle_New (alpha, sh05329) | Eff_Flash_01<br>Eff_Noise_01 | - | 0.5s / once / life 0.2 / speed 0 / size 1.5 / 1.00,1.00,1.00 |
| lizi | Eff_Glow_02_OneChannel_05 (additive, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Glow_02 | - | 0.5s / once / life 0.5 to 1 / speed 0.1 to 0.3 / size 0.02 to 0.05 / 0.08,0.00,0.00 |
| shine | Eff_Glow_12_OneChannel_02 (additive, sh41733, emis 8, col 1.00,1.00,1.00,0.10) | Eff_Glow_12 | - | 0.5s / once / life 0.25 / speed 0 / size 6 / 1.00,1.00,1.00 |

### `skill01_start_hit` (also `skill01_start_hit_lod0`, `skill01_start_hit_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| lighting | Eff_Lightning_03_OneChannel_02 (alpha, sh41733, emis 15, col 1.00,1.00,1.00,0.20) | Eff_Lightning_03 | - | 0.25s / once / life 0.35 to 0.4 / speed 0.001 / size 0.5 to 2 / 0.25,0.00,0.30 / 1.00,0.00,0.84 |
| Ripple_Ring02 | Eff_Ripple_01_Dissovle_Swirl_45 (alpha, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Mask_01<br>Eff_Noise_02<br>Eff_Noise_05 | Eff_Model_Ripple_Circle_03 | 1s / once / life 0.7 / speed 0 / size 2.2 / 1.00,1.00,1.00 |
| blackhole | Eff_Aura_82_UVMove_02 (alpha, sh73039, col 1.00,1.00,1.00,0.80) | Eff_Aura_83<br>Eff_Noise_05<br>Eff_Smoke_04 | - | 1s / once / life 0.7 / speed 0 / size 0.5 to 1 / 0.00,0.07,0.07 |
| startlizi | Eff_Glow_02_OneChannel_05 (additive, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Glow_02 | - | 0.5s / once / life 0.25 to 0.3 / speed -10 to -1 / size 0.02 to 0.2 / 0.25,0.00,0.30 / 0.00,0.00,0.00 |
| blackholeglow | Eff_Smoke_04_1_UVMove_04 (alpha, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Noise_05<br>Eff_Smoke_04_1 | - | 1s / once / life 0.7 / speed 0 / size 0.72 to 1.35 / 0.00,0.07,0.07 |
| lighting02 | Eff_Mask_49_UVMove_01 (alpha, sh73039) | Eff_Mask_16<br>Eff_Mask_49<br>Eff_Noise_05 | Eff_Model_Lighting_03_01, Eff_Model_Lighting_03_02, Eff_Model_Lighting_03_03, Eff_Model_Lighting_03_04 | 0.3s / once / life 0.15 to 0.3 / speed 1e-05 / size 0.5 to 1 / 1.00,0.00,0.84 / 0.00,0.00,0.00 |
| Distortion | Eff_Distortion_03_03 (opaque/none, sh64287) | Eff_Distortion_03 | Plane001 | 0.5s / once / life 0.2 / speed 0 / size 2.4 / 1.00,1.00,1.00 |


## Heavy 3 hits / signature (HSR Skill02, 3-hit skill) - our clip Ani_Skill02

### `skill02_common_adddamage` (also `skill02_common_adddamage_lod0`, `skill02_common_adddamage_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| streak01 (1) | Eff_Streak_08_Dissovle_New_14 (alpha, sh05329) | Eff_Noise_19<br>Eff_Streak_08 | - | 1s / once / life 0.2 to 0.35 / speed -0.1 to -0.01 / size 2 / 0.55,0.42,1.00 / 0.61,0.70,1.00 |
| lizi (1) | Eff_Glow_04_OneChannel_New 1 (alpha, sh41733, emis 9, col 1.00,1.00,1.00,0.10) | Eff_Splash_05 | - | 5s / once / life 0.0001 to 1.5 / speed 1 to 30 / size 0.05 to 0.1 / 0.56,0.34,0.98 / 1.00,1.00,1.00 |
| Wave_01 (6) | Eff_Spark_05_OneChannel_02 (alpha, sh41733, emis 20, col 1.00,1.00,1.00,0.10) | Eff_Spark_05 | - | 1s / once / life 0.2 / speed 0 / size 6 to 7 / 0.00,0.00,0.00 |

### `skill02_hit01` (also `skill02_hit01_lod0`, `skill02_hit01_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| light | Eff_Lightning_03_OneChannel_02 (alpha, sh41733, emis 15, col 1.00,1.00,1.00,0.20) | Eff_Lightning_03 | - | 1s / once / life 0.25 / speed 0.1 / size 1 to 2 / 1.00,1.00,1.00 |
| Star (21) | Eff_Line_05_Dissolve_28 (alpha, sh05329) | Eff_Noise_19<br>Eff_Streak_08 | - | 1s / once / life 0.15 to 0.3 / speed -6.23 / size 1 to 1.5 / 0.15,0.15,0.15 |
| shine (1) | Eff_Streak_04_OneChannel_New (alpha, sh41733, emis 4, col 1.00,1.00,1.00,0.10) | Eff_Streak_04 | - | 1.3s / once / life 0.1 / speed 0 to 0 / size 0.4 / 1.00,0.91,0.71 |
| crannyline1 | Eff_Line_10_OneChannel_01 (alpha, sh41733, emis 4.5, col 1.00,1.00,1.00,0.10) | Eff_Star_01 | - | 0.25s / once / life 0.5 / speed 0.1 / size 2.5 / 0.00,0.07,0.07 |
| shine_dark (1) | Eff_Streak_04_OneChannel_New (alpha, sh41733, emis 4, col 1.00,1.00,1.00,0.10) | Eff_Streak_04 | - | 1.3s / once / life 0.15 / speed 0 to 0 / size 0.5 to 1.5 / 1.00,0.91,0.71 |
| crannyline (1) | Eff_Line_15_Dissolve_07 (alpha, sh05329) | Eff_Mask_52<br>Eff_Noise_01<br>Eff_Noise_05<br>Eff_Noise_43 | - | 0.25s / once / life 0.4 / speed 10 / size 0.63 / 0.00,0.07,0.07 |
| crannyline | Eff_Line_15_Dissolve_02 (alpha, sh05329) | Eff_Aura_83<br>Eff_Mask_52<br>Eff_Noise_01<br>Eff_Noise_05 | - | 0.25s / once / life 1.2 / speed 10 / size 0.63 / 0.00,0.07,0.07 |
| lizi | Eff_Mask_48_UVMove_01 (additive, sh73039) | Eff_Noise_08<br>Eff_Star_01 | - | 1.5s / once / life 0.3 / speed -20 to -4 / size 0.03 to 0.08 / 1.00,1.00,1.00 |
| 3 (5) | Eff_trashice_04_OneChannel_03 (alpha, sh41733, emis 6, col 1.00,1.00,1.00,1.00) | Eff_trashice_04 | - | 1s / once / life 0.1 to 0.6 / speed 20 to 50 / size 0.01 to 0.15 / 1.00,0.50,0.86 / 0.71,0.32,1.00 |
| lighting | Eff_Trail_60_Dissolve_05 (alpha, sh05329) | Eff_Noise_02<br>Eff_Noise_25<br>Eff_Trail_60 | - | 0.25s / once / life 0.4 / speed 0.001 / size 1.5 / 0.00,0.07,0.07 |
| crannyline2 | Eff_Mask_52_OneChannel_01 (alpha, sh41733, emis 3, col 1.00,1.00,1.00,0.10) | Eff_Mask_52 | - | 0.25s / once / life 1.2 / speed 10 / size 0.63 / 0.00,0.07,0.07 |
| crannyline1 | Eff_Line_15_Dissolve_06 (alpha, sh05329) | Eff_Aura_82<br>Eff_Noise_01<br>Eff_Noise_05<br>Eff_Symbol_72 | - | 0.25s / once / life 1.3 / speed 0.01 / size 2.44 / 0.00,0.07,0.07 |
| Smoke_Slow (4)_1 (6) | Eff_Spark_12_OneChannel_06 (alpha, sh73039, col 1.00,1.00,1.00,1.00) | Eff_Mask_49 | Eff_Model_Ripple_Circle_01_Uv | 1s / once / life 0.2 / speed 0 / size 5 / 0.00,0.07,0.07 |

### `skill02_hit02` (also `skill02_hit02_lod0`, `skill02_hit02_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| crannyline (1) | Eff_Line_15_Dissolve_07 (alpha, sh05329) | Eff_Mask_52<br>Eff_Noise_01<br>Eff_Noise_05<br>Eff_Noise_43 | - | 0.25s / once / life 0.4 / speed 10 / size 0.63 / 0.00,0.07,0.07 |
| lighting | Eff_Trail_60_Dissolve_05 (alpha, sh05329) | Eff_Noise_02<br>Eff_Noise_25<br>Eff_Trail_60 | - | 0.25s / once / life 0.4 / speed 0.001 / size 1.5 / 0.00,0.07,0.07 |
| 3 (5) | Eff_trashice_04_OneChannel_03 (alpha, sh41733, emis 6, col 1.00,1.00,1.00,1.00) | Eff_trashice_04 | - | 1s / once / life 0.1 to 0.6 / speed 20 to 50 / size 0.01 to 0.15 / 1.00,0.50,0.86 / 0.71,0.32,1.00 |
| crannyline2 | Eff_Mask_52_OneChannel_01 (alpha, sh41733, emis 3, col 1.00,1.00,1.00,0.10) | Eff_Mask_52 | - | 0.25s / once / life 1.2 / speed 10 / size 0.63 / 0.00,0.07,0.07 |
| Smoke_Slow (4)_1 (6) | Eff_Spark_12_OneChannel_06 (alpha, sh73039, col 1.00,1.00,1.00,1.00) | Eff_Mask_49 | Eff_Model_Ripple_Circle_01_Uv | 1s / once / life 0.2 / speed 0 / size 5 / 0.00,0.07,0.07 |
| Star (21) | Eff_Line_05_Dissolve_28 (alpha, sh05329) | Eff_Noise_19<br>Eff_Streak_08 | - | 1s / once / life 0.15 to 0.3 / speed -6.23 / size 1 to 1.5 / 0.15,0.15,0.15 |
| light | Eff_Lightning_03_OneChannel_02 (alpha, sh41733, emis 15, col 1.00,1.00,1.00,0.20) | Eff_Lightning_03 | - | 1s / once / life 0.25 / speed 0.1 / size 1 to 2 / 1.00,1.00,1.00 |
| crannyline1 | Eff_Line_10_OneChannel_01 (alpha, sh41733, emis 4.5, col 1.00,1.00,1.00,0.10) | Eff_Star_01 | - | 0.25s / once / life 0.5 / speed 0.1 / size 2.5 / 0.00,0.07,0.07 |
| crannyline1 | Eff_Line_15_Dissolve_06 (alpha, sh05329) | Eff_Aura_82<br>Eff_Noise_01<br>Eff_Noise_05<br>Eff_Symbol_72 | - | 0.25s / once / life 1.3 / speed 0.01 / size 2.44 / 0.00,0.07,0.07 |
| shine_dark (1) | Eff_Streak_04_OneChannel_New (alpha, sh41733, emis 4, col 1.00,1.00,1.00,0.10) | Eff_Streak_04 | - | 1.3s / once / life 0.15 / speed 0 to 0 / size 0.5 to 1.5 / 1.00,0.91,0.71 |
| lizi | Eff_Mask_48_UVMove_01 (additive, sh73039) | Eff_Noise_08<br>Eff_Star_01 | - | 1.5s / once / life 0.3 / speed -20 to -4 / size 0.03 to 0.08 / 1.00,1.00,1.00 |
| shine (1) | Eff_Streak_04_OneChannel_New (alpha, sh41733, emis 4, col 1.00,1.00,1.00,0.10) | Eff_Streak_04 | - | 1.3s / once / life 0.1 / speed 0 to 0 / size 0.4 / 1.00,0.91,0.71 |
| crannyline | Eff_Line_15_Dissolve_02 (alpha, sh05329) | Eff_Aura_83<br>Eff_Mask_52<br>Eff_Noise_01<br>Eff_Noise_05 | - | 0.25s / once / life 1.2 / speed 10 / size 0.63 / 0.00,0.07,0.07 |

### `skill02_hit03` (also `skill02_hit03_lod0`, `skill02_hit03_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| light | Eff_Lightning_03_OneChannel_02 (alpha, sh41733, emis 15, col 1.00,1.00,1.00,0.20) | Eff_Lightning_03 | - | 1s / once / life 0.25 / speed 0.1 / size 1 to 2 / 1.00,1.00,1.00 |
| crannyline1 | Eff_Line_10_OneChannel_01 (alpha, sh41733, emis 4.5, col 1.00,1.00,1.00,0.10) | Eff_Star_01 | - | 0.25s / once / life 0.5 / speed 0.1 / size 2.5 / 0.00,0.07,0.07 |
| lighting | Eff_Trail_60_Dissolve_05 (alpha, sh05329) | Eff_Noise_02<br>Eff_Noise_25<br>Eff_Trail_60 | - | 0.25s / once / life 0.4 / speed 0.001 / size 1.5 / 0.00,0.07,0.07 |
| crannyline (1) | Eff_Line_15_Dissolve_07 (alpha, sh05329) | Eff_Mask_52<br>Eff_Noise_01<br>Eff_Noise_05<br>Eff_Noise_43 | - | 0.25s / once / life 0.4 / speed 10 / size 0.63 / 0.00,0.07,0.07 |
| 3 (5) | Eff_trashice_04_OneChannel_03 (alpha, sh41733, emis 6, col 1.00,1.00,1.00,1.00) | Eff_trashice_04 | - | 1s / once / life 0.1 to 0.6 / speed 20 to 50 / size 0.01 to 0.15 / 1.00,0.50,0.86 / 0.71,0.32,1.00 |
| shine (1) | Eff_Streak_04_OneChannel_New (alpha, sh41733, emis 4, col 1.00,1.00,1.00,0.10) | Eff_Streak_04 | - | 1.3s / once / life 0.1 / speed 0 to 0 / size 0.4 / 1.00,0.91,0.71 |
| lizi | Eff_Mask_48_UVMove_01 (additive, sh73039) | Eff_Noise_08<br>Eff_Star_01 | - | 1.5s / once / life 0.3 / speed -20 to -4 / size 0.03 to 0.08 / 1.00,1.00,1.00 |
| Smoke_Slow (4)_1 (6) | Eff_Spark_12_OneChannel_06 (alpha, sh73039, col 1.00,1.00,1.00,1.00) | Eff_Mask_49 | Eff_Model_Ripple_Circle_01_Uv | 1s / once / life 0.2 / speed 0 / size 5 / 0.00,0.07,0.07 |
| crannyline | Eff_Line_15_Dissolve_02 (alpha, sh05329) | Eff_Aura_83<br>Eff_Mask_52<br>Eff_Noise_01<br>Eff_Noise_05 | - | 0.25s / once / life 1.2 / speed 10 / size 0.63 / 0.00,0.07,0.07 |
| shine_dark (1) | Eff_Streak_04_OneChannel_New (alpha, sh41733, emis 4, col 1.00,1.00,1.00,0.10) | Eff_Streak_04 | - | 1.3s / once / life 0.15 / speed 0 to 0 / size 0.5 to 1.5 / 1.00,0.91,0.71 |
| crannyline2 | Eff_Mask_52_OneChannel_01 (alpha, sh41733, emis 3, col 1.00,1.00,1.00,0.10) | Eff_Mask_52 | - | 0.25s / once / life 1.2 / speed 10 / size 0.63 / 0.00,0.07,0.07 |
| Star (21) | Eff_Line_05_Dissolve_28 (alpha, sh05329) | Eff_Noise_19<br>Eff_Streak_08 | - | 1s / once / life 0.15 to 0.3 / speed -6.23 / size 1 to 1.5 / 0.15,0.15,0.15 |
| crannyline1 | Eff_Line_15_Dissolve_06 (alpha, sh05329) | Eff_Aura_82<br>Eff_Noise_01<br>Eff_Noise_05<br>Eff_Symbol_72 | - | 0.25s / once / life 1.3 / speed 0.01 / size 2.44 / 0.00,0.07,0.07 |

### `skill02_ready` (also `skill02_ready_lod0`, `skill02_ready_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| internal | - | - | - | 5s / once / life 5 / speed 5 / size 1 / 1.00,1.00,1.00 |
| light2 | Eff_Lightning_05_OneChannel_01 (alpha, sh41733, emis 7, col 1.00,1.00,1.00,0.10) | Eff_Lightning_05 | Plane001 | 1s / loop / life 0.2 to 0.3 / speed 0 / size 0.1 to 0.1 / 1.00,1.00,1.00 |
| lizi | Eff_trashice_04_OneChannel_03 (alpha, sh41733, emis 6, col 1.00,1.00,1.00,1.00) | Eff_trashice_04 | - | 1s / loop / life 0.5 to 1 / speed 0.2 / size 0.01 to 0.02 / 0.70,0.00,0.81 / 0.06,0.00,0.00 |

### `skill02_start01` (also `skill02_start01_lod0`, `skill02_start01_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Smoke_Slow | Eff_Spark_12_OneChannel_06 (alpha, sh73039, col 1.00,1.00,1.00,1.00) | Eff_Mask_49 | Eff_Model_Ripple_Circle_01_Uv | 1s / once / life 0.2 / speed 0 / size 1 / 0.00,0.07,0.07 |
| trail | Eff_Fire_01_DissolveSwirl_Trail_01 (alpha, sh48347) | Eff_Fire_01<br>Eff_Noise_01 | - | 0.45s / once / life 0.3 to 0.4 / speed -8.78 / size 0 / 1.00,1.00,1.00 / 0.09,0.00,0.00 |
| glow | Eff_Glow_10_dissolve_02 (alpha, sh41733, emis 4, col 1.00,1.00,1.00,1.00) | Eff_Glow_10 | - | 5s / once / life 0.7 / speed 0 / size 2 / 1.00,1.00,1.00 |
| internal | - | - | - | 5s / once / life 5 / speed 5 / size 1 / 1.00,1.00,1.00 |
| shine_01 | Eff_Glow_42_OneChannel_02 (alpha, sh41733, emis 7, col 1.00,1.00,1.00,0.13) | Eff_Glow_42 | - | 5s / once / life 0.2 / speed 0 / size 4 / 1.00,1.00,1.00 |
| kuosan | Eff_Noise_02_Dissolve_10 (alpha, sh05329) | Eff_Noise_01<br>Eff_Noise_02<br>Eff_Noise_05 | Eff_Model_Sphere_02 | 0.25s / once / life 0.1 / speed 0.001 / size 3 / 0.00,0.07,0.07 |
| blackhole1noise | Eff_Noise_03_UVMove_04 (alpha, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Noise_01<br>Eff_Noise_47<br>Eff_mask_08 | Eff_Model_Ripple_Circle_08 | 5s / once / life 0.75 / speed 0 / size 0.38 / 1.00,1.00,1.00 |
| light | Eff_Lightning_03_OneChannel_02 (alpha, sh41733, emis 15, col 1.00,1.00,1.00,0.20) | Eff_Lightning_03 | - | 1s / once / life 0.5 / speed 0.1 / size 0 to 1 / 1.00,1.00,1.00 |
| glow | Eff_Glow_05_OneChannel_01 (alpha, sh41733, emis 10, col 1.00,1.00,1.00,0.08) | Eff_Glow_05 | - | 0.55s / once / life 0.2 / speed 0 / size 0.5 / 1.00,1.00,1.00 |
| startlizi | Eff_Glow_02_OneChannel_05 (additive, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Glow_02 | - | 0.55s / once / life 0.25 to 0.3 / speed -3 to -1 / size 0.01 to 0.01 / 0.75,0.10,0.10 / 1.00,0.50,0.50 |
| lizi | Eff_Glow_04_OneChannel_New (alpha, sh41733, emis 9, col 1.00,1.00,1.00,0.10) | Eff_Glow_04 | - | 1s / once / life 0.3 to 0.5 / speed 0.2 / size 0.01 to 0.02 / 0.81,0.21,0.47 / 0.06,0.00,0.00 |
| light | Eff_Lightning_05_OneChannel_01 (alpha, sh41733, emis 7, col 1.00,1.00,1.00,0.10) | Eff_Lightning_05 | - | 1s / once / life 0.2 / speed 0.1 / size 0.3 / 1.00,1.00,1.00 |
| blend | Eff_Noise_40_UVMove_01 (alpha, sh73039, col 0.65,0.65,0.65,0.37) | Eff_Mask_12<br>Eff_Noise_01<br>Eff_Noise_40 | Eff_Model_Ripple_Circle_08 | 5s / once / life 0.75 / speed 0 / size 0.69 / 1.00,1.00,1.00 |

### `skill02_start02` (also `skill02_start02_lod0`, `skill02_start02_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| internal | - | - | - | 5s / once / life 5 / speed 5 / size 1 / 1.00,1.00,1.00 |
| light | Eff_Lightning_05_OneChannel_02 (alpha, sh41733, emis 7, col 1.00,1.00,1.00,0.10) | Eff_Lightning_05 | - | 1s / once / life 0.2 / speed 0.1 / size 0.3 / 1.00,1.00,1.00 |
| light2 | Eff_Lightning_05_OneChannel_02 (alpha, sh41733, emis 7, col 1.00,1.00,1.00,0.10) | Eff_Lightning_05 | Plane001 | 0.2s / once / life 0.35 to 0.5 / speed 0 / size 0 to 0.1 / 1.00,1.00,1.00 |


## Ultimate black hole (HSR Skill03) - our clip Ani_Skill03

### `skill03_ready` (also `skill03_ready_lod0`, `skill03_ready_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| internal | - | - | - | 1s / loop / life 5 / speed 5 / size 1 / 1.00,1.00,1.00 |
| Cone_F (1) | Eff_Ripple_01_Dissovle_Swirl_109 (alpha, sh05329) | Eff_Glow_36<br>Eff_Noise_05 | Eff_Model_Ripple_Circle_01_Alpha | 20s / loop / life 20 / speed 0 / size 2.5 / 1.00,1.00,1.00 |
| Cone_UVmove (3) | Eff_Trail_43_UVMove_11 (alpha, sh73039, col 1.00,1.00,1.00,0.20) | Eff_Distortion_10<br>Eff_Noise_01<br>Eff_Trail_43 | Eff_Model_Ripple_Circle_01_Alpha | 10s / loop / life 10 / speed 0 / size 16 / 0.13,0.25,0.50 |
| PLights (4) | Eff_Glow_15_add_01 (additive, sh41733, emis 10, col 1.00,1.00,1.00,0.10) | Eff_Glow_15 | - | 10s / loop / life 1 / speed 0 / size 0.4 / 1.00,0.00,0.00 |
| Cone_Distor (1) | Eff_Distortion_10_Distortion_03 (opaque/none, sh64287) | Eff_Distortion_10<br>Eff_Mask_26 | Plane001 | 2s / loop / life 1.5 / speed 0 / size 15 / 0.50,0.75,1.00 |
| light2 | Eff_Lightning_05_OneChannel_01 (alpha, sh41733, emis 7, col 1.00,1.00,1.00,0.10) | Eff_Lightning_05 | Plane001 | 1s / loop / life 0.2 to 0.3 / speed 0 / size 0.1 to 0.1 / 1.00,1.00,1.00 |
| ST NOR L (1) | Eff_Glow_44_OneChannel_01 (alpha, sh41733, emis 10, col 1.00,1.00,1.00,0.10) | Eff_Glow_44 | - | 5s / loop / life 1 to 2 / speed 3 to 5 / size 0.03 to 0.075 / 0.48,0.20,0.45 / 0.15,0.00,0.00 |
| Cone (4) | Eff_Glow_01_OneChannel_New (alpha, sh41733, emis 5, col 0.75,0.75,0.75,0.10) | Eff_Glow_01 | Eff_Model_Ring_20 | 5s / loop / life 0.6 to 1 / speed 0 / size 1 to 1.7 / 0.29,0.00,0.27 / 0.53,0.18,1.00 |
| Ground (4) | Eff_Aura_19_Dissolve_07 (alpha, sh05329) | Eff_Glow_36<br>Eff_Mask_26<br>Eff_Noise_15 | Eff_Model_Ripple_Circle_01_Alpha | 500s / loop / life 500 / speed 0 / size 7.5 / 1.00,1.00,1.00 |
| lighting | Eff_Lightning_03_OneChannel_02 (alpha, sh41733, emis 15, col 1.00,1.00,1.00,0.20) | Eff_Lightning_03 | - | 1s / loop / life 0.5 / speed 0 / size 0.2 to 0.7 / 1.00,1.00,1.00 |
| Cone_F | Eff_Ripple_01_Dissovle_Swirl_64 (alpha, sh77858) | Eff_Noise_01<br>Eff_Noise_11<br>Eff_Noise_21 | D_zhao03 | 5s / loop / life 0.6 to 1 / speed 0 / size 2.5 to 4 / 0.15,0.00,0.10 / 0.35,0.26,0.42 |
| Smoke_Black (13) | Eff_Ripple_01_Dissovle_Swirl_46 (alpha, sh73039, col 1.00,1.00,1.00,1.00) | Eff_Glow_36<br>Eff_Mask_01<br>Eff_Noise_05 | Eff_Model_Ripple_Circle_06 | 20s / loop / life 20 / speed 0 / size 1.24 / 0.75,0.07,0.07 |
| smallice (2) | Eff_Glow_15_Blend_01 (additive, sh41733, emis 9.9, col 1.00,1.00,1.00,0.10) | Eff_Glow_15 | - | 5s / loop / life 1 to 1.5 / speed 1 to 3 / size 0.01 to 0.02 / 0.10,0.01,0.00 / 0.64,0.00,0.31 |
| SmokeSoft (9) | Eff_Smoke_10_UVMove_01 (alpha, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Noise_15<br>Eff_Smoke_10 | - | 5s / loop / life 0.5 to 0.75 / speed 0.2 to 0.5 / size 0.3 to 0.5 / 0.37,0.12,0.29 / 0.15,0.00,0.05 |

### `skill03_start01` (also `skill03_start01_lod0`, `skill03_start01_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| stone03 | Eff_Object_003_OneChannel_22 (alpha, sh41733, emis 0.5, col 1.00,1.00,1.00,0.10) | Eff_Object_003 | - | 1s / once / life 2 / speed 0 / size 0.1 / 0.33,0.67,1.00 |
| stone05 | Eff_Object_003_OneChannel_20 (alpha, sh41733, emis 0.5, col 1.00,1.00,1.00,0.10) | Eff_Object_003 | - | 1s / once / life 2 / speed 0 / size 0.05 / 0.33,0.67,1.00 |
| stone | Eff_Object_003_OneChannel_20 (alpha, sh41733, emis 0.5, col 1.00,1.00,1.00,0.10) | Eff_Object_003 | - | 1s / once / life 2 / speed 0 / size 0.06 / 0.33,0.67,1.00 |
| stone04 | Eff_Object_003_OneChannel_21 (alpha, sh41733, emis 0.5, col 1.00,1.00,1.00,0.10) | Eff_Object_003 | - | 1s / once / life 2 / speed 0 / size 1 / 0.33,0.67,1.00 |
| stone02 | Eff_Object_003_OneChannel_20 (alpha, sh41733, emis 0.5, col 1.00,1.00,1.00,0.10) | Eff_Object_003 | - | 1s / once / life 2 / speed 0 / size 0.06 / 0.33,0.67,1.00 |
| ShadowPlan | Eff_Mask_54_UVMove_20 (alpha, sh73039, col 0.00,0.00,0.00,1.00) | Eff_Mask_07<br>Eff_Mask_54<br>Eff_Noise_20 | Plane | 5s / once / life 5 / speed 0 / size 0.1 / 1.00,1.00,1.00 |
| Spark_Up | Eff_Glow_44_DissolveSwirl_20 (alpha, sh05329) | Eff_Glow_44<br>Eff_Noise_17 | - | 1s / once / life 1 to 2 / speed 0.5 to 1 / size 0.01 to 0.04 / 1.00,0.00,0.45 / 0.00,0.00,0.00 |

### `skill03_start02` (also `skill03_start02_lod0`, `skill03_start02_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Flow_Smoke | Eff_Trail_97_DissolveSwirl_01 (alpha, sh05329) | Eff_Mask_33<br>Eff_Noise_10<br>Eff_Trail_97 | Eff_Model_Trail_03 | 1s / once / life 1 / speed 0 / size 2.5 / 1.00,1.00,1.00 |
| Lightning_02 | - | - | Eff_Model_Player_M_Skill03_002, Eff_Model_Player_M_Skill03_003, Eff_Model_Player_M_Skill03_004 | 0.6s / once / life 0.1 to 0.2 / speed 0 / size 0.05 to 0.1 / 1.00,1.00,1.00 |
| Spark_Up (1) | Eff_Splash_14_OneChannel_01 (alpha, sh41733, emis 2, col 1.00,1.00,1.00,0.08) | Eff_Splash_14 | - | 0.8s / once / life 0.5 to 0.8 / speed 1 to 5 / size 0.01 to 0.03 / 0.00,0.07,0.07 |
| Line_glow (1) | Eff_Mask_02_OneChannel_New_01 (alpha, sh41733, emis 20, col 1.00,1.00,1.00,0.10) | Eff_Mask_02 | Plane001 | 0.8s / once / life 0.2 to 0.5 / speed 0 to 0 / size 1 to 1.5 / 0.93,0.37,0.87 / 0.65,0.26,0.65 |
| Flow_Smoke_Star | - | - | Eff_Model_Trail_03 | 1s / once / life 1 / speed 0 / size 2.5 / 1.00,1.00,1.00 |
| Weapon | Eff_Noise_17_DissovleM_21 (additive, sh77858) | Eff_Noise_17 | Eff_Model_Weapon_02 | 5s / once / life 1 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Flow_Smoke_light_03 | Eff_Trail_97_DissolveSwirl_05 (additive, sh05329) | Eff_Noise_23<br>Eff_Trail_97 | Eff_Model_Trail_16 | 1s / once / life 1.1 / speed 0 / size 0.06 / 1.00,1.00,1.00 |
| LightSysteM | - | - | - | 5s / once / life 1 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Glow_H | Eff_Glow_42_OneChannel_21 (additive, sh41733, emis 15, col 1.00,1.00,1.00,0.20) | Eff_Glow_25 | - | 0.8s / once / life 0.5 / speed 0 / size 1 to 1.5 / 0.19,0.60,0.99 |
| Flow_Smoke (1) | Eff_Trail_97_DissolveSwirl_03 (alpha, sh05329) | Eff_Mask_33<br>Eff_Noise_10<br>Eff_Trail_97 | Eff_Model_Trail_04 | 1s / once / life 1.1 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Flow_Smoke_Star (2) | Eff_Symbol_114_DissolveM_03 (additive, sh77858) | Eff_Noise_23<br>Eff_Symbol_114<br>Eff_Trail_97 | Eff_Model_Trail_16 | 1s / once / life 1.1 / speed 0 / size 0.06 / 1.00,1.00,1.00 |
| Flow_Smoke_Star (1) | Eff_Symbol_114_DissolveM_02 (additive, sh77858) | Eff_Noise_11<br>Eff_Symbol_114<br>Eff_Trail_97 | Eff_Model_Trail_04 | 1s / once / life 1.1 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Weapon_H | Eff_Noise_17_DissovleM_24 (additive, sh77858) | Eff_Noise_17 | Eff_Model_Weapon_03 | 5s / once / life 1 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Glow | Eff_Glow_42_OneChannel_20 (additive, sh41733, emis 11.4, col 1.00,1.00,1.00,0.20) | Eff_Glow_42 | - | 0.8s / once / life 0.1 to 0.3 / speed 0 / size 1 to 1.3 / 0.19,0.60,0.99 |
| LightSysteM_P | - | - | - | 5s / once / life 1 / speed 0 / size 10 / 1.00,1.00,1.00 |
| Flow_Smoke (2) | Eff_Trail_97_DissolveSwirl_04 (alpha, sh05329) | Eff_Mask_33<br>Eff_Noise_23<br>Eff_Trail_97 | Eff_Model_Trail_16 | 1s / once / life 1.1 / speed 0 / size 0.06 / 1.00,1.00,1.00 |
| Flow_Smoke_light_02 | Eff_Trail_97_DissolveSwirl_02 (additive, sh05329) | Eff_Noise_23<br>Eff_Trail_97 | Eff_Model_Trail_04 | 1s / once / life 1.1 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Flow_Smoke_light | Eff_Trail_97_DissolveSwirl_02 (additive, sh05329) | Eff_Noise_23<br>Eff_Trail_97 | Eff_Model_Trail_03 | 1s / once / life 1 / speed 0 / size 2.5 / 1.00,1.00,1.00 |
| Glow_Line | Eff_Glow_42_OneChannel_20 (additive, sh41733, emis 11.4, col 1.00,1.00,1.00,0.20) | Eff_Glow_42 | - | 0.8s / once / life 0.1 to 0.3 / speed 0 / size 1 to 1.3 / 0.19,0.60,0.99 |

### `skill03_start03` (also `skill03_start03_lod0`, `skill03_start03_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Plane_Hight | Eff_Mask_53_OneChannel_20 (additive, sh41733, emis 4, col 1.00,1.00,1.00,0.03) | Eff_Mask_53 | Plane | 5s / once / life 0.98 / speed 0 / size 1.88 / 1.00,1.00,1.00 |
| Plane_Hight_Darck | Eff_Mask_15_OneChannel_02 (alpha, sh41733, col 1.00,1.00,1.00,0.15) | Eff_Mask_15 | Plane | 5s / once / life 0.98 / speed 0 / size 1.88 / 1.00,1.00,1.00 |
| Plane_Hight_Star | Eff_Symbol_114_DissolveM_04 (additive, sh77858) | Eff_Nosie_86<br>Eff_Symbol_114 | Plane | 5s / once / life 0.98 / speed 0 / size 0.8 / 1.00,1.00,1.00 |
| Plane | Eff_Aura_82_DissolveSwirl_20 (alpha, sh05329) | Eff_Aura_82<br>Eff_Noise_11 | Plane | 5s / once / life 0.98 / speed 0 / size 0.8 / 1.00,1.00,1.00 |
| Glow_H (2) | Eff_Glow_25_OneChannel_40 (alpha, sh41733, emis 15, col 1.00,1.00,1.00,0.20) | Eff_Glow_25 | - | 0.8s / once / life 1 / speed 0 / size 2 / 0.19,0.60,0.99 |
| Plane_Flash | Eff_Glow_25_OneChannel_23 (additive, sh41733, emis 3, col 1.00,1.00,1.00,0.10) | - | Plane | 1s / once / life 0.56 / speed 0 / size 2 / 1.00,1.00,1.00 |
| Plane_CameraPlan | Eff_Distortion_20 (opaque/none, sh64287) | - | Plane | 5s / once / life 1 / speed 0 / size 0.8 / 1.00,1.00,1.00 |

### `skill03_start04` (also `skill03_start04_lod0`, `skill03_start04_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Distortion | Eff_Distortion_03_03 (opaque/none, sh64287) | Eff_Distortion_03 | Plane001 | 0.5s / once / life 0.3 / speed 0 / size 5 / 1.00,1.00,1.00 |
| internal | Eff_Spark_06_OneChannel_20 (alpha, sh41733, col 1.00,1.00,1.00,1.00) | Eff_Spark_06 | - | 0.8s / once / life 0.15 / speed 0 / size 1 / 0.19,0.60,0.99 |
| Glow_SpineStar | Eff_Glow_40_OneChannel_21 (additive, sh41733, emis 5, col 1.00,1.00,1.00,1.00) | Eff_Glow_40 | - | 0.8s / once / life 0.4 / speed 0 / size 2 / 0.19,0.60,0.99 |
| Glow_Red | Eff_Glow_02_OneChanne_20 (additive, sh41733, emis 5.4, col 1.00,1.00,1.00,1.00) | Eff_Glow_02 | - | 0.8s / once / life 0.2 / speed 0 / size 0.5 / 0.19,0.60,0.99 |
| Sparck | Eff_Glow_02_OneChannel_20 (alpha, sh41733, emis 21.1, col 1.00,1.00,1.00,1.00) | Eff_Glow_02 | - | 50s / once / life 0.5 to 1 / speed 2 to 4 / size 0.01 to 0.05 / 0.00,0.00,0.00 |

### `skill03_start05` (also `skill03_start05_lod0`, `skill03_start05_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Glow_Red_02 | Eff_Glow_25_OneChannel_20 (additive, sh41733, emis 4, col 1.00,1.00,1.00,1.00) | Eff_Glow_25 | - | 0.8s / once / life 10 / speed 0 / size 30 / 0.19,0.60,0.99 |
| FloorStone_05 | Eff_Object_004_OneChannel_21 (alpha, sh41733, emis 3, col 1.00,1.00,1.00,0.20) | Eff_Object_004 | - | 0.8s / once / life 5 / speed 0 / size 10 / 0.19,0.60,0.99 |
| Glow_Red_In | - | - | - | 0.05s / once / life 10 / speed 0 / size 20 / 0.19,0.60,0.99 |
| Spark_Up (2) | Eff_Splash_14_OneChannel_01 (alpha, sh41733, emis 2, col 1.00,1.00,1.00,0.08) | Eff_Splash_14 | - | 3s / loop / life 0.5 to 0.8 / speed -100 to -10 / size 0.05 to 0.1 / 0.86,0.42,1.00 / 0.08,0.07,0.13 |
| Glow_Red_In_02 | Eff_Glow_25_DissolveSwir_20 (additive, sh05329) | Eff_Glow_25<br>Eff_Noise_11 | - | 0.8s / once / life 10 / speed 0 / size 10 / 0.19,0.60,0.99 |
| FloorStone_04 | Eff_Object_004_OneChannel_22 (alpha, sh41733, emis 10.6, col 1.00,1.00,1.00,0.20) | Eff_Object_004 | - | 0.8s / once / life 5 / speed 0 / size 10 / 0.19,0.60,0.99 |
| Flow_Smoke_One | - | - | - | 3s / once / life 1 / speed 0 / size 5 to 5 / 1.00,1.00,1.00 |
| BlackHoll_Dir_02 | - | - | - | 0.8s / once / life 2.6 / speed 0 / size 26.08 / 0.19,0.60,0.99 |
| M_Stone | - | - | - | 10s / once / life 1 to 3 / speed 2 to 2 / size 0.01 to 1.5 / 0.10,0.02,0.01 |
| Glow_Red_02 (1) | Eff_Glow_25_OneChannel_20 (additive, sh41733, emis 4, col 1.00,1.00,1.00,1.00) | Eff_Glow_25 | - | 0.8s / once / life 10 / speed 0 / size 30 / 0.19,0.60,0.99 |
| N_Stone_02_H | Eff_Object_005_DissolveSwirl_20 (additive, sh05329) | Eff_Noise_10<br>Eff_Object_005 | - | 0.8s / once / life 5 / speed 0 / size 3.5 / 0.19,0.60,0.99 |
| BlackHoll_Partical_In | Eff_Line_31_DissolveM_01 (alpha, sh77858) | Eff_Line_31 | Sphere001 | 5s / once / life 5 / speed 0 / size 9 / 0.19,0.60,0.99 |
| FloorStone_03_H | Eff_Object_005_DissolveSwirl_24 (additive, sh05329) | Eff_Object_005<br>Eff_mask_08 | - | 0.8s / once / life 5 / speed 0 / size 10 / 0.19,0.60,0.99 |
| Plan_Flow | - | - | - | 5s / loop / life 5 / speed 0 / size 3 / 1.00,1.00,1.00 |
| M_Stone_01 (1) | Eff_Object_006_TreeChannel_23 (alpha, sh41733, col 1.00,1.00,1.00,0.20) | Eff_Object_008 | - | 10s / once / life 1 to 3 / speed 1 to 2 / size 0.1 to 0.3 / 0.10,0.02,0.01 |
| Flow_Smoke_HighLay | - | - | - | 3s / once / life 3 / speed 0 / size 5 to 5 / 1.00,1.00,1.00 / 1.00,1.00,1.00 |
| BlackHoll_Dir | - | - | - | 0.8s / once / life 2.6 / speed 0 / size 12.68 / 0.19,0.60,0.99 |
| BlackHoll_Partical_In_02 | - | - | Sphere001 | 5s / once / life 5 / speed 0 / size 9 / 0.19,0.60,0.99 |
| FloorStone_02 | Eff_Object_004_OneChannel_21 (alpha, sh41733, emis 3, col 1.00,1.00,1.00,0.20) | Eff_Object_004 | - | 0.8s / once / life 5 / speed 0 / size 10 / 0.19,0.60,0.99 |
| FloorStone_01_W | Eff_Object_004_OneChannel_21 (alpha, sh41733, emis 3, col 1.00,1.00,1.00,0.20) | Eff_Object_004 | - | 0.8s / once / life 5 / speed 0 / size 10 / 0.19,0.60,0.99 |
| Glow_Red_02_1 | Eff_Glow_25_OneChannel_20 (additive, sh41733, emis 4, col 1.00,1.00,1.00,1.00) | Eff_Glow_25 | - | 0.8s / once / life 10 / speed 0 / size 50 / 0.19,0.60,0.99 |
| BlackHoll_Darck_Line | Eff_Noise_04_DissovleM_22 (additive, sh77858) | Eff_Mask_07<br>Eff_Noise_17 | Eff_Model_Plan_06 | 0.8s / once / life 3 / speed 0 / size 10.32 / 0.19,0.60,0.99 |
| M_Stone_04 | - | - | - | 10s / once / life 1 to 3 / speed 5 to 8 / size 0.1 to 0.15 / 0.42,0.35,0.41 / 0.10,0.02,0.01 |
| BlackHoll_Darck | Eff_Spark_07_DissolveM_20 (alpha, sh77858) | Eff_Spark_07 | - | 0.8s / once / life 3 / speed 0 / size 15 / 0.19,0.60,0.99 |
| M_Stone_01 | Eff_Object_006_TreeChannel_23 (alpha, sh41733, col 1.00,1.00,1.00,0.20) | Eff_Object_008 | - | 10s / once / life 1 to 3 / speed 1.5 to 2 / size 1 to 1.5 / 0.10,0.02,0.01 |
| FloorStone_06 | Eff_Object_004_OneChannel_21 (alpha, sh41733, emis 3, col 1.00,1.00,1.00,0.20) | Eff_Object_004 | - | 0.8s / once / life 5 / speed 0 / size 10 / 0.19,0.60,0.99 |
| BlackHoll_High (1) | Eff_Symbol_115_OneChannel_01 (additive, sh41733, emis 1.4, col 1.00,1.00,1.00,0.20) | Eff_Symbol_115 | - | 0.8s / once / life 3 / speed 0 / size 104.5 / 0.19,0.60,0.99 |
| Glow_Red_01 (1) | Eff_Glow_25_OneChannel_20 (additive, sh41733, emis 4, col 1.00,1.00,1.00,1.00) | Eff_Glow_25 | - | 0.8s / once / life 10 / speed 0 / size 10 / 0.19,0.60,0.99 |
| FloorStone_07 | Eff_Object_004_OneChannel_22 (alpha, sh41733, emis 10.6, col 1.00,1.00,1.00,0.20) | Eff_Object_004 | - | 0.8s / once / life 5 / speed 0 / size 10 / 0.19,0.60,0.99 |
| BlackHoll_BackG | - | - | - | 0.8s / once / life 3 / speed 0 / size 55.1 / 0.19,0.60,0.99 |
| BlackHoll_In_01 (1) | - | - | - | 0.8s / once / life 3 / speed 0 / size 22.93 / 0.19,0.60,0.99 |
| Glow_Red | - | - | - | 0.8s / once / life 10 / speed 0 / size 7.26 / 0.19,0.60,0.99 |
| N_Stone | - | - | - | 0.8s / once / life 5 / speed 0 / size 3.2 / 0.19,0.60,0.99 |
| BlackHoll_High (2) | - | - | - | 0.8s / once / life 3 / speed 0 / size 13 / 0.19,0.60,0.99 |
| BlackHoll_Out | - | - | Eff_Model_Plan_06 | 0.8s / once / life 3 / speed 0 / size 10.38 / 0.19,0.60,0.99 |
| N_Stone_02 | - | - | - | 0.8s / once / life 5 / speed 0 / size 3.5 / 0.19,0.60,0.99 |
| Glow_Red_01_1 | Eff_Glow_25_OneChannel_20 (additive, sh41733, emis 4, col 1.00,1.00,1.00,1.00) | Eff_Glow_25 | - | 0.8s / once / life 10 / speed 0 / size 50 / 0.19,0.60,0.99 |
| BlackHoll_In | - | - | - | 0.8s / once / life 3 / speed 0 / size 7.62 / 0.19,0.60,0.99 |
| FloorStone_03 | Eff_Object_004_OneChannel_22 (alpha, sh41733, emis 10.6, col 1.00,1.00,1.00,0.20) | Eff_Object_004 | - | 0.8s / once / life 5 / speed 0 / size 10 / 0.19,0.60,0.99 |
| Glow_Red_In_03 | - | - | - | 0.8s / once / life 3 / speed 0 / size 13 / 0.19,0.60,0.99 |
| Glow_Red_01 | Eff_Glow_25_OneChannel_20 (additive, sh41733, emis 4, col 1.00,1.00,1.00,1.00) | Eff_Glow_25 | - | 0.8s / once / life 10 / speed 0 / size 30 / 0.19,0.60,0.99 |
| BlackHoll | Eff_Spark_07_DissolveM_20 (alpha, sh77858) | Eff_Spark_07 | - | 0.8s / once / life 3 / speed 0 / size 25.8 / 0.19,0.60,0.99 |
| FloorStone | Eff_Object_004_OneChannel_20 (alpha, sh41733, emis 6, col 1.00,1.00,1.00,0.20) | Eff_Object_004 | - | 0.8s / once / life 5 / speed 0 / size 8 / 0.19,0.60,0.99 |
| N_Stone_H | - | - | - | 0.8s / once / life 5 / speed 0 / size 3.2 / 0.19,0.60,0.99 |
| M_Stone_03_Big | Eff_Object_006_TreeChannel_21 (alpha, sh41733, col 1.00,1.00,1.00,0.20) | Eff_Object_008 | - | 10s / once / life 1 to 3 / speed 1 to 2 / size 2 to 3 / 0.10,0.02,0.01 |
| BlackHoll_High | Eff_Symbol_115_OneChannel_01 (additive, sh41733, emis 1.4, col 1.00,1.00,1.00,0.20) | Eff_Symbol_115 | - | 0.8s / once / life 3 / speed 0 / size 104.5 / 0.19,0.60,0.99 |
| FloorStone_H | Eff_Object_005_DissolveSwirl_22 (additive, sh05329) | Eff_Object_005<br>Eff_mask_08 | - | 0.8s / once / life 5 / speed 0 / size 8 / 0.19,0.60,0.99 |
| BlackHoll_In_01 | - | - | - | 0.8s / once / life 3 / speed 0 / size 22.93 / 0.19,0.60,0.99 |
| M_Stone_03_Big (2) | Eff_Object_006_TreeChannel_21 (alpha, sh41733, col 1.00,1.00,1.00,0.20) | Eff_Object_008 | - | 10s / once / life 1 to 3 / speed 1 to 2 / size 2 to 3 / 0.10,0.02,0.01 |
| FloorStone_01_H | - | - | - | 0.8s / once / life 5 / speed 0 / size 10 / 0.19,0.60,0.99 |
| BlackHoll_High (3) | - | - | - | 0.8s / once / life 3 / speed 0 / size 13 / 0.19,0.60,0.99 |
| BlackHoll_Out_01 | - | - | Eff_Model_Plan_06 | 0.8s / once / life 3 / speed 0 / size 10.38 / 0.19,0.60,0.99 |
| M_Stone_02 | Eff_Object_006_TreeChannel_22 (alpha, sh41733, col 1.00,1.00,1.00,0.20) | Eff_Object_008 | - | 10s / once / life 1 to 4 / speed 3 to 4 / size 0.1 to 1 / 1.00,1.00,1.00 / 1.00,1.00,1.00 |
| Glow_Red_In_01 | Eff_Glow_02_DissolveSwirl_20 (additive, sh05329) | Eff_Glow_02<br>Eff_Noise_11 | - | 0.8s / once / life 10 / speed 0 / size 1 / 0.19,0.60,0.99 |
| BlackHoll_Glow | - | - | - | 0.05s / once / life 5 / speed 0 / size 27.9 / 0.19,0.60,0.99 |
| Flow_Smoke_LowLay | - | - | - | 3s / once / life 3 / speed 0 / size 5 to 5 / 1.00,1.00,1.00 / 1.00,1.00,1.00 |

### `skill03_start06`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Star_Bg_03 | Eff_Glow_46_DissolveSwirl_21 (additive, sh05329) | Eff_Glow_46 | Eff_Model_Star_02 | 5s / once / life 5 / speed 0 / size 10 / 1.00,1.00,1.00 |
| Star_H | Eff_Aura_40_DissolveSwirl_21 (alpha, sh05329) | Eff_Aura_40<br>Eff_Glow_23<br>Eff_Noise_17 | Eff_Model_Star_01 | 5s / once / life 5 / speed 0 / size 10 / 1.00,1.00,1.00 |
| Star_Bg | Eff_Glow_46_DissolveSwirl_20 (alpha, sh05329) | Eff_Glow_46 | Eff_Model_Star_02 | 5s / once / life 5 / speed 0 / size 10 / 1.00,1.00,1.00 |
| Star | Eff_Aura_40_DissolveSwirl_20 (alpha, sh05329) | Eff_Aura_40<br>Eff_Noise_17 | Eff_Model_Star_01 | 5s / once / life 5 / speed 0 / size 10 / 1.00,1.00,1.00 |
| Plane_Gradient | Eff_Mask_57_OneChannel_20 (additive, sh41733, emis 0.5, col 1.00,1.00,1.00,0.10) | Eff_Mask_57 | Plane | 5s / loop / life 5 / speed 0 / size 1 / 1.00,1.00,1.00 |
| BG_Glow | Eff_Glow_36_OneChannel_21 (additive, sh41733, emis 0.5, col 1.00,1.00,1.00,1.00) | Eff_Glow_36 | - | 0.05s / once / life 10 / speed 0 / size 15 / 0.19,0.60,0.99 |
| Plane | Eff_Noise_51_DissolveSwirl_20 (alpha, sh05329) | Eff_Noise_11<br>Eff_Noise_51 | Plane | 5s / loop / life 5 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Star_Bg_04 | Eff_Glow_25_OneChannel_27 (alpha, sh41733, col 1.00,1.00,1.00,0.10) | - | Eff_Model_Star_02 | 5s / once / life 5 / speed 0 / size 10 / 1.00,1.00,1.00 |
| Plane_02 | Eff_Mask_56_OneChanne_20 (0.0/3.0, sh41733, emis 35.4, col 0.42,0.42,0.42,0.10) | Eff_Mask_56 | Plane | 5s / loop / life 5 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Lightling | Eff_Lightning_07_DissolveSwirl_20 (alpha, sh05329) | Eff_Lightning_07<br>Eff_Noise_11<br>Eff_Noise_23 | - | 3s / once / life 0.4 to 0.5 / speed 0.01 / size 2 to 5 / 0.00,0.00,0.00 |
| Plane_Darck | Eff_Noise_51_DissolveSwirl_22 (alpha, sh41733, col 1.00,1.00,1.00,0.10) | - | Plane | 5s / loop / life 5 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Lightling_02 | Eff_Lightning_07_DissolveSwirl_20 (alpha, sh05329) | Eff_Lightning_07<br>Eff_Noise_11<br>Eff_Noise_23 | - | 3s / once / life 0.3 to 0.5 / speed 0.01 / size 1 to 5 / 0.00,0.00,0.00 |
| Star_Bg_02 | Eff_Spark_09_DissolveSwirl_20 (alpha, sh05329) | Eff_Spark_09 | Eff_Model_Star_02 | 5s / once / life 5 / speed 0 / size 10 / 1.00,1.00,1.00 |

### `skill03_start07`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| LightSysteM_P | - | - | - | 5s / once / life 7 / speed 0 / size 10 / 1.00,1.00,1.00 |
| Weapon | Eff_Noise_17_DissovleM_23 (additive, sh77858) | Eff_Noise_17 | Eff_Model_Weapon_02 | 5s / once / life 7 / speed 0 / size 1 / 1.00,1.00,1.00 |

### `skill03_start08` (also `skill03_start08_lod0`, `skill03_start08_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Star_BG | Eff_Spark_09_OneChannel_20 (alpha, sh41733, col 1.00,1.00,1.00,1.00) | Eff_Spark_09 | Eff_Model_Star_02 | 5s / once / life 5 / speed 0 / size 10 / 1.00,1.00,1.00 |
| Stone_Sparck_02 | Eff_Object_006_TreeChannel_29 (alpha, sh66882) | Eff_Object_006 | - | 0.1s / once / life 1 to 3 / speed 0 to 20 / size 0.1 to 0.6 / 0.10,0.02,0.01 |
| M_Stone_Smoke | Eff_Noise_15_UVMove_20 (alpha, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Noise_15<br>Eff_Smoke_10 | - | 0.1s / once / life 1 to 3 / speed 10 to 30 / size 2 to 3 / 0.10,0.02,0.01 |
| Stone_Sparck_03 | Eff_Object_006_TreeChannel_29 (alpha, sh66882) | Eff_Object_006 | - | 0.1s / once / life 1 to 3 / speed 0 to 15 / size 0.1 to 0.5 / 0.10,0.02,0.01 |
| M_Stone_05 | - | - | - | 10s / once / life 3 to 5 / speed 0 to 0 / size 0.5 to 1 / 0.10,0.02,0.01 |
| Rainbown | - | - | - | 1s / once / life 5 / speed 0 / size 19.5 / 1.00,1.00,1.00 |
| SpeedLine_Plane (1) | Eff_Trail_81_UVMove_01 (additive, sh73039, col 0.75,0.75,0.75,0.10) | Eff_Trail_81 | - | 5s / once / life 1 / speed 0 / size 2 / 1.00,1.00,1.00 |
| Stone_Sparck_01 (1) | Eff_Object_006_TreeChannel_29 (alpha, sh66882) | Eff_Object_006 | - | 0.1s / once / life 1 to 3 / speed 0 to 25.19 / size 0.1 to 0.3 / 0.10,0.02,0.01 |
| BlackHoll_Ball_02_Mid | Eff_Glow_04_OneChannel_30 (alpha, sh41733, emis 1.3, col 1.00,1.00,1.00,0.20) | Eff_Glow_04 | Eff_Avatar_Welt_00_Welt_Skill03_BkackBall_03  **<- BLACK HOLE BALL** | 0.8s / once / life 50 / speed 0 / size 1 / 0.19,0.60,0.99 |
| Streak_02_01 (1) | Eff_Trail_67_DissovleSwirl_20 (alpha, sh05329) | Eff_Noise_05<br>Eff_Noise_11<br>Eff_Trail_67 | Eff_Model_Plan_07 | 1s / once / life 1.3 / speed 0.01 / size 5 / 0.00,0.07,0.07 |
| Plane | - | - | Plane | 5s / loop / life 5 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Star | Eff_Noise_50_DissolveSwirl_20 (alpha, sh05329) | Eff_Noise_10<br>Eff_Noise_11<br>Eff_Noise_50 | Eff_Model_Star_01 | 5s / once / life 5 / speed 0 / size 10 / 1.00,1.00,1.00 |
| SpeedLine_Plane (2) | Eff_Trail_81_UVMove_01 (additive, sh73039, col 0.75,0.75,0.75,0.10) | Eff_Trail_81 | - | 5s / once / life 1 / speed 0 / size 2 / 1.00,1.00,1.00 |
| GlowSparck (2) | Eff_Symbol_115_OneChannel_02 (additive, sh41733, emis 5, col 1.00,1.00,1.00,0.20) | Eff_Glow_40 | - | 1s / once / life 0.15 / speed 0 / size 1.3 / 1.00,1.00,1.00 |
| BlackHoll_Ball_02_Mid_H | - | - | Eff_Avatar_Welt_00_Welt_Skill03_BkackBall_03  **<- BLACK HOLE BALL** | 0.8s / once / life 50 / speed 0 / size 2.39 / 0.19,0.60,0.99 |
| M_Stone_03 | - | - | - | 10s / once / life 5 / speed 0 / size 0.4 / 0.10,0.02,0.01 |
| GlowSparck | Eff_Symbol_115_OneChannel_02 (additive, sh41733, emis 5, col 1.00,1.00,1.00,0.20) | Eff_Glow_40 | - | 1s / once / life 0.25 / speed 0 / size 1 / 1.00,1.00,1.00 |
| SpeedLine_Plane_Darck | - | - | - | 5s / once / life 1 / speed 0 / size 2 / 1.00,1.00,1.00 |
| M_Stone_04 | Eff_Object_006_TreeChannel_28 (alpha, sh41733, col 1.00,1.00,1.00,0.20) | Eff_Object_008 | - | 10s / once / life 3 to 5 / speed 0.2 to 0.5 / size 0.1 to 0.3 / 0.42,0.35,0.41 / 0.10,0.02,0.01 |
| GlowSparck (3) | Eff_Symbol_115_OneChannel_02 (additive, sh41733, emis 5, col 1.00,1.00,1.00,0.20) | Eff_Glow_40 | - | 0.5s / once / life 0.1 to 0.25 / speed 0 / size 0.5 to 2 / 1.00,1.00,1.00 |
| FloorStone_02 | - | - | - | 0.8s / once / life 5 / speed 0 / size 10 / 0.19,0.60,0.99 |
| SpeedLine_Plane_Darck | - | - | - | 5s / once / life 1 / speed 0 / size 2 / 1.00,1.00,1.00 |
| FloorStone_01_W | Eff_Object_007_OneChannel_20 (alpha, sh41733, emis 3.2, col 1.00,1.00,1.00,0.20) | Eff_Object_007 | - | 0.8s / once / life 5 / speed 0 / size 10 / 0.19,0.60,0.99 |
| M_Stone | Eff_Object_006_TreeChannel_26 (alpha, sh41733, col 1.00,1.00,1.00,0.20) | Eff_Object_008 | - | 10s / once / life 3 to 5 / speed 0 to 0 / size 0.5 to 1.5 / 0.10,0.02,0.01 |
| GlowSparck (1) | Eff_Symbol_115_OneChannel_02 (additive, sh41733, emis 5, col 1.00,1.00,1.00,0.20) | Eff_Glow_40 | - | 1s / once / life 0.3 / speed 0 / size 2 / 1.00,1.00,1.00 |
| BlackHoll_Ball_02 | Eff_Symbol_116_DissolveM_01 (alpha, sh77858) | Eff_Symbol_116 | Eff_Avatar_Welt_00_Welt_Skill03_BkackBall_02  **<- BLACK HOLE BALL** | 0.8s / once / life 50 / speed 0 / size 1 / 0.19,0.60,0.99 |
| Stone_Sparck_01 | Eff_Object_006_TreeChannel_29 (alpha, sh66882) | Eff_Object_006 | - | 0.1s / once / life 1 to 3 / speed 0 to 30 / size 0.1 to 1.2 / 0.10,0.02,0.01 |
| M_Stone_06 | Eff_Object_006_TreeChannel_30 (alpha, sh41733, col 1.00,1.00,1.00,0.20) | Eff_Object_008 | - | 10s / once / life 3 to 5 / speed 0 to 0 / size 0.3 to 2 / 0.10,0.02,0.01 |
| Grad | Eff_Distortion_22 (opaque/none, sh64287) | - | Plane | 5s / loop / life 5 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Plane_BG_Gradient | - | - | Plane | 5s / loop / life 5 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Plane_Gradient_02 | - | - | Plane | 5s / loop / life 5 / speed 0 / size 1 / 1.00,1.00,1.00 |
| BlackHoll_Ball | Eff_Symbol_116_DissolveM_01 (alpha, sh77858) | Eff_Symbol_116 | Eff_Avatar_Welt_00_Welt_Skill03_BkackBall_01  **<- BLACK HOLE BALL** | 0.8s / once / life 50 / speed 0 / size 1 / 0.19,0.60,0.99 |
| BlackHoll | - | - | - | 0.8s / once / life 50 / speed 0 / size 25.8 / 0.19,0.60,0.99 |

### `skill03_start09`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Trail01 (1) | Eff_Star_01_DissolveSwirl_21 (alpha, sh05329) | Eff_Noise_17<br>Eff_Star_01 | - | 1s / once / life 0.5 / speed 0.01 / size 0.4 / 0.00,0.07,0.07 |
| Trail_Darck (1) | Eff_Star_01_Dissovle_New_01 (alpha, sh05329) | Eff_Star_01 | - | 1s / once / life 0.8 / speed 0.01 / size 0.3 / 0.00,0.07,0.07 |
| SpeedLine_BW (1) | Eff_Noise_47_UVMove_22 (alpha, sh41733, col 1.00,1.00,1.00,0.10) | - | Plane | 1s / once / life 0.1 / speed 0 / size 0.8 / 1.00,1.00,1.00 |

### `skill03_start10`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Weapon | Eff_Noise_17_DissovleM_22 (additive, sh77858) | Eff_Noise_17 | Eff_Model_Weapon_04 | 5s / once / life 2.4 / speed 0 / size 1 / 1.00,1.00,1.00 |
| LightSysteM | - | - | - | 5s / once / life 7 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Weapon_Trai | Eff_Trail_99_DissolveSwirl_02 (alpha, sh05329) | Eff_Noise_17<br>Eff_Noise_23<br>Eff_Trail_99 | Eff_Model_Trail_14 | 5s / once / life 4 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Weapon_Trai_01 | Eff_Trail_99_DissolveSwirl_02 (alpha, sh05329) | Eff_Noise_17<br>Eff_Noise_23<br>Eff_Trail_99 | Eff_Model_Trail_14_01 | 5s / once / life 4 / speed 0 / size 0.51 / 1.00,1.00,1.00 |

### `skill03_start11`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Plane_Main | Eff_Aura_82_DissolveSwirl_21 (alpha, sh05329) | Eff_Aura_88<br>Eff_Mask_55<br>Eff_Noise_56 | - | 5s / once / life 2.5 / speed 0 / size 2 / 1.00,1.00,1.00 |
| Plane_HightLiht | Eff_Glow_25_OneChannel_26 (additive, sh41733, emis 3, col 1.00,1.00,1.00,0.10) | - | Plane | 5s / once / life 1.3 / speed 0 / size 0.5 / 1.00,1.00,1.00 |
| Plane_Main_H | Eff_Aura_82_DissolveSwirl_22 (alpha, sh05329) | Eff_Aura_82<br>Eff_Mask_55<br>Eff_Noise_08<br>Eff_Noise_56 | - | 5s / once / life 2.5 / speed 0 / size 2 / 1.00,1.00,1.00 |
| Streat_Light | Eff_Aura_89_OneChannel_20 (alpha, sh73039, col 0.00,0.00,0.00,0.32) | Eff_Aura_89<br>Eff_Noise_20 | - | 5s / once / life 0.2 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Plane_Colorbg | Eff_Glow_25_OneChannel_29 (opaque/none, sh64287) | - | Plane | 5s / once / life 2.05 / speed 0 / size 0.5 / 1.00,1.00,1.00 |

### `skill03_start12`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Trail | Eff_Trail_68_UVMove_20 (alpha, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Trail_68 | Eff_Model_Trail_03 | 0.8s / once / life 1 / speed 0 / size 1 / 0.19,0.60,0.99 |
| Streak_Fast_02_DT | Eff_Trail_14_Dissovle_New_48_2 (alpha, sh05329) | Eff_Aura_82<br>Eff_Line_18<br>Eff_Noise_11 | - | 1s / once / life 2.5 / speed 0 / size 25 / 0.00,0.07,0.07 |
| Streak_Fast_02 | Eff_Line_18_DissovleSwirl_20 (alpha, sh05329) | Eff_Line_18<br>Eff_Noise_10<br>Eff_Noise_17 | - | 1s / once / life 3 / speed 0 / size 25 / 0.00,0.07,0.07 |
| Trail_02 | Eff_Trail_68_UVMove_20 (alpha, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Trail_68 | Eff_Model_Trail_04 | 0.8s / once / life 0.7 / speed 0 / size 1 / 0.19,0.60,0.99 |
| SmokeTrail_02_D | Eff_Trail_99_DissolveSwirl_03 (alpha, sh05329) | Eff_Noise_08<br>Eff_Noise_17<br>Eff_Noise_64<br>Eff_Trail_99 | Eff_Model_Trail_12 | 1s / once / life 2 / speed 0 / size 2.5 / 0.00,0.07,0.07 |
| SmokeTrail_02 | Eff_Trail_99_DissolveSwirl_03 (alpha, sh05329) | Eff_Noise_08<br>Eff_Noise_17<br>Eff_Noise_64<br>Eff_Trail_99 | Eff_Model_Trail_12 | 1s / once / life 3 / speed 0 / size 5 / 0.00,0.07,0.07 |
| Streak_Fast_02 (1) | Eff_Trail_14_Dissovle_New_48_1 (alpha, sh05329) | Eff_Line_18<br>Eff_Noise_05<br>Eff_Noise_11 | - | 1s / once / life 2.5 / speed 0 / size 25 / 0.00,0.07,0.07 |

### `skill03_start13` (also `skill03_start13_lod0`, `skill03_start13_lod1`)

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Lightning | Eff_Lightning_07_DissolveSwirl_23 (alpha, sh05329) | Eff_Lightning_07<br>Eff_Noise_11 | Eff_Model_Player_M_Skill03_002, Eff_Model_Player_M_Skill03_003, Eff_Model_Player_M_Skill03_004 | 1s / once / life 0.05 to 0.1 / speed 0 / size 0.5 to 2 / 0.00,0.00,0.00 |
| GlowSmoke (2) | Eff_Trail_100_DissolveSwirl_03 (alpha, sh05329) | Eff_Noise_17<br>Eff_Noise_23<br>Eff_Trail_100 | Eff_Model_Trail_12_03 | 10s / once / life 0.8 / speed 0 / size 4.98 / 1.00,1.00,1.00 |
| Plane_Dack | Eff_Glow_25_OneChannel_25 (alpha, sh41733, emis 30, col 1.00,1.00,1.00,0.10) | - | Plane | 1s / once / life 0.6 / speed 0 / size 1.17 / 1.00,1.00,1.00 |
| GlowSmoke | Eff_Trail_100_DissolveSwirl_01 (alpha, sh05329) | Eff_Noise_17<br>Eff_Noise_23<br>Eff_Trail_100 | Eff_Model_Trail_12_01 | 10s / once / life 0.8 / speed 0 / size 3.5 / 1.00,1.00,1.00 |
| Sparck_Red | Eff_Glow_04_OneChannel_20 (alpha, sh41733, emis 9, col 1.00,1.00,1.00,0.10) | Eff_Glow_04 | - | 1s / once / life 0.5 to 2 / speed 0.1 to 50 / size 0 / 0.00,0.00,0.00 |
| GlowSmoke (3) | Eff_Trail_100_DissolveSwirl_02 (alpha, sh05329) | Eff_Noise_17<br>Eff_Noise_23<br>Eff_Trail_100 | Eff_Model_Trail_12_02 | 10s / once / life 0.8 / speed 0 / size 4.87 / 1.00,1.00,1.00 |
| streak_Spine | Eff_Streak_08_DissolveSwirl_20 (alpha, sh05329) | Eff_Noise_19<br>Eff_Streak_08 | - | 0.5s / once / life 0.3 to 0.4 / speed -0.01 / size 0.3 to 1 / 0.00,0.07,0.07 |
| Spark_Darck | Eff_Glow_04_OneChannel_New (alpha, sh41733, emis 9, col 1.00,1.00,1.00,0.10) | Eff_Glow_04 | - | 1s / once / life 0.5 to 1 / speed 0.1 to 50 / size 0 / 0.00,0.00,0.00 |
| Trail01 | Eff_Star_01_DissolveSwirl_20 (alpha, sh05329) | Eff_Noise_17<br>Eff_Star_01 | - | 1s / once / life 0.8 / speed 0.01 / size 0.5 / 0.00,0.07,0.07 |
| Lightning_02 | Eff_Lightning_07_DissolveSwirl_22 (alpha, sh05329) | Eff_Lightning_07<br>Eff_Noise_11 | Eff_Model_Player_M_Skill03_002, Eff_Model_Player_M_Skill03_003, Eff_Model_Player_M_Skill03_004 | 0.5s / once / life 0.1 to 0.15 / speed 0 / size 1 to 5 / 0.31,0.73,1.00 |
| Streak_Fast_02 (2) | Eff_Line_18_DissolveSwirl_01 (alpha, sh05329) | Eff_Line_18<br>Eff_Noise_05<br>Eff_Noise_11 | - | 1s / once / life 0.5 / speed 0 / size 25 / 0.00,0.07,0.07 |
| internal | - | - | - | 1s / once / life 0.8 / speed -0.01 / size 2 / 0.00,0.07,0.07 |
| streak_Spine (1) | Eff_Streak_08_DissolveSwirl_20 (alpha, sh05329) | Eff_Noise_19<br>Eff_Streak_08 | - | 0.5s / once / life 0.1 / speed -0.01 / size 0.5 to 0.6 / 0.00,0.07,0.07 |
| Trail_Darck | Eff_Star_01_Dissovle_New_01 (alpha, sh05329) | Eff_Star_01 | - | 1s / once / life 1 / speed 0.01 / size 0.3 / 0.00,0.07,0.07 |
| Distortion | Eff_Distortion_03_03 (opaque/none, sh64287) | Eff_Distortion_03 | - | 1s / once / life 0.2 / speed 0 / size 8 / 1.00,1.00,1.00 |
| BlackHoll_Glow (1) | Eff_Glow_25_OneChannel_22 (additive, sh41733, emis 5, col 1.00,1.00,1.00,1.00) | Eff_Glow_25 | - | 0.05s / once / life 0.2 / speed 0 / size 50 / 0.19,0.60,0.99 |
| GlowSmoke (4) | Eff_Trail_100_DissolveSwirl_02 (alpha, sh05329) | Eff_Noise_17<br>Eff_Noise_23<br>Eff_Trail_100 | Eff_Model_Trail_12_02 | 10s / once / life 0.8 / speed 0 / size 1.79 / 1.00,1.00,1.00 |
| GlowSparck (4) | Eff_Symbol_115_OneChannel_02 (additive, sh41733, emis 5, col 1.00,1.00,1.00,0.20) | Eff_Glow_40 | - | 0.35s / once / life 0.1 to 0.25 / speed 0 / size 0.5 to 3 / 1.00,1.00,1.00 |
| GlowSmoke (1) | Eff_Trail_100_DissolveSwirl_02 (alpha, sh05329) | Eff_Noise_17<br>Eff_Noise_23<br>Eff_Trail_100 | Eff_Model_Trail_12_02 | 10s / once / life 0.8 / speed 0 / size 4.4 / 1.00,1.00,1.00 |

### `skill03_start14`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Glass | Eff_Glow_02_DissolveSwirl_21 (additive, sh77858) | - | Eff_Model_Plan_01 | 0.05s / once / life 1.5 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Glass_3 | Eff_Glow_02_DissolveSwirl_21 (additive, sh77858) | - | Eff_Model_Plan_01 | 0.05s / once / life 3 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Glass_2 | Eff_Symbol_75_DissolveM_20 (additive, sh77858) | Eff_Symbol_75 | Eff_Model_Plan_01 | 0.05s / once / life 1 / speed 0 / size 1 / 1.00,1.00,1.00 |

### `skill03_start15`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Plane_White | Eff_Glow_25_OneChannel_28 (alpha, sh41733, col 1.00,1.00,1.00,0.10) | - | Plane | 1s / once / life 0.4 / speed 0 / size 1 / 1.00,1.00,1.00 |
| Plane_SQ | Eff_Aura_87_OneChannel_20 (alpha, sh41733, col 1.00,1.00,1.00,0.10) | Eff_Aura_87 | Plane | 1s / once / life 0.4 / speed 0 / size 1 / 1.00,1.00,1.00 |

### `skill03_start16`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Sphere_BG | Eff_Empty_OneChannel_04 (alpha, sh41733, col 0.00,0.00,0.00,0.10) | - | Sphere | 0.5s / once / life 4.8 / speed 0 / size 100 / 1.00,1.00,1.00 |


## Light combo (HSR MazeAttack) - our clip Ani_MazeAttack01

### `mazeattack_appear`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| light | Eff_Lightning_05_OneChannel_01 (alpha, sh41733, emis 7, col 1.00,1.00,1.00,0.10) | Eff_Lightning_05 | - | 1s / once / life 0.2 / speed 0.1 / size 0.3 / 1.00,1.00,1.00 |
| lighting | Eff_Lightning_03_OneChannel_02 (alpha, sh41733, emis 15, col 1.00,1.00,1.00,0.20) | Eff_Lightning_03 | - | 0.25s / once / life 0.35 to 0.4 / speed 0.001 / size 0.4 to 0.5 / 1.00,0.50,0.89 / 1.00,0.18,0.53 |
| internal | - | - | - | 5s / once / life 5 / speed 5 / size 1 / 1.00,1.00,1.00 |

### `mazeattack_disappear`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| lizi | Eff_Glow_04_OneChannel_New (alpha, sh41733, emis 9, col 1.00,1.00,1.00,0.10) | Eff_Glow_04 | - | 1s / once / life 1 to 1.5 / speed 0.2 / size 0.01 to 0.02 / 1.00,0.50,0.89 / 0.05,0.00,0.03 |
| light | Eff_Lightning_05_OneChannel_01 (alpha, sh41733, emis 7, col 1.00,1.00,1.00,0.10) | Eff_Lightning_05 | - | 1s / once / life 0.2 / speed 0.1 / size 0.3 / 1.00,1.00,1.00 |

### `mazeattack_hit`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| blackhole2cloud1 | - | - | Eff_Model_Ring_17 | 5s / once / life 0.7 / speed 0 / size 0.75 to 1.25 / 1.00,1.00,1.00 |
| blackhole2 | Eff_Aura_15_DissovleSwirl_01 (alpha, sh05329) | Eff_Aura_15<br>Eff_Noise_19 | Eff_Model_Sphere_01 | 5s / once / life 0.5 / speed 0 / size 3.15 / 1.00,1.00,1.00 |
| glow | - | - | - | 5s / once / life 0.3 / speed 0 / size 2.31 / 1.00,1.00,1.00 |
| blackholeglow | Eff_Smoke_04_1_UVMove_04 (alpha, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Noise_05<br>Eff_Smoke_04_1 | - | 1s / once / life 0.36 / speed 0 / size 0.72 to 1.35 / 0.00,0.07,0.07 |
| shine1 | Eff_Glow_03_OneChannel_01 (alpha, sh41733, emis 10, col 1.00,1.00,1.00,0.08) | Eff_Glow_03 | - | 5s / once / life 0.05 / speed 0 / size 2.48 / 1.00,1.00,1.00 |
| Distortion | Eff_Distortion_03_03 (opaque/none, sh64287) | Eff_Distortion_03 | Plane001 | 1s / once / life 0.2 / speed 0 / size 3 / 1.00,1.00,1.00 |
| blackhole2noise1 | Eff_Noise_03_UVMove_01 (alpha, sh73039, col 1.00,1.00,1.00,0.27) | Eff_Noise_05<br>Eff_Smoke_13<br>Eff_mask_08 | Eff_Model_Ripple_Circle_08 | 1s / once / life 0.5 / speed 0 / size 2.5 / 1.00,1.00,1.00 |
| blackhole | Eff_Aura_82_UVMove_02 (alpha, sh73039, col 1.00,1.00,1.00,0.80) | Eff_Aura_83<br>Eff_Noise_05<br>Eff_Smoke_04 | - | 1s / once / life 0.36 / speed 0 / size 0.5 to 1 / 0.00,0.07,0.07 |
| startlizi | Eff_Glow_02_OneChannel_05 (additive, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Glow_02 | - | 0.5s / once / life 0.25 to 0.3 / speed -10 to -1 / size 0.02 to 0.2 / 1.00,0.23,0.79 / 0.00,0.00,0.00 |
| lighting | Eff_Lightning_03_OneChannel_02 (alpha, sh41733, emis 15, col 1.00,1.00,1.00,0.20) | Eff_Lightning_03 | - | 0.25s / once / life 0.35 to 0.4 / speed 0.001 / size 0.5 to 2 / 1.00,0.18,0.51 / 0.28,0.00,0.18 |
| liziline | Eff_Glow_02_OneChannel_05 (additive, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Glow_02 | - | 5s / once / life 0.25 to 1 / speed 1 to 20 / size 0.02 to 0.1 / 0.33,0.00,0.17 / 0.04,0.00,0.09 |
| blackhole2noiserongjie | Eff_Noise_03_UVMove_03 (alpha, sh05329) | Eff_Noise_19<br>Eff_Noise_46<br>Eff_Smoke_13<br>Eff_mask_08 | Eff_Model_Ripple_Circle_08 | 1s / once / life 1 / speed 0 / size 1 / 1.00,1.00,1.00 |
| blackhole2noise2 | Eff_Noise_45_UVMove_01 (alpha, sh73039, col 1.00,1.00,1.00,0.50) | Eff_Mask_07<br>Eff_Noise_05<br>Eff_Noise_20 | Eff_Model_Ripple_Circle_01 | 1s / once / life 0.45 / speed 0 / size 10 / 1.00,1.00,1.00 |
| Ripple_Ring02 | Eff_Ripple_01_Dissovle_Swirl_45 (alpha, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Mask_01<br>Eff_Noise_02<br>Eff_Noise_05 | Eff_Model_Ripple_Circle_03 | 1s / once / life 0.36 / speed 0 / size 2.2 / 1.00,1.00,1.00 |
| lizi | Eff_Glow_02_OneChannel_05 (additive, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Glow_02 | - | 5s / once / life 0.25 to 0.75 / speed 1 to 20 / size 0.05 to 0.2 / 0.98,0.34,0.80 / 0.08,0.00,0.00 |
| lighting02 | Eff_Mask_49_UVMove_01 (alpha, sh73039) | Eff_Mask_16<br>Eff_Mask_49<br>Eff_Noise_05 | Eff_Model_Lighting_03_01, Eff_Model_Lighting_03_02, Eff_Model_Lighting_03_03, Eff_Model_Lighting_03_04 | 0.3s / once / life 0.15 to 0.3 / speed 1e-05 / size 0.5 to 1 / 0.70,0.00,0.45 / 0.00,0.00,0.00 |
| shine2 | Eff_Spark_01_OneChannel_01 (alpha, sh41733, emis 10, col 1.00,1.00,1.00,0.08) | Eff_Spark_01 | - | 5s / once / life 0.2 / speed 0 / size 6 / 1.00,1.00,1.00 |

### `mazeattack_start01`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| lizi | Eff_Glow_02_OneChannel_05 (additive, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Glow_02 | - | 1s / once / life 0.5 to 1 / speed 1 to 5 / size 0.02 to 0.05 / 1.00,0.30,0.57 / 0.09,0.00,0.04 |
| baodian | Eff_Glow_42_OneChannel_02 (alpha, sh41733, emis 7, col 1.00,1.00,1.00,0.13) | Eff_Glow_42 | - | 1s / once / life 0.3 / speed 0 / size 3 / 1.00,1.00,1.00 |
| glowblend | Eff_Glow_36_OneChannel_02 (alpha, sh41733, emis 0.8, col 1.00,1.00,1.00,0.10) | Eff_Glow_36 | - | 1s / once / life 0.3 / speed 0 / size 3 / 1.00,1.00,1.00 |
| glow | Eff_Glow_36_OneChannel_01 (additive, sh41733, emis 10, col 1.00,1.00,1.00,0.04) | Eff_Glow_36 | - | 1s / once / life 0.3 / speed 0 / size 3 / 1.00,1.00,1.00 |
| liziline2 | Eff_Glow_02_OneChannel_05 (additive, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Glow_02 | - | 5s / once / life 0.3 to 0.5 / speed 1 to 10 / size 0.02 to 0.05 / 0.44,0.00,0.30 / 0.09,0.00,0.06 |


## Assist (HSR MazeSkill) - our clip Ani_MazeSkill01

### `mazeskill_appear`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Par_Set | - | - | - | 5s / once / life 5 / speed 5 / size 1 / 1.00,1.00,1.00 |
| Smoke_Black (7) | Eff_Smoke_23_UVMove_New02_00 (alpha, sh73039, col 1.00,1.00,1.00,0.10) | Eff_Noise_23<br>Eff_Smoke_23 | - | 0.1s / loop / life 0.8 to 1.5 / speed 1 to 2 / size 7 to 13 / 0.00,0.07,0.07 |
| Decal | Eff_Mask_07_01_Decal_03 (opaque/none, sh77911, col 1.00,1.00,1.00,0.11) | Eff_Mask_07_03<br>Eff_Noise_01 | Cylinder | 5s / loop / life 5 / speed 0 / size 31.5 / 0.00,0.07,0.07 |
| shine | Eff_Mask_26_OneChannel_10 (additive, sh41733, emis 5, col 1.00,1.00,1.00,0.10) | Eff_Mask_26 | Plane001 | 1s / once / life 0.3 / speed 0 / size 10.26 / 0.00,0.07,0.07 |
| Decal (3) | Eff_Mask_07_01_Decal_04 (opaque/none, sh77911, col 1.00,1.00,1.00,1.00) | Eff_Mask_01_Alpha | Cylinder | 0.5s / loop / life 600 / speed 0 / size 50 / 0.00,0.07,0.07 |
| Decal (1) | Eff_Mask_07_01_Decal_04 (opaque/none, sh77911, col 1.00,1.00,1.00,1.00) | Eff_Mask_01_Alpha | Cylinder | 1s / loop / life 1.5 / speed 0 / size 15 / 0.00,0.07,0.07 |
| Decal (2) | Eff_Mask_07_01_Decal_04 (opaque/none, sh77911, col 1.00,1.00,1.00,1.00) | Eff_Mask_01_Alpha | Cylinder | 1s / loop / life 600 / speed 0 / size 10 / 0.00,0.07,0.07 |
| shine01 | Eff_Mask_01_OneChannel_03 (alpha, sh41733, emis 5, col 0.75,0.75,0.75,0.10) | Eff_Mask_01 | Fx_Cylinde_05_3 | 1s / once / life 0.3 / speed 0 / size 6.83 / 1.00,1.00,1.00 |
| H_point2 | Eff_Glow_04_OneChannel_New 12 (alpha, sh41733, emis 25.4, col 1.00,1.00,1.00,0.10) | Eff_Glow_04 | - | 1s / loop / life 0.7 to 1 / speed -10 / size 0.01 to 0.03 / 0.39,0.02,0.23 |
| H_Decal2 | Eff_Mask_23_01_Dissovle_New_36 (opaque/none, sh77911, col 0.75,0.75,0.75,0.10) | Eff_Mask_23<br>Eff_Noise_01<br>Eff_Noise_40 | Cylinder | 1000s / loop / life 1000 / speed 0 / size 33 / 0.00,0.07,0.07 |
| H_Decal3 | Eff_Mask_23_01_Dissovle_New_37 (opaque/none, sh77911, col 0.44,0.44,0.44,0.20) | Eff_Mask_22<br>ElectricNet_Noise_02 | Cylinder | 1000s / loop / life 1000 / speed 0 / size 40.1 / 0.00,0.07,0.07 |
| Smokedown (1) | Eff_Smoke_04_UVMove_New07 (alpha, sh73039, col 1.00,1.00,1.00,0.33) | Eff_Noise_01<br>Eff_Smoke_02 | - | 0.1s / loop / life 0.8 to 2 / speed -15 to -10 / size 10 to 15 / 0.36,0.03,0.22 / 0.66,0.10,0.60 |


## Other: weapon show/hide, idle show

### `common_weaponend`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| lizi (4) | Eff_Glow_44_OneChannel_01 (alpha, sh41733, emis 10, col 1.00,1.00,1.00,0.10) | Eff_Glow_44 | - | 0.25s / once / life 0.3 to 1 / speed 0.15 to 0.3 / size 0.007 to 0.03 / 1.00,0.38,0.82 / 0.07,0.00,0.08 |
| lizi (7) | Eff_Glow_15_Blend_01 (additive, sh41733, emis 9.9, col 1.00,1.00,1.00,0.10) | Eff_Glow_15 | - | 0.25s / once / life 0.2 to 1.5 / speed -1 to 1 / size 0.002 to 0.01 / 0.74,0.32,1.00 / 0.30,0.00,0.26 |
| lizi (8) | Eff_Glow_15_Blend_01 (additive, sh41733, emis 9.9, col 1.00,1.00,1.00,0.10) | Eff_Glow_15 | - | 0.25s / once / life 0.3 to 2 / speed -0.3 to 0.3 / size 0.003 to 0.01 / 0.74,0.32,1.00 / 0.30,0.00,0.26 |

### `common_weaponend_manikin`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| lizi (7) | Eff_Glow_15_Blend_01 (additive, sh41733, emis 9.9, col 1.00,1.00,1.00,0.10) | Eff_Glow_15 | - | 0.25s / once / life 0.2 to 1.5 / speed -1 to 1 / size 0.002 to 0.01 / 0.74,0.32,1.00 / 0.30,0.00,0.26 |
| lizi (4) | Eff_Glow_44_OneChannel_01 (alpha, sh41733, emis 10, col 1.00,1.00,1.00,0.10) | Eff_Glow_44 | - | 0.25s / once / life 0.3 to 1 / speed 0.15 to 0.3 / size 0.007 to 0.03 / 1.00,0.38,0.82 / 0.07,0.00,0.08 |
| lizi (8) | Eff_Glow_15_Blend_01 (additive, sh41733, emis 9.9, col 1.00,1.00,1.00,0.10) | Eff_Glow_15 | - | 0.25s / once / life 0.3 to 2 / speed -0.3 to 0.3 / size 0.003 to 0.01 / 0.74,0.32,1.00 / 0.30,0.00,0.26 |

### `common_weaponstart`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| (no particle or mesh layers; animator and timing only) | | | | |

### `common_weaponstart_manikin`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| (no particle or mesh layers; animator and timing only) | | | | |

### `idleshow_01`

| Layer | Material (blend, shader id) | Textures | Mesh | Particle: dur / loop / life / speed / size / start colour |
|---|---|---|---|---|
| Particle System (1) | - | - | - | 5s / once / life 5 / speed 0 / size 0.3 / 1.00,1.00,1.00 |
| LightFM (2) | Eff_Glow_01_04 (additive, sh41733, emis 3.8, col 1.00,1.00,1.00,0.10) | Eff_Glow_01 | - | 2s / once / life 4 / speed 0 / size 0.27 / 0.00,0.07,0.07 |
| Pre | - | - | - | 5s / loop / life 5 / speed 5 / size 1 / 1.00,1.00,1.00 |
| LightFM | Defense_Cover_11 (alpha, sh41733, emis 2.9, col 1.00,1.00,1.00,0.09) | - | Quad | 2s / once / life 4 / speed 0 / size 1 / 0.00,0.07,0.07 |

## Shared between moves (export list for step 2)

### Textures used by 2 or more move groups

| Texture | Used by | Source path (under `assets/asbres/`) |
|---|---|---|
| Eff_Glow_04 | Assist, Basic, Heavy/Signature, Light, Ultimate | `effects/eff_texture/glow/eff_glow_04.tga` |
| Eff_Glow_02 | Basic, Heavy/Signature, Light, Ultimate | `effects/eff_texture/glow/eff_glow_02.tga` |
| Eff_Glow_42 | Basic, Heavy/Signature, Light, Ultimate | `effects/eff_texture/glow/eff_glow_42.tga` |
| Eff_Lightning_03 | Basic, Heavy/Signature, Light, Ultimate | `effects/eff_texture/lightning/eff_lightning_03.tga` |
| Eff_Lightning_05 | Basic, Heavy/Signature, Light, Ultimate | `effects/eff_texture/lightning/eff_lightning_05.tga` |
| Eff_Mask_01 | Assist, Basic, Light, Ultimate | `effects/eff_texture/special/mask/eff_mask_01.tga` |
| Eff_Noise_01 | Assist, Basic, Heavy/Signature, Ultimate | `effects/eff_texture/special/noise/eff_noise_01.tga` |
| Eff_Noise_05 | Basic, Heavy/Signature, Light, Ultimate | `effects/eff_texture/special/noise/eff_noise_05.tga` |
| Eff_Noise_19 | Basic, Heavy/Signature, Light, Ultimate | `effects/eff_texture/special/noise/eff_noise_19.tga` |
| Eff_mask_08 | Basic, Heavy/Signature, Light, Ultimate | `effects/eff_texture/special/mask/eff_mask_08.tga` |
| Eff_Aura_83 | Basic, Heavy/Signature, Light | `effects/eff_texture/aura/eff_aura_83.png` |
| Eff_Distortion_03 | Basic, Light, Ultimate | `effects/eff_texture/special/distortion/eff_distortion_03.tga` |
| Eff_Glow_36 | Basic, Light, Ultimate | `effects/eff_texture/glow/eff_glow_36.tga` |
| Eff_Mask_07 | Basic, Light, Ultimate | `effects/eff_texture/special/mask/eff_mask_07.tga` |
| Eff_Mask_49 | Basic, Heavy/Signature, Light | `effects/eff_texture/special/mask/eff_mask_49.tga` |
| Eff_Noise_02 | Basic, Heavy/Signature, Light | `effects/eff_texture/special/noise/eff_noise_02.tga` |
| Eff_Noise_20 | Basic, Light, Ultimate | `effects/eff_texture/special/noise/eff_noise_20.tga` |
| Eff_Aura_15 | Basic, Light | `effects/eff_texture/aura/eff_aura_15.png` |
| Eff_Aura_82 | Heavy/Signature, Ultimate | `effects/eff_texture/aura/eff_aura_82.png` |
| Eff_Glow_01 | Other, Ultimate | `effects/eff_texture/glow/eff_glow_01.tga` |
| Eff_Glow_03 | Basic, Light | `effects/eff_texture/glow/eff_glow_03.tga` |
| Eff_Glow_05 | Basic, Heavy/Signature | `effects/eff_texture/glow/eff_glow_05.tga` |
| Eff_Glow_15 | Other, Ultimate | `effects/eff_texture/glow/eff_glow_15.tga` |
| Eff_Glow_44 | Other, Ultimate | `effects/eff_texture/glow/eff_glow_44.tga` |
| Eff_Mask_16 | Basic, Light | `effects/eff_texture/special/mask/eff_mask_16.tga` |
| Eff_Mask_26 | Assist, Ultimate | `effects/eff_texture/special/mask/eff_mask_26.tga` |
| Eff_Noise_08 | Heavy/Signature, Ultimate | `effects/eff_texture/special/noise/eff_noise_08.tga` |
| Eff_Noise_23 | Assist, Ultimate | `effects/eff_texture/special/noise/eff_noise_23.tga` |
| Eff_Noise_40 | Assist, Heavy/Signature | `effects/eff_texture/special/noise/eff_noise_40.tga` |
| Eff_Noise_46 | Basic, Light | `effects/eff_texture/special/noise/eff_noise_46.png` |
| Eff_Smoke_04 | Basic, Light | `effects/eff_texture/smoke/eff_smoke_04.tga` |
| Eff_Smoke_04_1 | Basic, Light | `effects/eff_texture/smoke/eff_smoke_04_1.tga` |
| Eff_Smoke_13 | Basic, Light | `effects/eff_texture/smoke/eff_smoke_13.tga` |
| Eff_Spark_01 | Basic, Light | `effects/eff_texture/spark/eff_spark_01.tga` |
| Eff_Star_01 | Heavy/Signature, Ultimate | `effects/eff_texture/spark/eff_star_01.png` |
| Eff_Streak_08 | Heavy/Signature, Ultimate | `effects/eff_texture/streak/eff_streak_08.tga` |

### Meshes used by 2 or more move groups

| Mesh | Used by | Source path |
|---|---|---|
| Plane001 | Assist, Basic, Heavy/Signature, Light, Ultimate | `effects/eff_model/common/sphere/eff_model_ripple_circle_05.fbx` |
| Eff_Model_Ripple_Circle_08 | Basic, Heavy/Signature, Light | `effects/eff_model/common/sphere/eff_model_ripple_circle_08.fbx` |
| Eff_Model_Lighting_03_01 | Basic, Light | `effects/eff_model/common/stripe/eff_model_lighting_03.fbx` |
| Eff_Model_Lighting_03_02 | Basic, Light | `effects/eff_model/common/stripe/eff_model_lighting_03.fbx` |
| Eff_Model_Lighting_03_03 | Basic, Light | `effects/eff_model/common/stripe/eff_model_lighting_03.fbx` |
| Eff_Model_Lighting_03_04 | Basic, Light | `effects/eff_model/common/stripe/eff_model_lighting_03.fbx` |
| Eff_Model_Ring_17 | Basic, Light | `effects/eff_model/common/sphere/eff_model_ring_17.fbx` |
| Eff_Model_Ripple_Circle_01 | Basic, Light | `effects/eff_model/common/sphere/eff_model_ripple_circle_01.fbx` |
| Eff_Model_Ripple_Circle_03 | Basic, Light | `effects/eff_model/common/sphere/eff_model_ripple_circle_03.fbx` |
| Eff_Model_Sphere_01 | Basic, Light | `effects/eff_model/common/sphere/eff_model_sphere_01.fbx` |

### Used by one move group only

- **Basic** textures (3): Eff_Flash_01, Eff_Glow_12, Eff_Trail_62
  meshes (0): 
- **Heavy/Signature** textures (13): Eff_Fire_01, Eff_Glow_10, Eff_Mask_12, Eff_Mask_52, Eff_Noise_25, Eff_Noise_43, Eff_Noise_47, Eff_Spark_05, Eff_Splash_05, Eff_Streak_04, Eff_Symbol_72, Eff_Trail_60, Eff_trashice_04
  meshes (2): Eff_Model_Ripple_Circle_01_Uv, Eff_Model_Sphere_02
- **Ultimate** textures (52): Eff_Aura_40, Eff_Aura_87, Eff_Aura_88, Eff_Aura_89, Eff_Distortion_10, Eff_Glow_23, Eff_Glow_25, Eff_Glow_40, Eff_Glow_46, Eff_Lightning_07, Eff_Line_18, Eff_Line_31, Eff_Mask_02, Eff_Mask_15, Eff_Mask_33, Eff_Mask_53, Eff_Mask_54, Eff_Mask_55, Eff_Mask_56, Eff_Mask_57, Eff_Noise_10, Eff_Noise_11, Eff_Noise_15, Eff_Noise_17, Eff_Noise_21, Eff_Noise_50, Eff_Noise_51, Eff_Noise_56, Eff_Noise_64, Eff_Nosie_86, Eff_Object_003, Eff_Object_004, Eff_Object_005, Eff_Object_006, Eff_Object_007, Eff_Object_008, Eff_Smoke_10, Eff_Spark_06, Eff_Spark_07, Eff_Spark_09, Eff_Splash_14, Eff_Symbol_114, Eff_Symbol_115, Eff_Symbol_116, Eff_Symbol_75, Eff_Trail_100, Eff_Trail_43, Eff_Trail_67, Eff_Trail_68, Eff_Trail_81, Eff_Trail_97, Eff_Trail_99
  meshes (30): D_zhao03, Eff_Avatar_Welt_00_Welt_Skill03_BkackBall_01, Eff_Avatar_Welt_00_Welt_Skill03_BkackBall_02, Eff_Avatar_Welt_00_Welt_Skill03_BkackBall_03, Eff_Model_Plan_01, Eff_Model_Plan_06, Eff_Model_Plan_07, Eff_Model_Player_M_Skill03_002, Eff_Model_Player_M_Skill03_003, Eff_Model_Player_M_Skill03_004, Eff_Model_Ring_20, Eff_Model_Ripple_Circle_01_Alpha, Eff_Model_Ripple_Circle_06, Eff_Model_Star_01, Eff_Model_Star_02, Eff_Model_Trail_03, Eff_Model_Trail_04, Eff_Model_Trail_12, Eff_Model_Trail_12_01, Eff_Model_Trail_12_02, Eff_Model_Trail_12_03, Eff_Model_Trail_14, Eff_Model_Trail_14_01, Eff_Model_Trail_16, Eff_Model_Weapon_02, Eff_Model_Weapon_03, Eff_Model_Weapon_04, Plane, Sphere, Sphere001
- **Assist** textures (7): Eff_Mask_01_Alpha, Eff_Mask_07_03, Eff_Mask_22, Eff_Mask_23, Eff_Smoke_02, Eff_Smoke_23, ElectricNet_Noise_02
  meshes (2): Cylinder, Fx_Cylinde_05_3
- **Other** textures (0): 
  meshes (1): Quad

### Full texture and mesh list with source paths

Textures (111):

- Eff_Aura_15 : `effects/eff_texture/aura/eff_aura_15.png`
- Eff_Aura_40 : `effects/eff_texture/aura/eff_aura_40.tga`
- Eff_Aura_82 : `effects/eff_texture/aura/eff_aura_82.png`
- Eff_Aura_83 : `effects/eff_texture/aura/eff_aura_83.png`
- Eff_Aura_87 : `effects/eff_texture/aura/eff_aura_87.tga`
- Eff_Aura_88 : `effects/eff_texture/aura/eff_aura_88.tga`
- Eff_Aura_89 : `effects/eff_texture/aura/eff_aura_89.tga`
- Eff_Distortion_03 : `effects/eff_texture/special/distortion/eff_distortion_03.tga`
- Eff_Distortion_10 : `effects/eff_texture/special/distortion/eff_distortion_10.png`
- Eff_Fire_01 : `effects/eff_texture/fire/eff_fire_01.tga`
- Eff_Flash_01 : `effects/eff_texture/glow/eff_flash_01.tga`
- Eff_Glow_01 : `effects/eff_texture/glow/eff_glow_01.tga`
- Eff_Glow_02 : `effects/eff_texture/glow/eff_glow_02.tga`
- Eff_Glow_03 : `effects/eff_texture/glow/eff_glow_03.tga`
- Eff_Glow_04 : `effects/eff_texture/glow/eff_glow_04.tga`
- Eff_Glow_05 : `effects/eff_texture/glow/eff_glow_05.tga`
- Eff_Glow_10 : `effects/eff_texture/glow/eff_glow_10.png`
- Eff_Glow_12 : `effects/eff_texture/glow/eff_glow_12.png`
- Eff_Glow_15 : `effects/eff_texture/glow/eff_glow_15.tga`
- Eff_Glow_23 : `effects/eff_texture/glow/eff_glow_23.png`
- Eff_Glow_25 : `effects/eff_texture/glow/eff_glow_25.tga`
- Eff_Glow_36 : `effects/eff_texture/glow/eff_glow_36.tga`
- Eff_Glow_40 : `effects/eff_texture/glow/eff_glow_40.tga`
- Eff_Glow_42 : `effects/eff_texture/glow/eff_glow_42.tga`
- Eff_Glow_44 : `effects/eff_texture/glow/eff_glow_44.tga`
- Eff_Glow_46 : `effects/eff_texture/glow/eff_glow_46.tga`
- Eff_Lightning_03 : `effects/eff_texture/lightning/eff_lightning_03.tga`
- Eff_Lightning_05 : `effects/eff_texture/lightning/eff_lightning_05.tga`
- Eff_Lightning_07 : `effects/eff_texture/lightning/eff_lightning_07.tga`
- Eff_Line_18 : `effects/eff_texture/line/eff_line_18.tga`
- Eff_Line_31 : `effects/eff_texture/line/eff_line_31.tga`
- Eff_Mask_01 : `effects/eff_texture/special/mask/eff_mask_01.tga`
- Eff_Mask_01_Alpha : `effects/eff_texture/special/mask/eff_mask_01_alpha.tga`
- Eff_Mask_02 : `effects/eff_texture/special/mask/eff_mask_02.tga`
- Eff_Mask_07 : `effects/eff_texture/special/mask/eff_mask_07.tga`
- Eff_Mask_07_03 : `effects/eff_texture/special/mask/eff_mask_07_03.tga`
- Eff_Mask_12 : `effects/eff_texture/special/mask/eff_mask_12.tga`
- Eff_Mask_15 : `effects/eff_texture/special/mask/eff_mask_15.tga`
- Eff_Mask_16 : `effects/eff_texture/special/mask/eff_mask_16.tga`
- Eff_Mask_22 : `effects/eff_texture/special/mask/eff_mask_22.tga`
- Eff_Mask_23 : `effects/eff_texture/special/mask/eff_mask_23.tga`
- Eff_Mask_26 : `effects/eff_texture/special/mask/eff_mask_26.tga`
- Eff_Mask_33 : `effects/eff_texture/special/mask/eff_mask_33.tga`
- Eff_Mask_49 : `effects/eff_texture/special/mask/eff_mask_49.tga`
- Eff_Mask_52 : `effects/eff_texture/special/mask/eff_mask_52.tga`
- Eff_Mask_53 : `effects/eff_texture/special/mask/eff_mask_53.tga`
- Eff_Mask_54 : `effects/eff_texture/special/mask/eff_mask_54.tga`
- Eff_Mask_55 : `effects/eff_texture/special/mask/eff_mask_55.tga`
- Eff_Mask_56 : `effects/eff_texture/special/mask/eff_mask_56.tga`
- Eff_Mask_57 : `effects/eff_texture/special/mask/eff_mask_57.tga`
- Eff_Noise_01 : `effects/eff_texture/special/noise/eff_noise_01.tga`
- Eff_Noise_02 : `effects/eff_texture/special/noise/eff_noise_02.tga`
- Eff_Noise_05 : `effects/eff_texture/special/noise/eff_noise_05.tga`
- Eff_Noise_08 : `effects/eff_texture/special/noise/eff_noise_08.tga`
- Eff_Noise_10 : `effects/eff_texture/special/noise/eff_noise_10.tga`
- Eff_Noise_11 : `effects/eff_texture/special/noise/eff_noise_11.png`
- Eff_Noise_15 : `effects/eff_texture/special/noise/eff_noise_15.tga`
- Eff_Noise_17 : `effects/eff_texture/special/noise/eff_noise_17.tga`
- Eff_Noise_19 : `effects/eff_texture/special/noise/eff_noise_19.tga`
- Eff_Noise_20 : `effects/eff_texture/special/noise/eff_noise_20.tga`
- Eff_Noise_21 : `effects/eff_texture/special/noise/eff_noise_21.tga`
- Eff_Noise_23 : `effects/eff_texture/special/noise/eff_noise_23.tga`
- Eff_Noise_25 : `effects/eff_texture/special/noise/eff_noise_25.tga`
- Eff_Noise_40 : `effects/eff_texture/special/noise/eff_noise_40.tga`
- Eff_Noise_43 : `effects/eff_texture/special/noise/eff_noise_43.tga`
- Eff_Noise_46 : `effects/eff_texture/special/noise/eff_noise_46.png`
- Eff_Noise_47 : `effects/eff_texture/special/noise/eff_noise_47.png`
- Eff_Noise_50 : `effects/eff_texture/special/noise/eff_noise_50.tga`
- Eff_Noise_51 : `effects/eff_texture/special/noise/eff_noise_51.tga`
- Eff_Noise_56 : `effects/eff_texture/special/noise/eff_noise_56.tga`
- Eff_Noise_64 : `effects/eff_texture/special/noise/eff_noise_64.tga`
- Eff_Nosie_86 : `effects/eff_texture/special/noise/eff_nosie_86.tga`
- Eff_Object_003 : `effects/eff_texture/object/eff_object_003.png`
- Eff_Object_004 : `effects/eff_texture/object/eff_object_004.tga`
- Eff_Object_005 : `effects/eff_texture/object/eff_object_005.tga`
- Eff_Object_006 : `effects/eff_texture/object/eff_object_006.tga`
- Eff_Object_007 : `effects/eff_texture/object/eff_object_007.tga`
- Eff_Object_008 : `effects/eff_texture/object/eff_object_008.tga`
- Eff_Smoke_02 : `effects/eff_texture/smoke/eff_smoke_02.tga`
- Eff_Smoke_04 : `effects/eff_texture/smoke/eff_smoke_04.tga`
- Eff_Smoke_04_1 : `effects/eff_texture/smoke/eff_smoke_04_1.tga`
- Eff_Smoke_10 : `effects/eff_texture/smoke/eff_smoke_10.tga`
- Eff_Smoke_13 : `effects/eff_texture/smoke/eff_smoke_13.tga`
- Eff_Smoke_23 : `effects/eff_texture/smoke/eff_smoke_23.tga`
- Eff_Spark_01 : `effects/eff_texture/spark/eff_spark_01.tga`
- Eff_Spark_05 : `effects/eff_texture/spark/eff_spark_05.tga`
- Eff_Spark_06 : `effects/eff_texture/spark/eff_spark_06.tga`
- Eff_Spark_07 : `effects/eff_texture/spark/eff_spark_07.tga`
- Eff_Spark_09 : `effects/eff_texture/spark/eff_spark_09.tga`
- Eff_Splash_05 : `effects/eff_texture/debris/eff_splash_05.tga`
- Eff_Splash_14 : `effects/eff_texture/glow/eff_splash_14.tga`
- Eff_Star_01 : `effects/eff_texture/spark/eff_star_01.png`
- Eff_Streak_04 : `effects/eff_texture/streak/eff_streak_04.tga`
- Eff_Streak_08 : `effects/eff_texture/streak/eff_streak_08.tga`
- Eff_Symbol_114 : `effects/eff_texture/symbol/eff_symbol_114.tga`
- Eff_Symbol_115 : `effects/eff_texture/symbol/eff_symbol_115.tga`
- Eff_Symbol_116 : `effects/eff_texture/symbol/eff_symbol_116.tga`
- Eff_Symbol_72 : `effects/eff_texture/symbol/eff_symbol_72.png`
- Eff_Symbol_75 : `effects/eff_texture/symbol/eff_symbol_75.tga`
- Eff_Trail_100 : `effects/eff_texture/trail/eff_trail_100.tga`
- Eff_Trail_43 : `effects/eff_texture/trail/eff_trail_43.tga`
- Eff_Trail_60 : `effects/eff_texture/trail/eff_trail_60.tga`
- Eff_Trail_62 : `effects/eff_texture/trail/eff_trail_62.png`
- Eff_Trail_67 : `effects/eff_texture/trail/eff_trail_67.tga`
- Eff_Trail_68 : `effects/eff_texture/trail/eff_trail_68.tga`
- Eff_Trail_81 : `effects/eff_texture/trail/eff_trail_81.tga`
- Eff_Trail_97 : `effects/eff_texture/trail/eff_trail_97.tga`
- Eff_Trail_99 : `effects/eff_texture/trail/eff_trail_99.tga`
- Eff_mask_08 : `effects/eff_texture/special/mask/eff_mask_08.tga`
- Eff_trashice_04 : `effects/eff_texture/debris/eff_trashice_04.tga`
- ElectricNet_Noise_02 : `effects/eff_texture/special/noise/electricnet_noise_02.png`

Meshes (46; several names share one `.fbx`):

- Cylinder : `builtinassets/models/cylinder.fbx`
- D_zhao03 : `effects/eff_model/common/sphere/eff_model_cone_05.fbx`
- Eff_Avatar_Welt_00_Welt_Skill03_BkackBall_01 : `effects/eff_model/character/eff_avatar_welt_skill03_bkackball.fbx`
- Eff_Avatar_Welt_00_Welt_Skill03_BkackBall_02 : `effects/eff_model/character/eff_avatar_welt_skill03_bkackball.fbx`
- Eff_Avatar_Welt_00_Welt_Skill03_BkackBall_03 : `effects/eff_model/character/eff_avatar_welt_skill03_bkackball.fbx`
- Eff_Model_Cylinde_01 : `effects/eff_model/common/sphere/eff_model_cylinde_01.fbx`
- Eff_Model_Lighting_03_01 : `effects/eff_model/common/stripe/eff_model_lighting_03.fbx`
- Eff_Model_Lighting_03_02 : `effects/eff_model/common/stripe/eff_model_lighting_03.fbx`
- Eff_Model_Lighting_03_03 : `effects/eff_model/common/stripe/eff_model_lighting_03.fbx`
- Eff_Model_Lighting_03_04 : `effects/eff_model/common/stripe/eff_model_lighting_03.fbx`
- Eff_Model_Plan_01 : `effects/eff_model/character/eff_model_welt_glass.fbx`
- Eff_Model_Plan_06 : `effects/eff_model/common/sphere/eff_model_ring_40.fbx`
- Eff_Model_Plan_07 : `effects/eff_model/common/stripe/eff_model_linetrail_20.fbx`
- Eff_Model_Player_M_Skill03_002 : `effects/eff_model/avatar/playerboy_00/eff_model_playerboy_skill03_001.fbx`
- Eff_Model_Player_M_Skill03_003 : `effects/eff_model/avatar/playerboy_00/eff_model_playerboy_skill03_001.fbx`
- Eff_Model_Player_M_Skill03_004 : `effects/eff_model/avatar/playerboy_00/eff_model_playerboy_skill03_001.fbx`
- Eff_Model_Ring_17 : `effects/eff_model/common/sphere/eff_model_ring_17.fbx`
- Eff_Model_Ring_20 : `effects/eff_model/common/sphere/eff_model_ring_20.fbx`
- Eff_Model_Ripple_Circle_01 : `effects/eff_model/common/sphere/eff_model_ripple_circle_01.fbx`
- Eff_Model_Ripple_Circle_01_Alpha : `effects/eff_model/common/sphere/eff_model_ripple_circle_01.fbx`
- Eff_Model_Ripple_Circle_01_Uv : `effects/eff_model/common/sphere/eff_model_ripple_circle_01.fbx`
- Eff_Model_Ripple_Circle_03 : `effects/eff_model/common/sphere/eff_model_ripple_circle_03.fbx`
- Eff_Model_Ripple_Circle_06 : `effects/eff_model/common/sphere/eff_model_ripple_circle_06.fbx`
- Eff_Model_Ripple_Circle_08 : `effects/eff_model/common/sphere/eff_model_ripple_circle_08.fbx`
- Eff_Model_Sphere_01 : `effects/eff_model/common/sphere/eff_model_sphere_01.fbx`
- Eff_Model_Sphere_02 : `effects/eff_model/common/sphere/eff_model_sphere_02.fbx`
- Eff_Model_Star_01 : `effects/eff_model/common/sphere/eff_model_sphere_40.fbx`
- Eff_Model_Star_02 : `effects/eff_model/common/sphere/eff_model_sphere_41.fbx`
- Eff_Model_Trail_03 : `effects/eff_model/common/stripe/eff_model_trail_001_1.fbx`
- Eff_Model_Trail_04 : `effects/eff_model/common/stripe/eff_model_trail_001_1.fbx`
- Eff_Model_Trail_12 : `effects/eff_model/common/stripe/eff_model_trail_12.fbx`
- Eff_Model_Trail_12_01 : `effects/eff_model/common/stripe/eff_model_trail_13.fbx`
- Eff_Model_Trail_12_02 : `effects/eff_model/common/stripe/eff_model_trail_13.fbx`
- Eff_Model_Trail_12_03 : `effects/eff_model/common/stripe/eff_model_trail_13.fbx`
- Eff_Model_Trail_14 : `effects/eff_model/common/stripe/eff_model_trail_14.fbx`
- Eff_Model_Trail_14_01 : `effects/eff_model/common/stripe/eff_model_trail_14.fbx`
- Eff_Model_Trail_16 : `effects/eff_model/common/stripe/eff_model_trail_16.fbx`
- Eff_Model_Weapon_02 : `effects/eff_model/character/eff_model_welt_weapon_01.fbx`
- Eff_Model_Weapon_03 : `effects/eff_model/character/eff_model_welt_weapon_02.fbx`
- Eff_Model_Weapon_04 : `effects/eff_model/character/eff_model_welt_weapon_03.fbx`
- Fx_Cylinde_05_3 : `effects/eff_model/common/sphere/eff_model_sphere_15.fbx`
- Plane : `builtinassets/models/plane.fbx`
- Plane001 : `effects/eff_model/common/sphere/eff_model_ripple_circle_05.fbx`
- Quad : `builtinassets/models/quad.fbx`
- Sphere : `builtinassets/models/sphere.fbx`
- Sphere001 : `effects/eff_model/common/sphere/eff_model_halfsphere_common_01.fbx`
## Other Welt effect assets outside the 76 prefabs (not dumped)

These are listed in the map but are not part of the 76 prefabs. For step 2:

- **Black hole ball model**: `effects/eff_model/character/eff_avatar_welt_skill03_bkackball.fbx` (sic, "bkackball"), block `b0d9c2...`, holds the meshes `Eff_Avatar_Welt_00_Welt_Skill03_BkackBall_01`, `_02`, `_03`. They are used only by the ultimate prefab `skill03_start08` (layers `BlackHoll_Ball` = mesh 01, `BlackHoll_Ball_02` = 02, `BlackHoll_Ball_02_Mid` and `_Mid_H` = 03). This is the black hole ball. The smooth `Eff_Model_Sphere_01` used by `skill01_hit` ("blackhole2" layer) is a different, simpler sphere.
- **Welt effect models**: `effects/eff_model/character/eff_model_welt_glass.fbx` (`Eff_Model_Plan_01`), `eff_model_welt_weapon_01/02/03.fbx` (`Eff_Model_Weapon_02..04`), block `b24ca5...`.
- **Effect animation clips** (timing of the layers, Unity `.anim`): `effects/eff_animation/avatar/welt_00/eff_ani_avatar_welt_skill03_start01/05/09/11/13.anim`, `eff_avatar_welt_00_skill03_start03.anim`, `eff_avatar_welt_00_confine.anim`, `eff_welt_00_ani_mazeskill_appear_loop_new.anim` and `..._loopend_new.anim`, plus two Himeko and Dan Heng battle-event clips that mention Welt. Blocks `555385...`, `880c00...`, `bdc022...`, `a15270...`.
- **Gridfight / train effects** (a separate game mode, not Welt's battle moves): `eff_gridfight_avatar_welt_00_*` prefabs, `eff_welt_train*`, `eff_activityprop_rtbattle_avatar_welt_00_skill02_hit01/02`. Not needed.

## Sounds

Not covered here (step 1 is effects only).

# Result 23: Stage and environment art

> **Read this first**
> Answer: keep the stage system you already have, and add four optional fields to `StageData` (arena scene, backdrop scene, sky material, floor material); its light numbers move into result 09's `LightingPreset` later (build item D01). Then build stages from one shared floor shader, one sky shader and a few `MultiMesh` rings of shapes. No paid assets or AI tools are needed for the first three stages.
> Confidence: medium-high. I built three stages and a fourth "data only" stage this way in a scratch Godot 4.8 project. A swap test passed, and it caught a deliberately broken stage. All of it ran on a software renderer with grey capsules, not on your PC with Welt.
> One next step: right after build item B06 (render settings), add those fields and point `content/encounters/rehearsal.tres` at a new obsidian stage built this way (about 6 agent hours).

Brief: `docs/research/23-stage-and-environment-art.md`. Written 2026-12-14 against repo commit `5069d6d`, then checked against `docs/research/BUILD-ORDER.md` at `4386db6` (written the same day by the planning session). Godot used for tests: 4.8-stable (`6b1d9928d`, Linux build, checksum matched the official SHA512 list). Scratch project and scripts: `docs/research/results/23-scratch/` (it has a `.gdignore`, so the game project never loads it).

**How to read the tags.** Every factual line carries one tag:

- **[V]** verified: I read the primary source myself, or I ran it in the scratch project.
- **[R]** reported: a vendor, a wiki or a talk summary says so, and I could not check it further.
- **[G]** guess: my own judgement, with the reason given.

All sources were read on 2026-12-13 or 2026-12-14 unless a line says otherwise. The source list at the end has a date for each.

---

## Words used here

- **Stage**: everything around the fighters in a battle: the floor they stand on, the things far away, the sky, the light and the fog.
- **Arena**: the part of the stage the fighters stand on (a platform, a disc, a stone floor).
- **Backdrop**: the far part of the stage (walls, pillars, trees, silhouettes). Nobody walks there. It only has to look right from the battle cameras.
- **Battle circle**: the ground around the middle of the battle that must stay empty so nothing blocks a fighter. In this repo the units sit within about 8 m of the middle (`content/presentation/battle_presentation.tres`), so I used a 10 m circle.
- **Sky material**: what Godot draws behind everything. It can be a **sky shader** (a small program that paints the sky from numbers), a **panorama** (a 360° picture, usually an **HDRI**, a photo that keeps very bright values so it can also light the scene), or Godot's built-in **procedural sky** (a two-colour gradient with a sun).
- **CSG**: "constructive solid geometry", Godot nodes that add and cut boxes, cylinders and other shapes in the editor.
- **GridMap**: a Godot node that places ready-made 3D tiles on a grid, like a 3D tile map.
- **MultiMesh**: one node that draws the same mesh many times (for example 140 trees) in a single draw call.
- **Draw call**: one request from the game to the graphics card. Fewer is cheaper.
- **Depth fog**: fog that thickens with distance. **Height fog**: fog that sits low near the ground. **Volumetric fog**: real 3D fog that light shines through, much more expensive.
- **Parallax**: near things move faster than far things when the camera moves, which sells depth.
- **CC0**: a licence that puts an asset in the public domain. You can use it in a sold game with no credit.
- **Software renderer (lavapipe)**: a graphics driver that runs on the CPU. The repo's `tools/screenshot.sh` uses it. Pictures are right, timings are not like a real GPU.

---

## 0. What the brief gets wrong, and what is already solved

1. **The "green field" is a data choice, not missing art.** [V] The golden battle practice room loads `content/encounters/rehearsal.tres`, and that file says `stage = marsh.tres`. The marsh stage has a dark green floor (`floor_color = Color(0.08, 0.13, 0.12)`) with a green checker. So moving the golden battle to an obsidian look is a one-line data change once an obsidian stage exists. `game/battle/battle.gd` `_pick_stage()` puts the rehearsal encounter's stage second, after the `--stage=<id>` argument.
2. **Swappable stages already exist.** [V] `StageData` (`game/content_types/stage_data.gd`) and `StageBuilder` (`game/battle/stage_builder.gd`) already build six stages (boss_arena, cave, ember_wastes, forest, marsh, ruins) from data: sky colours, ambient, sun, rim light, fog density, glow, a floor colour with a checker, primitive props (box, cylinder, sphere, cone with glow) and particles. `--stage=<id>` swaps a stage with no code change (`game/battle/README.md`, "Stages"). The content validator already checks stages (`_check_stage` in `game/content/content_validator.gd`). So phase E's "second backdrop with zero code change" is half done for the stages that exist today.
3. **What is missing is a place for real art.** [V] `StageData` has no field for a scene, a sky texture or shader, a floor material, music or camera changes. The only way to add shape is a list of primitive props, and the floor is a 120 × 120 m plane with a 2 × 2 checker texture. That is why the placeholders read as "coloured field with blocks".
4. **Two look settings sit in the wrong place.** [V] Result 09 and the LOOK digest already found this: the stage never sets a tonemap (no `tonemap` or `agx` anywhere in `game/`), and `battle.gd` calls `fx.apply_glow(env)` after the stage, so `vfx.tres` overrides the stage's glow. `docs/research/BUILD-ORDER.md` already settles this: item B06 puts tonemap and glow values in stage data, and item D01 (phase D) moves them into result 09's `LightingPreset` with one owner for glow. New stage fields should follow that path, not add a third owner.
5. **Music cannot be an `AudioStream` field.** [V] The brief lists "music" in the stage file. In this repo all sound goes through `AudioHub` by **key** (`game/audio/audio_hub.gd`, `play_music(key)`), and scene music comes from `map.scene_music`. A stage should name a music key (`music_key: StringName`), not hold a file. My scratch schema used an `AudioStream` before I found this, so the proposal below corrects it.
6. **The brief says "parallax".** [G] For a turn-based battle with a mostly still camera, parallax matters only during camera moves (result 11's shots). Real 3D depth in the backdrop gives it for free. Flat painted layers are only worth it for a very far horizon (section 2).

---

## 1. How turn-based 3D games stage their battles

| Game | How the battle place is made | What to take from it | Tag |
|---|---|---|---|
| Honkai: Star Rail | The battle happens **in the level you were walking in**. The level stays, and the camera frames the fighters inside it. Ultimates hide the level and show a flat backdrop, then bring the level back. | The stage must be hideable as one node for ultimates. A painted floor logo (decal) sells "a place" cheaply. | [V] reference still `docs/art/reference/ref-01-hsr-idle-cam.png` (Herta space station hall, painted floor logo). [V] "HideLevelStage" from result 12, which read the game's data. |
| Clair Obscur: Expedition 33 | The developer says "the battle locations are essentially controlled environments". Skills are built as cinematic sequences with the fighters bound in at play time. | A **small, closed set** per battle, built for the battle cameras only, is what a premium game does. You do not need the overworld. | [V] Unreal Engine interview, 2025-03-27. |
| Yu-Gi-Oh! Master Duel | A **floating field over a backdrop**: a glowing holographic grid board over space, or a ruined temple floating in mist. Players pick from dozens of themed "Duel Fields". Tournaments force a fixed field. | This is your target look (`docs/art/target.md`). It proves a **fixed arena shape with swappable themes** is enough, and that the floor pattern carries most of the style. | [V] reference stills `ref-03-dl-hologram-ring.png` and `-2.png`. [R] yugipedia lists the fields (I counted 42 on the list page) and how they are bought. |
| Octopath Traveler (HD-2D) | 2D sprites over 3D rendered backgrounds, a nod to PlayStation-era RPGs. The team added a point light to combat effects so effects throw the fighters' shadows onto the set. | Effect light hitting the stage makes a cheap stage feel alive. Godot can do this with an `OmniLight3D` in the effect scene. | [V] Unreal Engine spotlight, 2019-10-25. |
| Final Fantasy VII–IX era (PlayStation) | 3D fighters on a small 3D battle set with a painted or low-detail background around it. | A ring of simple shapes plus a sky is a proven, cheap staging pattern. | [R] same Octopath spotlight describes this tradition. I did not read a primary source from that era. |
| Darkest Dungeon II | Red Hook moved from 2D to 3D environments while keeping a painted look; their lead environment artist gave a GDC 2024 talk on it. | Strong silhouettes and limited palette matter more than detail. | [R] GDC 2024 session page (abstract only; I did not watch the talk). |

**Common pattern** [G, drawn from the table]: every one of these uses three layers: (1) a clean, well-lit floor where the fighters stand, (2) a mid ring of large, dark silhouettes, and (3) a far sky or painted horizon, with fog or darkness separating the layers. The floor gets the detail and the light. The rest stays dark and simple so the fighters read against it. Your art target says the same thing in other words: "Dark, Clean Arena Base", "clean geometric light rings", "subtle floor reflections" (`docs/art/target.md`).

Screenshots: I did not copy any game's screenshots into the repo (the repo may become public). Your own reference stills listed above show HSR and the Master Duel-style field. The scratch renders I describe in section 6 are my own, made only from engine shapes.

---

## 2. Building stages cheaply in Godot 4.8

| Option | What you gain | Cost | Risk | Tag |
|---|---|---|---|---|
| **Shader floor** (one floor shader: hex grid, square tiles or glowing cracks, rings, dark veins, gloss) | Most of the "Master Duel" look on one disc mesh. Lines stay sharp at any distance (anti-aliased with `fwidth`). One shader serves every stage; each stage is a material file with numbers. | About 90 lines of shader (in the scratch folder). | Bright lines near the camera can get busy; fade them with distance (the shader has `line_fade_start` and `line_fade_end`). | [V] built and rendered, section 6. |
| **Sky shader** (gradient, horizon glow band, stars, moon, clouds from noise) | No textures, tiny files, any mood by numbers. | About 40 lines of shader. | A sky shader that reads `TIME` redraws its light every frame; a still one is drawn once. Keep stars and animation out of the light pass. | [V] Godot docs, "Sky shaders" (4.8 branch); [V] rendered. |
| **Panorama sky from an HDRI** (`PanoramaSkyMaterial`) | Photo-real skies and lighting from a free CC0 file. | Free (Poly Haven). A 2K to 4K `.hdr` is 5 to 25 MB per sky [G, typical sizes]. | Photo skies clash with a stylised look. Very bright suns need clamping ("HDR Clamp Exposure" on import). | [V] docs; [ ] **not tested**: my sandbox could not reach Poly Haven. |
| **MultiMesh rings** (one script places N copies of a shape in a ring, random height and tilt, saved once) | Backdrops of 50 to 150 shapes in one draw call each. Three stages used 18 to 46 draw calls in total. | A small placement helper (in `make_stages.gd`). | Godot does not cull MultiMesh instances one by one; the whole ring is drawn or not. Fine for a backdrop that is always on screen. **Saving under `--headless` loses the instances** (section 6). | [V] docs "Optimization using MultiMeshes"; [V] tested. |
| **CSG** | Fast blocking-out of a platform with steps and cut-outs in the editor. 4.4+ can bake CSG to a normal mesh; 4.7 added CSG autosmooth. | Free, in-engine. | Godot's own docs call CSG "mainly intended for prototyping" and point to FuncGodot or Cyclops for level geometry. Bake before shipping. | [V] docs "Prototyping levels with CSG"; [V] 4.7 release notes (PR 116749). |
| **GridMap with a free kit** (KayKit, Kenney, Quaternius) | Real modelled floors and walls from tiles. Good for ruins and sci-fi rooms. 4.6 added line drawing, 4.8 shows octants. | Free kits (section 3). An hour or two to make a MeshLibrary. | Kits have their own look (soft, toy-like). Needs your toon material or a palette pass to match. | [V] docs "Using GridMaps", 4.6 and 4.8 release notes; [ ] **not tested** (no kit downloaded, see section 9). |
| **Modelled set in Blender** | Full control, unique silhouettes. | Hours to days per stage. | Slowest; only worth it for the boss stage later. | [G] |
| **Painted backdrop cards** (a painted picture on a large curved strip or on quads at a few depths) | A painterly far horizon in a few draw calls. True parallax when the camera moves. | One painting per stage (yours or AI). | Seams and stretching at the edge of the strip; looks flat in close shots. | [G] standard technique; [ ] not tested. |
| **Decals** (`Decal` node) | A logo or rune circle on the floor without changing the floor material. | Free, in-engine. | Decals cost a little per pixel on Forward+. | [V] docs "Using decals". |
| **Depth and height fog** (non-volumetric) | Separates floor, mid ring and sky; hides where the backdrop ends. Godot 4.8 also shows this fog in sky reflections. | Almost free. | Too much fog greys out the dark obsidian look. | [V] docs "Environment and post-processing"; [V] 4.8 release notes (PR 107958); [V] rendered. |
| **Volumetric fog** | Light shafts and glowing mist. | Real GPU cost; Forward+ only. | Can flicker and smear in motion. Not needed for the first stages. | [V] docs "Volumetric fog". |
| **Reflections on the floor** | The "subtle floor reflections" in the art target. | A glossy floor reflects the sky for free. Screen-space reflections cost about 4.5 to 10.4 ms per result 09. | A reflection probe does not show the fighters (result 09). | [V] result 09; [V] my renders reflect the sky only. |
| **Godot 4.8 extras** | Contact shadows (PR 118045) make feet sit on the floor; texture streaming; Trail3D. 4.6 brought better reflection probes (PR 107902). | Settings. | Untested here. | [V] release notes; [ ] not tested. |

**How the scratch stages were built** [V]: arena scene (a disc called `Floor`, a plinth, steps, an edge ring), a backdrop scene (two or three MultiMesh rings at 13 to 95 m), an optional ambience scene (floating particles), a floor material using the shared shader, a sky material using the shared sky shader, and a lighting preset. All three stages use the same four scripts and two shaders.

---

## 3. Free assets and AI tools

### Asset sources

| Source | What fits this game | Licence | Price | Risk | Tag |
|---|---|---|---|---|---|
| **Your own shaders** (this report) | Obsidian floor, hex grid, lava cracks, skies | yours | free | none | [V] |
| **Poly Haven** | HDRI skies (night, dusk, overcast for "drowned ruins"), PBR textures (stone, wet rock), some models | CC0 for HDRIs, textures and models | free | Photo style may fight the stylised look; use them for lighting or blur them. | [V] polyhaven.com/license |
| **ambientCG** | PBR textures: basalt, obsidian-like rock, tiles, wet ground | CC0 1.0 | free | Same photo-style caution. | [V] docs.ambientcg.com license page |
| **Kenney** | Prototype grids, sci-fi and nature kits, simple modular pieces | CC0, commercial use allowed, no credit needed | free (donation optional) | Toy-like style; best for blocking out. | [V] kenney.nl/support |
| **Quaternius, Modular Sci-Fi Megakit** | Sci-fi walls, pillars and platforms for an obsidian arena variant | CC0 | standard part free; Pro and Source parts through Patreon tiers ($10, $20, $50 a month) | Pro parts need a paid month. Style is clean low-poly. | [V] quaternius.com pack page |
| **KayKit, Dungeon Remastered** (Kay Lousberg) | Ruins, columns, stone floors for "drowned ruins" | CC0 | 200 assets free; "Extra" from $7.95; "Source" from $11.95 | Cute proportions; would need a darker material pass. | [V] itch.io page |
| **Sketchfab** | One-off hero props (a statue, a ruined arch) | Has a CC0 filter, but most free models are CC BY (credit needed) or CC BY-NC (no commercial use) | free downloads | Licence must be checked per model, and the uploader may not own the rights. | [V] Sketchfab licence filter post (2021) and help page |

I did **not** download or commit any of these. The coordinator asked that no third-party assets go into the repo while it may become public.

### AI tools for skies and textures

| Tool | What it does | Licence or terms | Price | Risk | Tag |
|---|---|---|---|---|---|
| **Blockade Labs Skybox AI** | Text to 360° sky picture | Commercial licensing and HDRI export only on the Business plan | Essential $24 a month ($20 yearly), 100 credits, 4K; Standard $60 ($48), 300 credits, 8K; Business $140 ($112), 500 credits, 16K, HDRI export, commercial licensing. No free plan shown. | Monthly cost; AI skies drift in style between generations. | [V] skybox.blockadelabs.com/plans |
| **HunyuanWorld 1.0** (Tencent) | Open model: text or picture to 360° panorama, and further to a 3D world | Tencent community licence: does **not** apply in the EU, UK or South Korea; products over 1 million monthly users need a separate licence | free download (panorama models about 478 MB each) | Needs an NVIDIA GPU with CUDA and a Python setup; a "lite" version runs on a 4090-class card. If the game is ever sold in the EU or UK, the licence territory is a legal question I cannot answer. Newer versions exist (HY-World 2.0, April 2026) that I did not research. | [V] GitHub README and LICENSE |
| **Material Maker** | Node-based texture maker built on Godot; exports PBR textures (and glTF materials) | open source [R, MIT per its GitHub repo]; itch.io "name your own price" | free | Learning curve; the floor shader already covers the main need. | [V] itch.io 1.6 page (files dated 2026-04-18); [R] 1.8 out in October 2026 per CG Channel headline |
| **Local image models (Stable Diffusion and similar)** | Paint backdrop cards or sky pictures | depends on the model | free on your GPU | Setup time; style consistency. | [G] not researched in depth |

**My view** [G]: for this look, AI skies are not needed yet. The target look is "dark, clean, geometric", which shaders do better and more consistently than generated pictures. AI pictures are worth a try later for **painted backdrop cards** on the drowned ruins and ember stages. HunyuanWorld is the free route if you are willing to install it on your PC; Blockade is the paid route ($140 a month for the plan whose terms clearly cover commercial use).

---

## 4. The stage file (schema)

**Recommendation** [G, based on section 0 and the scratch test]: do not replace `StageData`. Add optional fields. When a field is empty, the old builder path runs, so the six placeholder stages keep working unchanged.

| New field on `StageData` | Type | What it does | Why |
|---|---|---|---|
| `arena_scene` | `PackedScene` | Platform built around (0, 0, 0) with its top at y = 0; must contain a node called `Floor`. The builder moves it to the middle of the formation. | One arena can serve several stages. |
| `backdrop_scene` | `PackedScene` | Everything far away. Must stay outside `battle_radius`. When set, `props` are ignored. | Real art goes here. |
| `ambience_scene` | `PackedScene` | Things that move (particles, drifting rings). Optional. | Keeps the backdrop static and cheap. |
| `sky_material` | `Material` | Sky shader, panorama (HDRI) or procedural sky. When empty, the old two-colour sky is used. | Any sky type with no code change. |
| `floor_material` | `Material` | Put on the arena's `Floor` node. | Same arena, different floors. |
| `lighting` | `LightingPreset` | Result 09's preset (ambient, key, rim, exposure, AgX contrast, glow, saturation, fog, floor glow). Added by build item D01; until then the existing light fields on `StageData` (plus B06's tonemap and glow fields) carry these numbers. | One owner for look numbers; enables the ultimate dim the build order settled on (blend a lighting preset). |
| `music_key` | `StringName` | Key in the audio map, played through `AudioHub.play_music`. Empty = scene default. | Matches how the repo plays sound (section 0, point 5). |
| `camera_offset` | `Vector3` | Small shift of the battle camera rig for this stage (for example lift it for a tall arena). | Result 11 owns the shots; a stage should only nudge them, not replace them. |
| `battle_radius` | `float` (default 10.0) | Circle the backdrop must keep clear; checked by the validator and the test. | Stops a pillar landing on a fighter. |

**Validator rules to add** (to `_check_stage`): if `arena_scene` is set, it must have a `Floor` node; `battle_radius > 0`; `music_key` must exist in the audio map; `lighting` must pass its own checks. [G]

**Test to add** (phase E proof): the scratch `tests/stage_swap_test.gd` loads every stage file in a folder, builds each with the same loader, checks the `Floor` node, checks that no backdrop shape enters the battle circle, and fails on a duplicate id. It must run **with a renderer** (the repo's `xvfb-run` route), because the dummy renderer used by `--headless` keeps no MultiMesh data (section 6). [V] tested.

**What the stage must also do for other results** [V, from those results]:

- Result 12 needs the whole stage hideable for ultimates. Building everything under one `Stage` node does this: hide the node and set the background to a flat colour. I tested this ("hidden" shot, section 6).
- Result 06 and digest item 9 need the stage's rim colour, rim direction and ambient sent to the toon shader as global values. `LightingPreset` should push them when applied. [ ] Not tested here (capsules use the standard material).

---

## 5. Three stage concepts covering all six placeholders

All three use the same arena layout idea (a disc of about 12 m radius, a plinth, an edge ring) so the camera shots from result 11 fit all of them. Numbers below are the scratch values; they were tuned on grey capsules, not Welt. [V for "built and rendered", G for "will suit your characters"]

### A. Obsidian Duel Arena (golden battle, boss arena, Crystal Cave)

- **Look**: black glossy floor, fine cyan hex lines that fade with distance, three gold rings, an ice-white glowing edge, eight low pylons with gold caps. Backdrop: a ring of 56 tall dark prisms (30 to 52 m out) and 40 far spires (70 to 95 m), three thin glowing rings floating high. Sky: near-black with a deep blue horizon band and stars.
- **Lighting**: result 09's "Obsidian Duel Stage" values (background (0.012, 0.014, 0.02), ambient (0.10, 0.11, 0.14), key (0.85, 0.88, 1.0) × 1.2, rim (0.65, 0.85, 1.0) × 2.0 with no shine). Fog: depth 0.004, low height mist.
- **Variants**: *Boss Arena* = same arena, crimson rings and magenta horizon (the current boss_arena palette). *Crystal Cave* = same arena, purple-blue prisms read as crystals, low violet fog, no stars.
- **Built**: yes. 46 draw calls in the wide shot.

### B. Drowned Ruins (Murky Marsh, Broken Ruins, Forest Clearing)

- **Look**: a worn stone platform on still dark water, square tiles, a faint teal ring. Backdrop: 14 broken columns at 15 to 21 m, 24 rubble blocks, 140 dark pines (40 to 85 m). Sky: teal-black with a moon and thin clouds. Fireflies.
- **Lighting**: cool moonlight key, ice-blue rim, teal fog (density 0.012) and low mist.
- **Variants**: *Murky Marsh* = this stage (it replaces today's marsh). *Broken Ruins* = daytime lighting preset, warm stone floor, fewer pines. *Forest Clearing* = moss floor material, more pines closer in, bright sky material.
- **Built**: yes. 24 to 28 draw calls.

### C. Ember Caldera (Ember Wastes)

- **Look**: a basalt platform with glowing orange cracks over a lava lake. Backdrop: 90 hexagonal basalt columns (22 to 34 m), far ridge silhouettes. Sky: dark red with a hot horizon. Rising embers.
- **Lighting**: warm key, orange-red rim, red fog (0.018).
- **Built**: yes. 18 to 22 draw calls.

**What looked wrong in the renders** [V] (so nobody copies the numbers blindly):

- Obsidian: the shard ring is lit evenly and reads as a flat dark wall in the wide shot. It needs either more fog or a darker top-to-bottom fade so it falls back.
- Drowned Ruins: the water is a flat black mirror. Without screen-space reflections it only reflects the dark sky. It needs a little colour and a slow ripple.
- Ember Caldera: the lava is a flat bright orange plane. It needs a moving noise pattern and less light, or it competes with the fighters.
- Hex lines near the camera are a little busy in the low battle shot (the obsidian fade starts at 5 m from the middle and ends at 11.5 m; the battle camera sits inside that, so the fade could start sooner or the lines could be dimmer).

---

## 6. The scratch test

**Setup** [V]: Godot 4.8-stable Linux on this cloud machine, Vulkan through lavapipe under `xvfb-run` (the same route as the repo's `tools/screenshot.sh`), 1920 × 1080, MSAA 2× (result 09 recommends 4×; I used 2× only to save time on the software renderer). Grey capsules stand at the game's real party and enemy positions from `battle_presentation.tres`. One script (`make_stages.gd`) writes the three stages; one capture script renders a "battle" (low, over the party), "wide", "enemy" and "hidden" shot.

**Results** [V]:

| Stage | Shot | Build time | Draw calls | Triangles | Nodes in stage |
|---|---|---|---|---|---|
| obsidian_duel | battle | 10.5 ms | 44 | 66,120 | 31 |
| obsidian_duel | wide | 3.6 ms | 46 | 63,856 | 31 |
| obsidian_duel | hidden (ultimate) | 6.0 ms | 6 | 48,384 | 31 (hidden) |
| drowned_ruins | battle / wide | 2.7 / 3.0 ms | 28 / 24 | about 70,000 | 12 |
| ember_caldera | battle / wide | 5.8 / 5.3 ms | 22 / 18 | about 61,000 | 10 |
| obsidian_grove (data only) | battle | 5.4 ms | 41 | 75,684 | 29 |

"Build time" is how long the loader took to put the stage into the scene. It is all CPU work, so it should be similar or faster on your PC [G]. GPU frame times on lavapipe mean nothing, so I do not report them.

**Swap test** [V]:

1. The test loads every stage file in the folder and builds each with the same loader. Three stages: **PASS**.
2. I added a fourth stage by **copying a text file and changing three lines** (obsidian arena and floor with the ruins backdrop and fireflies). No script changed. The test picked it up: **PASS, 4 stages**. Its render looks right (glowing hex floor among pale columns and pines).
3. I added a deliberately broken stage with a box 3 m from the middle. The test failed with `geometry inside battle circle: Statue` and exit code 1. **Caught.**
4. A duplicate id was also caught (my first copy forgot to change the id).

**A trap worth knowing** [V]: when the stage-making script ran with `--headless`, every MultiMesh was saved with **no instances** (the `buffer` line was missing from the `.tscn`), so the first renders had empty backdrops. Re-running the same script with a renderer saved them correctly (19 to 34 KB per backdrop file). My reading [G]: the dummy renderer that `--headless` uses does not keep MultiMesh data. The repo's `tools/make_character.sh` and `tools/godot.sh headless` run scripts this way, so any future stage-making tool must run with a renderer. The swap test now refuses to run under `--headless` for the same reason.

**A safety check for committing scratch code** [V]: I confirmed in a throwaway project that a folder with a `.gdignore` file is skipped by Godot, even when it holds a broken script with the same `class_name` as a real one. That is why `23-scratch/` cannot clash with a future real `StageDef` or `LightingPreset`. Godot docs: "Ignoring specific folders".

---

## 7. Where I agree and disagree with results 09, 06, 11 and 12

| Result | Point | My view |
|---|---|---|
| 09 | `LightingPreset` with a blend, values as data, one owner for glow | **Agree.** I used a trimmed copy and its "Obsidian Duel Stage" numbers; they look right on capsules. The stage file should end up holding a `LightingPreset` (build item D01). The stage art work does not need to wait for D01: it can start on today's light fields. |
| 09 | Screen-space reflections at "High" for the floor | **Settled already, and I agree with the settlement.** `BUILD-ORDER.md` turns floor reflections off until the owner's frame time is measured (owner step O2). My renders show the black glossy floor reads well with only sky reflections and glowing lines. [V for the renders] |
| 09 | AgX tonemap, glow threshold 1.0 | **Agree.** The scratch uses both; the gold caps and edge ring bloom softly without clipping. |
| 06 | Rim light through global shader values, rim light kept off characters | **Agree, untested here.** The stage loader is the natural place to push the globals. |
| 11 | Camera director owns shots | **Agree.** So the stage gets only a `camera_offset`, not its own shots. |
| 12 | The stage must hide in one step for ultimates, with a flat background | **Agree, tested.** One `Stage` root node; hiding it drops the scene to 6 draw calls. |
| LOOK digest | AgX belongs in a data field, not code | **Agree.** It is a `LightingPreset` field in my schema. |

---

## 8. Recommendation

| Option | Gain | Cost | Risk |
|---|---|---|---|
| **A. Extend `StageData` with scenes and materials (and `LightingPreset` once D01 lands); shared floor and sky shaders; MultiMesh backdrops** | All six themes from three kits; zero code per new stage; fits results 09, 11 and 12 and the build order | about 6 hours for the first stage, then 2 to 4 hours per stage [G] | Look tuned on capsules so far |
| B. Keep today's `StageData`, add more primitive props | No schema change | small | Still reads as "blocks"; cannot reach the target look |
| C. GridMap stages from free kits | Real modelled detail | 1 to 2 days per stage plus material work [G] | Kit style mismatch; licences per kit |
| D. AI skies and painted cards first | Fast pretty horizons | $0 to $140 a month, or a GPU setup | Inconsistent style; licence questions |
| E. Hand-modelled Blender sets | Unique art | days per stage | Slowest |

**Pick A.** It is the only option that reaches the art target, keeps every stage a pure data swap, and was shown to work in Godot 4.8. Use C and D later, for variety, inside option A's backdrop scenes (a GridMap or a painted card is just another backdrop scene).

**What to try first, and how long** [G for the times]:

`docs/research/BUILD-ORDER.md` has no stage art item yet. It fits best right after **B06** (render settings), because B06 already touches `stage_builder.gd` and `stage_data.gd`, and before the owner's look checkpoints in phase C stage 4, so Welt is judged on the real stage and not the green marsh. Where it goes is the planning session's or the owner's call.

1. Add the optional fields from section 4 (without `lighting`, which D01 adds) to `StageData`, a branch in `StageBuilder` that instances the scenes and sets the materials, and the validator rules (about 2 hours).
2. Copy `arena_floor.gdshader` and `sky_void.gdshader` from the scratch folder into the game, and build the Obsidian Duel stage as real scene files, saved with a renderer, not `--headless` (about 2 hours).
3. Change `rehearsal.tres` to the new stage, and capture it with `tools/screenshot.sh --stage=...` with Welt in the golden battle (about 30 minutes).
4. Port the swap test into `tests/` as an integration test, and make sure it runs with a renderer (about 1 to 2 hours, because `tools/verify.sh` runs Godot headless today).

Total for the first stage: about 6 agent hours. The other two concepts then take 2 to 4 hours each, mostly tuning. When D01 lands, the stage's light numbers move into a `LightingPreset` file with no change to the stage art.

---

## 9. What was tested, and what was not

**Tested** [V]: three stages and a fourth data-only stage built with one loader; the floor and sky shaders; MultiMesh backdrops; depth and height fog; AgX and glow; the ultimate "hide the stage" step; the swap test (pass, and fail on a bad stage); the headless MultiMesh trap; the `.gdignore` safety; build times and draw counts.

**Not tested**:

- Real GPU frame times on your PC (only the software renderer).
- Welt or any toon-shaded character on these floors; the rim and ambient hand-off to the toon shader (result 06).
- A real HDRI panorama sky (my sandbox could not reach Poly Haven).
- GridMap with a CC0 kit, CSG baking, decals, volumetric fog, contact shadows, screen-space reflections.
- Any AI tool (Blockade needs a paid account; HunyuanWorld needs an NVIDIA GPU).
- Music per stage (the field is designed, not built).
- Result 11's actual camera shots; I used my own simple camera positions.

---

## 10. Self-review

- **Claims checked again before writing**: the rehearsal-to-marsh link, `_pick_stage` order, `AudioHub` music by key, the validator, every price and licence line (re-read on 2026-12-14), and the 4.8 release-note PR numbers.
- **Weak spots**: the Master Duel field count is from a fan wiki; the Darkest Dungeon II row rests on a talk abstract; Material Maker's licence is reported, not read from its repository; all look numbers were tuned on capsules; time estimates are my judgement.
- **Possible missed opportunities**: Godot 4.8 texture streaming and contact shadows may help later stages; HY-World 2.0 (April 2026) might do better skies than HunyuanWorld 1.0; a painted-card test would show whether the drowned ruins horizon is worth AI art.
- **Checked against the build order**: `BUILD-ORDER.md` landed while I worked. I moved my first step from "after LightingPreset" to "after B06", and confirmed `tools/check_scripts.gd` only scans `game/`, `tests/`, `tools/` and `content/`, so the scratch folder cannot break `tools/verify.sh`.
- **Out of date risk**: Blockade prices and plan names change often; re-check before paying.

---

## Sources

Repo files (read at commit `5069d6d`, 2026-12-14; `docs/research/BUILD-ORDER.md`, `tools/verify.sh` and `tools/check_scripts.gd` read at `4386db6`): `docs/research/23-stage-and-environment-art.md`; `game/battle/stage_builder.gd`; `game/content_types/stage_data.gd`; `game/content_types/stage_prop.gd`; `content/stages/*.tres`; `content/encounters/rehearsal.tres`; `game/battle/battle.gd` (`_apply_stage`, `_pick_stage`); `game/battle/battle.tscn`; `game/battle/README.md`; `content/presentation/battle_presentation.tres`; `game/content/content_validator.gd`; `game/audio/audio_hub.gd`; `game/content_types/audio_entry.gd`; `tools/screenshot.sh`; `tools/godot.sh`; `tools/make_character.sh`; `docs/roadmap.md`; `docs/specs/07-golden-stage.md`; `docs/art/target.md`; `docs/art/reference/ref-01-hsr-idle-cam.png`, `ref-03-dl-hologram-ring.png`, `ref-03-dl-hologram-ring-2.png`; results 06, 09, 11, 12; `docs/research/digest/look.md`.

Godot (all read 2026-12-14):

- Godot 4.8-stable release and checksums: https://github.com/godotengine/godot/releases/tag/4.8-stable
- Release notes and feature lists 4.6, 4.7, 4.8: https://godotengine.org/releases/4.8/ (PRs https://github.com/godotengine/godot/pull/107958, https://github.com/godotengine/godot/pull/118045, https://github.com/godotengine/godot/pull/116749, https://github.com/godotengine/godot/pull/107902)
- Godot docs, 4.8 branch (https://github.com/godotengine/godot-docs/tree/4.8): "Sky shaders", "Environment and post-processing", "Volumetric fog", "Prototyping levels with CSG", "Using GridMaps", "Optimization using MultiMeshes", "Optimizing 3D performance", "Using decals", "Importing images", "Project organization" (Ignoring specific folders)
- Class reference at 4.8-stable: `MultiMesh`, `CSGShape3D`, `Decal`, `Environment`

Games (read 2026-12-13 or 2026-12-14):

- Clair Obscur: Expedition 33 interview, Unreal Engine, 2025-03-27: https://www.unrealengine.com/en-US/developer-interviews/inside-the-development-journey-of-clair-obscur-expedition-33
- Octopath Traveler spotlight, Unreal Engine, 2019-10-25: https://www.unrealengine.com/en-US/spotlights/octopath-traveler-s-hd-2d-art-style-and-story-make-for-a-jrpg-dream-come-true
- Darkest Dungeon II GDC 2024 session: https://schedule.gdconf.com/session/facing-our-failures-creating-3d-environments-from-a-2d-legacy-for-darkest-dungeon-ii/899057
- Master Duel Duel Fields (fan wiki): https://yugipedia.com/wiki/List_of_Yu-Gi-Oh!_Master_Duel_accessories/Duel_Field
- Honkai: Star Rail "HideLevelStage": result 12 (`docs/research/results/12-ultimate-cinematics.md`)

Assets and tools (read 2026-12-13 or 2026-12-14):

- Kenney licence: https://kenney.nl/support
- Poly Haven licence: https://polyhaven.com/license
- ambientCG licence: https://docs.ambientcg.com/license/
- Quaternius Modular Sci-Fi Megakit: https://quaternius.com/packs/modularscifimegakit.html
- KayKit Dungeon Remastered: https://kaylousberg.itch.io/kaykit-dungeon-remastered
- Sketchfab licence filters (2021-04-19): https://sketchfab.com/blogs/community/refine-downloadable-model-searches-with-new-license-filters and help page https://help.sketchfab.com/en/articles/16152217
- Blockade Labs Skybox AI plans: https://skybox.blockadelabs.com/plans
- HunyuanWorld 1.0 README and LICENSE: https://github.com/Tencent-Hunyuan/HunyuanWorld-1.0 ; paper https://arxiv.org/abs/2507.21809
- Material Maker 1.6 (itch.io devlog; files dated 2026-04-18): https://rodzilla.itch.io/material-maker/devlog/1491329/material-maker-16 ; 1.8 headline: https://www.cgchannel.com/2026/10/open-source-material-authoring-software-material-maker-1-8-is-out/ (page itself could not be fetched)

---

## Appendix: the scratch folder

`docs/research/results/23-scratch/` (ignored by Godot through `.gdignore`; open it as its own project to run it):

| File | What it is |
|---|---|
| `stage/stage_def.gd` | The proposed stage fields (scratch name `StageDef`; in the game they would go on `StageData`). Still has `music: AudioStream`; use `music_key` instead (section 0). |
| `stage/lighting_preset.gd` | Trimmed copy of result 09's `LightingPreset`, plus fog fields. |
| `stage/stage_loader.gd` | Builds any stage the same way; the part `StageBuilder` would gain. |
| `shaders/arena_floor.gdshader` | Shared floor: hex, square or crack lines, rings, veins, distance fade, `emission_scale` for dimming. |
| `shaders/sky_void.gdshader` | Shared sky: gradient, horizon band, clouds, stars, optional moon. |
| `tools/make_stages.gd` | Writes the three stages. Run it with a renderer, not `--headless`. |
| `tools/capture.gd`, `tools/capture.tscn` | Renders battle, wide, enemy and hidden shots with capsules at the real formation and prints counts. |
| `tests/stage_swap_test.gd` | The swap test from section 6. |

How to run it (Linux or WSL2 with Godot 4.8 and `xvfb-run`):

```bash
cd docs/research/results/23-scratch
xvfb-run -a godot --path . --rendering-driver vulkan --script res://tools/make_stages.gd
xvfb-run -a godot --path . --rendering-driver vulkan --script res://tests/stage_swap_test.gd
xvfb-run -a godot --path . --rendering-driver vulkan --resolution 1920x1080 -- --stage=res://stages/obsidian_duel.tres --shot=battle --out=/tmp/obsidian.png
```

On Windows, run the same commands with `Godot_v4.8-stable_win64.exe` in place of `xvfb-run -a godot` (no `--headless`). `make_stages.gd` is a command-line script, so it cannot be run from the editor's File > Run. The capture scene saves one picture and quits, so give it a Windows path, for example `--out=C:/temp/obsidian.png`, and open the picture.

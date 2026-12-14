# 26. Performance and export: what limits frame rate and load time, and how to give a friend a build

> **Read this first**
> **Answer:** the game is not limited by skinned characters yet; boot time and memory are limited by loading every character at start, frame cost by sun shadows over the stage props, and a Windows build that a friend can run works today (about 145 MB zipped, 123 MB with compressed textures).
> **Confidence:** high for counts, sizes and the export steps (tested on Godot 4.8); low for real frame times, because I had no real graphics card and the owner's and friend's hardware are unknown.
> **Next step:** copy `26-perf-kit/` into `tools/perf/` and `export_presets.cfg`, export the Windows build from WSL (about 1 agent hour), then the owner runs the bench once on their PC (5 minutes, this is `O2` in `BUILD-ORDER.md`).

Written 2026-12-14 for brief 26. Godot version checked: **4.8-stable** (`6b1d9928d`), docs at the `stable` branch (= 4.8, commit `9f08f31`, 2026-12-10). Repo checked at `5069d6d`, rechecked against `origin/main` at `b232c37`.

**Nothing in the game, its tools or its content was changed.** All tests ran on a copy of the project outside the repo (`/root/s26/proj` on a cloud Linux machine). The only files added to the repo are this report and my own scripts in [`26-perf-kit/`](26-perf-kit/) (a `.gdignore` keeps Godot from importing them). No build, game asset or extracted file was committed or uploaded anywhere.

Marks: **verified** = I read the source or docs, or ran it myself, on the date above. **reported** = someone else says so and I did not check. **guess** = my judgement.

---

## 0. What the brief gets wrong or already has

1. **"Many detailed skinned characters" is not the bottleneck today.** In a normal battle only the acting character is drawn (`only_actor_visible`): the default squad battle has **1 skeleton with 65 bones** on screen. Even the worst case I could build (4 detailed heroes, all visible: 4 skeletons, 806 bones, 18 skinned meshes, 334k triangles) is small work for Godot's skinning, which runs on the graphics card in Forward+ (section 2). The real costs I measured are elsewhere: **sun shadows over ~166 stage props** and **loading every character at boot**. **verified** [T5][T6][G6]
2. **Load time has a cause nobody had named.** `Content.load_all()` loads every resource under `content/` at start. The 28 skin files hard-reference their `model_scene`, so **every character model and texture loads at boot**, whatever the squad: about 2.1 to 2.4 s and 322 MB of texture memory on my test machine before the menu shows. With the `Content` autoload switched off the same empty scene starts in 0.6 s with 11 MB of textures. Results 04 and 09 measured inside a battle and could not see this. **verified** [T3][R1]
3. **"Windows uses D3D12 since 4.6" does not apply to this project.** Result 09 notes that 4.6 made Direct3D 12 the default. That default is only written into **new** projects by the editor; our `project.godot` has no `rendering_device/driver.windows` line, so the engine's own default, **Vulkan**, is used on Windows. Fallbacks to D3D12 and OpenGL stay on. This matters for the shader baker (section 3). **verified** [G1 main.cpp ~2390][G2 editor_node.cpp ~8559][R2]
4. **Already planned elsewhere:** `BUILD-ORDER.md` item **B05** (2 shadow splits at 20 m, compressed colour textures), **B08** (effect warm-up so the first hit doesn't compile shaders) and owner step **O2** (measure frame time). My tests back all three with numbers and give O2 a repeatable tool instead of watching the Monitors tab. **verified** [R3]
5. **Target hardware is still unknown.** Neither the owner's nor the friend's graphics card is written down anywhere I could find. I could not measure real frame times without it (section 7).

## 1. Words used here

- **Frame time:** how long one picture takes. 60 pictures a second means 16.7 ms each; 30 a second means 33.3 ms.
- **Draw call:** one request from the game to the graphics card to draw one thing with one material.
- **Skinning:** bending a character mesh to follow its skeleton's bones every frame.
- **Pipeline / shader compile:** before the graphics card can draw a material in a new way, the driver turns the shader into machine code. The first time it happens mid-game it can freeze a frame ("stutter").
- **Ubershader:** a big general shader Godot uses at once while the fast specialised one compiles in the background.
- **Shader baker:** an export option (4.5+) that puts pre-converted shaders in the build, so the first start skips a step.
- **Export template:** the ready-made game program (the `.exe`) that the editor packs your project data next to.
- **PCK:** the file holding all project data (scenes, textures, sounds) next to the `.exe`.
- **VRAM compression (S3TC/BPTC on PC, ETC2/ASTC on phones):** texture formats the graphics card reads directly; about 4 to 6 times smaller in memory than raw pixels.
- **Shadow splits (cascades):** the sun's shadow is drawn in 1, 2 or 4 distance slices; each slice draws every shadow caster again.
- **llvmpipe / lavapipe:** a graphics driver that runs on the processor instead of a graphics card. Counts (draw calls, triangles, memory, files) are real on it; times are not.

## 2. Findings

### 2.1 How to profile a Godot 4.8 scene

| Tool | What it shows | Cost | Source |
|---|---|---|---|
| **Debugger > Profiler** | Script and engine CPU time per function | free, built in | **verified** [S8] |
| **Debugger > Visual Profiler** | Rendering steps' time on CPU and GPU, frame by frame. It does not include script or physics CPU time | free, built in | **verified** [S7 lines 125-140] |
| **Debugger > Monitors** | Graphs of FPS, process time, draw calls, primitives, video and texture memory, and the 5 **pipeline compilation** counters (canvas, mesh, surface, draw, specialization) | free, built in | **verified** [S7][S1] |
| **`Performance.get_monitor()` and `Viewport.get_render_info()`** | The same numbers from a script, so a bench can log them per frame. `RenderingServer.viewport_set_measure_render_time()` adds CPU and GPU render ms per viewport | free | **verified**, used in my bench [T5] |
| **`--gpu-profile`** | Prints the slowest GPU tasks of each frame to the console. Works in release builds | free | **verified** [S2 line 177][G1 line 1957] |
| **RenderDoc** | Captures one frame and shows every draw call, texture and shader. `--generate-spirv-debug-info` (Vulkan only) adds shader source lines; it also turns the shader baker off | free | **verified** for the Godot flag [S2 lines 183-184]; RenderDoc itself **reported** (renderdoc.org) |
| **Tracy, Perfetto and similar** | Deep CPU timelines | free, but need a custom engine build | **verified** [S12] |
| **My bench** (`26-perf-kit/tools_perf/perf_bench.gd`) | Autoplays a real battle and writes one CSV row per frame: wall-clock frame ms, CPU/GPU render ms, draw calls split into visible/shadow/UI, triangles, memory, pipeline compiles since the first frame; prints median, p95, p99 and a scene census (skeletons, bones, skinned meshes, triangles, shadow casters, particles) | free | **verified**, ran in editor and exported builds [T5][T9] |

**Typical budgets for a stylised 3D game** (all **guess** unless marked): aim for 60 fps on the owner's PC, so **16.7 ms** per frame (**verified**, arithmetic), and keep the worst 5 % of frames (p95) under about 25 ms so turns feel smooth. A turn-based game can accept 30 fps on a weak laptop. Rough targets on a mid-range card: under ~1,000 draw calls including shadows, under ~1 to 2 million triangles drawn including shadows, under ~1 GB of video memory. Result 09 measured that single effects cost 4.5 to 10 ms on weak cards (RX 550, UHD 730), which is why "measure first" is the rule. [R4]

**What the battle costs today** (llvmpipe, 1920×1080, Forward+; counts only) **verified** [T5][T6][T7]:

| Case | Skeletons / bones on screen | Visible draws | Shadow draws | UI draws | Triangles drawn (visible / shadow) | Texture memory |
|---|---|---|---|---|---|---|
| Default squad, normal battle | 1 / 65 | ~217 | ~490 | ~262 | 373k / 1.39M | ~470 MB |
| 4 detailed heroes (Welt, Archer, Mydei, Kiana), all visible | 4 / 806 (max 296 on one) | ~281 | ~400 | ~245 | 584k / 1.49M | ~470 MB |
| Same, sun at 2 splits, 20 m | same | ~281 | **~92** | ~245 | 584k / **0.38M** | same |

Reading it: **shadows are the biggest geometry cost**, driven by ~166 stage props (reeds, trees), each its own shadow-casting mesh, drawn once per split. The 4 skinned heroes added only ~64 visible draws. Texture memory is the same in both cases because every character is already loaded at boot (finding 0.2). On llvmpipe the 2-split change cut median frame time by 10 % even though that machine is limited by its processor, so on a real card the gain is likely larger (**guess**). Result 23's MultiMesh rings would cut the prop draw count further (one draw per ring) [R5].

### 2.2 Skinned meshes and bones: cost and how to cut it

- **Where skinning runs.** In Forward+ and Mobile, Godot skins on the graphics card with a compute shader (`skeleton.glsl`), once per mesh instance per frame **only when its skeleton changed** (`update_mesh_instances`, `mesh_storage.cpp` ~1179-1290). In Compatibility (web) it uses a GPU vertex-feedback pass in the GLES3 driver. So the CPU cost is the **animation** (blending tracks, computing bone poses), not the skinning. **verified** [G6][G7]
- **Bone weights:** 4 per vertex by default, 8 optional (`SKIN_8_WEIGHTS`). 8 doubles the weight data; keep 4 unless a model looks wrong. **verified** [S13 SurfaceTool docs]
- **Bone count:** 296 bones on one hero is high (most stylised game rigs use 60 to 150, **guess**), but with one or four characters on screen it is not a problem I could measure.
- **Mesh LOD** is already on for the character imports (`meshes/generate_lods=true` on 17 of 17). The docs warn LOD generation can break skinned meshes; check close-ups after import. **verified** [R6][S10 line 95]
- **Animation update rate:** for a crowd you can set an `AnimationPlayer`/`AnimationTree` to manual mode (`callback_mode_process = MANUAL`) and call `advance()` every 2nd or 3rd frame, set `Skeleton3D.modifier_callback_mode_process`, or pause animation off-screen with `VisibleOnScreenEnabler3D`. The docs recommend this for distant or hidden meshes. **verified** [G8][S9 lines 155-166]. **Not worth doing now**: our battles show 1 to 9 units, mostly hidden.
- **Vertex animation in a shader** (baking motion into a texture) is the tool for hundreds of identical animated things (fish, crowds), not for heroes. **verified** [S14]

### 2.3 Shader compile stutter (Forward+) and warming up

- **What 4.4+ already does.** Godot compiles ubershaders and precompiles pipelines when a mesh loads or is first added, and compiles the fast versions in the background. The Monitors show five counters. **"Draw" compiles are the bad ones** (a real stutter), **"Surface" compiles** happen on the first frame a 3D object appears, **"Specialization"** compiles run in the background and do not stutter. Turning on a feature mid-game (MSAA level, a reflection probe, SSR and others) forces new pipelines. **verified** [S1 lines 55-76, 110-136, 162-166]
- **What our battle does** [T6]: after the first frame, the 4-hero battle compiled **58 surface pipelines and 56 specialization pipelines, and 0 draw pipelines**. So: no worst-case stutters, but every effect or object that appears for the first time mid-battle (hit effects, particles) can cost a frame. That is exactly what `B08` (warm up effect meshes on the loading frame) fixes, and the docs' trick of attaching a hidden copy of each effect does the same [S1 lines 207-221]. My bench prints the "pipelines compiled after the first frame" line, so it can be B08's check.
- **Enable features once at battle start, never mid-fight** (result 09's rule). The docs back it. **verified** [S1][R4]
- **Shader baker** (4.5+): puts pre-converted shaders in the PCK so the **first** start of a build skips the conversion step. The docs say the gain is largest on D3D12 and Metal; on Vulkan it is smaller. It does not remove mid-game stutter. It bakes only for the driver set for the target platform, only drivers the host OS supports (Linux host: Vulkan only), not for Compatibility or web, and **not with `--headless`**. **verified** [S1 lines 227-282][G4][G5]
  - **Tested:** a headless export silently skipped baking (same PCK size). Run under an invisible display (`xvfb-run`, no `--headless`), the Linux editor baked 335 steps into a **Windows** build: 78 Vulkan shader files, +2.3 MB, export 7 s instead of 4 s. Since this project uses Vulkan on Windows (finding 0.3), a bake done inside WSL works for the Windows build. **verified** [T8]
  - **Measured gain:** none visible on llvmpipe (first frame 2.2 to 2.3 s cold, with or without baking), because on that driver the processor-side pipeline build dominates. On a real card the gain is **unmeasured**; the docs call it modest for Vulkan. [T9]
  - **Do not** export from the Windows `Godot.exe` without `--headless` to get baking: that opens an editor window on the owner's desktop, which `CLAUDE.md` forbids. Bake from the Linux Godot under `xvfb-run` instead (the route `docs/testing.md` already uses). [R7]

### 2.4 Export: Windows from WSL2, sizes, and what Android and web need

**Windows, from WSL2** (**verified** commands and behaviour on Linux; the Windows `Godot.exe` route itself is **guess**-level because I could not run Windows here):

1. Owner, once, in the Godot editor on Windows: **Editor > Manage Export Templates**, tick **Windows x86_64**, **Install Selected Templates**. 4.8 can install one platform; the full template file is 1.35 GB. **verified** [S3 lines 103-118][S15]. This is an install on the owner's PC, so it is the owner's step.
2. Add `export_presets.cfg` at the project root (proposed file: [`26-perf-kit/export_presets.example.cfg`](26-perf-kit/export_presets.example.cfg)). Its "Windows" preset leaves out `docs/`, `tools/`, `tests/`, `addons/gdUnit4/`, `pipeline/` and `*.md`. Nothing in `game/` or `content/` references those folders; the gdUnit4 plugin is editor-only. **verified** [R8][T12]
3. Export headless with the console build of `Godot.exe` (same binary `tools/godot.sh` uses):
   ```bash
   "$GODOT_BIN" --headless --path "$(wslpath -w "$PWD")" --export-release "Windows" build/windows/UntitledRPG.exe
   ```
   A relative output path is taken relative to the project folder; `build/` is already git-ignored. **verified** [S2 ~254, ~496][R9]
4. Zip `build/windows/` and send it. The friend unzips and runs the `.exe`; the `.pck` must stay next to it.
5. The `.exe` is not code-signed. Windows may warn that it is from an unknown publisher (**guess**: usual for unsigned downloads). Signing needs a paid certificate plus `signtool` or `osslsigncode` (**verified** that Godot supports it [S4 lines 66-80]; certificate prices not checked).

**Sizes measured** (Godot 4.8 Windows release template, x86_64) **verified** [T2][T4]:

| Build | `.exe` | `.pck` | Zip of the folder | Note |
|---|---|---|---|---|
| Everything in the project | 104.5 MB | 173.7 MB | not made | 25.2 MB of it is `docs/art` reference pictures |
| Filtered (proposed preset) | 104.5 MB | 146.8 MB | **145.4 MB** | menu and battle run (Linux build, same filter) [T12] |
| Filtered + character and weapon textures VRAM compressed | 104.5 MB | 174.8 MB | **123.4 MB** | bigger on disk (compressed formats keep mipmaps raw), smaller zipped; texture memory at boot 333 → 80 MB, boot 2.7-3.0 s → 1.7-1.85 s [T3][T4] |

What fills the PCK: `assets/characters` 124.6 MB (Welt's imported model alone 16.1 MB, Archer 9.9, Mydei 8.7, one Mydei body texture 5.4), audio 7.9, animations 7.6, effects 4.5. The `.exe` zips to 37 MB. Use [`pck_list.py`](26-perf-kit/pck_list.py) to see this for any build. [T2]

**Other size levers** (smaller wins):
- **Audio:** all 78 WAV files import as **QOA** (`compress/mode=2`, Godot's default, ~1/5 of raw PCM); the 3 music WAVs (1 to 2 MB each) would be smaller as Ogg Vorbis, and result 21 already wants music as OGG with BPM for bar-synced switching. **verified** [G9][R10][R11]
- **Duplicate animation files:** `UAL1_Standard.glb` and `UAL2_Standard.glb` exist twice (~15.7 MB on disk). Only matters if both copies are imported and used. **verified** that they exist; impact on the PCK not checked [T2].
- **Texture streaming** (new, **experimental** in 4.8) loads only the mip levels on screen. Useful when a project runs out of video memory; ours does not after compression, so not now. **verified** [S11]

**Web** **verified** [S5][T10][T11]:
- Web builds use only the **Compatibility** renderer (WebGL 2): no Forward+ effects, no shader baker. The battle renders under Compatibility without errors and looks close; one glowing effect sphere visible in Forward+ was missing in my Compatibility shot (cause not checked; it may be timing) [T10].
- Size: engine `index.wasm` **32 MB** (9.6 MB gzipped) plus `index.pck` **147 MB** (108 MB gzipped). The page loads the whole PCK before the game starts (**guess**, from how the default web loader works). **Too heavy for a "just open this link" game today.**
- Single-threaded export (default since 4.3) needs no special server headers, which is what itch.io needs. Audio uses the low-latency "Sample" mode with limits on effects. [S5 lines 37-52, 114-127]
- I could not run it in a browser here (no browser in my machine). **not tested**

**Android** **verified** from docs and source; **not tested**:
- Godot 4.8 can set up the Android and Java SDKs itself: **Project > Setup Android Build...** [S6 lines 33-49]. Manual route: OpenJDK 17 and `android sdk install platform-tools build-tools/36.1.0 platforms/android-36 cmdline-tools/latest ndk/29.0.14206865 cmake/3.22.1` [S6 lines 56-79].
- Android exports use the **Mobile** renderer automatically (`rendering_method.mobile` default) [G1 line 2661]. The battle renders under Mobile without errors [T10].
- Textures need a second compressed format for phones: turn on `rendering/textures/vram_compression/import_etc2_astc` (off by default), which re-imports every texture a second time. [G10]
- A debug APK can be sideloaded on a friend's phone; Play Store needs an AAB, a Gradle build and a release keystore. [S6]
- The current 147 MB of data would make a ~250 MB APK (**guess**).

### 2.5 What a proper perf check looks like (for `tools/`)

The kit in [`26-perf-kit/`](26-perf-kit/) is ready to copy into `tools/perf/`:

```bash
# On the owner's PC, real graphics card (this is O2):
tools/godot.sh run res://tools/perf/perf_bench.tscn -- --bench-out=user://bench.csv
# Worst case: four detailed heroes, all visible
tools/godot.sh run res://tools/perf/perf_bench.tscn -- --bench-out=user://bench4.csv --bench-squad=welt,archer,mydei,kiana --bench-all-visible
# A/B a setting without touching the game
tools/godot.sh run res://tools/perf/perf_bench.tscn -- --bench-out=user://sh2.csv --bench-shadow-splits=2 --bench-shadow-distance=20
```

**Checklist before sending a build or after a big content change:**

1. Bench median and p95 frame time on the owner's PC, default squad and the 4-hero worst case (targets in 2.1).
2. "Pipelines compiled after the first frame": draw = 0 always; surface and specialization close to 0 after B08.
3. Boot: `boot_probe.tscn` start time and texture memory; it should not grow when a character is added to the roster but not the squad (after option C below).
4. Shadow draws under visible draws (B05 settings).
5. Build size from `pck_list.py`; nothing from `docs/`, `tools/`, `tests/` inside the friend's build.
6. Start the exported build once with an empty shader cache (first-start time is what the friend sees).

## 3. Options

| Option | Gain | Cost | Risk |
|---|---|---|---|
| **A. Windows build with the proposed presets, exported headless from WSL** | A friend can play now; 145 MB zip | ~1 agent hour + owner installs Windows templates (a few minutes) | Unsigned `.exe` warning; friend's GPU unknown |
| **B. VRAM-compress colour textures (B05)** | Zip 145 → 123 MB; boot texture memory 333 → 80 MB; boot ~1 s faster on my machine | Part of B05 (1.5 h); re-import time | Light maps and ramps must stay lossless (B05 already says so) |
| **C. Load character models on demand** (`SkinData` keeps a path instead of a hard `PackedScene`; load the squad's models when a battle starts, preview models when shown) | Up to −2 s boot and −320 MB texture memory on my machine (measured with `Content` off entirely, so an upper bound); memory stops growing with roster size | ~2 agent hours: `skin_data.gd`, 28 skin files, 2 call sites (`combatant_view.gd:80`, `preview_stage.gd:97`) **guess** | Gallery and collection screens load a model when opened (short wait) |
| **D. Sun 2 splits at 20 m (B05)** | Shadow draws 400 → 92, shadow triangles 1.49M → 0.38M | In B05 | Check floor shadows look right |
| **E. Shader baker, baked from Linux Godot under xvfb in WSL** | Faster first start of the friend's build (size unmeasured on real GPU) | +2.3 MB, +3 s export, needs xvfb (already used for screenshots) | Small; the baked Vulkan shaders go unused if the friend's PC falls back to D3D12 or OpenGL (**guess**, from [G4]) |
| **F. Effect warm-up (B08)** | Removes first-hit compiles mid-battle | In B08 | None |
| **G. Lower animation rate off-screen / manual advance** | Matters only with many visible animated units | 1 to 2 h | Choppy motion if overdone; not needed now |
| **H. Web build** | "Play in browser" link | Compatibility look, 180 MB download | Long first load; some effects differ |
| **I. Android build** | Play on a phone | SDK setup, second texture import, touch controls | Mobile renderer and phone GPUs untested |
| **J. Texture streaming** | Lower video memory with big textures | Experimental setting | API may change; not needed after B |

## 4. Recommendation

**Do A now, with E on, and run the bench on the owner's PC (O2) before anything else.** A gives the owner a build to send today and costs about an hour; the bench run turns every "guess" in this report about real frame times into a number, and its result decides whether D14 (graphics Low/High) is needed at all. Then **C** is the one new code change worth making: it is the largest load-time and memory win I measured, and nothing in `BUILD-ORDER.md` covers it. B, D and F are already planned; my numbers support doing them as planned. Leave web and Android until the game has touch controls and a smaller download (I would not start them this year, **guess**).

**First step and time:** an agent copies `26-perf-kit/tools_perf/` to `tools/perf/` and `export_presets.example.cfg` to `export_presets.cfg` (minus the comment header), then runs the export command from 2.4 step 3 (≈1 hour including a test run). The owner installs the Windows templates once (≈5 minutes) and runs the bench once (≈5 minutes).

## 5. Where I agree or disagree with results 04 and 09

| Result | Claim | My view |
|---|---|---|
| 04 | Shadows are the biggest geometry cost; 2 splits at 20 m | **Agree.** Same direction in the real battle with real props: shadow draws 400 → 92 [T7] |
| 04 | Compress character textures: 227.7 → 111.7 MB | **Agree, and it is bigger than 04 saw**: because all characters load at boot, it cut 333 → 80 MB before the battle even starts [T3][T4] |
| 04 | `detect_3d` only converts textures when the editor sees them used in 3D | **Agree.** 168 of our textures still say lossless with `compress_to=1`; set the mode explicitly [R6] |
| 09 | Enable features once at battle start | **Agree**, the 4.8 docs say the same [S1] |
| 09 | 4.6 made D3D12 the Windows default | **True for new projects only.** This project runs Vulkan on Windows [G1][G2] |
| 09 | Absolute llvmpipe times mean nothing | **Agree**; I report counts and relative changes only |

## 6. What I tested

All on 2026-12-14, Godot 4.8-stable Linux, Vulkan 1.4 on llvmpipe (LLVM 20.1.2), 4 cores, xvfb display, a copy of the project at `5069d6d`. **Times are from a processor-only driver and are not frame rates a player would see.**

- **[T1]** Full headless import of the project copy: 22.4 s; `.godot/imported` 108 MB.
- **[T2]** Windows release exports: unfiltered 104.5 + 173.7 MB (2,674 files); filtered 104.5 + 146.8 MB (1,878 files), zip 145.4 MB, export 4 to 7 s. PCK read with `pck_list.py`.
- **[T3]** `boot_probe.tscn`: with `Content` autoload, ready at 2.7 to 3.0 s, texture memory 333 MB, video memory 427 MB, 2,105 resources; without it 0.6 s, 11 MB, 16 MB, 2 resources.
- **[T4]** Copy with character and weapon textures set to VRAM Compressed: boot 1.7 to 1.85 s, texture memory 80 MB, video memory 174 MB; filtered PCK 174.8 MB, zip 123.4 MB.
- **[T5]** Bench, default squad, 8 actions: draws visible ~217 / shadow ~490 / UI ~262; 1 skeleton, 65 bones; 172 meshes, 166 shadow casters; texture ~470 MB.
- **[T6]** Bench, `--bench-squad=welt,archer,mydei,kiana --bench-all-visible`: 4 skeletons, 806 bones, 18 skinned meshes, ~334k triangles, up to 11 particle systems; pipelines after the first frame: surface 58, specialization 56, draw 0.
- **[T7]** Same with `--bench-shadow-splits=2 --bench-shadow-distance=20`: shadow draws ~400 → ~92, shadow triangles 1.49M → 0.38M, median frame −10 %.
- **[T8]** Shader baker: headless export did not bake (PCK unchanged); `xvfb-run godot --export-release` baked (Linux build 559 steps, +7.7 MB; Windows build 335 steps, 78 Vulkan shader files, +2.3 MB).
- **[T9]** Exported Linux builds, empty vs warm shader cache, with and without baking: first frame 2.2 to 2.3 s in all four runs; the baked build's cache folder 1.5 MB vs 3.5 MB.
- **[T10]** The battle in Forward+, Compatibility and Mobile (`--rendering-method`): all three ran without shader errors; screenshots compared by eye.
- **[T11]** Web export (single-threaded, filtered): `index.wasm` 32.0 MB (9.6 MB gzip), `index.pck` 146.8 MB (107.7 MB gzip).
- **[T12]** Linux release build with the friend-build filter: main menu and a 2-action autoplayed battle ran and saved screenshots; only known harmless errors (no audio device, a game-side "Can't play finished Tween").

## 7. What I could not check

- **Real frame times** on any graphics card, and so whether the game holds 60 fps. Needs the owner's PC (O2) and ideally the friend's.
- **The Windows `.exe` itself running** (no Windows here). The same project and filter ran as a Linux build; the Windows export packs the same PCK.
- **Shader baker gain on a real GPU**, and whether the friend's PC uses Vulkan or falls back to D3D12/OpenGL.
- **Web build in a browser**, and **any Android build** (no SDK, no device).
- Whether the missing glow sphere in the Compatibility shot is a real difference or timing.
- How much the duplicate `UAL*_Standard.glb` files add to the build.

**Question for the owner:** which graphics card do you have, and which does the friend have (or is it a laptop)? That sets the frame-time target and whether a Low setting (D14) is needed.

## 8. Sources

Docs are the Godot docs `stable` branch (= 4.8), commit `9f08f31` (2026-12-10), read 2026-12-14. Line numbers refer to the `.rst` files in [godotengine/godot-docs](https://github.com/godotengine/godot-docs/tree/stable). Engine source is the `4.8-stable` tag, read 2026-12-14.

- [S1] Pipeline compilations: https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html (verified)
- [S2] Command line tutorial: https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html (verified)
- [S3] Exporting projects: https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html (verified)
- [S4] Exporting for Windows: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html (verified)
- [S5] Exporting for the Web: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html (verified)
- [S6] Exporting for Android: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html (verified)
- [S7] Debugger panel (Visual Profiler, Monitors): https://docs.godotengine.org/en/stable/tutorials/scripting/debug/debugger_panel.html (verified)
- [S8] The Profiler: https://docs.godotengine.org/en/stable/tutorials/scripting/debug/the_profiler.html (verified)
- [S9] Optimizing 3D performance: https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html (verified)
- [S10] Mesh level of detail: https://docs.godotengine.org/en/stable/tutorials/3d/mesh_lod.html (verified)
- [S11] Texture streaming: https://docs.godotengine.org/en/stable/tutorials/rendering/texture_streaming.html (verified)
- [S12] Engine profiling (Tracy and others): https://docs.godotengine.org/en/stable/engine_details/development/profiling/index.html (verified)
- [S13] SurfaceTool class reference (`SKIN_4_WEIGHTS`, `SKIN_8_WEIGHTS`): https://docs.godotengine.org/en/stable/classes/class_surfacetool.html (verified)
- [S14] Animating thousands of fish: https://docs.godotengine.org/en/stable/tutorials/performance/vertex_animation/animating_thousands_of_fish.html (verified)
- [S15] Godot 4.8-stable release downloads (template file 1,351,038,273 bytes; Windows editor zip 70,001,334 bytes, by HTTP header): https://github.com/godotengine/godot/releases/tag/4.8-stable (verified)
- [G1] `main/main.cpp`: Windows driver default, `rendering_method.mobile` and `.web` (lines 2661-2662), `--gpu-profile` (1957), release builds refuse a scene path ("compiled without support for path overrides"): https://github.com/godotengine/godot/blob/4.8-stable/main/main.cpp (verified)
- [G2] `editor/editor_node.cpp`, `get_initial_settings()` (D3D12 for new projects): https://github.com/godotengine/godot/blob/4.8-stable/editor/editor_node.cpp (verified)
- [G3] `platform/windows/export/export_plugin.cpp` (D3D12 DLLs copied only when the driver is d3d12): https://github.com/godotengine/godot/blob/4.8-stable/platform/windows/export/export_plugin.cpp (verified)
- [G4] `editor/export/shader_baker/shader_baker_export_plugin.cpp` (bakes for the preset's `rendering_device/driver`, needs a RenderingDevice renderer): https://github.com/godotengine/godot/blob/4.8-stable/editor/export/shader_baker/shader_baker_export_plugin.cpp (verified)
- [G5] `editor/export/editor_export_platform_pc.cpp` (baker option and warnings): https://github.com/godotengine/godot/blob/4.8-stable/editor/export/editor_export_platform_pc.cpp (verified)
- [G6] `servers/rendering/renderer_rd/shaders/skeleton.glsl` and `storage_rd/mesh_storage.cpp` (GPU compute skinning): https://github.com/godotengine/godot/tree/4.8-stable/servers/rendering/renderer_rd (verified)
- [G7] `drivers/gles3/storage/mesh_storage.cpp` (Compatibility skinning): https://github.com/godotengine/godot/blob/4.8-stable/drivers/gles3/storage/mesh_storage.cpp (verified)
- [G8] `scene/animation/animation_mixer.h` (manual process mode, `advance()`), `scene/3d/skeleton_3d.h` (modifier process mode): https://github.com/godotengine/godot/tree/4.8-stable/scene (verified)
- [G9] `editor/import/resource_importer_wav.cpp` line 89 (default `compress/mode` = Quite OK Audio): https://github.com/godotengine/godot/blob/4.8-stable/editor/import/resource_importer_wav.cpp (verified)
- [G10] `servers/rendering/rendering_server.cpp` lines 3675-3676 (`import_s3tc_bptc`, `import_etc2_astc`): https://github.com/godotengine/godot/blob/4.8-stable/servers/rendering/rendering_server.cpp (verified)
- [R1] Repo: `game/content/content_registry.gd:37` (`load_all`), `game/content_types/skin_data.gd:10` (`model_scene: PackedScene`), 28 files in `content/skins/` with a model reference, call sites `game/battle/combatant_view.gd:80` and `game/ui/preview_stage.gd:97` (verified)
- [R2] Repo `project.godot` (no rendering section, autoloads) (verified)
- [R3] `docs/research/BUILD-ORDER.md` items B05, B08, D14, O2 (verified at `b232c37`)
- [R4] Result 09, `docs/research/results/09-render-post-processing-and-lighting.md` (verified)
- [R5] Result 23, `docs/research/results/23-stage-and-environment-art.md`, MultiMesh rings (verified)
- [R6] Result 04 and the character `.import` files (`generate_lods=true`, `compress/mode`, `detect_3d/compress_to`) (verified)
- [R7] `CLAUDE.md` and `docs/testing.md` (no Godot window on the owner's desktop; xvfb route) (verified)
- [R8] `grep` for `res://tools`, `res://docs`, `res://tests`, `res://pipeline` in `game/`, `content/`, `project.godot`: only the gdUnit4 editor plugin line (verified)
- [R9] `tools/godot.sh` (console `Godot.exe`, `wslpath -w`) and `.gitignore` (`build/`, `*.pck`, `*.zip`) (verified)
- [R10] `assets/audio/**/*.wav.import`: 78 files, all `compress/mode=2` (verified)
- [R11] Result 21, `docs/research/results/21-sound-design-and-music.md` (music as OGG with BPM) (verified)
- [T1]-[T12] My tests, section 6. Scripts in [`26-perf-kit/`](26-perf-kit/).

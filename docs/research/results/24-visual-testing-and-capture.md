# Result 24: Visual testing and capture

> **Read this first**
> Answer: keep the invisible capture you already have (Linux Godot under `xvfb` with the software renderer) as the one "golden" renderer, but make it repeatable and fast: seed the random numbers, take game time instead of the wall clock in two places, and don't draw the frames before the moment you want. In a scratch copy that took a battle still from 41 s to 8 s, pixel-identical run after run. Then add headless geometry tests (3 s), exact-match golden stills, and Movie Maker video with a loudness list for AI review; the owner still plays for feel.
> Confidence: high for everything measured on Linux (all run in Godot 4.8 in a scratch copy). Low to medium for anything on Windows or the owner's GPU, which I could not run.
> One next step: put the "seed + game clock + skip lead-in frames" change from `24-scratch/24-lab.patch` into `screenshot_tool.gd` and `effects_player.gd`, and fix `docs/testing.md` (about 2 agent hours).

Brief: `docs/research/24-visual-testing-and-capture.md`. Written 2026-12-14 against repo commit `5069d6d` and re-checked against `a5342ab` (the two files I touch in the patch still match; line numbers moved by 7 in `effects_player.gd`). Godot used for every test: **4.8-stable** (`6b1d9928d`, official Linux build, SHA-512 matched `SHA512-SUMS.txt`), Forward+ renderer, GDScript, GdUnit4 6.2.3. Test machine: a 4-core cloud Linux box with 15 GB RAM and **no GPU**, Mesa lavapipe as the Vulkan driver, the same `xvfb` route as `tools/lib_capture.sh`. Nothing was changed in the real game; every edit lived in a scratch copy, and the edits are saved as a patch file next to this report.

**How to read the tags.** Every factual line carries one tag:

- **[V]** verified: I read the primary source myself, or I ran it.
- **[R]** reported: a forum post, a vendor page or a package page says so, and I could not check it further.
- **[G]** guess: my own judgement, with the reason.

All sources were read on 2026-12-14. Timings are from my runs on 2026-12-14 unless a line says otherwise.

---

## Words used here

- **Capture**: saving what the game draws, as a still (PNG), a grid of frames (a **contact sheet**), or a video.
- **Invisible capture**: the game draws into a virtual screen that nobody sees, so nothing pops up on the owner's desktop.
- **`xvfb`**: "X virtual framebuffer", a fake Linux screen that lives only in memory.
- **lavapipe**: Mesa's Vulkan driver that draws on the CPU. Slow, but it needs no graphics card and gives the same picture on any machine with the same Mesa version.
- **dzn ("Dozen")**: Mesa's Vulkan driver that passes drawing through to Windows' DirectX 12, which is how WSL2 can reach the real graphics card.
- **Headless**: Godot started with `--headless`. It runs the game logic but draws nothing.
- **Movie Maker**: Godot's built-in recorder (`--write-movie`). It runs the game at a fixed frame rate and writes every frame and the sound to a file, however long each frame takes to draw.
- **Fixed frame rate** (`--fixed-fps 30`): every frame counts as exactly 1/30 s of game time, however long it really took.
- **Lead-in frames**: the frames the game runs through before the moment you want to capture (for `--autoplay=5`, the first four actions).
- **Golden still** (or baseline): a saved picture that a later capture must match.
- **Deterministic**: the same command gives the same pixels every time.
- **Pixel diff**: counting pixels that changed. **Perceptual diff** (odiff, pixelmatch) ignores changes the eye would not see. **SSIM** ("structural similarity") scores how alike two pictures look, from 0 to 1.
- **Geometry check**: a test that reads positions and sizes from the running scene (is the enemy inside the camera view, is a label inside its box) instead of looking at pixels.
- **Visual token**: what an image costs a Claude model. Claude cuts the picture into 28×28 pixel squares; each square is one token.

---

## What is already solved, and what is wrong today

Say these first, because two of them change what the brief asks for.

1. **Invisible capture already exists and works.** `tools/screenshot.sh` and `tools/capture_clip.sh` run the Linux Godot under `xvfb` with lavapipe, so nothing appears on the desktop [R1][R2][R3] **[V]**. I did not re-research "how to render without a window"; the work below is about making that route fast and repeatable, and about what else to check.
2. **`docs/testing.md` says the frames are deterministic. They are not.** It says "Frames are deterministic (`--fixed-fps 30`)" [R4] **[V]**. In my runs, two identical commands gave different pictures: a still with `--fixed-fps 30` differed in 64,843 pixels (3.1%), a 16-frame clip in 176,489 pixels (8.5%) **[V]**. The causes, all found in the code **[V]**:
   - Unseeded global random numbers in presentation code: `placeholder_motion.gd:22` (idle phase), `effects_player.gd:390, 416, 934` (trail tilt, roll, damage-number drift), `audio_hub.gd:148, 149, 165` (pitch, volume, which sound), `battle.gd:660` (`_run_seed = randi()`) [R5].
   - Particles pick a new random seed each run unless `use_fixed_seed` is on (`GPUParticles3D.seed`, `use_fixed_seed`) [S9] **[V]**.
   - Two wall-clock reads in `effects_player.gd`: line 578 feeds `Time.get_ticks_msec()` into the impact-line shader's `t`, and line 928 uses it to stagger damage numbers that land "together" [R5]. A wall clock runs at a different speed from game time whenever frames are slow, as they are on lavapipe. `audio_hub.gd:107, 122` do the same for music ducking, which matters for Movie Maker sound **[G]**, not tested.
3. **`screenshot.sh` does not pass `--fixed-fps` at all** (only `capture_clip.sh` does) [R2][R3] **[V]**, so stills taken with it have random timing as well.
4. **`tools/capture_clip.sh` is not executable in git** (mode `100644`) [R3] **[V]**, so `tools/capture_clip.sh …` fails with "Permission denied" on a fresh Linux checkout; `bash tools/capture_clip.sh …` works. On the owner's Windows drive mounted in WSL every file may look executable anyway **[G]**.
5. **A still is slow because of the lead-in frames, not because of Godot starting.** Result 08 measured 47.5 s for one battle still and treated it as the cost of the screenshot route [R6] **[V]**. I timed the inside of a run: Godot ready at 2.6 s, battle scene in at 4.9 s, the 111 lead-in frames of `--autoplay=5` until 34.4 s, grab and save under 1 s **[V]**. The same 111 frames take **0.12 s headless** **[V]**. So about 30 s of the 38 s is lavapipe drawing frames nobody keeps (about 1.5 million triangles and 1,900 objects per frame, 265 to 440 ms each) **[V]**. That is fixable; see Finding 1.
6. **`screenshot.sh` hangs instead of failing under `--headless`.** Its code says it will print "headless mode cannot render" and quit, but in my headless run it never got past `await RenderingServer.frame_post_draw` (killed after more than 5 minutes) **[V]**. Only matters if someone calls it the wrong way.
7. **The `visual-qa` agent file says `model: sonnet`; `BUILD-ORDER.md` says `visual-qa` runs on Haiku** [R7][R8] **[V]**. One of them should change; Finding 5 has the numbers.

Where I agree and disagree with the earlier results:

- **Result 08** [R6]: agree that a live-game tool (godot-mcp-runtime) only helps repeated looks, and that the build order parks it. **Disagree** with "47.5 s per still" as a given: it drops to about 8 s with the patch, which takes away most of the reason for a live tool. Also agree with 08 that real-time screenshots on lavapipe are about 2 fps, so motion is never judged live.
- **Result 13** [R9]: it says every check was a number and nobody watched the result. This report keeps that spirit: the cheap, reliable checks are numbers (geometry tests, exact pixel match). Pictures go to AI only for "is something broken", and to the owner for feel.
- **Result 11** [R10]: its framing test idea (`Camera3D.unproject_position` in a 1920×1080 `SubViewport` with drawing off) works, and I built a wider version of it (Finding 4). I agree with its HUD boxes. I would put the framing test and the other geometry checks in one test file, not two.

---

## Findings

### 1. Rendering without a visible window from WSL2

**What each route gives** (Godot 4.8):

| Route | Draws pixels? | Visible on desktop? | Uses the GPU? | Tag |
|---|---|---|---|---|
| `--headless` (Linux or Windows) | **No.** It is display driver "headless" plus rendering driver "dummy" | No | No | **[V]** source `servers/display/display_server_headless.h` [S1] and my run |
| Linux Godot + `xvfb` + lavapipe (today's route) | Yes, real Forward+ | No | No (CPU) | **[V]** my runs |
| Linux Godot + `xvfb` + dzn (WSL2 GPU) | Yes | No | Yes, through DirectX 12 | **[R]** Ubuntu 24.04's `mesa-vulkan-drivers` ships no dzn driver file (I listed the installed `icd.d`: asahi, gfxstream, intel, intel_hasvk, lvp, nouveau, radeon, virtio **[V]**); NVIDIA forum users report the same and use a third-party Mesa PPA [S10]; Mesa's own issue "Dozen: Unable to create D3D12 Device on WSL2" is open [S11] |
| Linux Godot, Compatibility renderer (OpenGL) on WSLg's d3d12 GL | Yes | Needs WSLg's display; a window would show | Yes | **[G]**: a different renderer draws a different picture, so it can't check the Forward+ look |
| Windows `Godot.exe` in a normal window | Yes | **Yes**, steals focus (the old `--windowed` route) | Yes | **[V]** `docs/testing.md` [R4] |
| Windows window with `display/window/size/no_focus` | Yes | **Yes**: it sets "topmost, don't activate", it does not hide | Yes | **[V]** source `display_server_windows.cpp` [S1] |
| Windows window minimized | **No**: Godot skips drawing when no window can draw | Taskbar only | n/a | **[V]** source `main.cpp`, `can_any_window_draw()` gates drawing [S1] |
| Windows window moved off screen (e.g. `--position -10000,-10000`) | Yes, as long as it isn't minimized **[G]** from the same code | Taskbar button, may take focus **[G]** | Yes | not run |
| Windows `Godot.exe` on a hidden desktop (gdharness) | Yes | No: it makes its own non-interactive window station and desktop (`CreateWindowStationW`, `CreateDesktopExW`, desktop name `gdharness`) | Yes **[G]** | **[V]** code read in gdharness 1.4.34 `build/keeper.js` [S12]; **not run** (no Windows here) |

**Speed today and after the fix** (battle still, `--autoplay=5`, 2 extra frames; clip of action 3, 16 cells; warm shader cache):

| What | Today | With the patch | Same pixels as a full draw? | Tag |
|---|---|---|---|---|
| Still, today's command | 22.9 to 41 s (first cold run 39.6 s) | n/a | differs run to run | **[V]** |
| Still, `--fixed-fps 30` + `--seed=7` + particle seeds | 37.8 to 41 s | n/a | identical run to run (0 px) | **[V]** |
| Still, seeded, **lead-in frames not drawn** | n/a | **7.5 to 7.9 s** | **identical to the full draw (0 px)**, and run to run | **[V]** |
| Clip, today | 47 to 52 s | n/a | differs (8.5%) | **[V]** |
| Clip, seeded + game-clock shader | 47 to 49 s | n/a | identical run to run | **[V]** |
| Clip, seeded, **only the kept frames drawn** (every 3rd) | n/a | **28 s** | 504 px of 2 million differ (0.024%) from the full draw, at hit sparks | **[V]** |
| Headless geometry tests (Finding 4) | n/a | 3.3 s for the whole file, Godot start included | n/a | **[V]** |

How the skip works: during the lead-in, the patch sets the main viewport's update mode to "disabled" (`RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(), VIEWPORT_UPDATE_DISABLED)`), then back to "when visible" two frames before the grab [S1][S13] **[V]**. Two things that looked like they should work did not:

- `RenderingServer.render_loop_enabled = false` saved nothing **[V]** (my first try also passed the flag without `=value`, which `screenshot_tool.gd` silently ignores, because it only reads `--key=value` arguments **[V]**; the corrected run still took 32 s). Why: `main.cpp` still calls the renderer's draw step while it has "pending resources for processing", and drawing the viewports is part of that step [S1] **[V]** for the code; that this is what happened in my run is **[G]**.
- The skip only stayed pixel-identical **after** fixing the damage-number stagger at `effects_player.gd:928`. With the wall clock there, fast frames made numbers that landed seconds apart in game time count as "together", so "348" and "BROKEN!" were still on screen in the skipped run (2% of pixels differed) **[V]**. This is a real bug in the game, not just in capture: on a slow PC the stagger will also behave differently **[G]**.

Pitfalls I hit or found:

- **GPU particles mid-burst** are the one thing that may still differ when frames are skipped (that is where the 504 clip pixels were) **[V]**. Golden clips should always use one mode. Stills were unaffected in my test because no burst was alive at the grab **[V]**; a still taken mid-burst may not be **[G]**.
- **Temporal effects** (TAA, FSR2, SSAO/SSIL temporal filters, volumetric fog) remember earlier frames. The project uses none today (`project.godot` and scenes searched) **[V]**. If build item B06 or later picks TAA instead of 4× MSAA, the skip needs a few drawn warm-up frames before the grab **[G]**.
- **Shader cache.** The first run after a fresh checkout or a restart is 10 to 15 s slower (Godot's `shader_cache` 3.5 MB and Mesa's cache 3.6 MB) **[V]**.
- **ALSA noise.** Under `xvfb` Godot prints a block of ALSA errors because there is no sound card; harmless **[V]**. `lib_capture.sh` already filters some of them.
- **Window size.** The project's viewport is 1920×1080 but the window override is 1280×720. `screenshot.sh` forces `--resolution 1920x1080`; Movie Maker uses the window size, so movies come out 1280×720 unless you pass `--resolution` [S1] **[V]**.

**Windows and the GPU, honestly:** nothing on Windows was run. The three Windows routes that keep the desktop clean are: none built into Godot (no hidden window flag exists; minimized stops drawing **[V]**), gdharness's hidden desktop (code read only), or moving the window off screen (guess). WSL2's GPU path for Vulkan is broken on stock Ubuntu 24.04 (no dzn) **[V]/[R]**. Since lavapipe gives the same pixels everywhere and the skip makes it fast enough, I would **not** spend time on the GPU routes now **[G]**.

### 2. Video with sound, and turning it into something AI can read

Movie Maker facts from the 4.8 source and docs **[V]** [S1][S2]:

- `--write-movie <file>` with `.avi` writes MJPEG video plus 16-bit PCM sound; `.png` writes numbered PNGs plus a WAV; `.ogv` writes Theora and Vorbis, **only in editor builds** (the writer lives in `modules/theora/editor/`), which the official export templates are not but the normal `Godot_v4.8-stable` binary is.
- It forces a fixed frame rate (60 unless `--fixed-fps` gives another; the editor's movie button passes `editor/movie_writer/fps`) and replaces the sound driver with a dummy that mixes exactly one frame's worth of sound per frame, so sound and picture stay in step however slow the drawing is.
- Settings: `editor/movie_writer/mix_rate` 48000, `video_quality` 0.75 (MJPEG), `--quit-after N` stops after N frames. At the end it prints a report with render and encode time per frame.

My runs (rehearsal mode, Welt's basic attack, `--rehearse=welt --rehearse-move=basic`, seeded, 30 fps) **[V]**:

| Size | Frames | Wall time | Per frame | File |
|---|---|---|---|---|
| 1920×1080 drawn, written 1280×720 | 240 (8 s) | 61.8 s | about 200 ms GPU-time, 7.5 ms encode | 14 MB |
| 1280×720 (`--resolution 1280x720`) | 90 (3 s) | 16.4 s | 110 ms | 4.9 MB |
| 640×360 | 90 | 11.7 s | 54 ms | 4.2 MB (still written at 1280×720) |

- The basic move is over by about 2.3 s; 90 frames at 30 fps cover it **[V]**.
- **Sound is in the file**: mean −24 dB, peak −7.8 dB **[V]**.
- **Frame strip**: `ffmpeg … fps=2,scale=480:-1,drawtext=…,tile=4x4` makes one 1920×1080 sheet with a time stamp in each cell, in **0.45 s** **[V]**. I looked at it and could follow the attack.
- **Sound as text, not a picture**: `ffmpeg`'s `astats` filter gives loudness every 100 ms in **60 ms** **[V]**. On Welt's basic attack it showed quiet until 1.0 s (−48 dB) and the hit sound at **1.1 s (−22.7 dB)**; the frame strip showed the impact flash in the 1125 ms cell **[V]**. So an AI can check "sound lands on the hit frame" from about 30 lines of text. A drawn waveform under the strip (`showwavespic`) also works but is hard to read at strip size **[V]** (tried, not kept).
- Both are in `24-scratch/movie_to_sheet.sh`.

What this can't do: tell whether the hit *feels* heavy, whether the sound mix is pleasant, or whether 1.1 s is the right moment. It can only say what happened when **[G]**.

### 3. Comparing pictures to golden stills

Once a capture is deterministic, the question changes: on the same renderer any changed pixel is a real change, so the best check is **exact match** and a "fuzzy" tool only adds ways to miss things. Fuzzy tools matter if goldens must survive a renderer change (different Mesa version, a GPU) **[G]**, reasoned from the tests below.

Test: one seeded battle still (`base`) against seven variants **[V]**:

- `same`: a second seeded run.
- `noise_jpeg`, `noise_pm2`: the same picture through JPEG quality 92, or with ±2 random noise per channel (stand-ins for "another renderer").
- `bright6`: whole picture 6% brighter (a lighting change).
- `enemy_shift6`: one enemy moved 6 px.
- `icon_recolor`: one 28×28 action icon recoloured.
- `missing_panel`: the action-button panel gone.

| Case | Exact (pixels changed) | odiff 4.5.1 `--aa` t=0.1 | pixelmatch 8.0.0 t=0.1 | ImageMagick AE, fuzz 3% | SSIM whole / worst 32 px tile | Godot `compute_image_metrics` max / PSNR |
|---|---|---|---|---|---|---|
| same | 0 | 0 | 0 | 0 | 1.000 / 1.000 | 0 / ∞ |
| noise_jpeg | 118,664 (>8) | 7,130 | 7,503 | 135,030 | 0.972 / 0.749 | 88 / 37.7 dB |
| noise_pm2 | 0 (>8) | 0 | 0 | 0 | 0.973 / 0.966 | 2 / 46.4 dB |
| bright6 | 111,082 (>8) | **0** | **0** | 123,580 | 0.998 / 0.986 | 14 / 39.2 dB |
| enemy_shift6 | 12,455 | 3,623 | 5,811 | 13,045 | 0.994 / 0.232 | 215 / 37.9 dB |
| icon_recolor | 559 | **49** | **49** | 515 | 1.000 / 0.918 | 191 / 50.9 dB |
| missing_panel | 104,447 | 22,494 | 95,684 | 104,512 | 0.969 / 0.124 | 210 / 26.2 dB |
| time per compare (1920×1080) | 30 ms (numpy) | about 100 ms | about 500 ms (Node) | about 110 to 200 ms | about 750 ms | 63 ms |

What this shows **[V]**, from the table:

- **No fuzzy score separates "noise" from "broken"** on these cases. JPEG noise scores worse than a moved enemy on every whole-picture number. odiff and pixelmatch at their default threshold **miss a 6% brightness change entirely** and see only 49 of 559 changed icon pixels.
- **SSIM of the whole picture is useless as a gate** (missing panel 0.969, noise 0.973). Its worst 32-pixel tile is better (0.124 for the missing panel) but still overlaps with noise (0.749 vs the icon's 0.918).
- **Godot's own `Image.compute_image_metrics`** (`max`, `mean`, `root_mean_squared`, `peak_snr` [S3]) is the fastest and needs no extra install; `max == 0` is an exact-match test. Its whole-image averages hide small changes like the others.
- ImageMagick 6 on this box has no SSIM metric ("unrecognized metric type") **[V]**. The Debian `python3-skimage` package was broken under Python 3.13; scikit-image 0.26 from pip in a venv worked **[V]**.

Other tools I looked at, not run:

- **GDSnap 0.2** (Godot Asset Library, for Godot 4.4): snapshot testing inside Godot; it keeps baselines out of git and runs with `--headless` [S14] **[R]**. Given finding 1, `--headless` can't draw, so I would not use it as is **[G]**.
- **godot-visual-smoke-test-kit 0.1.3** (PyPI, alpha): a Python runner with per-channel tolerances [S15] **[R]**.
- **NVIDIA FLIP** and **dssim**: perceptual tools I did not install; the table above shows the problem is not the choice of perceptual formula **[G]**.

**Where to keep goldens.** Sizes of one battle still **[V]**:

| Format | 1920×1080 | 960×540 |
|---|---|---|
| PNG (optimised) | 435 KB | 234 KB |
| WebP lossless | 310 KB | 177 KB |
| WebP quality 85 (lossy, not for exact match) | 100 KB | 41 KB |

Twenty goldens at full size are under 9 MB, so size is not the problem. **Content is**: the battle and rehearsal show Welt and other models from the extraction pipeline, which are third-party art. A golden PNG of them is a picture of third-party assets, and the repo may stay public. So I recommend: **keep goldens out of git** (a git-ignored folder such as `.goldens/`, made on demand by `tools/golden.sh update`), with only a small text file in git listing each golden's command, seed, Godot and Mesa version and the image's SHA-256 **[G]**, reasoning from the coordinator's open question and `CLAUDE.md`'s asset rule. The same question applies to `docs/research/captures/`, which several build items (B06, B20 and others) plan to fill [R8] **[V]**: if those captures show third-party characters, they should not be committed while the repo is public **[G]**.

A golden is only valid for the same Godot build, the same Mesa version and the same project settings **[G]**. lavapipe output may also differ between CPUs with different vector instructions **[G]**, not tested (one machine). Record the versions with each golden and remake all goldens when one changes.

### 4. Geometry checks as GdUnit4 tests (no pixels)

I wrote two GdUnit4 test files in the scratch copy (in the patch, under `tests/scratch24/`). They load `battle.tscn` inside a 1920×1080 `SubViewport` with updates disabled, wait until the battle is waiting for a choice, and run one static function, `problems(battle, screen)`, that returns a list of plain-language problems **[V]**:

| Check | How | Catches |
|---|---|---|
| Fighter inside the view | Every enemy and the acting hero: feet and status anchor through `Camera3D.is_position_behind` and `unproject_position`, must land inside the screen | Enemy off screen, camera pointing the wrong way |
| HUD inside the screen | Every visible `Control` under the HUD: `get_global_rect()` inside the screen (1 px slack) | A bar or button pushed off screen |
| Text inside its box | Every `Label`: its rect inside its parent's rect when the parent is not a `Container`; text with clipping or overrun measured with `font.get_multiline_string_size` | Cut-off or spilling text |
| T-pose / frozen rest pose | For skeletons with more than 10 bones: share of bones within 2° of rest > 0.9 | Animation not playing |
| Missing material | Every visible `MeshInstance3D` surface: `get_active_material(i) == null` | Grey default material |

Results **[V]**:

- Clean battle: 0 problems, 110 to 500 ms. Rehearsal (Welt, rehearsal stage): 0 problems, 202 ms. Whole file including Godot start: **3.3 s**.
- Injected breaks, each caught with a clear message: an enemy moved 40 m sideways; a label moved to (1880, 1070); a long label in a 120×40 panel; all `AnimationPlayer`s stopped and bones reset on a visible skeleton; a material removed.
- Things that did not work first time, for whoever builds it: views have no `unit` property (use `battle._units_by_key`); a plain `Label` grows to fit its text, so "too wide" never fires and you must compare with the parent box; checking the T-pose by "largest bone angle" fails because spring and helper bones move, so use the share of bones; GdUnit4 only found two tests in one file in one case, so keep one battle setup per file; rehearsal never "chooses", so wait for the views and 30 frames instead.

What geometry checks can't see: effects covering the pose, wrong colours, a model inside the floor, clipping between characters, ugly but technically on-screen framing **[G]**. Those need pixels (Finding 5) or the owner.

This overlaps with build item B20 (framing test) [R8] and result 11's HUD boxes [R10]: I suggest B20 grows into this one file rather than starting a second.

### 5. Making AI looks cheap

Claude's image cost, from the vision docs [S4] **[V]**: an image costs ⌈width/28⌉ × ⌈height/28⌉ tokens. Claude 4.7 and later models use a "high-resolution" tier (long edge up to 2,576 px, up to 4,784 tokens); older models use the standard tier (1,568 px, 1,568 tokens). The docs list "Claude 4.7 and later" without naming each model, so Sonnet 5.5 and Haiku 5.5 being on the high-res tier is **[G]**, read from that rule. Prices per million input tokens [S5] **[V]**: Haiku 5.5 $0.10 (prompts up to 100,000 tokens), Haiku 4.5 $1, Sonnet 5.5 $2, Opus 5.5 $4.

| What you send | Tokens (high-res tier) | Haiku 5.5 | Sonnet 5.5 | Opus 5.5 |
|---|---|---|---|---|
| Full 1920×1080 still | 2,691 | $0.00027 | $0.0054 | $0.011 |
| Still scaled to 960×540 | 700 | $0.00007 | $0.0014 | $0.0028 |
| 480×270 crop of one area | 180 | $0.00002 | $0.00036 | $0.0007 |
| 16-frame sheet, 1920×1080 (480 px cells) | 2,691 (168 per frame) | $0.00027 | $0.0054 | $0.011 |
| 30-line loudness list (text) | about 300 **[G]** | tiny | tiny | tiny |

(Image tokens only; the prompt and answer add to it.)

So money is not the issue: a hundred looks with Sonnet is about 50 cents **[G]** from the table. The real costs are:

- **Context.** Every image stays in the conversation and is re-read each turn. That is why the review belongs in the `visual-qa` subagent, which throws its context away, and not in the main session **[G]**.
- **Detail.** At 960×540 I could still read the damage numbers and turn order in the battle still (I looked at it) **[V]**. 480 px sheet cells are enough to follow a move, not to read small HUD text **[V]**. So: 960 px for stills, one 16-cell sheet per move, and a full-size crop only of the area in question.
- **Which model.** I did not test Haiku against Sonnet on "find the broken thing" **[G]**. Since Haiku 5.5 is 20× cheaper and the geometry tests catch the most common breaks for free, I suggest a short trial: ten known-broken stills (made with the injected breaks of Finding 4 plus the variants of Finding 3) shown to `visual-qa` on Haiku and on Sonnet, and keep the cheaper one if it finds the same breaks. Then make the agent file and `BUILD-ORDER.md` agree.

### 6. How far AI checks go before the owner must play

| Question | Who answers it | How |
|---|---|---|
| Is anything off screen, out of its box, in T-pose, missing a material? | Test, no AI | Geometry checks, 3 s |
| Did anything change at all since the last good state? | Test, no AI | Exact golden match, under 0.1 s per compare |
| Did the change I meant to make show up, and nothing else? | Test plus AI | Diff box from `imgdiff.py`, then a crop of that box to `visual-qa` |
| Does it look broken (inside the floor, effects hiding the pose, wrong colour)? | AI | 960 px still or 16-cell sheet |
| Does the sound land on the hit frame? | AI, from text | Loudness list next to the sheet |
| Does it feel good: weight, timing, hit-stop, easing, camera, mix? | **Owner, by playing** | Nothing above can say this **[G]** |

This matches the `visual-qa` agent's own rule ("I cannot judge timing, hit-stop, easing, camera feel or sound sync") [R7] **[V]**.

---

## Options

| Option | Gives | Cost | Risk |
|---|---|---|---|
| **A. Seed + game clock + skip lead-in** (patch in `24-scratch/`) | Stills about 8 s instead of about 40 s; clips about 28 s instead of about 50 s; same pixels every run | About 2 h to bring in, test and document | Touches the screenshot tool and two lines of `effects_player.gd`. Particle bursts in clips may differ slightly between skip and full draw |
| **B. Geometry checks in GdUnit4** | Five kinds of "broken" caught in 3 s with no picture and no AI, runnable in `verify.sh` | 2 to 3 h (B20's framing test is part of it) | Only sees what it measures |
| **C. Exact-match goldens, kept out of git** | Any visual change on the same renderer is caught; a diff box shows where | Half a day for `tools/golden.sh` and the first goldens | Goldens break on a Godot or Mesa update (remake them); third-party art stays out of git |
| **D. Movie Maker per move, with sheet and loudness list** | Sound in the file; one picture and one text for AI per move; a video for the owner | 2 to 3 h for `tools/capture_move.sh` | 16 s per move at 720p; MJPEG AVI files are big (keep in temp) |
| E. Perceptual diff (odiff) as the gate | Survives small renderer noise | 1 h | Missed a 6% brightness change and most of a changed icon in my test |
| F. WSL2 GPU (dzn) | Faster drawing | Unknown; stock Ubuntu 24.04 has no dzn | Different pixels from lavapipe, so two sets of goldens; reported driver problems |
| G. Windows hidden desktop (gdharness) | GPU speed, nothing on screen | A day to try; adds an addon, autoload and MCP config | Not run; Windows-only; more moving parts |
| H. godot-mcp-runtime live looks (result 08) | 1 s stills while the game runs | 1 day trial | Can't start rehearsal; real time on lavapipe is about 2 fps. Parked in the build order |

## Recommendation

**Do A, then B, then D, then C. Skip E to H for now.**

Why: A makes every later check repeatable and five times faster without touching the renderer, and it fixes a real stagger bug on the way. B catches the commonest breaks with no picture at all. D gives the owner and AI the one thing stills can't (motion and sound) for 16 s per move. C is worth it once the look settles; before that, goldens would be remade after every look change. The GPU routes trade a working, identical-everywhere setup for speed you no longer need after A.

**What to do first, and how long:**

1. **(2 h) Bring in option A.** From `24-scratch/24-lab.patch`, take the `screenshot_tool.gd` part (`--seed=<n>`, fixed particle seeds on every particle node added, and the scratch flag `--skip-vp=1`, worth renaming to `--skip-lead-in=1`, which disables the main viewport's updates until 2 frames before the grab; in clip mode it draws only the kept frames, and `--skip-vp=lead` skips only the lead-in) and the two `effects_player.gd` lines (shader `t` and the number stagger on game time). Leave out the `T24` timing prints. Make `screenshot.sh` pass `--fixed-fps 30 --seed=1` by default, `chmod +x tools/capture_clip.sh` in git, and correct the timing and "deterministic" lines in `docs/testing.md`. Check: two runs of the same still give 0 differing pixels with `24-scratch/imgdiff.py`, and the skipped still equals the full draw.
2. **(2 to 3 h) Option B** as one test file, `tests/visual/test_battle_geometry.gd`, built from `tests/scratch24/`, with the HUD boxes and framing limits of result 11 as data. This can be build item B20.
3. **(2 to 3 h) Option D**: `tools/capture_move.sh <hero> <move> <out_prefix>` = Movie Maker at 1280×720, 90 frames, seeded, then `movie_to_sheet.sh`.
4. **(Half a day) Option C** when the look is decided: `tools/golden.sh check|update <name>`, goldens in a git-ignored folder, versions recorded.
5. **(1 h) The Haiku-vs-Sonnet trial** of Finding 5.

**The `tools/` command set I would end with:**

| Command | Does | Time (this machine) |
|---|---|---|
| `tools/screenshot.sh <out.png> [scene] [frames] [--autoplay=n] [--seed=n]` | One deterministic still, lead-in not drawn | about 8 s |
| `tools/capture_clip.sh <sheet.png> [action] [cells]` | Deterministic 16-cell sheet of one action | about 28 s |
| `tools/capture_move.sh <hero> <move> <prefix>` (new) | Rehearsal move: `.avi` with sound, `_sheet.png`, `_audio.txt` | about 17 s |
| `tools/test.sh res://tests/visual` | Geometry checks | about 3 s |
| `tools/golden.sh check <name>` / `update <name>` (new) | Capture plus exact compare; on a mismatch, a mask PNG and the changed box | capture time + under 0.1 s |
| `tools/look.sh <png> [x y w h]` (new) | Scale to 960 px or crop a box, for `visual-qa` | under 1 s |

On the owner's PC the capture times will differ; `docs/testing.md` says about 50 s and 80 s today there [R4], so expect roughly a fifth of that after A **[G]**.

## What I could not check, and a critical look at this report

- **Nothing ran on Windows or WSL2.** Every timing is from a 4-core cloud Linux box without a GPU. The gdharness hidden desktop, the off-screen window and dzn are from code and reports only.
- **One machine, one Mesa version.** Whether lavapipe gives the same pixels on the owner's CPU as here is a guess; that is why goldens should be made on the machine that checks them.
- **Skipping drawn frames** was proven pixel-identical for one battle still (twice) and nearly identical for one clip. A still taken during a particle burst, or after a future temporal effect, may differ. Keep a "full draw" switch for doubtful cases.
- **The patch is a prototype.** It adds a `node_added` hook for every node in the tree while capturing; fine for captures, not something to leave on in play.
- **AI review quality** was not measured; the cost table is arithmetic from the docs. Haiku 5.5 and Sonnet 5.5 being on the high-resolution image tier is read from "Claude 4.7 and later", not stated per model.
- **Movie sound determinism** was not checked twice; the music-ducking wall-clock reads in `audio_hub.gd` will likely make two movies' sound differ slightly **[G]**.
- **Omissions I chose:** I did not test NVIDIA FLIP, dssim, GDSnap or the PyPI smoke-test kit; the diff table shows exact match is the right gate for a deterministic renderer, so a better fuzzy formula would not change the recommendation. I did not test OGV movies (Theora), since AVI plus `ffmpeg` already gives both outputs.
- **Did I miss something already solved?** I checked `docs/testing.md`, `tools/`, `.claude/agents/visual-qa.md`, results 08, 11, 13 and `BUILD-ORDER.md`. Nothing there seeds the captures or skips lead-in frames.

## Files next to this report

`docs/research/results/24-scratch/` (has a `.gdignore`, so Godot skips it):

- `24-lab.patch`: the scratch changes against commit `5069d6d`, including temporary `T24` timing prints (`screenshot_tool.gd`, `effects_player.gd`, `tests/scratch24/`). Applies cleanly to `a5342ab` (`git apply --check`).
- `imgdiff.py`: exact compare, mask and changed box.
- `ssim_tiles.py`: SSIM whole and worst tile (scikit-image).
- `compare_metrics.gd`: Godot's own `compute_image_metrics` from the command line.
- `movie_to_sheet.sh`: Movie Maker AVI to a 16-cell sheet plus a loudness list.

No screenshots, movies or other pictures of game assets are committed.

## Sources

Repo files (read at `5069d6d` and `a5342ab`, 2026-12-14):

- [R1] `tools/lib_capture.sh`, `tools/godot.sh`
- [R2] `tools/screenshot.sh`, `game/boot/screenshot_tool.gd`
- [R3] `tools/capture_clip.sh` (git mode `100644`)
- [R4] `docs/testing.md`, section "Visual capture"
- [R5] `game/battle/effects_player.gd`, `game/battle/placeholder_motion.gd`, `game/audio/audio_hub.gd`, `game/battle/battle.gd`, `game/ui/menu_backdrop.gd`, `project.godot`
- [R6] `docs/research/results/08-godot-mcp-and-tooling.md`
- [R7] `.claude/agents/visual-qa.md`
- [R8] `docs/research/BUILD-ORDER.md`
- [R9] `docs/research/results/13-animation-quality-and-retargeting.md`
- [R10] `docs/research/results/11-camera-direction-turn-based.md`

Outside sources (all read 2026-12-14):

- [S1] Godot 4.8-stable source, tag `4.8-stable` (tarball checksum matched): `main/main.cpp`, `servers/movie_writer/movie_writer.cpp`, `servers/movie_writer/movie_writer_pngwav.cpp`, `modules/jpg/movie_writer_mjpeg.cpp`, `modules/theora/editor/movie_writer_ogv.cpp`, `servers/display/display_server_headless.h`, `platform/windows/display_server_windows.cpp`. https://github.com/godotengine/godot/tree/4.8-stable
- [S2] Godot docs, "Creating movies". https://docs.godotengine.org/en/stable/tutorials/animation/creating_movies.html
- [S3] Godot class reference, `Image.compute_image_metrics` (`doc/classes/Image.xml` in [S1]). https://docs.godotengine.org/en/stable/classes/class_image.html
- [S4] Claude docs, Vision (image token formula, tiers, limits). https://platform.claude.com/docs/en/build-with-claude/vision
- [S5] Claude docs, Pricing. https://platform.claude.com/docs/en/about-claude/pricing
- [S6] odiff 4.5.1 (npm `odiff-bin`, `--help` of the bundled Linux binary run locally). https://github.com/dmtrKovalenko/odiff
- [S7] pixelmatch 8.0.0 (npm, run locally). https://github.com/mapbox/pixelmatch
- [S8] scikit-image 0.26 `structural_similarity` (pip, run locally). https://scikit-image.org/docs/stable/api/skimage.metrics.html
- [S9] Godot class reference, `GPUParticles3D` (`seed`, `use_fixed_seed`). https://docs.godotengine.org/en/stable/classes/class_gpuparticles3d.html
- [S10] NVIDIA developer forum, "Vulkan Fails to Detect NVIDIA GPU on WSL2 Ubuntu 24.04 - dzn Driver Files Missing". https://forums.developer.nvidia.com/t/vulkan-fails-to-detect-nvidia-gpu-on-wsl2-ubuntu-24-04-dzn-driver-files-missing-tested-on-multiple-systems/342142
- [S11] Mesa issue 7255, "Dozen: Unable to create D3D12 Device on WSL2". https://gitlab.freedesktop.org/mesa/mesa/-/issues/7255
- [S12] gdharness 1.4.34 (npm package, `build/keeper.js` read). https://www.npmjs.com/package/gdharness
- [S13] Godot class reference, `RenderingServer.viewport_set_update_mode`. https://docs.godotengine.org/en/stable/classes/class_renderingserver.html
- [S14] GDSnap 0.2, Godot Asset Library. https://godotengine.org/asset-library/asset/4018
- [S15] godot-visual-smoke-test-kit, PyPI. https://pypi.org/project/godot-visual-smoke-test-kit/
- [S16] Godot 4.8-stable downloads and `SHA512-SUMS.txt`. https://github.com/godotengine/godot/releases/tag/4.8-stable

# F04: screen effects in cinematics

Research date: 2026-12-23. Every web page in the source list was opened on that date (some through a stored copy, as the list says). Every test was run on that date: repo files from `main` at commit `d77c3d5`, Star Rail's battle data from TurnBasedGameData commit `9e0b4bda` (game version 4.8.0, 2026-12-23), and the official Godot 4.8-stable Linux build (`4.8.stable.official.6b1d9928d`) in a throwaway project outside the repo, drawn with the Compatibility renderer on a software graphics driver (Mesa llvmpipe under a virtual screen). Nothing in the game, its tools or its content was changed.

All frame counts are at **60 frames per second** unless a line says "at 30". 1 frame = 1/60 second. Our `feedback.tres` counts at 30, so its numbers are doubled here (its 2-frame impact frame is 4 frames at 60).

## 1. Read this first

1. **The answer:** stack screen effects in a fixed order around the contact frame: the colour drain and the dim are already up before the hit (and in an ultimate the radial blur and colour split start 5 to 22 frames early too), then the impact frame (or one big flash) covers the contact frame and the next 1 to 3 frames, then the radial blur and the speed lines run for about 9 frames (30 to 40 in an ultimate) while the hit-stop holds, then the enemies play slowed for about 1 second while the dim eases back over about 1 second. Only one big flash may start in any 20 frames, counted from the start of one flash to the start of the next.
2. **How sure:** sure about Star Rail's timing for radial blur, dimming and slow motion, because I read it for 89 heroes in the game's own data, plus four ultimate timelines. Sure about the safety limits, which come from the W3C, the ITU, Ofcom and Microsoft's Xbox guideline. Sure that the shader sketch works in Godot 4.8, because I rendered it. Not sure about impact frame and cut-in lengths: no studio has published frame counts, so those come from our own earlier reports and are a judgement.
3. **Try this first:** add a **radial blur** (a zoom-style smear that pulls the picture toward one point) to Welt's basic attack: on at the contact frame for 9 frames, centred on the target, 8 taps (samples along the smear). This copies Star Rail's own Welt basic exactly. The shader is `F04-scripts/godot_test/f04_screen.gdshader`; it has been rendered in Godot 4.8 but not watched in battle.

**How to read the marks**

- **verified**: I read the original source, or I ran the test myself (tests T1 to T5, section 7).
- **reported**: somebody else says so, including the project's own earlier reports when I did not redo their work.
- **guess**: my judgement. Test it before you trust it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Screen effect | Anything that changes the whole picture, not one character: a flash, a dim, a blur, a colour change, lines drawn over everything. |
| Contact frame | The frame where the hit lands. Frame 0 in every timing below. Negative frames come before it. |
| Hit-stop | A short freeze of the attacker and target on contact, so the hit reads as solid. Ours: light 6, heavy 12, crit 16, kill 20, ultimate 16 frames. |
| Impact frame | One to a few frames where the picture turns into flat ink: black fighters on white paper with radial lines, or the negative of the picture. It comes from TV anime. We already have one (`impact_frame.gd`). |
| Speed lines | Thin lines that point at the hit or run along a fast movement. Japanese manga calls the pointing kind 集中線 (shūchūsen, "focus lines"). |
| Radial blur | The picture smeared along lines that run out from one point, like a fast zoom. Star Rail calls it `RadialBlurEffect`. |
| Dim | The whole scene turned darker so the hero and the hit stand out. Star Rail calls it `GlobalMainIntensityEffect`: 1 = normal, 0.3 = 30 % brightness. |
| Colour drain | The picture turned grey (or grey with one colour, like blood red) outside the hero. Star Rail does it with a colour table called a LUT (look-up table) that spreads out in a circle. |
| Cut-in | A panel that slides in over the battle, usually the hero's face or a splash picture, before an ultimate. |
| White-out | The whole screen fading to white, usually to hide a cut between two shots. |
| Flash (safety sense) | A rise and fall in brightness of the screen, or of a large part of it. Three or more a second can cause seizures in some people. |
| Screen-reading shader | A small GPU program that reads the picture already drawn and changes it. In Godot it reads `hint_screen_texture`. |
| Stencil | A per-pixel mark the GPU can write and test, used by our impact frame to keep the fighters black while the paper fills the rest. Experimental in Godot 4.8. |

### 2.2 What Star Rail does (measured from its game data)

I read the ability files of 89 playable heroes (every `Avatar_<Name>_00_Ability.json` without an extra underscore in the name) and listed every screen-effect step and every damage step of the basic attack (`Skill01`), the skill (`Skill02`) and the ultimate (`Skill03`), on the clock the files use: the share of the skill's animation played (0 to 1). For six heroes we have the clips in the repo, so I turned that share into frames. Script `f04_tbgd.py`, numbers `data/stats.json` and `data/frames.txt`. **verified** for all of 2.2 unless a line says otherwise.

**Radial blur is the most used screen effect, and it is for basics and skills, not ultimates.**

| Move | Heroes with that move | Use radial blur | Use a dim | Use enemy slow motion |
|---|---|---|---|---|
| Basic | 86 | 58 (67 %) | 2 | 4 |
| Skill | 54 | 31 (57 %) | 35 (65 %) | 8 |
| Ultimate | 58 | 3 (5 %) | 24 (41 %) | 24 (41 %) |

The ultimates' blur and colour work live in each hero's hand-made Unity timeline instead, not in the ability file. So "ultimates rarely blur" means only that the shared ability logic rarely does. The repo has four of those timelines, decoded by the B01 research (`docs/research/results/hsr-ult-timing/`); see "Ultimate timelines" below. **verified**.

**Where the blur sits.** Of 67 basic-attack blurs, 42 start and end *before* the hit, on the dash or lunge toward the target; 22 start on the contact frame or cover it; 3 come after. So two-thirds of Star Rail's basic blurs sell **travel**, one-third sell the **hit**.

| Hero, basic (clip length) | Blur in frames | Hit frames |
|---|---|---|
| Welt (150) | 79 to 88 (9 frames), on the hit, 8 taps | 79 |
| Archer (172) | 0 to 7, on the step in | 21, 48 |
| Saber (163) | 13 to 20, on the lunge | 36 |
| Phainon (135) | 5 to 16 on the dash, then 23 for 0.2 s (12 frames) on the hit | 23 |

Across all basics: blur on for a median of **0.062 of the clip** (about 9 frames on a 150-frame basic), or a timed **0.12 s** median (7 frames) when the step gives seconds (range 0.05 to 0.3 s). Taps per blur: 4 in half of the uses, then 8, 3, 2, 10. Strength (`BlurRadius`): 1 in 70 %, 0.8 in 28 %. Clear centre (`BlurStart`): 0.1 of the screen in most uses, so the point of the hit stays sharp. 27 blur steps are marked `HiendOnly: true` (high graphics settings only), so Star Rail treats the blur as optional polish.

**Dims.** Skills dim to a median **0.3** of normal brightness (range 0.1 to 0.7), fading down over a median **0.25 s** (15 frames), usually from the first frame of the skill, and come back over 0.2 to 1 s (median 0.3 s) just after the last hit. Ultimates dim to a median **0.3** (range 0.1 to 1), down in 0.2 s, back over a median **1.0 s**. Welt's skill: dim to 0.3 over 0.35 s from frame 12, hits 62 and 67, back over 0.2 s at frame 128. Saber's ultimate: dim to 0.15 in 0.2 s at frame 0, back over 1 s at the end.

**Slow motion on the last hit.** In 24 of 58 ultimates the enemies play slowed on the clock of the last hit (median offset 0.0): speed **0.2** (Welt 0.2 for 1 s real time, Archer 0.25 for 0.6 s). Result 12 found the median across all uses is 0.2 for 1.0 s. **verified**.

**Colour drain.** Only four heroes do it in the ability data (Acheron, Evanescia, Feixiao, Phainon). Acheron's ultimate loads a custom colour table (`Acheron_Ultra_LUT`) at full strength and spreads it with a growing radius (`StartRadiusBegin` 0.2 to `StartRadiusEnd` 1, edge softness -0.48, a 0.05 s change in her field version). So a drain is a **circle wipe**, not a cut. **verified** (the step and its numbers), **reported** (what the LUT looks like: red, black and white in her ultimate, from players' videos I did not watch).

**Ultimate timelines (four heroes).** I listed every screen-effect clip in the four decoded timelines with `f04_ult_post.py` (output `data/ult_post.txt`). They hold start and end times and fade lengths, not strengths. The tracks used are radial blur (all 4), chromatic aberration, the same thing as our colour split (all 4), vignette (all 4), speed lines (3), camera shake (2), colour grading (2), lens distortion (Welt). **verified**. Placed against the ultimate's damage steps from the ability file (frame = share of the clip × clip length, which assumes the `Skill03` state is the whole timeline: **guess**):

| Hero (timeline length) | Last blow | Screen clips around it |
|---|---|---|
| Mydei (482) | 374 | radial blur 352 to 392, colour split 352 to 390, colour grading 357 to 398; all start 17 to 22 frames before the blow and end 16 to 24 after |
| Welt (480) | 437 | radial blur 428 to 459: on 9 frames before the blow, 31 frames long |
| Archer (488) | barrage 342 to 392, last 417 | radial blur, colour split, vignette and camera shake all start at 335 to 337, 5 to 7 frames before the first barrage hit; blur lasts to 457, colour split to the end |
| Saber (428) | 291 | radial blur, colour split and vignette run the whole timeline (their strength curves are not in the decode) |

So in an ultimate the screen pack for the big blow **starts before the blow** (5 to 22 frames) and **holds for about 30 to 40 frames after it** (longer for a barrage), and the blur, colour split and grading start together. The opening also has its own pack: Archer's radial blur 0 to 133 with speed lines 52 to 117, Welt's blur 30 to 92 and colour grading 72 to 259 during the build-up. **verified** (timeline times), **guess** (frames of the blows).

**Screen overlays.** Only three named full-screen overlay prefabs appear (`Screen_Joy`, `Screen_SpecialEffct_1506`, `Screen_SpecialEffct_1510`), on Himeko Nova, Silver Wolf 999 and Nihilux. A full-screen picture laid over the battle is rare. **verified**.

### 2.3 What our game already has (read in the code)

| Piece | Where | What it does | Numbers |
|---|---|---|---|
| Impact frame | `game/battle/impact_frame.gd`, `impact_ink.gdshader`, `impact_paper.gdshader` | Fighters flat ink (stencil), everything else paper with 110 radial lines | 2 frames at 30 = **4 at 60**; on crit, kill, ultimate finisher |
| Body flash | `feedback.tres` | Target body white | crit: hold 4, fade 8 at 60 |
| Screen white flash | `effects_player.gd` `_flash_screen` | White `ColorRect` on canvas layer 5 | crit 0.5 alpha for 0.12 s |
| Speed lines | `vfx_overlay.gdshader` `_lines_pulse` | Radial lines over everything | hits: 70 lines, alpha 0.3, 0.18 s; ultimate: 80 lines, 0.5 |
| Ultimate dim | `vfx_overlay.gdshader` | Dark vignette with a clear circle on the hero | `ult_dim_color` alpha 0.72, in 0.22 s, hold 0.75 s |
| Colour split and white-out | `screen_fx.gd`, `screen_split.gdshader` | Red/green/blue split of the picture, white fade | Welt's dive: split 1.3 s; white in 12, hold 12, out 3 frames |
| Flash gate | `flash_limiter.gd` | One big flash at a time; the next may start 0.34 s after the last one **ended**; flashes off setting | `SAFE_GAP` 0.34 s, softened flash at most 0.5 |
| Radial blur | none | not built | |
| Colour drain | none | not built | |

**verified** (all read in the repo at `d77c3d5`).

### 2.4 Frame-by-frame order

Nobody publishes an impact frame's frame order. I searched English and Japanese sources (TV anime writing, the Princess Connect! Re:Dive cut-in talk at CEDEC 2020, Arc System Works' Unreal interview); none gives frame counts for impact frames, speed lines or flashes. Result 10 found the same on 2026-12-14. **verified** (not found). So the order below joins three things: Star Rail's measured steps (2.2), our own built pieces (2.3), and the safety limits (2.5).

| Layer | Starts | Lasts | Why there |
|---|---|---|---|
| 1. Dim or colour drain | before the move or at its first frame | until 0.3 to 1 s after the last hit | Star Rail dims from frame 0 of skills and ultimates (2.2). A slow change is not a flash. **verified** (Star Rail), **guess** (drain same as dim) |
| 2. Cut-in | before the first hit, never during a hit | about 2 s (Princess Connect, reported); Welt's splash card 1.95 s | A cut-in covers the hero; hiding a hit behind it wastes the hit. **reported** / **guess** |
| 3. Travel blur | on the dash or lunge, ending by the hit | 7 to 11 frames | 42 of 67 Star Rail basic blurs (2.2). **verified** |
| 4. Hit-stop | contact frame 0 | 6 to 20 frames by tier | Ours, already tuned (result 10). **verified** |
| 5. Impact frame **or** one big flash | contact frame 0 | 2 to 4 frames | Inside the hit-stop, so it costs no time. One of the two, not both (they are both big flashes). **guess** (length), **verified** (our gate makes it one) |
| 6. Hit blur and speed lines | the frame after the impact frame, or frame 0 when there is none | about 9 frames (blur), 11 frames (lines, our 0.18 s) | Welt's basic blur is 9 frames from the hit (2.2). Lines are hidden while the paper shows, so they start after it. **verified** (Star Rail, our code) |
| 7. Body flash on the target | after the impact frame | hold 4, fade 8 | Ours. **verified** |
| 7b. Ultimate's big-blow pack: radial blur, colour split, grading together | 5 to 22 frames before the big blow | 30 to 40 frames after it | Mydei, Welt and Archer's timelines (2.2). Starting early makes the blow land into a picture that is already moving. **verified** (timelines), **guess** (blow frames) |
| 8. Enemy slow motion | last hit of an ultimate | 0.2 speed for about 60 frames real time | Star Rail, 24 ultimates. **verified** |
| 9. Dim back, HUD back | after the last hit | dim back over 0.2 s (skill) to 1 s (ultimate) | Star Rail medians. **verified** |

### 2.5 Safety limits on flashing

| Source | What counts as a flash | Too much | Notes |
|---|---|---|---|
| WCAG 2.2, rule 2.3.1 (W3C) | a rise and a fall of at least 0.1 in relative brightness, darker side below 0.8; or any change to or from saturated red (red is 80 % or more of red + green + blue) | more than 3 flashes in any 1 second, over more than 25 % of a 10° field of view (a 341 × 256 box on a 1024 × 768 screen) | **verified** |
| ITU-R BT.1702-3 (2023, TV) | a rise and fall of 20 cd/m² or more with the darker side below 160 cd/m² | more than 3 flashes (6 changes) in 1 s over more than 25 % of the screen; flashes whose leading edges are **334 ms (about 20 frames) apart at 60 Hz** are fine; single, double or triple isolated flashes are fine; any saturated-red change is a risk; flashing for more than 5 s may be a risk even when it passes | **verified** |
| Ofcom guidance (UK TV) | same as ITU | same; also stripes: more than 5 dark and light pairs over 40 % of the screen if still, 25 % if they move, flash or reverse | **verified** |
| Xbox guideline 118 (Microsoft) | 10 % brightness change, darker side below 0.8; red as WCAG | about 3 a second, about **20 %** of the screen; long low-level flashing can still fail; stripes with more than 10 % contrast over about 20 % of the screen fail; test with the Harding test | **verified** (archived page) |

What this means for us (**guess**, applying TV and web rules to a game, which is what Microsoft asks):

- Count **leading edges** (the start of each flash). Two big flashes need at least **20 frames** between their starts. Our gate waits 0.34 s (about 20 frames) after the *end* of the last flash, so starts are always more than 20 frames apart. It passes. **verified** (code read), **guess** (that this is enough).
- An impact frame is one flash (paper up, paper down). A white-out is one flash. A screen white flash is one flash. A red tint over most of the screen is a red flash even when it is dark.
- The impact paper's 110 lines cover **27 % of the screen** with full black and white contrast (script `paper_lines_cover.py`). That is a stripe pattern over the 20 % to 25 % line. It shows for only 4 frames, and the TV rules are about patterns that stay or move, so it probably passes, but it is the one place we sit on the line. **verified** (27 %), **guess** (risk).
- Star Rail itself drew complaints that Seele's ultimate flashes hurt players' eyes, and HoYoverse said it would add a settings option (reported in the F01 report, from GamesRadar). So the risk is real even in a game built by a large studio.
- Speed lines that flicker: our `vfx_overlay` lines switch on and off 24 times a second. Measured in Godot, they change only **2 % to 6 %** of the screen per frame, well under 20 % (test T2). **verified**.

## 3. Godot 4.8 shader approaches

| Effect | Best way in Godot 4.8 | Why | Mark |
|---|---|---|---|
| Radial blur, colour drain, dim, invert, tint | **One** screen-reading `canvas_item` shader on a full-screen `ColorRect` on a `CanvasLayer`, with all of them in one pass in a fixed order (blur, drain, dim, invert, tint) | It reads the finished picture after tone mapping, so colours behave. Rendered and checked (T1). | **verified** |
| Two screen-reading effects at once | Put them on **different `CanvasLayer`s**, or put a `BackBufferCopy` before the second | In one layer, the second shader reads the picture from before the first, so the first one vanishes. Godot's docs say so and test T3 shows it. | **verified** |
| Impact frame (ink on paper) | Keep ours: stencil ink overlay on the fighters plus a full-screen paper quad in 3D | A screen-reading threshold turns pale characters white (result 09). Stencil is experimental in 4.8 (result 29). | **reported** |
| Effects before tone mapping (`CompositorEffect`) | Do not use for these | It runs before glow and tone mapping, and result 09's inversion test broke bright colours. Also experimental. | **reported** |
| Dim | Either lower the lights (result 09's `LightingPreset` plan) or `dim` in the one pass | Star Rail lowers the scene's own light (`GlobalMainIntensity`). The pass is the cheap way. | **verified** (Star Rail), **guess** (choice) |
| Speed lines | Keep `vfx_overlay` (a drawn overlay, no screen read) | Cheap and already safe (T2). | **verified** |
| Effects on game time | Drive every effect from game time, like the impact frame does | Then slow motion and pause stretch them with the hit-stop. | **verified** (our code) |

Layer order today (canvas layers, low to high): 3D world with the impact paper, HUD (1), colour split (3), white screen flash (5), ultimate cut-in overlays (4 to 7), white-out (9). The colour split on layer 3 reads the screen **with the HUD in it**, so it splits the HUD too (`screen_fx.gd` says it sits over the world and the HUD). That is fine in ultimates, where the HUD is hidden, as Star Rail hides it in 98 of 98 ultimates (result 12). **verified** (code), **guess** (that it only matters outside ultimates).

The tested shader (`f04_screen.gdshader`) is 40 lines. Its uniforms take Star Rail's own numbers: `blur` (length), `blur_start` (clear centre, 0.1), `blur_feather` (0.2), `samples` (4 to 10), `drain`, `drain_radius` (animate it for the circle wipe), `drain_tint`, `dim` (0.1 to 1), `invert`, `flash` (colour and strength). With 8 taps and a blur length of 0.18 the smear shows **visible steps** (T1); keep the length at 0.1 or less with 8 taps, or use more taps. **verified**.

## 4. Rules table

| # | Rule (an instruction) | Numbers (60 fps) | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|---|
| S1 | Never let two big flashes start less than 20 frames apart. Big = impact frame, white flash, white-out, a burst over 20 % of the screen, any saturated-red tint over 20 % of the screen. | ≥ 20 frames between starts; never more than 3 in 60 frames | all | `flash_check_frames.py <frames folder>` on a recording; FAIL lines | ITU-R BT.1702, WCAG 2.3.1, Xbox 118 | verified |
| S2 | Send every big flash through `FlashLimiter`, and give the ultimate's room to its **last** hit only. | one gate, `SAFE_GAP` 0.34 s | all | read the code path; `flash_check_frames.py` | our code | verified |
| S3 | Every big flash, impact frame and flickering line must switch off with the flashes setting, and a softened flash stays at 0.5 or less. | `SAFE_SOFT` 0.5 | all | turn the setting off and record | our code, Xbox 118 | verified |
| S4 | Never flash on every hit of a multi-hit move. Flash the last hit, or the first and the last if they are 20+ frames apart. | Archer's ultimate hits every 3 to 4 frames: one flash only | multi-hit skills, ultimates | count flashes in the cue list | S1 applied | guess |
| S5 | Keep high-contrast stripes (speed lines, paper lines) under 25 % of the screen, or show them for 4 frames or less. | 27 % today for 4 frames | impact frame, line overlays | `paper_lines_cover.py`; eye | Ofcom, Xbox 118 | verified (27 %), guess (limit) |
| S6 | Avoid a saturated-red full-screen tint. Use a dark red with green and blue in it (red under 80 % of the sum), or keep it under 20 % of the screen. | R/(R+G+B) < 0.8 | blood or rage looks | `flash_check_frames.py` red column | WCAG, Xbox 118 | verified |
| D1 | Start a dim at the move's first frame and fade it down, never cut it. | to 0.3 (0.1 to 0.7) over 12 to 15 frames | skills, ultimates | eye; dim value in the cue | Star Rail, 35 skills, 24 ultimates | verified |
| D2 | Bring the dim back after the last hit, slower for ultimates. | skills back over 12 to 18 frames from the last hit; ultimates over 60 frames | skills, ultimates | eye | Star Rail medians 0.3 s and 1.0 s | verified |
| D3 | Drain colour with a circle that grows out from (or closes in on) the hero, not a cut. | wipe over 3 to 12 frames | ultimates only | eye | Acheron's LUT radius 0.2 → 1 in 0.05 s | verified (step), guess (frames) |
| B1 | Put a radial blur on fast travel: the dash, lunge or teleport toward the target, ending by the hit. | 7 to 11 frames | basics, skills with a dash | eye; cue times | 42 of 67 Star Rail basic blurs | verified |
| B2 | Put a radial blur on the hit itself for heavier basics and skills, centred on the target, starting on frame 0 or the frame after the impact frame. | 9 frames (Welt); 7 to 12 | basics, skills | eye | Welt, Phainon basics | verified |
| B3 | Keep the hit point sharp: no blur inside a tenth of the screen around the centre, full blur from 0.3 out. | `blur_start` 0.1, `blur_feather` 0.2 | all blurs | eye | Star Rail's usual BlurStart and BlurFeather | verified |
| B4 | Use 4 to 8 taps; with 8 taps keep the length at 0.1 of the distance or less. | 4 (half of uses), 8 | all blurs | eye: look for stepped copies | Star Rail counts; test T1 | verified |
| B5 | Make blur optional on a low graphics setting. | | all blurs | setting off | Star Rail `HiendOnly` | verified |
| I1 | Show an impact frame inside the hit-stop, on the contact frame, never on light hits. | 4 frames (our 2 at 30) | crit, kill, ultimate finisher | `--rehearse` and eye | ours, result 10 | verified (ours), guess (length) |
| I2 | While the impact frame shows, hide the dim, the lines and the cut-in layers; start the lines and the hit blur on the frame after it ends. | frames 0 to 3 paper, lines from 4 | crit, kill, finisher | eye | our `set_screen_layers_off` | verified |
| I3 | Use an impact frame **or** a white screen flash on a hit, never both. | | crit, kill, finisher | read the cue list | S1, our gate | guess |
| L1 | Speed lines last about 11 frames and fade out; they start at the hit or just after the impact frame. | 0.18 s; alpha 0.3 hit, 0.5 ultimate | heavy, crit, ultimate | eye | our `vfx.tres` | verified |
| C1 | Show a cut-in before the first hit and finish it before the hit; dim the battle under it. | about 2 s (Welt's splash 1.95 s) | ultimates | cue list: cut-in end < first hit | Princess Connect talk (reported), our Welt | reported |
| C2 | Hide the HUD for the whole cinematic and bring it back after the last hit. | | ultimates | eye | Star Rail 98 of 98 | verified (result 12) |
| U1 | On an ultimate's big blow, start radial blur and colour split together a little **before** the blow and hold them after it. Keep any big flash on the blow itself. | start 5 to 22 frames before; hold 30 to 40 frames after | ultimates | cue list: blur start < blow < blur end | Star Rail timelines of Mydei, Welt, Archer | verified (timelines), guess (blow frames) |
| T1 | Slow only the enemies on the ultimate's last hit. | 0.2 speed for 60 frames real time (0.6 to 1 s) | ultimates | eye | Star Rail 24 ultimates | verified |
| T2 | Drive every screen effect on game time, so slow motion and pause stretch it, but count the flash gap in real time. | | all | slow motion F6/F7 and watch | our code | verified |
| G1 | Never stack two screen-reading effects in one canvas layer: merge them into one shader, or give each its own `CanvasLayer`, or add a `BackBufferCopy`. | | all | test T3 | Godot docs, T3 | verified |

## 5. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| One of two screen effects disappears when both play | Both read the screen in the same canvas layer, so the second reads the picture from before the first (rule G1) | One shader with both, or separate `CanvasLayer`s, or a `BackBufferCopy` |
| The radial blur shows 4 to 8 stepped copies of the fighter | Blur too long for the taps (rule B4) | Shorter blur (0.1 or less) or more taps |
| The hit point itself is smeared | No clear centre (rule B3) | `blur_start` 0.1, `blur_feather` 0.2 |
| The hit lines are missing on a crit | They played while the impact paper hid them | Start them on the frame after the paper (rule I2) |
| A crit flash looks pale or does not show | The gate refused it: another flash ended less than 0.34 s ago, so it shows at the soft strength | Move the earlier flash, or give the room to the last hit (rules S2, S4) |
| A multi-hit move strobes | A flash on each hit (rule S4) | Flash the last hit only |
| The colour split also splits the HUD numbers | The split on canvas layer 3 reads the HUD (layer 1) | Hide the HUD first, or move the split under the HUD's layer |
| The scene snaps dark at the start of a skill | Dim cut, not faded (rule D1) | Fade over 12 to 15 frames |
| The battle looks dark after the ultimate | Dim not brought back, or brought back too slowly | Bring it back over 60 frames after the last hit (rule D2) |
| An impact frame drags in slow motion | It runs on game time, which is right; but its gap counts real time | Leave it; check the gap with S1 at normal speed |
| A blood-red tint feels harsh | Saturated red over most of the screen (rule S6) | Darker red with some green and blue, or a smaller area |
| Bright stage, white flash barely shows | Flash measured against a bright scene: small brightness change | Dim first (D1), then flash, which also makes it gentler |

## 6. Worked examples

### 6.1 Welt's basic attack with a radial blur (try this first)

Clip `Ani_Skill01`, 150 frames, contact at frame 79 in Star Rail's data (frame 0 below).

| Frame | What happens |
|---|---|
| -79 | Move starts, no screen effect. |
| 0 | Contact. Hit-stop starts (light, 6 frames). Radial blur on: centre on the target's chest on screen, `blur` 0.1, `blur_start` 0.1, `blur_feather` 0.2, 8 taps. |
| 0 to 8 | Blur held. No flash (light hit). |
| 9 | Blur off (Star Rail turns it off at 0.589 of the clip = frame 88 = 9 frames after contact). |

### 6.2 A crit or kill: one hit, every layer

| Frame | What happens | Rule |
|---|---|---|
| -10 to -1 | Lunge: travel blur, centred on the target, `blur` 0.08 | B1 |
| 0 | Contact. Hit-stop starts (crit 16 frames). Impact frame up (fighters ink, paper with lines); dim, lines and cut-in layers hidden. Gate asked: if it refuses, no paper, and the body flash plays at once instead. | I1, I2, S2 |
| 0 to 3 | Impact frame (4 frames). | I1 |
| 4 | Paper down. Body flash on the target: hold 4, fade 8. Speed lines pulse in (alpha 0.3, 11 frames). Hit blur on, `blur` 0.1, 9 frames. | I2, L1, B2 |
| 4 to 12 | Hit blur. | B2 |
| 16 | Hit-stop ends. The next big flash may start no earlier than frame 4 + 20 = 24 (our gate: about 25). | S1 |

### 6.3 An ultimate's last hit

Built on the timing above plus Star Rail's ultimate steps. Frame 0 is the last hit.

| Frame | What happens | Rule |
|---|---|---|
| move start | HUD hidden, dim to 0.3 over 12 frames, drain circle closes on the hero over 12 frames (optional, per hero) | C2, D1, D3 |
| up to about -120 | Cut-in (about 2 s), ending before the first hit | C1 |
| earlier hits | No big flash; blur or lines only | S4 |
| -15 | Radial blur and colour split on (Mydei's pack starts 17 to 22 frames early, Welt's 9). | U1 |
| 0 | Last hit. Hit-stop (16). Impact frame as the finisher (the gate kept room for it). | I1, S2 |
| 4 | Paper down. Body flash, lines (alpha 0.5). Blur and colour split come back and hold to about frame 35. Enemies slowed to 0.2 for 60 frames of real time. | L1, U1, T1 |
| 24 or later | First moment a white-out may start, if the shot cuts. | S1 |
| about 64 | Slow motion ends. Drain opens out again over 12 frames. Dim back over 60 frames. HUD back. | D2, C2 |

## 7. Tests

| Test | What I did | Result |
|---|---|---|
| T1 | Rendered `f04_screen.gdshader` (blur, drain, dim, invert, flash) over a stand-in battle picture in Godot 4.8 with `--write-movie` at a fixed 60 fps, 42 frames per effect | All six effects drew as meant. 8 taps at length 0.18 show stepped copies. |
| T2 | The same for the game's own `vfx_overlay.gdshader` with its hit and ultimate numbers; measured each frame pair with `flash_check_frames.py` | The 24-a-second line flicker changes 2 % to 6 % of the screen per frame. PASS. |
| T3 | Two full-screen inverting shaders: in two layers, in one layer, in one layer with a `BackBufferCopy` | Two layers: both applied. One layer: only one applied. With the copy: both applied. Matches Godot's docs. |
| T4 | The checker on bad cases: a 2-frame white flash every 10 frames, and two saturated-red tints 12 frames apart | Both FAIL, as they should. The stacked crit sequence of 6.2 (invert 1 frame, white 2 frames, fade) PASSES. |
| T5 | Impact paper line cover, copying `impact_paper.gdshader`'s maths | 27 % of the screen at the centre, 28 % off-centre. |

Results are in `F04-scripts/data/flash_check_results.txt`. The renderer was Compatibility on a software driver, not Forward+ on a real GPU, so blur cost was not measured (result 09 measured an 8-tap blur with chromatic aberration at about +100 % of the screen-read cost on its machine). **verified**.

## 8. What is unknown or disputed

- **Impact frame length and order:** no studio has published it. Result 10 suggests a 2-frame inverted then normal pair; we ship 4 frames of ink on paper. Judge in rehearsal. **guess**.
- **Ultimate screen effects in Star Rail:** only four decoded timelines are in the repo, and the decode has times but not strengths, so I know when each blur and colour split runs but not how strong it is. Their blow frames come from the ability file's clip share, and F01 found the footage puts big hits later than our clip marks. **verified** (what is there), **guess** (blow frames).
- **Do our flash rules really pass?** `flash_check_frames.py` is a rough check, not the Harding test that Microsoft names. Before showing the game to anyone else, record a battle and run a real test. **guess**.
- **Stripe rule and 4-frame patterns:** the TV rules were written for stripes that stay on screen. Whether 4 frames of 27 % black and white lines counts is not stated anywhere I found.
- **What Acheron's colour table looks like:** I read the step, not the texture.
- **Brightness in nits:** the ITU rule uses cd/m² on a TV; WCAG and Xbox use relative brightness. On a bright HDR monitor a flash is stronger than our numbers say.
- **Cut-in length:** Princess Connect's 2 s comes from a news report of a talk, not the slides. **reported**.

## 9. Sources

- **S1** Dimbreath, TurnBasedGameData, commit `9e0b4bdad9cb742669d712f1b89569db39614746` (OSPRODWin4.8.0, 2026-12-23), sparse clone of `Config/ConfigAbility/Avatar/`. https://gitlab.com/Dimbreath/turnbasedgamedata
- **S2** W3C, Understanding WCAG 2.2, Success Criterion 2.3.1 Three Flashes or Below Threshold (stored copy). https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html
- **S3** ITU-R, Recommendation BT.1702-3 (11/2023), Guidance for the reduction of photosensitive epileptic seizures caused by television (stored copy). https://www.itu.int/dms_pubrec/itu-r/rec/bt/R-REC-BT.1702-3-202311-I!!PDF-E.pdf
- **S4** Ofcom, Guidance Note on flashing images and regular patterns in television. https://www.ofcom.org.uk/__data/assets/pdf_file/0021/16248/gn_flash.pdf
- **S5** Microsoft, Xbox Accessibility Guideline 118: Photosensitivity (archived page, stored copy). https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/118
- **S6** Godot docs 4.8, Screen-reading shaders (source file `tutorials/shaders/screen-reading_shaders.rst` on the `4.8` branch). https://docs.godotengine.org/en/4.8/tutorials/shaders/screen-reading_shaders.html
- **S7** 4Gamer, report of Cygames' CEDEC 2020 talk on Princess Connect! Re:Dive cut-in animation (stored copy). https://www.4gamer.net/games/387/G038749/20200905006/
- **S8** Epic Games, "How Guilty Gear -Strive- hits an ultra combo with groundbreaking visuals and gameplay" (developer interview; no screen-effect timing in it). https://www.unrealengine.com/en-US/developer-interviews/how-guilty-gear--strive--hits-an-ultra-combo-with-groundbreaking-visuals-and-gameplay
- **S9** Alex Tai, "Animation Platforms: Yoshiyama Yū, Tropical Rouge! Pretty Cure, and Sakuga as New Media" (impact frames discussed, no frame counts). https://gwern.net/doc/anime/2024-tai.pdf
- **S10** Godot 4.8-stable, `Godot_v4.8-stable_linux.x86_64`, official release. https://github.com/godotengine/godot/releases/tag/4.8-stable
- **R1** This repo at `d77c3d5`: `game/battle/impact_frame.gd`, `impact_ink.gdshader`, `impact_paper.gdshader`, `flash_limiter.gd`, `screen_fx.gd`, `effects_player.gd`, `vfx_overlay.gdshader`, `content/presentation/feedback.tres`, `vfx.tres`, `welt_ult_dive_screen.tres`, `welt_ult_whiteout_look.tres`, `fx_schedules/welt_ultimate*.tres`, `timelines/welt_ultimate.tres`, `game/content_types/feedback_library.gd`.
- **R2** `docs/research/results/10-impact-frames-hit-stop-and-game-feel.md` (impact frame build, flash rule, hit-stop numbers).
- **R3** `docs/research/results/12-ultimate-cinematics.md` (Star Rail ultimate steps, HUD hiding, slow motion).
- **R4** `docs/research/results/09-render-post-processing-and-lighting.md` (canvas shader over compositor, blur cost).
- **R5** `docs/research/results/29-godot-4-8-whats-new-for-us.md` (stencil and compositor still experimental).
- **R6** `docs/research/animation/results/D05-trails-and-effects-with-motion.md` (trail timing, effects during the freeze).
- **R8** `docs/research/results/hsr-ult-timing/*_timeline_decoded.json` (Star Rail ultimate timelines decoded by the B01 research), and the F05 and F01 reports, which list their tracks and the footage hit times.
- **R7** Clip lengths read from `assets/characters/<hero>/<hero>_imported.res` with the A10 report's resource reader (`data/lens.json`).

Scripts and data: `F04-scripts/` (README there).

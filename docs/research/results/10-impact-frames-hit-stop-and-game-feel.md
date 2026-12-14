# 10 · Game feel: impact frames, hit-stop, shake, squash and flash

> **Read this first**
> **Answer:** keep the hit-stop we have (its numbers already sit inside the published ranges), and add four things: a 1–2 frame two-tone **impact frame** built from two full-screen quads and the stencil buffer, a **pure white flash** (today's flash is 60 % white, so it reads pale), a **victim shake during the freeze**, and **one shake budget** ("trauma") that replaces the three shakes that now pile up on one heavy hit.
> **Confidence:** high on the Godot 4.8 facts and on what the repo does (read in the code and tested in a scratch Godot 4.8 project). Medium on the numbers: hit-stop has good public data, but flash length, impact frame length, shake size and FOV kick have no primary source, so those starting numbers are my judgement, to be tuned in rehearsal.
> **Next step (about one evening, 3–4 h):** build the stencil impact frame from Appendix A in a scratch copy of the battle scene, show it on Welt's crit for 2 frames, and judge it in `--rehearse=welt` with F6/F7.

Research for brief [`10-impact-frames-hit-stop-and-game-feel.md`](../10-impact-frames-hit-stop-and-game-feel.md). Written 2026-12-14 against repo `main` at `b11a3e6`; results 07–09 and 11–15 landed on `main` (`505dd79`) while I worked, and I checked the overlapping ones before pushing. They change no game code. Engine: Godot **4.8-stable** (`6b1d9928d`, released 2026-12-10), Forward+ renderer, GDScript.

Nothing in the game, its tools or its content was changed. All tests ran in a scratch Godot 4.8 project outside the repo, on a cloud Linux machine with a software Vulkan driver (Mesa "lavapipe") at 1280×720 and a fixed 30 frames per second. The only character used was the Quaternius Universal Animation Library model that the repo already has (CC0). No game files, extracted assets or test images were added to the repo. The shader and script sketches in the appendices are my own code, written for this report.

Everything named here is free. Godot, the docs, the papers and the code repos cost nothing. The one paid-adjacent item, the Vefects impact-frame pack, is free to download but its licence forbids putting it in a public repo (see 2.5).

Marks used on every claim, with a source number [S#] from the list at the end. All sources were read on 2026-12-14 unless the list says otherwise.

- **verified**: I read it in the primary source (the repo, the Godot 4.8 docs or class reference, a paper or talk's own slides, a project's own code), or I ran it myself on 2026-12-14.
- **reported**: a secondary source says so (a fan wiki, a news article, a translation), or I saw only the page of a video, not the video itself.
- **guess**: my own judgement, with the reason.

## 0. What is already solved, and what the brief gets wrong

The brief asks to say this first.

| Claim | Status | Detail |
|---|---|---|
| "Two hit-stop systems" (spec 07, item 4; the old roadmap) | **already solved** | Commit `ac35868` (2026-12-13) removed the engine-wide `Engine.time_scale` hit-stop and the per-style `hitstop_time`. There is now one hit-stop: `Battle._hit_stop` calls `CombatantView.freeze_body` on attacker and target, with frames per tier from `feedback.tres`, on game time [S3][S4][S5][S10]. **verified** |
| "No hit-pause tuned per attack type" (brief, gaps) | **partly wrong** | Five tiers exist (light, heavy, crit, kill, ultimate), and a timeline `hitstop` cue can name its own tier, so one move can already use a different pause from another [S3][S9]. What is missing is a per-move *frame count* outside the five tiers. **verified** |
| Radial speed lines | **already built** | `EffectsPlayer._lines_pulse` draws radial lines with `vfx_overlay.gdshader` on a CanvasLayer, centred on the hit's screen position [S7][S8]. They are an overlay over everything, not an impact frame. **verified** |
| Full-screen white flash on crit | **already built** | `_flash_screen` puts a white `ColorRect` on CanvasLayer 5 [S7]. **verified** |
| Hit flash on the body | **built, but pale** | `CombatantView.flash()` sets the overlay colour to `Color(hit_flash_color, 0.6)` and tweens it back over `hit_flash_duration` 0.18 s. The 0.6 alpha is written in code, not in content [S5][S15]. In my test 0.6 reads as a pale wash, not the white silhouette that `docs/art/target.md` asks for (ref-10) [S11]. **verified** |
| Shake | **works, but three shakes stack** | On a timeline heavy or crit hit the `shake` cue adds the tier shake, and `_anime_hit` *also* calls `camera_punch` (heavy 0.025, crit 0.07, times `legacy_shake_scale`), even though the timeline passes `with_shake = false`. On the path without a timeline, the style shake (scaled by damage share, gain 3.0) and `camera_punch` stack instead. The director sums up to 8 shakes with no cap, and moves the camera sideways only (no rotation) [S6][S7][S9][S15]. **verified** |
| Victim shakes during the freeze | **not built** | `docs/polish-checklist.md` asks for it [S12], `freeze_body` only stops the clip and the move tweens [S5]. **verified** |
| Squash and recoil | **only on placeholder capsules** | `placeholder_motion.gd` has wind-up squash, strike stretch and recoil tilt; imported models get none [S16]. **verified** |
| `react` cue kind (spec 07) | **not built** | `cue_player.gd` knows travel, return, hitstop, shake, vfx, sfx, flash, number, camera_shot [S9][S17]. **verified** |
| Art target: heavy hit-stop "2–3 frames" | **conflicts with `feedback.tres`** | The art target says 2–3 frames for heavy [S11]; `feedback.tres` has heavy 6 frames at 30 fps (0.20 s) [S3]. Section 1.1 shows 6 is closer to Guilty Gear. The owner picks in rehearsal. **verified** (both texts) |

Overlaps: brief 11 (camera) owns the camera director, so the shake change in 1.2 is a proposal for it; its result keeps shake and FOV kick as layers on top of any camera move, which fits the change here [S18]. Brief 12 (ultimates) owns the ultimate sequence; the ultimate row of the recipe sheet is a starting point for it. Brief 05 owns the effect library (dust rings in section 5 should be `VfxDef`s there). Brief 13 (animation) owns hit clips; its result found that `combatant_view.gd` calls `_anim.stop()` before every hit, which makes the hit clip start with a jump, and that should be fixed before any reaction work here [S19]. Brief 09 (post-processing) proposes the impact frame as `invert`/`mono` switches in the existing `vfx_overlay` canvas shader, which is route A in section 2.2; its own test hit the same problem (pale characters turn white) and points to a stencil mask for clean silhouettes, which is route B, the one recommended here [S72].

## Words used here

- **Frame:** one picture. The battle timeline counts at 30 frames per second, so 1 frame = 33 ms. Fighting-game numbers are at 60 fps; I convert them (divide by 2).
- **Hit-stop (hitlag, hit-pause):** both fighters freeze for a few frames at the moment of contact, so the eye registers the hit.
- **Victim shake:** the hit fighter's body jitters side to side during the hit-stop, while the attacker holds still.
- **Impact frame:** 1–3 frames where the picture turns two-tone (usually black and white, sometimes red and black): fighters as solid ink shapes, bright background, radial lines from the hit point. Common in anime and in Naruto Storm.
- **Two-tone:** every pixel becomes one of two colours ("ink" and "paper").
- **Stencil buffer:** a per-pixel number the GPU keeps beside depth. One material writes it ("this pixel is a fighter"), another reads it ("draw only on fighters").
- **Full-screen quad:** a rectangle that covers the whole screen, drawn by a shader.
- **Compositor effect:** Godot's way to add a full-screen step to the 3D render, written in GDScript plus a compute shader.
- **Trauma:** a number 0–1 that hits add to and that drains over time; the shake size is trauma squared. From Squirrel Eiserloh's GDC 2016 talk [S47].
- **FOV kick:** a quick change of the camera's field of view (zoom) on impact.
- **Material overlay:** a second material Godot draws over a whole mesh (`GeometryInstance3D.material_overlay`).
- **Instance uniform:** a shader value set per object, without a new material.
- **Additive animation:** a clip added on top of the current pose (a flinch added to idle), instead of replacing it.
- **SkeletonModifier3D:** a Godot node that changes bone poses after the AnimationPlayer has posed them.
- **Pipeline compile stall:** the first time a new shader draws, the GPU driver may need to build it, which can freeze one frame.

---

## 1. Timing and size: what the sources say

### 1.1 Hit-stop frames

| Source | What it says | At 30 fps | Mark |
|---|---|---|---|
| Sakurai, Famitsu column 490–491 (translated by Source Gaming) [S40] | Attacker and victim freeze for the same time; longer the more damage, up to a cap; the victim vibrates (side to side on the ground, up and down in the air), shaking less as the freeze ends, scaled by camera distance; the attacker vibrates only slightly; the victim blends into its hurt pose over about 4 frames during the freeze. No frame counts given. | — | reported (translation) |
| Sakurai, YouTube "Stop for Big Moments!" and "Eight Hit Stop Techniques" [S41][S42] | Same ideas; longer freeze for big moments. I saw the pages, not the videos. | — | reported |
| Smash Bros. hitlag formulas, SmashWiki [S43] | Melee: floor(damage/3 + 3), cap 20 @60. Ultimate: (damage × 0.65 + 6) × modifiers, cap 30 @60; electric hits × 1.5. A 10 % hit in Ultimate ≈ 12 @60. | Melee 10 %: 3; Ultimate 10 %: 6; caps 10 and 15 | reported (fan wiki, data-mined) |
| Guilty Gear Xrd, Dustloop [S44] | Hitstop by attack level 0–4: 11, 12, 13, 14, 15 @60; counter hits 11, 14, 17, 22, 27. | 5.5–7.5; counter up to 13.5 | reported |
| Guilty Gear Strive, Dustloop [S45] | Same 11–15 by level. Counter hits: small adds 11 frames of slowdown; mid 21 hitstop + 25 slowdown; large 31 hitstop + 35 slowdown and a camera zoom. | 5.5–7.5; large counter 15.5 + slow-mo | reported |
| Castagne (open-source Godot fighting engine), code at `ebfaaec` [S46] | Default hitstop 4 frames, blockstop 2 frames @60; camera shake keeps updating during the freeze. | 2 | verified (code) |
| Juice it or lose it (Jonasson & Purho), code [S49][S50] | A freeze slider from 0 to 320 ms; they present it as a tunable, not a value. | 0–10 | verified (code) |
| Tomizawa & Ishikawa, GRAPP 2024 [S65] | In their slow-motion hit test, players rated about 0.39 s as comfortable. Different setup from ours. | ≈12 | verified (paper), weak fit |
| MIT course notes on the Model Human Processor [S63] | The perceptual cycle is about 100 ms (50–200): events closer than that fuse into one. A hit-stop under ~3 frames at 30 fps is barely seen as a stop. | 3 | verified (notes) |
| **Our `feedback.tres`** [S3] | light 3, heavy 6, crit 8, kill 10, ultimate 8 @30. | 0.10 / 0.20 / 0.27 / 0.33 / 0.27 s | verified |

**Finding:** our numbers already sit inside the published range. Light 3 is at the edge of what the eye reads as a stop (MHP) and matches Melee's small hits; heavy and crit (6–8) match Guilty Gear's normal levels; kill 10 is a Strive-style "large counter" without the slow-mo. I found **no** frame numbers from CyberConnect2 (Naruto Storm) or HoYoverse (Honkai: Star Rail), only talks about animation style [S53]–[S58][S61][S62]. **guess:** keep the numbers, do not chase a "Naruto number" that nobody has published.

Two things the sources agree on that we do not do yet:

1. **The victim shakes during the freeze, the attacker does not (or barely)** [S40]. Built and tested in scratch: freezing both AnimationPlayers gives 0 changed pixels between two frames of the freeze; adding a decaying sideways offset to the victim's body node gives a clearly visible jitter (32,702 changed pixels between the same frames). **verified (test)**
2. **Longer freeze for bigger damage, with a cap** [S40][S43]. We scale by tier only. **guess:** that is enough for a turn-based game where damage is shown as a number anyway; add a damage term only if rehearsal shows big hits inside one tier feel the same.

One rule specific to us, from the code: positive-frame cues count game time from contact, and the hit-stop cue at frame 0 "delays nothing else" [S9]. In `basic_melee.tres` the reaction and return cues fire at frame 15 [S9]. So a hit-stop longer than about 12 frames eats the reaction beat. **verified (code)**. Keep finishers at 12 frames or less, or move the reaction cue.

Multi-hit moves: every hit's freeze holds the attacker's clip, so later contacts come later [S9]. Six heavy hits at 6 frames add 1.2 s to a move whose pace budget is 1.6–1.8 s for a basic attack [S11]. **guess:** give middle hits the light tier and only the last hit heavy or crit (the timeline scopes `EACH_HIT` and `LAST_HIT` already allow this [S9]).

### 1.2 Camera shake

| Source | What it says | Mark |
|---|---|---|
| Eiserloh, "Juicing Your Cameras With Math", GDC 2016 slides [S47][S48] | Keep one **trauma** value 0–1; each hit adds to it (examples +0.2, +0.5); it drains linearly; shake = trauma² or trauma³ (".30, .60, .90 → 3 %, 22 %, 73 %" for cubed); use smooth noise (Perlin), which also works with pause and slow motion; **in 3D, shake rotation only, translational shake is "VERY BAD"** (it moves near objects too much and can push the camera into walls). No maximum angles given. | verified (slides) |
| Castagne code [S46] | Shake lasts 6 frames by default, linear decay, keeps running during hit-stop. | verified (code) |
| Juice it or lose it code [S50] | Shake as a directional spring kick. | verified (code) |
| Vlambeer, "The Art of Screenshake" [S51][S52] | Shake and "sleep" (hit-stop) as core juice. I saw the video page and a write-up, no numbers. | reported |
| **Our `camera_director.gd`** [S6] | Sum of up to 8 shakes, each a sine-mix noise fading by `pow(1 - age/time, decay_power)`, pushed along the hit direction with a vertical share; applied as a sideways move of both the camera and its look point. No rotation, no cap. | verified |

**Finding:** our shake follows the old "sum of decaying shakes" idea. Eiserloh's model differs in the two ways that matter here: **one capped budget** (so three sources on one hit cannot add up to a big shake) and **rotation instead of movement**. The squared curve also makes small hits nearly still and big hits big, which is the "micro-jolt light, rumble finisher" split in our art target [S11].

### 1.3 Flash, impact frame length, FOV kick

| Item | What I found | Mark |
|---|---|---|
| Body flash length | Our polish checklist: contact flash 1–2 frames [S12]; art target: light "white flash 1–2 frames", crit "near-instant pure white silhouette" [S11]. No primary game source found. | verified (our docs only) |
| Impact frame length | No authoritative number. The anime term is documented only by low-authority or academic sources without frame counts [S59][S60]. Our reference stills (ref-05) show two-tone black/white and black/red frames with dense radial lines and a white burst [S11]. | reported / guess |
| FOV kick | Strive's large counter zooms the camera [S45]. Our art target: widen on wind-up, tighten on impact, subtle [S11]. We have `punch_fov` 3.0 over `punch_time` 0.22 s [S15]. | reported / verified (ours) |
| Guilty Gear Xrd's look | No interpolation, every frame a hand-set key, deformation per key, squash with bone scale; poses held 2F, 3F, 3F, 1F… [S53][S55]. | verified (slides), reported (interview) |

**Flashing-light safety.** WCAG 2.3.1 says content should not flash more than three times in any one second, unless the flashing area is small (under about 25 % of a 10° field of view); saturated red flashes count the same [S70]. **verified.** A full-screen impact frame is a large flash, and the red/black variant is a red flash. So: at most one impact frame per 0.33 s, never on every hit of a fast multi-hit move, and a setting to turn impact frames and screen flashes off. **guess** (applying a web rule to a game; it is the standard reference).

---

## 2. How to build an impact frame in Godot 4.8

### 2.1 What Godot gives us (all verified in the 4.8 docs [S21]–[S30])

- **Screen texture in 3D:** a spatial shader with `hint_screen_texture` reads a copy of the screen made **after the opaque pass and before the transparent pass**; such a material counts as transparent itself [S23].
- **Screen texture in 2D:** a `canvas_item` shader with `hint_screen_texture` gets an automatic back-buffer copy the first time it is used in a frame [S23].
- **Stencil:** `BaseMaterial3D` has `stencil_mode` (disabled, outline, x-ray, custom), `stencil_flags` (read, write, write on depth fail), `stencil_compare`, `stencil_reference` [S29]; spatial shaders have a `stencil_mode` line. The feature is marked **experimental**, stencil can only be **read in the transparent pass**, and a compositor effect **cannot copy** the main stencil buffer [S24].
- **Compositor effects:** Forward+ and Mobile only, 3D stages only. The last callback, `POST_TRANSPARENT`, runs after the transparent pass and **before** built-in post-processing (tonemap, glow) [S21][S22].
- **Shader compile stalls:** since 4.4 Godot pre-builds pipelines for meshes and materials it sees at load time, but **2D (canvas) items are not pre-built** and stall the first time they draw; material overrides are not pre-built at mesh load either [S26].

### 2.2 The three routes I built and tested

All three render correctly in Godot 4.8. Pictures were judged against our ref-05 stills [S11]. Costs are on a software GPU, so read them only as "which is more, which is less" (see 2.4).

| Option | What it gives | Cost (software GPU, 1280×720) | Risk |
|---|---|---|---|
| **A. Canvas threshold** (a `canvas_item` shader on a CanvasLayer that reads the screen and maps dark→ink, bright→paper, plus radial lines) | Works with any scene, no change to fighters. HUD stays on top if its layer is higher. | +15 ms GPU on the flash frame. First show stalls (113 ms vs 62 ms normal); a warm-up draw at load cuts it to ~80–90 ms. Leaving it visible at amount 0 to stay warm costs ~20 ms **every** frame (screen copy). | **Looks wrong with our lighting:** a lit floor turns white and fighters in shadow merge with it, so the silhouettes depend on light, not on who is a fighter. Radial lines cross the fighters. |
| **B. Stencil two-quad (recommended)** (fighter materials write stencil 1; quad 1 fills paper + radial ink lines; quad 2 reads stencil 1 and paints fighters ink, keeping bright parts as paper) | Clean solid fighter silhouettes that do not depend on lighting; lines **behind** the fighters; white highlights inside the ink, like the Naruto stills. Invert and red/black variants are a colour change. HUD (2D) stays on top for free. | +17 ms GPU on the flash frame. First show stalls (~96–108 ms); with one warm-up draw at load, 77–82 ms. Writing stencil changes nothing in the normal picture (0 changed pixels). | Stencil is **experimental** in 4.8 [S24]. Every fighter material must write stencil (one flag on `StandardMaterial3D`, one line in our future toon shader). Effects drawn in the transparent pass before the quads are hidden during the frame (I count that as a plus). |
| **C. Compositor effect** (compute shader at `POST_TRANSPARENT`: two-tone on the HDR colour image) | Lowest cost, no first-show stall (pipeline made at start). HUD unaffected. | +6 ms GPU. No stall measured. | `CompositorEffect` is itself marked experimental in 4.8 [S22]. **Cannot read stencil** [S24], so it has route A's lighting problem; works on linear HDR before tonemap, so the threshold needs a different value (0.08 vs 0.25); more code (GDScript + GLSL + `RenderingDevice`). Radial lines not built. |
| D. Vefects "Easy Impact Frames VFX" | Ready-made look. | Free. | Licence forbids redistribution, so it cannot go in our public repo (reported in brief 05) [S13]. Not an option. |

**Recommendation: route B.** It is the only route whose silhouettes come from "is this a fighter", not from "is this pixel dark", which is what makes an impact frame read. Its cost only applies on the 1–3 frames it shows. **verified (test)**

Side note on stencil and the toon shader (brief 06): brief 06 puts the outline in `next_pass` and uses `material_overlay` for the hit flash [S14]. The stencil write must go on the **body** material (the first pass), not on the overlay. **guess**, from how the stencil test works; my test wrote stencil on the body material.

### 2.3 When to show it

**guess**, from the art target, the reference stills and the flashing rule:

- On the **contact frame** (cue frame 0, same as the hit-stop cue), so it sits inside the freeze and delays nothing.
- **Crit, kill and ultimate finishers**: 2 frames. Frame 1 inverted (white fighters on black), frame 2 normal two-tone (black fighters on white with lines). Ultimate final hit: 3 frames, the middle one red/black.
- **Heavy**: off by default, a per-move flag to turn it on for a move's last hit (the art target wants it on heavy [S11]; the flashing limit argues against it on every heavy).
- **Light**: never.
- At most one every 0.33 s, and off when the player turns flashes off (1.3).
- With F6/F7 slow-motion, count its frames on game time like the hit-stop, so it stretches too.

### 2.4 Cost, honestly

The software GPU is many times slower than any real graphics card, so the +15/+17/+6 ms numbers say only that route C is cheapest and A and B are close. **guess:** on a real GPU both A and B are one full-screen pass plus one screen copy, well under a millisecond at 1080p, and they run only on 1–3 frames. The cost that matters is the **first-show stall**: warm both quads up by drawing them once while the battle loads (for example one frame behind the loading fade), never by leaving them visible. I did **not** test on Windows with a real GPU.

---

## 3. Hit reactions on an imported, skinned model

All tested on the Quaternius model in scratch, Godot 4.8. **verified (test)** unless marked.

| Option | What it gives | Cost | Risk |
|---|---|---|---|
| **Hit clip** (what `flash()` already plays on models) [S5] | A real flinch from the animation library. | Already there. | One clip for every hit; no direction or weight. |
| **Whole-body squash/stretch** (scale a node between the root and the mesh, pivot at the feet) | Squash (1.18, 0.80, 1.18) and stretch (0.88, 1.25, 0.88) both read well on the skinned mesh. Same idea as the placeholder capsules [S16]. | A tween, no setup per rig. | Scales weapons and effects attached under the node too; keep it to a few frames. |
| **Bone squash with `SkeletonModifier3D`** (Appendix B) | Squash only the upper body (spine) after the clip has posed it; feet stay planted. Godot runs modifiers after the AnimationMixer [S27]. | ~20 lines of GDScript; bone name per rig. | Bone names differ between rigs (UAL `spine_01`, HSR rigs other names); needs a name map per skeleton. |
| **Additive hit** (`AnimationTree` with `AnimationNodeAdd2`, idle + hit clip at amount 0.5–1.0) | The flinch adds to whatever the fighter is doing, so a hit during a pose still reads. Amount above 1 exaggerates [S28]. | An AnimationTree per fighter (we use a plain AnimationPlayer now [S5]). | The docs do not say what "add" is measured from; in my test the result looked right with UAL clips (**guess:** offset from the rest pose). Our battle uses AnimationPlayer, so this is a bigger change. |
| **Knockback and launch** (tween the view's position along the hit direction; launch = up-then-down arc with ease) | The body moves with the hit; a launch for uppercut finishers (ref-08 [S11]). Presentation only; the battle state does not move. | A tween per hit, already the pattern for travel cues [S9]. | Must be held by the hit-stop like other move tweens (`_track_move` does this [S5]). |
| **Victim shake during hit-stop** (offset the body node by noise, decaying) | Sakurai's main trick [S40]. Tested: visible. | A few lines in `freeze_body` or a new cue. | None found. |
| **Ragdoll-lite** (`PhysicalBoneSimulator3D` on a few bones) | Floppy reactions. | Physical bones per rig, tuning. | **guess:** wrong style for stylised anime hits (ref-06…10 are posed, not floppy), and per-rig setup. Skip. |
| **Spring bones for hair/cloth** (`SpringBoneSimulator3D`) | Secondary motion that jumps on impact. | Exists in 4.8 [S30]; the repo already has cloth data (`welt_cloth.tres`). | Belongs to brief 13 / cloth work; mention only. |

**Recommendation:** victim shake + whole-body squash + knockback tween first (no per-rig work); bone squash next; additive hits only if brief 13 moves the battle to an AnimationTree. **guess**

---

## 4. Material flash

| Option | What it gives | Cost | Risk |
|---|---|---|---|
| **Overlay, alpha 0.6** (today) [S5] | Pale wash. Tested: not a white silhouette. | — | Misses the art target's "pure white silhouette" for crit [S11]. |
| **Overlay, alpha 1.0, unshaded** | Pure white silhouette. Tested. | One extra pass per mesh while it shows (as today). | None; this is moving one number. |
| **Overlay, tinted** (for example (0.75, 0.9, 1.0) at 0.85 for electric, ref-09) | Blue-white flash. Tested. | Same. | None. |
| **Instance uniform in the body shader** (`hit_flash` 0–1 mixes albedo to black and emission to the flash colour; Appendix C) | Pure white with **no extra pass**, per fighter, no material copy [S25]. Tested. | Needs our own body shader (brief 06 plans one) [S14]. | Instance uniforms: max 16 per shader, no textures; on meshes with several materials only the first material's value is used [S25]. |

**Recommendation:** now, move the hard-coded 0.6 into `battle_presentation.tres` and set it per tier (1.0 for heavy and up). Later, when brief 06's toon shader lands, switch to the instance uniform and free `material_overlay`. **guess**

Shape over time (guess, from the art target): hold full for N frames, then fade over M frames. Light 1 + 2, heavy 2 + 3, crit 2 + 4 (art target "strong white flash then fade" [S11]).

---

## 5. Ground and dust effects, cheaply

| Option | What it gives | Cost | Risk |
|---|---|---|---|
| **Flat ring** (a quad lying on the floor with a ring shader; scale up and fade over 6–10 frames) | The dust ring of ref-07 and ref-10 [S11]. | One draw call. | First-draw stall unless warmed up at load [S26]. |
| **Small puff** (6–12 soft billboard particles, `GPUParticles3D` or `CPUParticles3D`) | Small dust puff (ref-06). | A few draw calls. | GPU particles may not follow F6/F7 slow-motion unless their speed is scaled; brief 05 covers this [S13]. |
| **Debris** (4–8 small rock meshes with a tween arc) | Heavy and crit debris. | Cheap. | Art needed. |
| **Decal scorch/crack** (`Decal` node) | Lasting mark for ultimates. | Cheap; one decal. | Style call; optional. |

**Recommendation:** ring + puff as two `VfxDef`s in brief 05's library, spawned at the target's feet on contact, scaled per tier. **guess**

---

## 6. Sound sync rules

No primary source gave sound timing rules for hit-stop. **guess**, built on the 100 ms perceptual cycle [S63] and on what the code does now (sound is not frozen by `freeze_body` [S4][S5]):

1. Play the hit sound **on the contact frame**, with the hit-stop and the flash, never after the freeze. Sounds more than ~100 ms apart from the picture stop reading as one event.
2. **Do not freeze sound** during hit-stop; the freeze is visual. The sound's tail fills the frozen frames.
3. One sound per hit, picked by tier (the code already does `hit_light/heavy/crit` [S4]). Layer a low "body" sound only on heavy and up.
4. On an impact frame, cut other effect sounds' volume for its 2 frames (**guess**: makes the frame feel like a stop).

---

## 7. Recipe sheet per tier

Starting numbers for `feedback.tres`, all at **30 fps** (the battle's timeline rate). Columns marked "today" are the current values [S3][S15]; all others are new fields I propose (**guess** unless the row cites a source). Tune with F10.

| Field (proposed name) | Light | Heavy | Crit | Kill | Ultimate (per hit / last hit) |
|---|---|---|---|---|---|
| `hitstop_frames` (today) | 3 | 6 | 8 | 10 | 8 / 12 |
| `victim_shake_m` (peak sideways offset, decays to 0 over the freeze) | 0.02 | 0.05 | 0.07 | 0.08 | 0.06 / 0.10 |
| `flash_hold_frames` / `flash_fade_frames` | 1 / 2 | 2 / 3 | 2 / 4 | 2 / 4 | 1 / 2 · 3 / 5 |
| `flash_alpha` (today 0.6 for all, in code) | 0.8 | 1.0 | 1.0 | 1.0 | 1.0 |
| `impact_frames` (0 = none) | 0 | 0 (per-move flag) | 2 | 2 | 0 / 3 |
| `impact_style` | — | invert, two-tone | invert, two-tone | invert, two-tone | — / invert, red, two-tone |
| `squash` (upper body; then stretch back over 4 frames) | 0.08 | 0.15 | 0.22 | 0.22 | 0.15 / 0.25 |
| `knockback_m` / `knockback_frames` | 0.15 / 5 | 0.5 / 8 | 0.8 / 8 | 1.2 / 10 (or launch) | 0.3 / 1.0 |
| `trauma_add` (shake = trauma²) | 0.20 | 0.45 | 0.60 | 0.75 | 0.40 / 0.90 |
| `fov_kick_deg` (tighten, ease back over 0.22 s) | 0 | 2 | 3 | 4 | 2 / 5 |
| dust | puff | ring + puff | ring + puff + debris | ring + debris | puff / ring + debris + decal |
| sound | hit_light | hit_heavy + body | hit_crit + body | hit_crit + body | per move |

Shake settings for the trauma model (one set, not per tier; all **guess**): max pitch 4°, max yaw 4°, max roll 6°, trauma drains 1.5 per second (linear), noise from Godot's `FastNoiseLite` at about 12 Hz on game time, trauma capped at 1.0. Start by matching today's heavy shake on screen, then tune. Keep a small sideways kick along the hit direction (0.03 m over 2 frames) if the pure rotation loses the "direction" of the hit.

---

## 8. Recommendation

**Do these, in this order:**

1. **Impact frame, stencil route** (Appendix A), crit/kill/ultimate only, 2 frames on contact, warmed up at load, with a settings switch. About one evening (3–4 h) to a first version in a scratch copy, then half a day to put it in the battle behind a timeline cue (`impact`) and a `feedback.tres` field. Reason: it is the one thing in the art target the game cannot do yet, and route B is the only tested route that looks like the reference.
2. **Flash fix:** move the 0.6 into content and use 1.0 for heavy and up. About 30 minutes. Reason: biggest change for least work.
3. **Victim shake during hit-stop.** About 1 h. Reason: Sakurai's core trick, tested, cheap.
4. **One shake budget (trauma, rotation):** stop `_anime_hit` from calling `camera_punch` when a timeline drives the hit, and turn the director's sum into trauma. About 2–3 h, coordinated with brief 11. Reason: today one heavy hit can stack three shakes.
5. **Squash + knockback tweens** for models. About 2 h.
6. Later: bone squash with `SkeletonModifier3D`, instance-uniform flash with brief 06's shader, additive hits if brief 13 adds an AnimationTree.

**Do not:** use the Vefects pack (licence), build ragdolls, or use the canvas threshold route as the main impact frame (it fails on lit scenes). Leave the hit-stop numbers alone until rehearsal says otherwise.

### Trade-offs and limits

- Stencil is **experimental** in Godot 4.8; the docs warn the API "may change in the next minor version" [S24]. If a later version changes it, route C (compositor) is the fallback, at the price of light-dependent silhouettes.
- All timings were measured on a **software GPU on Linux**, not on Windows with a real card. Only the "which is cheaper" order and the first-show stall are trustworthy.
- No primary source exists for flash length, impact frame length, shake size or FOV kick in Naruto Storm, Star Rail or Strive. Those numbers are judgement.
- I did not watch the Sakurai and Vlambeer videos, only read their pages and a translation.
- I did not run the game itself; everything ran in a separate scratch project with the UAL model, not with Welt.

---

## 9. Test log (scratch Godot 4.8, software Vulkan, 1280×720, fixed 30 fps)

| Test | Result |
|---|---|
| Canvas threshold impact frame (plain, invert, red) | Renders; HUD on a higher CanvasLayer stays visible; lit floor turns white, lines cross fighters. |
| Stencil two-quad impact frame (plain, invert, red, with lines) | Renders; solid fighter silhouettes, lines behind fighters, highlights kept; closest to ref-05. |
| Compositor two-tone at `POST_TRANSPARENT` | Renders; threshold 0.08 on HDR; HUD unaffected; no stencil. |
| Stencil write on fighter materials, normal picture | 0 changed pixels vs no stencil; same run twice 0 changed pixels. |
| Cost on the flash frame (median GPU time) | canvas 57→72 ms, stencil 58→75 ms, compositor 55→61 ms; CPU ~0.3 ms all. |
| First-show stall | canvas 113 ms (warm-up: 79–92); stencil 96–108 ms (warm-up: 77–82); compositor none. Canvas left visible at amount 0: ~+20 ms every frame. |
| Freeze both AnimationPlayers | 0 changed pixels across the freeze. |
| Victim shake during freeze | 32,702 changed pixels between two freeze frames (visible jitter). |
| Flash overlay alpha 0.6 / 1.0 / tint / instance uniform | pale / pure white / blue-white / pure white without an extra pass. |
| Whole-body squash, stretch; bone squash on `spine_01` | All read correctly on the skinned UAL model. |
| `AnimationNodeAdd2` idle + Hit_Chest at 1.0 and 0.5 | Plausible additive flinch. |

---

## Appendix A. Stencil impact frame (sketch, tested)

Fighter body materials write stencil 1. On a `StandardMaterial3D`: `stencil_mode = CUSTOM`, `stencil_flags = WRITE`, `stencil_compare = ALWAYS`, `stencil_reference = 1` [S29]. In a spatial shader: `stencil_mode write, compare_always, 1;` (the modes are listed in [S24]; the line has the same form as the `read` line below, which compiled and ran in my test, but my test wrote stencil through the material properties, not this line).

Two `MeshInstance3D` quads (a `QuadMesh` of size 2×2) under the camera, hidden except on impact frames; set `extra_cull_margin` high or keep them in front of the camera so they are not culled.

```glsl
// impact_fill.gdshader — quad 1, render_priority 10: paper + radial ink lines.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec4 ink : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 paper : source_color = vec4(1.0);
uniform vec2 center = vec2(0.5, 0.5);   // hit point in screen UV
uniform float line_count = 110.0;
uniform float line_inner = 0.14;        // lines start this far from the hit point
uniform float seed = 0.0;               // change per impact so lines differ
float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	vec2 d = SCREEN_UV - center;
	d.x *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float r = length(d);
	float a = atan(d.y, d.x) / 6.2831853 + 0.5;
	float id = floor(a * line_count + seed * 13.0);
	float f = fract(a * line_count);
	float w = 0.06 + 0.55 * hash(id + seed);
	float start = line_inner + 0.3 * hash(id * 3.1 + seed);
	float line = step(abs(f - 0.5), w * 0.5) * smoothstep(start, start + 0.08, r);
	ALBEDO = mix(paper.rgb, ink.rgb, line);
}
```

```glsl
// impact_ink.gdshader — quad 2, render_priority 11: fighters as ink, bright parts kept as paper.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
stencil_mode read, compare_equal, 1;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 ink : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 paper : source_color = vec4(1.0);
uniform float highlight = 0.4;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	float l = dot(texture(screen_tex, SCREEN_UV).rgb, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = mix(ink.rgb, paper.rgb, step(highlight, l));
}
```

Invert: swap `ink` and `paper` on both quads. Red variant: paper = saturated red. The tested fill shader had one extra line that did nothing; it is removed above.

## Appendix B. Bone squash modifier (sketch, tested)

```gdscript
class_name SquashModifier
extends SkeletonModifier3D
## Squash (amount > 0) or stretch (amount < 0) one bone and everything under it, after the
## AnimationPlayer has posed the skeleton. Volume is kept roughly constant.
@export var bone_name := &"spine_01"
@export var amount := 0.0

func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or amount == 0.0:
		return
	var b := sk.find_bone(bone_name)
	if b < 0:
		return
	var y := 1.0 - amount
	var xz := 1.0 / sqrt(maxf(y, 0.01))
	sk.set_bone_pose_scale(b, sk.get_bone_pose_scale(b) * Vector3(xz, y, xz))
```

Drive `amount` with a tween on game time, held by the hit-stop like other move tweens.

## Appendix C. Flash as an instance uniform (sketch, tested)

```glsl
shader_type spatial;
instance uniform float hit_flash = 0.0;
instance uniform vec4 flash_color : source_color = vec4(1.0);
uniform vec4 base : source_color = vec4(0.55, 0.55, 0.6, 1.0);
void fragment() {
	ALBEDO = mix(base.rgb, vec3(0.0), hit_flash);
	EMISSION = flash_color.rgb * hit_flash;
}
```

Set per fighter with `mesh.set_instance_shader_parameter("hit_flash", 1.0)` and tween it to 0. In the real toon shader the same two lines go at the end of `fragment()`.

---

## Sources

All read 2026-12-14 unless marked.

**This repo** (commit `b11a3e6` unless noted)

- [S1] Brief 10: `docs/research/10-impact-frames-hit-stop-and-game-feel.md`
- [S2] `docs/research/README.md`
- [S3] `content/presentation/feedback.tres`, `game/content_types/feedback_library.gd`
- [S4] `game/battle/battle.gd` (`_hit_stop`, `_hit_effects`, `_sfx_hit`)
- [S5] `game/battle/combatant_view.gd` (`freeze_body`, `_track_move`, `flash`)
- [S6] `game/battle/camera_director.gd`
- [S7] `game/battle/effects_player.gd` (`camera_punch`, `hit`, `_anime_hit`, `_lines_pulse`, `_flash_screen`)
- [S8] `game/battle/vfx_overlay.gdshader`
- [S9] `game/battle/cue_player.gd`, `content/presentation/timelines/basic_melee.tres`
- [S10] Commit `ac35868` (2026-12-13), "Phase B job 1: BattleClock … and one hit-stop"
- [S11] `docs/art/target.md` (impact framing, pace budget, refs 05–10)
- [S12] `docs/polish-checklist.md`
- [S13] `docs/research/results/05-rebuild-effects-in-godot.md`
- [S14] `docs/research/results/06-toon-shader-and-hsr-look.md`
- [S15] `content/presentation/vfx.tres`, `content/presentation/battle_presentation.tres`, `content/presentation/tuning_ranges.tres`
- [S16] `game/battle/placeholder_motion.gd`
- [S17] `docs/specs/07-golden-stage.md`
- [S18] `docs/research/results/11-camera-direction-turn-based.md` (at `505dd79`)
- [S19] `docs/research/results/13-animation-quality-and-retargeting.md` (at `505dd79`)

**Godot 4.8** (docs read from the `godot-docs` source, branch 4.8, commit `c82889b`, 2026-12-10)

- [S20] Godot 4.8-stable release, checksum checked against `SHA512-SUMS.txt`: https://github.com/godotengine/godot/releases/tag/4.8-stable
- [S21] The Compositor: https://docs.godotengine.org/en/4.8/tutorials/rendering/compositor.html
- [S22] CompositorEffect class: https://docs.godotengine.org/en/4.8/classes/class_compositoreffect.html
- [S23] Screen-reading shaders: https://docs.godotengine.org/en/4.8/tutorials/shaders/screen-reading_shaders.html
- [S24] Spatial shaders (stencil section): https://docs.godotengine.org/en/4.8/tutorials/shaders/shader_reference/spatial_shader.html
- [S25] Shading language (per-instance uniforms): https://docs.godotengine.org/en/4.8/tutorials/shaders/shader_reference/shading_language.html
- [S26] Reducing stutter from shader (pipeline) compilations: https://docs.godotengine.org/en/4.8/tutorials/performance/pipeline_compilations.html
- [S27] SkeletonModifier3D class: https://docs.godotengine.org/en/4.8/classes/class_skeletonmodifier3d.html
- [S28] AnimationNodeAdd2 class: https://docs.godotengine.org/en/4.8/classes/class_animationnodeadd2.html
- [S29] BaseMaterial3D class (stencil properties): https://docs.godotengine.org/en/4.8/classes/class_basematerial3d.html
- [S30] godot-docs source, branch 4.8 (class list incl. PhysicalBoneSimulator3D, SpringBoneSimulator3D): https://github.com/godotengine/godot-docs/tree/4.8

**Game feel**

- [S40] Sakurai, Famitsu column 490 (Source Gaming translation, parts 1–2): https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/ (reported)
- [S41] Masahiro Sakurai on Creating Games, "Stop for Big Moments!": https://www.youtube.com/watch?v=OdVkEOzdCPw (page only, reported)
- [S42] Masahiro Sakurai on Creating Games, "Eight Hit Stop Techniques": https://www.youtube.com/watch?v=tycbMSjDDLg (page only, reported)
- [S43] SmashWiki, Hitlag: https://ssbwiki.com/Hitlag (reported)
- [S44] Dustloop, Guilty Gear Xrd attack attributes: https://dustloop.com/w/GGXRD/Attack_Attributes (reported)
- [S45] Dustloop, Guilty Gear Strive attack attributes: https://dustloop.com/w/GGST/Attack_Attributes (reported)
- [S46] Castagne fighting engine for Godot, commit `ebfaaec`: https://github.com/panthavma/castagne (verified, code)
- [S47] Eiserloh, "Juicing Your Cameras With Math", GDC 2016 slides: https://media.gdcvault.com/gdc2016/Presentations/Eiserloh_Squirrel_JuicingYourCameras.pdf (verified)
- [S48] Same talk, GDC Vault page: https://gdcvault.com/play/1023146/Math-for-Game-Programmers-Juicing
- [S49] Jonasson & Purho, "Juice it or lose it": https://www.youtube.com/watch?v=Fy0aCDmgnxg (page, reported)
- [S50] juicy-breakout source code: https://github.com/grapefrukt/juicy-breakout (verified, code)
- [S51] Jan Willem Nijman (Vlambeer), "The Art of Screenshake": https://www.youtube.com/watch?v=AJdEqssNZ-U (page only, reported)
- [S52] Game Developer, Vlambeer co-founder on building better action games: https://gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games (reported)
- [S53] Motomura, "Guilty Gear Xrd's Art Style", GDC 2015 slides: https://www.ggxrd.com/Motomura_Junya_GuiltyGearXrd.pdf (verified)
- [S54] Same talk, GDC Vault page: https://gdcvault.com/play/1022031/GuiltyGearXrd-s-Art-Style-The
- [S55] 4Gamer, Guilty Gear Xrd developer interview (2014): https://www.4gamer.net/games/216/G021678/20140714079/ (reported)
- [S56] GAME Watch, CyberConnect2 CEDEC report: https://game.watch.impress.co.jp/docs/news/612470.html (reported)
- [S57] GameBusiness, CyberConnect2 CEDEC report (2015): https://www.gamebusiness.jp/article/2015/11/03/11586.html (reported)
- [S58] GAME Watch, CyberConnect2 interview: https://game.watch.impress.co.jp/docs/interview/417718.html (reported)
- [S59] Know Your Meme, Impact Frames: https://knowyourmeme.com/memes/cultures/impact-frames (reported, low authority)
- [S60] Tai (2024), anime paper: https://gwern.net/doc/anime/2024-tai.pdf (reported, no frame counts)
- [S61] Honkai: Star Rail GDC 2025 talk report (QQ News): https://news.qq.com/rain/a/20250324A09YYC00 (reported)
- [S62] TechRadar, how Honkai: Star Rail gives turn-based fights the feel of action games: https://www.techradar.com/gaming/how-honkai-star-rail-rejuvenated-turn-based-rpgs-with-the-feel-of-action-games (reported)
- [S63] MIT 6.813 notes, Model Human Processor: https://web.mit.edu/6.813/www/sp18/classes/10-more-efficiency/ (verified)
- [S64] Swink, "Game Feel: The Secret Ingredient": https://www.gamedeveloper.com/design/game-feel-the-secret-ingredient (reported)
- [S65] Tomizawa & Ishikawa, GRAPP 2024: https://www.scitepress.org/publishedPapers/2024/124614/pdf/index.html (verified, weak fit)
- [S66] Lin et al., arXiv 2208.06155: https://arxiv.org/pdf/2208.06155 (read; its Xrd numbers conflict with Dustloop, not used)
- [S67] God of War combat, GDC 2019: https://gdcvault.com/play/1026423/Evolving-Combat-in-God-of (no numbers)
- [S68] Ninja Gaiden 4 CEDEC report: https://www.gamer.ne.jp/news/202612020018/ (no numbers)
- [S72] `docs/research/results/09-render-post-processing-and-lighting.md` (at `505dd79`), section 6
- [S70] W3C, Understanding WCAG 2.2 SC 2.3.1 Three Flashes or Below Threshold: https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html (verified; stored copy dated 2026-12-13)

**Test asset (scratch only, not added to the repo)**

- [S71] Quaternius Universal Animation Library (CC0), as already present in this repo under `assets/animations/ual1`.

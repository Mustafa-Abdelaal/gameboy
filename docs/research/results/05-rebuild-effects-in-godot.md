# 05. Building the combat effects in Godot: slash arcs, sparks, shockwaves, pillars

> **Read this first**
> **Answer:** build a small effect library of our own: one `VfxDef` file per effect, holding a list of layers (arc, ring, flash and pillar meshes on 4 or 5 shared shaders, GPU particles only for sparks, and Godot 4.8's new `Trail3D` for weapon trails). Layers take their colour from one palette file, and the existing `vfx` cue plays them by name.
> **Confidence:** medium-high. I tested the engine parts in Godot 4.8 in a scratch project: slow-mo and pause, first-spawn stalls, a three-effect prototype and a "does it cover the pose" test. The HSR recipes rest on our own Welt dump, because no public HSR or Genshin effects talk exists.
> **Next step:** move the scratch prototype into `game/battle` as `VfxDef`, `VfxLayer`, `VfxPalette` and `VfxPlayer`, hook it into `play_named_effect`, and rebuild Welt's basic contact hit with it (about 2 to 3 days).

Research for brief [`05-rebuild-effects-in-godot.md`](../05-rebuild-effects-in-godot.md). Written 2026-12-14 against repo `main` at `22daed5`, Godot 4.8-stable (`6b1d992`, 2026-12-10), Godot docs branch `4.8` at `c82889b` (2026-12-10). Every claim carries a mark and a source number from the list at the end:

- **verified**: I read it in the primary source (engine code, engine docs, the pack's own files, the licence text), or ran it myself.
- **reported**: a secondary source or a store page says so, or a primary source says it but I could not run it.
- **guess**: my judgement, with the reason given.

Nothing in the game code or content was changed. All tests ran in a scratch Godot 4.8 project outside the repo (Linux Godot 4.8-stable, the official build with a matching SHA-512 checksum, under `xvfb` on mesa's software Vulkan driver "lavapipe"). That is the same route the repo's `tools/screenshot.sh` already uses [R10, verified]. No effect pack was added to the repo, and no game asset was copied out of `assets/`.

---

## Words used here

- **Layer**: one visible piece of an effect, such as a flash, a ring or a spray of sparks. A hit effect is 3 to 12 layers that start at slightly different times.
- **Additive blend**: the effect's colour is *added* to what is behind it, so it can only make the picture brighter. This is how glows and sparks look like light. It also means an additive effect can never hide a body, only wash it out if it is too bright.
- **HDR colour**: a colour brighter than 1.0. With glow (bloom) turned on, only HDR colours bloom. The repo's `vfx.tres` turns glow on with a threshold of 0.9 [R9, verified].
- **Billboard**: a flat quad that always turns to face the camera.
- **Mesh effect**: a shaped mesh (an arc, a ring, a cylinder) drawn with an effect shader, instead of a swarm of particles.
- **Sweep**: moving a bright "head" along a mesh's UV over time, so a static arc mesh looks like a slash being drawn.
- **Dissolve**: eating the shape away with noise as it ages.
- **UV scroll**: sliding a texture across the mesh over time, so it looks like it flows.
- **Fresnel (rim)**: brighter where the surface turns edge-on to the camera. It makes cylinders and spheres look like glowing shells.
- **Flipbook**: a texture holding a grid of animation frames, played in order.
- **Distortion**: bending the picture behind the effect (heat haze, shock ripples) by reading the screen texture with shifted coordinates.
- **Depth fade (soft particles)**: fading an effect where it meets solid ground, so there is no hard cut line.
- **Instance uniform**: a shader setting stored on the node, not on the material, so many nodes can share one material and still have their own colour and progress [S10, verified].
- **Pipeline compile**: the first time the GPU draws a new shader and mesh combination, Godot has to build a pipeline for it. That can freeze one frame [S8, verified].
- **`time_scale`**: Godot's game-speed multiplier. The repo's `BattleClock` writes it for F6 slow motion and F7 pause, where pause is 0 [R6, verified].
- **Hit-stop**: the short freeze on contact. In this repo it freezes only the attacker's and the target's animation players, and effects keep running [R7, verified].

---

## What is already solved, and what the brief gets slightly wrong

1. **The repo already has an effect player and data for it, just not layered data.** `game/battle/effects_player.gd` (1,266 lines) builds every effect from primitives in code: a billboard flash plus an `OmniLight3D`, `CPUParticles3D` sparks, a crescent texture quad, a scaled torus ring, a ribbon mesh with a trail shader, and so on [R1, verified]. Ten `EffectStyle` files under `content/presentation/styles/` set the colours and sizes per attack kind (GUN, SLASH, BITE, SLAM, STOMP, SPIT) [R2, verified]. So the gap is not "no effects". The gap is that an effect is code, not a list of layers that you can add to without writing GDScript.
2. **The timeline cue already plays an effect by name.** A `vfx` cue with a `name` calls `EffectsPlayer.play_named_effect(name, target_chest)`. Today that looks up an `EffectStyle` in `vfx.tres` → `named_effects` and plays a heavy style hit [R3, verified]. That is the hook the new library plugs into. Nothing in the cue format needs to change.
3. **Six shader families already cover all of HSR's effect materials.** Brief 02's result showed that about six small Godot shaders (glow, dissolve, UV move, distortion, decal, three-channel) cover all 166 Welt effect materials, and it mapped each Unity particle module to Godot [R4, verified]. This report does not repeat that. It builds on it and leaves texture-based recipes to brief 02's plan.
4. **The F10 panel can already tune effect numbers**, as long as they are plain `int` or `float` fields. `TuningFields.numeric_fields` skips colours, curves, enums and names [R5, verified]. That shapes the schema below: every number to tune is a flat float or int.
5. **"Which renderer features work in Forward+" has a short answer.** Everything this report uses works in Forward+: per-instance uniforms, GPU particles, `Trail3D`, proximity (depth) fade, the screen texture and glow [S5, S7, S9, S10, verified]. `Trail3D` even works in all three renderers [S7, verified].
6. **One name clash to avoid.** `EffectData`, `EffectTemplate` and `EffectStyle` already exist (`EffectData` is a gameplay effect such as damage or heal) [R2, verified]. So the new resources should be called `VfxDef`, `VfxLayer`, `VfxPalette` and `VfxPlayer`, which matches the existing `VfxConfig`. My scratch prototype used `Effect*` names, and the code below is renamed.

---

## Findings

### 1. The stack: which Godot 4.8 node for which job

| Job | Use | Why |
|---|---|---|
| Slash arc, shockwave ring, light pillar, shield shell | `MeshInstance3D` with a generated or imported mesh and one shared `ShaderMaterial` | Exact shape and timing. Sweep and dissolve are driven by one `progress` number. No particle bounding-box culling to get wrong. Tested (finding 8). |
| Contact flash, star glint | `MeshInstance3D` quad, billboarded in the shader | One quad, the same shared material. Tested. |
| Sparks, debris, rising motes, dust | `GPUParticles3D`, `one_shot`, `explosiveness` 1 | Hundreds of particles cost the CPU nothing. They follow `time_scale` (tested). They need a big enough `visibility_aabb`, or they vanish when the box leaves the screen [S11, verified]. |
| Weapon trail (holographic sword trail) | `Trail3D`, new in 4.8 | Built in, no addon. `mesh_alignment` Local is "generally the mode to use for effects like sword slashes" [S7, verified]. Tested: it draws, and it freezes on pause. |
| Trails behind each particle (spark streaks) | `GPUParticles3D` with particle trails (`RibbonTrailMesh`) | Forward+ and Mobile only, which is fine for us [S7, verified]. Not tested. |
| A hand-keyed set piece (an ultimate's 3 seconds) | A `PackedScene` with its own `AnimationPlayer`, played as one layer | Easier to key by hand than to describe in data. `AnimationPlayer` also follows `time_scale`, because the whole idle step runs on `process_step * time_scale` [S2, verified in source; not tested]. |

The existing `CPUParticles3D` sparks are fine for 10 to 30 particles. They are simulated on the CPU, on the main thread, so `GPUParticles3D` is the better default once a hit has 50 or more particles (**guess**, from how the two nodes work [S11]).

**Shader techniques the brief lists, with what each costs in Godot 4.8:**

- **Additive blend**: `render_mode blend_add, unshaded, depth_draw_never, cull_disabled`. Use one brightness number (an instance uniform) to go above 1.0 so glow picks it up. `Trail3D` clamps its own vertex colours to 0..1, so a trail needs a custom shader with a brightness multiplier [S7, verified]. The Godot demo's sword-trail shader does exactly that [S12, verified].
- **Dissolve**: compare a noise value with `progress`. Procedural value noise (a sine hash) is enough. The MIT packs EDGEFLUX Lite and maneki-vfx use no textures at all [P2, P3, verified]. Our Welt textures give a closer HSR look (brief 02).
- **Fresnel**: `pow(1.0 - dot(NORMAL, VIEW), k)`. The repo's shield shader already does this with `k` = 2.5 [R1, verified].
- **UV scroll**: `UV + TIME * speed`. Free.
- **Flipbook**: on particles, `particles_anim_h_frames` and `v_frames` with `INSTANCE_CUSTOM.z` [R4, verified]. 4.8 split particle animation away from particle billboarding (GH-120786), so a flipbook no longer forces a billboard [S6, reported from the changelog line].
- **Vertex displacement**: move `VERTEX` along `NORMAL` by noise in `vertex()`. Useful for wobbly shock shells. Not tested.
- **Distortion (screen texture)**: works, with three limits [S9, verified]. In 3D the screen is copied once, after opaque objects and before transparent ones, so a distortion layer cannot bend glows, trails or other effects. A material that reads the screen counts as transparent itself. And reading the screen costs one full-screen copy per frame while any such material is visible. So use distortion for one ring on heavy hits, not on every basic hit (**guess** on the budget).
- **Depth fade**: `BaseMaterial3D.proximity_fade_*`, or the depth texture in a custom shader. 4.8 fixed two proximity-fade bugs (GH-117270, GH-124201) [S6, verified in the changelog]. Use it on ground rings and dust so they don't cut hard into the floor.
- **Global uniforms**: available in every shader type, set in Project Settings → Shader Globals [S10, verified]. They live in `project.godot`, not in `content/`, so the palette should stay a `.tres` (finding 5).

**Performance traps, tested where marked:**

1. **A new `Shader` object per hit recompiles.** In my test, drawing a fresh `ShaderMaterial` whose `Shader` had *identical code* to one already drawn still triggered a new pipeline compile and a 30 ms frame. Reusing one material compiled nothing (**verified**, test T2). The repo preloads its three shaders, which is correct [R1, verified]. A data-driven player must keep that: one shared `ShaderMaterial` per shader, with per-spawn values in instance uniforms.
2. **The first draw of each new shader and mesh pair stalls.** The first draw of a new effect shader took 254 ms. A new additive `StandardMaterial3D` took 195 ms. A second `StandardMaterial3D` with the same settings cost nothing, because Godot shares the generated shader (**verified**, T2). These numbers are on a *software* GPU, so a real GPU will be much faster. How much faster I could not measure (see "What I could not check").
3. **Warm-up works, but only with the real mesh.** Drawing a material once at scale 0.001 in front of the camera moved the compile to that frame, and the real spawn then cost 4 ms (**verified**, T2). In the prototype, warming up shaders on a *quad* still left one compile on the first slash, because the arc mesh has a different vertex layout (no normals) (**verified**, T3). So warm up every *mesh and material pair* an effect uses, on the battle's loading frame. The docs say the same in their own words: material overrides "can't be compiled" at mesh load, and nodes added at run time compile on their first frame [S8, verified].
4. **Big additive quads cost fill rate.** A full-screen flash or a 6 m spark star (HSR's `shine2` is size 6 [R8]) shades every pixel it covers. One or two per hit is fine. Twenty overlapping is not (**guess**, standard GPU behaviour).
5. **One `OmniLight3D` per flash** is what `effects_player.gd` does today [R1, verified]. That is cheap in Forward+'s clustered lighting while shadows are off (**guess**). Keep it to one light per hit.

### 2. Open-source and free Godot effect packs

I read each pack's files and licence where it is open. I did **not run** any third-party pack's code. The sandbox's safety check stopped me from running the maneki-vfx render script, so I treated all packs as read-only references.

| Pack | Licence | Godot version | What is in it | Quality and fit, from reading the files |
|---|---|---|---|---|
| **Godot 4.8 built-ins**: `Trail3D`, GPU particles, `godot-demo-projects/3d/trails` | MIT | 4.8 | Trail node, sword, lightning and smoke trail shaders | Tested. The demo's `trail_sword` shader is an additive texture times colour times brightness [S12, verified]. |
| **REEBOO Stylized VFX Free** [P1] | MIT | made in 4.4, Forward+ | 3 effects (Hit Spark, Sword Slash, Pickup Sparkle), 3 shaders, under 100 particles each, 9.9 MB, repo `fddedf6` (2026-10-20) | The `vfx_slash.gdshader` is the clearest slash-arc shader I found: a head sweeps along an arc mesh's UV (UV.x along the arc, UV.y inner to outer edge), with a "fast start, slow finish" power curve, a hot outer rim and scrolling noise. It reads age from `INSTANCE_CUSTOM` of a one-particle `GPUParticles3D` [P1, verified]. A good reference to copy techniques from. It is a free sample of a paid 25-effect pack. |
| **EDGEFLUX Lite** (the `sword` folder of `godot-4-free-vfx`) [P2] | MIT | 4.4+, all three renderers | `EdgefluxWeaponTrail3D` (Catmull-Rom ribbon), `EdgefluxSlash3D` (crescent, wide, spin, cross, double shapes), `EdgefluxHit3D` (flash, ring, sparks, light pulse), 3 presets, 2 palettes | Its credits say all of it is procedural, with no textures, and written with an AI assistant [P2, verified]. Its palette-resource idea is the same as finding 5. It is a free cut of a paid pack. |
| **godot-4-free-vfx** (whole repo) [P2] | MIT, "Copyright (c) 2026 gennai" | 4.4+ | 136 `.gdshader` files across 13 folders (fire, ice, lightning, sword, ground, magic and more), repo `a4e158b` (2026-12-06), 85 MB | A big library of shader ideas, one style throughout. For our look the `sword`, `ground` and `lightning` folders matter most. |
| **maneki-vfx** [P3] | MIT | needs 4.7+, tested by its author only on macOS 4.7.2 | v0.2.0 (2026-11-28, first public release). Effects are JSON files with layers on a timeline, curves and palette roles (`$core`, `$primary`). Material node graphs are compiled to GLSL. 63 examples including `slash_3d` and `impact_3d`. | The closest thing to "effects as data" that exists for Godot [P3, verified by reading]. Not tested on 4.8. Its docs give a 39 to 98 ms first-spawn build plus 80 to 330 ms cold shader compile, and a `warm_up` call [P3, reported]. Its JSON lives outside Godot's resource system, so the F10 panel and the content validator cannot see it. Its docs also warn that its own hit-stop event and `Engine.time_scale` must not both be used, or the effect holds twice [P3, verified]. |
| **GPUTrail** [P4] | MIT | Godot 4 | A GPU ribbon trail addon, repo `bd0f151` (2026-09-27) | Mostly replaced by the built-in `Trail3D` in 4.8. Not needed. |
| **Binbun Hit FX** [P5] | CC0 | "Godot 4.x" | Free: all shaders and scripts plus 6 hit presets. Full: 28 presets for $5.94 or more. Bundle of 14 packs: $24.99. | Store page only, not opened [P5, reported]. CC0 means we could even commit it. |
| **Vefects Trails VFX** [P6] | "Vefects Free EULA": commercial use allowed, **no redistribution** | 4.7+ | 10 elemental trails, v1.0.4, 26.5 MB, updated 2026-11-26 | Store page only [P6, reported]. Because of the licence it cannot go into this **public** repo. The same applies to their free "Easy Impact Frames VFX" (an inverted black-and-white impact frame with speed lines), listed on the same publisher's page [P6, reported in my earlier reading; not re-checked]. |
| **EffectBlocks** (bukkbeek) [P7] | paid, $9.99 or more, **no redistribution** | 4.x (V4 targets 4.6) | "100+" effects, meshes, textures, shaders | Store page only [P7, reported]. It cannot go into a public repo. |

**Bottom line on packs:** none of them is our look out of the box, and none is a library we should depend on. The two MIT shader sets (REEBOO, EDGEFLUX Lite) are worth reading and borrowing techniques from (MIT allows copying code with the licence notice kept). The built-in `Trail3D` removes the need for any trail addon. Any pack with a no-redistribution licence is ruled out for this repo, because the repo is public (**verified** licence texts, P6 and P7).

### 3. How HSR and Genshin build these effects, and recipes from our own data

**No public HSR or Genshin effects talk exists that I could find.** The HoYoverse GDC talks are about game design (HSR, GDC 2025) and art direction and world building (Genshin, GDC 2021). Their session descriptions do not mention effects [W1, W2, verified]. The Guilty Gear Xrd GDC 2015 deck covers character animation (every frame a key frame, scale animation, no simulation), not effects [W3, verified]. So the best primary data we have is **our own dump of Welt's HSR effects** in `docs/art/welt-effects-ingredients.md` [R8, verified]. Below, each recipe cites the HSR layers it comes from, then says what to build with our own shaders and textures.

**Hit spark** (from `skill01_hit`, Welt's basic contact) [R8, verified]:

| HSR layer | What it is | Life | Size | Our layer |
|---|---|---|---|---|
| `shine1` | glow billboard, emission 10 | **0.05 s** | 2.48 | `FLASH`, ice-white, 0.05 s, scale 2.5 |
| `glow` | softer glow billboard | 0.3 s | 2.31 | `FLASH`, palette accent at low intensity, 0.3 s |
| `shine2` | four-point spark star | 0.2 s | 6 | `FLASH` with the star shape, 0.2 s, large but thin |
| `lizi` + `liziline` | sparks, additive | 0.25 to 1 s | 0.02 to 0.2 | `SPARKS`, gold, speed 1 to 20, life 0.25 to 0.75 |
| `Distortion` | screen-distortion plane | 0.2 s | 3 | optional `DISTORT` ring, heavy hits only |
| ring and noise meshes | dissolving ripple circles | 0.45 to 1 s | 1 to 10 | `RING`, dissolve by noise |

The lesson in the numbers: **the brightest layer lives 0.05 s**, about 3 frames at 60 fps. The big shapes fade over 0.2 to 0.7 s. That is why HSR hits feel sharp and still don't hide the bodies.

**Shockwave ring** (from `skill01_start_hit` → `Ripple_Ring02`: a ripple-circle mesh, swirl-dissolve shader, life 0.7 s, size 2.2; and `skill02_hit01` → `Smoke_Slow`: ripple-circle mesh, life 0.2 s, size 5) [R8, verified]. Build: a flat ring mesh on the ground, scale from small to 2.5 m fast then slow (ease out), a thin bright band with scrolling noise, fading out over 0.4 to 0.7 s, plus a second, thinner ring in the accent colour 0.05 s later. Tested (finding 8).

**Slash arc**: Welt fights with a cane, so his dump has no sword slash. The closest HSR pieces are `skill02_hit01`'s `Star` (dissolving streak lines flying inward at speed -6.23) and `crannyline` (dissolving line textures) [R8, verified]. The arc recipe below is therefore built from the open shaders (REEBOO, maneki-vfx's `slash_3d` example) plus the art target, and is a **guess** about how HSR builds it. Build: a crescent mesh (thin at both tips), UV.x along the swing. The head sweeps from tail to tip with a "fast then slow" power curve (REEBOO uses 0.45 [P1]). The outer edge is brightest, white at the very edge, the body is in the move's accent colour, and noise eats it away as it ages. maneki-vfx's slash uses the same three-layer split: a glint at the start (0.05 s), the arc body (0.34 s) and a thin leading-edge line (0.24 s) [P3, verified]. Tested (finding 8).

To get *verified* HSR numbers for a slash, dump one sword user's effects (for example HSR's Jingliu) with the same AnimeStudio recipe that made the Welt list [R8]. Brief 02 covers the terms-of-service side of that.

**Ultimate light pillar**: Welt's set has one light column: `mazeskill_appear` → `shine01`, a glow mask on a cylinder mesh (`Fx_Cylinde_05_3`), life 0.3 s, size 6.83 [R8, verified]. His ultimate is a black hole, not pillars. Recipe (**guess**, built from that layer plus standard technique): an open cylinder (UV.y up) with an additive shader. Fade it toward the top with a vertical gradient, scroll noise upward, and brighten the edges with fresnel. Make the radius grow fast from 0.2 to full width in about 0.1 s, then thin to nothing over 0.3 to 0.5 s while the height keeps rising. Put a thinner white core cylinder inside, a ground ring and flash at the base, and sparks rising. Not built or tested.

### 4. Effects as data: the proposed schema

The schema keeps every number you would tune as a flat `int` or `float`, so the existing F10 panel can show it without changes to `TuningFields`. I checked this: running the same field filter as `TuningFields.numeric_fields` (copied into scratch) on the prototype's layer class listed 13 tunable fields: `palette_slot`, `intensity`, `start`, `duration`, `scale_start`, `scale_end`, `scale_ease`, `fade_ease`, `arc_degrees`, `arc_width`, `count`, `speed_min`, `speed_max` (**verified**, T3). The enums (`kind`, `attach`) and vectors (`offset`, `rotation_degrees`) are left out, as intended. Fields with `@export_range` hints bring their own slider range, so no new `tuning_ranges.tres` entries are needed [R5, verified].

```gdscript
class_name VfxLayer
extends Resource
## One piece of an effect. Every number a person tunes is a flat int or float, so F10 shows it.
enum Kind { FLASH, ARC, RING, PILLAR, SPARKS, TRAIL, SCENE }
enum Attach { TARGET_CHEST, TARGET_FEET, ACTOR_WEAPON, ACTOR_CHEST, ACTOR_FEET }
@export var kind: Kind = Kind.FLASH
@export var attach: Attach = Attach.TARGET_CHEST
@export var texture: Texture2D            ## optional; empty = the shader's procedural shape
@export var scene: PackedScene            ## only for Kind.SCENE (hand-keyed set pieces)
@export_range(0, 7) var palette_slot: int = 0
@export_range(0.0, 10.0, 0.05) var intensity: float = 1.0
@export_range(0.0, 2.0, 0.01) var start: float = 0.0       ## seconds after the cue
@export_range(0.01, 3.0, 0.01) var duration: float = 0.3
@export_range(0.0, 10.0, 0.05) var scale_start: float = 1.0
@export_range(0.0, 10.0, 0.05) var scale_end: float = 1.0
@export_range(0.05, 8.0, 0.05) var scale_ease: float = 0.4  ## Godot ease(): <1 fast then slow
@export_range(0.05, 8.0, 0.05) var fade_ease: float = 1.0
@export_range(10.0, 360.0, 1.0) var arc_degrees: float = 160.0   ## ARC only
@export_range(0.02, 1.0, 0.01) var arc_width: float = 0.35       ## ARC only, share of radius
@export_range(1, 200) var count: int = 24                        ## SPARKS only
@export_range(0.0, 40.0, 0.1) var speed_min: float = 3.0         ## SPARKS only
@export_range(0.0, 40.0, 0.1) var speed_max: float = 9.0         ## SPARKS only
@export var offset: Vector3 = Vector3.ZERO           ## in the attacker-to-target frame
@export var rotation_degrees: Vector3 = Vector3.ZERO

class_name VfxDef
extends Resource
## A named effect: layers on one short timeline. A timeline cue `vfx` with this id plays it.
@export var id: StringName
@export var layers: Array[VfxLayer] = []
```

**How it plugs in** (a proposal; none of it is built in the repo):

- Files: `content/presentation/vfx/<id>.tres`, one `VfxDef` each, plus one `content/presentation/vfx_palette.tres`. That follows CLAUDE.md's rule that presentation numbers live in `content/presentation/*.tres` [R11, verified].
- `EffectsPlayer.play_named_effect(name, at)` first looks for a `VfxDef` with that id. If it finds none, it falls back to today's `EffectStyle` path, so nothing that works now breaks. It needs the attach points, not only `at`: the cue player already has the actor and the target, and `CombatantView` has `chest_position()` and `muzzle_position()` [R3, verified]. Feet and weapon points would be new small functions.
- `VfxPlayer` (one node under the battle) builds one shared `ShaderMaterial` per shader at start, and spawns layers with per-node instance uniforms (`tint`, `intensity`, `progress`, `fade`). It drives `progress` from its own `_process(delta)`. Because `delta` already includes `time_scale`, F6 slows it and F7 freezes it with no extra code (**verified**, T1 and T3). Hit-stop does not touch it, which matches spec 07 [R7].
- Instance uniforms allow at most 16 per shader and cannot hold textures [S10, verified]. The prototype uses 4. A textured layer picks its texture through a shared uniform or a texture array indexed by an instance-uniform int, which is the docs' own workaround [S10, verified].
- Content validation (a proposal): `start + duration` is at most 3 s for a basic and 7 s for an ultimate (from the art target's pacing [R12]), `palette_slot` exists, and `SCENE` layers have a scene.
- F10: today the panel builds sections for the last move's timeline, camera shots, feedback and camera rig [R5, verified]. One new section, "effects of the last move", would list each `VfxLayer` of the `VfxDef`s its cues played. That is a small change to `tuning_panel.gd`, not made here.

### 5. Colour rules: one palette resource

```gdscript
class_name VfxPalette
extends Resource
## The art target's colours. Layers name a slot number, never a colour.
## 0 ice-white, 1 gold, 2 cyan, 3 crimson, 4 obsidian (dark backing, not additive)
@export var colors: Array[Color] = [Color("eaf6ff"), Color("ffc24a"), Color("3fe0ff"), Color("ff2a4a"), Color("0b0d14")]
@export_range(0.0, 8.0, 0.05) var hdr_boost: float = 2.0   ## lifts additive layers over the glow threshold
```

Rules, taken from `docs/art/target.md` [R12, verified for the palette words and loudness levels; the slot roles are my **guess** at turning them into rules]:

1. **White is the hot core** of every effect: the edge of a slash, the centre of a flash. Shaders mix toward white where the shape is brightest, so the palette colour sits on the body and the glow.
2. **One accent per move, plus white.** Basic: cyan trail and arc with gold sparks ("tight burst of cyan/gold sparks"). Heavy: add gold rings. Crit and enemy-heavy: crimson. Don't put three hues in one hit.
3. **Obsidian is for dark backing only**, drawn with normal (alpha) blend behind a bright shape to add contrast. It is never additive (adding near-black does nothing).
4. **Brightness comes from `intensity` times `hdr_boost`, never from the colour itself.** That keeps the palette editable as plain colours, and works around `Trail3D`'s vertex colours being clamped to 0..1 [S7, verified].
5. A palette slot is an `int`, so F10 can switch a layer's colour live. The colours themselves are edited in the inspector, because F10 does not edit `Color` [R5, verified].

I chose a palette `.tres` over Godot's global shader uniforms because global uniforms are declared in `project.godot`, and the repo keeps tunable numbers in `content/` [S10, R11, verified].

### 6. The first three effects to build, and what goes into each

All three were built in the scratch prototype from four layer kinds and one shader file (finding 8, picture below).

1. **`hit_spark`** (basic contact, frame 12 of `basic_melee`): a `FLASH` in ice-white for 0.05 to 0.08 s at scale 1.6 → 2.4; `SPARKS` in gold, 24 to 30 particles, speed 4 to 11, life 0.35, with gravity and damping; a small cyan `FLASH` glint 0.02 s later, 0.15 s long. Next tuning step from the HSR numbers: shorten the white flash to 0.05 s and widen the spark speed range to 1 to 20.
2. **`slash_arc`** (the same contact, with the hit spark): two `ARC` layers, 150° wide. One is ice-white, 0.22 s, width 0.3. The other is cyan, 0.26 s, width 0.5, starting 0.02 s later. The arc's centre sits about one radius to the side, so the curve passes through the target's chest, and it is tilted 30°. Plus the built-in `Trail3D` on the weapon during the travel beat (frames 6 to 12) for the "thin ice-white sword trail".
3. **`shockwave_ring`** (the hold beat, and heavy hits): two flat `RING` layers on the ground. One is ice-white, 0.45 s, scale 0.3 → 2.6. The other is cyan, 0.5 s, starting 0.05 s later. Plus a low gold `FLASH` at the feet, 0.12 s.

Ingredients the repo already has: Welt's ring and ripple meshes and glow, spark and noise textures in `assets/effects/welt/` [R4]. The prototype needed none of them: the shapes are generated and the noise is procedural. Swapping in our own textures later is one `texture` field per layer.

### 7. Particles, mesh and shader, or AnimationPlayer: the decision

- **Mesh plus shader, driven by data**, for every shaped layer (flash, arc, ring, pillar, shell). Tested, tunable in F10, and it follows pause and slow-mo.
- **`GPUParticles3D`, driven by data**, for anything that is "many small things". Tested.
- **`Trail3D`** for weapon trails. Tested. Remember "only one active trail" per node: re-enabling `emitting` clears the old trail [S5, verified]. So use one `Trail3D` per weapon, toggled by the travel beat.
- **`AnimationPlayer` scenes** only as a `SCENE` layer for hand-keyed set pieces such as an ultimate. Not for basics, where a data list is faster to tune.

### 8. Tests I ran (scratch project, Godot 4.8-stable, Forward+, software Vulkan)

**T1. Do shader `TIME` and GPU particles follow `time_scale`?** A quad shows `fract(TIME * 0.25)` in red, and one GPU particle moves at 1 m/s. I took four 0.6 s phases of wall-clock time [**verified**]:

| `time_scale` | Shader red channel change | Particle moved |
|---|---|---|
| 1.0 | +0.165 | 35 px |
| 0.0 | 0.000 | 0 px |
| 0.25 | +0.031 | 9 px |
| 1.0 | +0.114 | 36 px |

The red values are in sRGB, so they are not linear in time, but the particle distance is: about a quarter at 0.25. The engine source agrees. `Main::iteration` scales the process step by `time_scale` [S2], the renderer advances shader `TIME` by that scaled step [S3], and GPU particles use the frame delta times `speed_scale` [S4] (all verified in source). **Meaning for us:** F6 slow-mo and F7 pause already slow and freeze shader effects and GPU particles. The F7 pause test on the prototype's slash and on a `Trail3D` both changed **0 pixels** over half a second.

**T2. What does the first spawn cost?** I spawned effect materials one at a time and read the pipeline-compile monitors and the frame time [**verified**, software GPU]:

| Step | Frame time | New surface compiles |
|---|---|---|
| A. new shader, first draw | 254 ms | 1 |
| B. new `Shader` object with the *same code*, new material | 30 ms | 1 |
| C. new additive `StandardMaterial3D`, first draw | 195 ms | 1 |
| D. another `StandardMaterial3D` with the same settings | 4 ms | 0 |
| E. warm-up: draw at scale 0.001 | 180 ms | 1 |
| F. real spawn after warm-up | 4 ms | 0 |
| baseline frame | 3.4 ms | 0 |

**T3. Prototype of the schema with three effects.** Four layer kinds, one shader file with instance uniforms, a generated crescent mesh, a generated ring mesh and `GPUParticles3D` sparks. A stand-in capsule plays the target, and the camera is placed roughly where the battle camera sits. Contact sheet (columns at 0.03, 0.07, 0.12, 0.18, 0.26 and 0.38 s; rows: `hit_spark`, `slash_arc`, `shockwave_ring`). The picture is described rather than attached, because the brief asks for the report only:

- Row 1: a white star flash sits *behind* the capsule (the body hides its centre), then about 30 gold dots spray out and fall.
- Row 2: a white crescent with a cyan inner band sweeps from the lower right, up across the capsule's left side, and breaks up into streaks by 0.18 s.
- Row 3: a white ring and a cyan ring race out across the floor from the feet and thin out. The body is untouched.

Warm-up drew the three shader shapes on quads. The first real play still compiled once in `hit_spark` and once in `slash_arc`. The likely causes are the sparks' dot material, which was not warmed, and the arc mesh, whose vertex layout differs from the quad's. That is trap 3 above.

**T4. "Effect visible but does not cover the pose."** This is a test the brief asks for, and it works. The effect nodes go on their own visual layer (layer 2). A white, unshaded twin of the body goes on layer 3, used only as a mask. At each sample time I freeze the game with `time_scale` 0 (T1 shows this holds the effect still) and take three pictures of the same instant: everything, body only, and mask only. "Washed out" means a body pixel whose brightness changed by more than 0.35. "Visible" counts effect pixels off the body:

| Effect | Worst share of body pixels washed out | Samples over 30% | Effect visible off the body |
|---|---|---|---|
| `hit_spark` | 5.0% | 0 | yes, at every sample before 0.38 s |
| `slash_arc` | 24.7% (at 0.07 s) | 0 | yes, until 0.26 s |
| `shockwave_ring` | 3.5% | 0 | yes, at every sample |

An earlier, broken version of the spark layer (huge glowing blobs) scored **99.9%**, which shows the test catches the failure the art target warns about ("never opaque smoke hiding poses" [R12]). Proposed pass rule (**guess**, to be tuned by eye): no more than 30% of body pixels washed out at any sample, except during a flash of up to 0.1 s. In the game it would run with the real character, through the same `xvfb` and lavapipe route as `tools/screenshot.sh` [R10]. `--headless` cannot run it, because it draws nothing.

---

## Options

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| **A. Keep `effects_player.gd` and tune it** | Works today. Nothing to build. | 0 days now, but every new effect is new GDScript | Effects stay code. No layers, no per-effect F10 section, and the colours sit in 10 style files instead of one palette. It does not scale to 20+ moves. |
| **B. Our own `VfxDef` library** (recommended) | Effects as `.tres` data in `content/`, F10-tunable, one palette, follows slow-mo and pause, a pose-cover test, no new dependency | About 2 to 3 days for the player, 4 or 5 shaders, three effects, the F10 section and the test (**guess**, from the prototype taking under a day in scratch) | We own the code. The pillar and distortion layers are untested. |
| **C. Adopt maneki-vfx** | A mature data format, 63 examples, a palette-role system, an agent skill that writes effects | About 1 day to try it in a branch, then learning its format | v0.2.0, first public release about two weeks ago, needs 4.7+, never tested on 4.8 or Windows by its author. Its JSON sits outside Godot resources, so no F10 and no content validator. Its own hit-stop clashes with our `time_scale`. |
| **D. Buy a pack** (EffectBlocks $9.99, Binbun full $5.94, the paid EDGEFLUX or REEBOO packs) | Lots of ready effects | $6 to $25 | No-redistribution licences cannot go in this public repo (Binbun is CC0 and can). None of them is our art target. It doesn't solve the data or tuning problem. |
| **E. One hand-keyed `PackedScene` with an `AnimationPlayer` per effect** (brief 02's step 6) | Full artist control, timeline view in the editor | Per effect, hours of keying | Slow to tune. Keys are not visible to F10. Best kept as a layer type inside B for ultimates. |

## Recommendation

**Go with B: our own small `VfxDef` library**, with `SCENE` layers as the way in for hand-keyed ultimates (E), and technique borrowed from the MIT shader packs (REEBOO's slash shader, EDGEFLUX Lite).

**Why:** it is the only option that fits the repo's rules (data in `content/`, F10 tuning, the content validator) and the art target (one palette, sharp short flashes, pose-safe). Its engine parts are already shown to work on Godot 4.8 in the same render setup the repo uses. maneki-vfx is the strongest alternative. Its format and its "palette roles" idea are worth copying, but it is two weeks old and sits outside Godot's resource system.

**What to try first, in order:**

1. Add `VfxLayer`, `VfxDef`, `VfxPalette` and `VfxPlayer` under `game/content_types` and `game/battle`, with the shader from the prototype (the flash, arc and ring branches) as `vfx_layer.gdshader`. Hook `play_named_effect` with the `EffectStyle` fallback. About 1 day.
2. Make `welt_basic_contact.tres` = `hit_spark` + `slash_arc`, and `welt_basic_hold.tres` = `shockwave_ring`. Point the `vfx` cues in `basic_melee.tres` at them, and run `--rehearse=welt --rehearse-move=basic`. About half a day, plus the owner's tuning in Phase C.
3. Warm up every mesh and material pair on the battle's first frame. Check the pipeline monitors in the debugger stay flat on the first hit, on the Windows `Godot.exe`. About 2 hours.
4. Add the F10 "effects of the last move" section and the pose-cover test as an integration test run through the `xvfb` route. About 1 day.
5. Only then: the `PILLAR` and `DISTORT` layers for heavy and ultimate moves, and `Trail3D` on the weapon.

## What I could not check, and a critical look at this report

- **No third-party pack was run.** The sandbox's safety check blocked running maneki-vfx's render script, so I did not run any pack's code. Their quality notes come from reading their shaders and scenes, not from seeing them.
- **Real-GPU compile times are unknown.** All timings are from a software Vulkan driver (llvmpipe). The *counts* of pipeline compiles are reliable. The milliseconds are not, and the stall on an RTX-class GPU with Godot's ubershaders will be far smaller. Step 3 above measures it.
- **Windows was not tested.** Everything ran on Linux. The game uses Windows `Godot.exe` as well. Nothing used here is Linux-specific, but it is untested.
- **HSR slash and pillar recipes are guesses**, built from techniques in open packs and one cylinder layer in the Welt dump. The hit spark and ring recipes rest on dumped numbers. The dump lacks emission and burst counts (the parser could not read those modules [R8]), so particle *counts* are still a guess until brief 02's decoder runs.
- **The pose-cover threshold (30%, flash 0.1 s) is a starting guess.** It needs one look by the owner at a real Welt hit to set it.
- **Not tested:** `PILLAR`, distortion, depth fade, flipbooks, particle trails, `AnimationPlayer` under `time_scale`, and the 4.8 particle changes I list only from the changelog.
- **Possible missed opportunity:** VisualShader node groups (subgraphs) are new in 4.8 (GH-99404) [S6, verified in the changelog]. If the owner prefers node graphs to code, the layer shader could be a VisualShader. I did not try it.
- **Self-check:** I re-read the brief's six questions and five gaps. Questions 1 to 6 are answered in findings 1 to 6. The gaps are covered too: the reusable library (findings 4 and 8), the particles-or-mesh decision (finding 7), the unknown tools (findings 1 and 2), F10 tuning (finding 4) and the pose test (T4).

---

## Sources

All read on 2026-12-14 unless another date is given. "Stored copy" means the fetch tool served a cached page from that date.

**Godot engine and docs**

- S1. Godot 4.8-stable release, tag `6b1d9928d` (2026-12-10). https://github.com/godotengine/godot/tree/4.8-stable. The Linux binary's SHA-512 matched the official `SHA512-SUMS.txt`: https://github.com/godotengine/godot/releases/tag/4.8-stable (verified).
- S2. `main/main.cpp`, lines 4982 to 4986 and 5108 (process step times `time_scale`). https://github.com/godotengine/godot/blob/4.8-stable/main/main.cpp#L4982-L4986 (verified).
- S3. `servers/rendering/renderer_rd/renderer_compositor_rd.cpp`, lines 123 to 129 (shader `TIME` += frame step). https://github.com/godotengine/godot/blob/4.8-stable/servers/rendering/renderer_rd/renderer_compositor_rd.cpp#L123-L129 (verified).
- S4. `servers/rendering/renderer_rd/storage_rd/particles_storage.cpp`, lines 1612 to 1630 (particle delta = frame delta × `speed_scale`). https://github.com/godotengine/godot/blob/4.8-stable/servers/rendering/renderer_rd/storage_rd/particles_storage.cpp#L1612-L1630 (verified).
- S5. `doc/classes/Trail3D.xml` (`emitting` note: only one active trail; `mesh_alignment`, `material_mode`; shader example with `CUSTOM0`) and `scene/3d/trail_3d.cpp` line 697 (uses `get_process_delta_time()`). https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/Trail3D.xml, https://github.com/godotengine/godot/blob/4.8-stable/scene/3d/trail_3d.cpp#L697 (verified).
- S6. Godot 4.8 `CHANGELOG.md`: Trail3D added (GH-117107), `LineBase3D` (GH-124741), particle `finished` respects `speed_scale` (GH-119720), preserve colour flag (GH-120764), animation separate from billboard (GH-120786), angle curve range (GH-123959), proximity-fade fixes (GH-117270, GH-124201), VisualShader node groups (GH-99404). https://github.com/godotengine/godot/blob/4.8-stable/CHANGELOG.md (verified that the entries exist; the behaviour of each is reported).
- S7. Docs, "3D trails" (Trail3D since 4.8; works in all renderers; particle trails Forward+ and Mobile only; HDR vertex colours clamped, so use a brightness uniform; Local alignment for sword slashes). https://github.com/godotengine/godot-docs/blob/4.8/tutorials/3d/using_trail_3d.rst (verified, branch `4.8` at `c82889b`).
- S8. Docs, "Reducing stutter from shader (pipeline) compilations" (Mesh, Surface and Draw steps; "material overrides can't be compiled on this step"; monitors). https://github.com/godotengine/godot-docs/blob/4.8/tutorials/performance/pipeline_compilations.rst (verified).
- S9. Docs, "Screen-reading shaders" (3D screen copied once, after opaque and before transparent; screen-reading materials count as transparent). https://github.com/godotengine/godot-docs/blob/4.8/tutorials/shaders/screen-reading_shaders.rst (verified).
- S10. Docs, "Shading language": per-instance uniforms (no textures or arrays, a practical limit of 16 per shader) and global uniforms (Project Settings → Shader Globals). https://github.com/godotengine/godot-docs/blob/4.8/tutorials/shaders/shader_reference/shading_language.rst (verified).
- S11. Docs, 3D particles: process material properties, `one_shot`, `explosiveness`, visibility AABB, trails. https://github.com/godotengine/godot-docs/tree/4.8/tutorials/3d/particles (verified).
- S12. `godot-demo-projects`, `3d/trails` at `64e8cd6` (2026-12-11), MIT; `trail_sword` shader is additive texture × colour × brightness. https://github.com/godotengine/godot-demo-projects/tree/64e8cd6/3d/trails (verified).

**Packs**

- P1. REEBOO Stylized VFX Free, repo `fddedf6` (2026-10-20), MIT; `addons/reeboo_vfx/shaders/vfx_slash.gdshader`, `effects/slash.tscn` (Arc, Echo, Glint, Sparks particle nodes). https://github.com/REEBO0/reeboo-stylized-vfx-free, Asset Library entry 5561 v1.2.0: https://godotengine.org/asset-library/asset/5561 (verified).
- P2. godot-4-free-vfx, repo `a4e158b` (2026-12-06), MIT "Copyright (c) 2026 gennai"; `sword/README.md` and `sword/CREDITS.txt` (EDGEFLUX Lite, procedural, no textures, 4.4+). https://github.com/kai777123/godot-4-free-vfx. Full paid version: https://gennai.itch.io/edgeflux-melee-combat-vfx (verified for the repo; the paid page reported, not opened).
- P3. maneki-vfx, repo `38e2a71` (2026-11-29), MIT, v0.2.0 (2026-11-28); `README.md`, `docs/limits.md`, `CHANGELOG.md`, `addons/maneki_vfx/examples/slash_3d.vfx.json`. https://github.com/francosae/maneki-vfx (verified by reading; costs and timings are the author's, so reported).
- P4. GPUTrail, repo `bd0f151` (2026-09-27), MIT. https://github.com/celyk/GPUTrail (verified).
- P5. Binbun, "Hit FX - Godot 3D Effects", CC0, free 6 presets, full $5.94 or more, bundle $24.99. https://binbun3d.itch.io/hit-fx (reported, stored copy, date not shown).
- P6. Vefects, "Trails VFX", Vefects Free EULA (no redistribution), Godot 4.7+, v1.0.4, updated 2026-11-26. https://store.godotengine.org/asset/vefects/trails-vfx/ (reported, stored copy 2026-12-08). Publisher page with their other assets: https://store.godotengine.org/publisher/vefects/ (reported).
- P7. bukkbeek, "EffectBlocks", $9.99 or more, no redistribution, "100+" effects, V4 targets Godot 4.6. https://bukkbeek.itch.io/effectblocks (reported, stored copy 2026-12-13).

**Talks and articles**

- W1. GDC 2025, "'Honkai: Star Rail': Reimagining RPGs for Mass Audiences and Broad Appeal", Chengnan An (HoYoverse). The description covers design and content updates, not effects. https://gdcvault.com/play/1035480/-Honkai-Star-Rail-Reimagining (verified, stored copy 2026-10-20).
- W2. GDC 2021, "'Genshin Impact': Crafting an Anime-Style Open World", Haoyu "Hugh" Cai. Art style, design and pipeline, not effects. https://www.gdcvault.com/play/1027539/-Genshin-Impact-Crafting-an (verified).
- W3. Junya C. Motomura, "GuiltyGearXrd's Art Style: The X Factor Between 2D and 3D", GDC 2015 slides (animation slides 26 to 28; no effects content). https://www.ggxrd.com/Motomura_Junya_GuiltyGearXrd.pdf (verified, stored copy).
- W4. 80.lv, "Creating Stylized Combat VFX in the Zelda Style", Soenke Seidel, 2021-01-21 (flow-map dissolve, frame-buffer distortion for shockwaves, reuse of layers). https://80.lv/articles/creating-stylized-combat-vfx-in-the-zelda-style/ (reported, stored copy 2026-12-13; general technique only).

**This repo** (`main` at `22daed5`)

- R1. `game/battle/effects_player.gd` (procedural effects, `_mat()`, `play_named_effect`, preloaded shaders), `game/battle/vfx_bubble.gdshader` (fresnel 2.5), `vfx_trail.gdshader`, `vfx_overlay.gdshader` (verified).
- R2. `game/content_types/effect_style.gd` and `content/presentation/styles/*.tres` (10 styles); `game/content_types/effect_data.gd` (verified).
- R3. `game/battle/cue_player.gd` (`_vfx` → `play_named_effect`), `game/content_types/timeline_cue.gd`, `content/presentation/timelines/basic_melee.tres`, `game/battle/combatant_view.gd` (`chest_position`, `muzzle_position`) (verified).
- R4. `docs/research/results/02-extract-vfx-and-particles.md` (shader families, module mapping, Welt basic plan) (verified).
- R5. `game/battle/tuning_fields.gd` (`numeric_fields`), `game/battle/tuning_panel.gd` (verified).
- R6. `game/battle/battle_clock.gd` (only writer of `Engine.time_scale`; pause = 0) (verified).
- R7. `docs/specs/07-golden-stage.md` (hit-stop freezes bodies, not the world; new effects are Phase C) (verified).
- R8. `docs/art/welt-effects-ingredients.md` (`skill01_hit`, `skill01_start_hit`, `skill02_hit01`, `mazeskill_appear` layer tables; dump method and its limits) (verified).
- R9. `content/presentation/vfx.tres` (glow on, HDR threshold 0.9) (verified).
- R10. `tools/screenshot.sh` (invisible capture with the Linux Godot under `xvfb`, Forward+ on lavapipe) (verified).
- R11. `CLAUDE.md` (presentation numbers in `content/presentation/*.tres`) (verified).
- R12. `docs/art/target.md` (palette; effect loudness per move; sword-slash beat sheet; readability rule) (verified).

**My own tests** (scratch, not committed): T1 `time_scale` test, T2 first-spawn compile test, T3 three-effect prototype with the F10 field check, T4 pose-cover test. All run on 2026-12-14 with Godot 4.8-stable on Linux, Forward+, mesa lavapipe (llvmpipe, Vulkan 1.4.318), `xvfb`, `--fixed-fps 60` for T3 and T4.

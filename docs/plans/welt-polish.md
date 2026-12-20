# Welt polish plan: basic, light, heavy and ultimate

**Summary:** Welt's four moves work, but they are slow, travel when they shouldn't, and their effects are small, flat and wrongly coloured. Three slices fix this, ordered by how much better the battle will look. Every slice uses only files already in the repo.

Written 2026-12-20. It follows the golden battle plan (`docs/plans/golden-stage.md`).

## Rules every slice follows

- **No new assets.** That means no new textures, models, sounds or animation clips. Every layer below names the existing file it uses:
  - textures in `assets/effects/welt/textures/`
  - meshes in `assets/effects/welt/meshes/` (`.obj`)
  - sounds in `assets/audio/welt/`
  - animation clips listed in `pipeline/welt/clips.json`

  New `.tres` data, `.tscn` scenes that arrange those files, and shader code are fine.
- **Every look and timing number goes in a `.tres` under `content/`**, never in a `.gd` script (the project's main rule, in `CLAUDE.md`).
- **Hits and combat rules don't change.** That covers hit count, damage, the sim and clip hit marks. Taking out a walk to the target only changes how the move is shown.
- **The effects are our own designs.** The Star Rail footage below is a reference for pacing, staging, camera, how heavy each hit feels and how easy it is to read. It is not a source of effect designs. Don't open Star Rail's effect data, don't extract audio, and never call our effects Star Rail's.
- **Checking:**
  - Use the invisible capture route only (`docs/testing.md`), one Godot run at a time.
  - Run `tools/verify.sh` before saying a slice is done.
  - visual-qa checks for broken things. The owner judges feel by playing.

## How to read the timing numbers

- Seconds in the targets are counted from the moment the move starts (when the player confirms it).
- Timeline cue `frame` values are counted from the contact frame (the hit), at the timeline's fps.
- Fx schedule `start` values are seconds from the moment the `fx_schedule` cue fires.

## What looks weak today, move by move

These come from our captures of 2026-12-20, made with `tools/move_strip.sh`. The reference is a public Welt kit showcase video (YouTube `dL2CLnr3RxY`); frames are in `reports/hsr_ref/welt/`.

### Basic attack (Star Rail name "Gravity Suppression")

| | Ours today | Reference |
|---|---|---|
| Movement | Walks to the dummy and back (it uses the generic `basic_melee` timeline, because Welt's skin has no basic entry) | Casts from where he stands |
| Hit lands | About 1.5 s | About 1.0 s |
| Total time | About 2.8 s | About 1.3 to 1.5 s |
| Build-up | Nothing on the cane before the hit | Cane raised by 0.5 s; orb at the cane tip at 0.67 s; it reaches the target by 0.83 s |
| Hit | Small gold square frame and a thin ring | A dark ring with a red edge, then the number |
| Camera | Close behind Welt during the long walk back, which looks awkward | Slightly over the shoulder, then on the target |

### Light (our version of his skill, "Edge of the Void")

| | Ours today | Reference |
|---|---|---|
| Movement | Walks in and out | No travel |
| Hit times | 0.53, 1.33 and 1.6 s | First hit about 0.5 s after the start, bounces about 0.17 s apart |
| Total time | About 3 s, including about 1.3 s of idle at the end | About 1.7 s |
| Between Welt and the target | Nothing links them | Visible beam or lines from the cane to the target, and a large flash across the screen on the last hit |
| Hit look and colour | White and gold flares, and a flat blue ring for the collapse, which isn't Welt's colour | |

### Heavy (`Ani_MazeSkill01`)

- **No reference footage.** Welt has only one skill in Star Rail; the video shows a "no footage" card for his field technique. Pacing is borrowed from the skill and the ultimate: build-up of 0.4 s or less, a heavy crush on the target, and a short held aftermath.
- **The clip is a short field gesture.** Welt barely moves and there is no wind-up.
- **Hit at about 0.5 s with weak visuals:** flat pink rings that face the camera and a black disc.
- **The damage number shows before the effect.**
- **From about 1.6 s nothing is on screen**, and the move just idles.

### Ultimate (the black hole)

**What already works:**
- the portrait card, the "WELT" banner and the takeover
- the black-and-white speed-line impact frame at about 5.9 s

**What is weak:**
- From about 3.2 to 4.8 s the black hole is small and far away in a wide shot.
- The whole scene is tinted orange and gold, so Welt's purple is weak.
- There is no charge on the cane during the build-up.
- The collapse at about 5.3 s reads as a lit ball.
- From about 7.5 to 9.3 s the camera stays on Welt's face and body instead of on the damaged enemies.

**Reference beats** (times from the card):
- card
- caster about 0.5 s later
- a tight, tilted shot with charge on the cane about 1.0 s later
- a ringed black hole filling the shot on the target about 1.5 s later
- a pull or tunnel moment
- a short whiteout, then black
- a short caster close-up
- the impact held on the target
- back to the battle

**What every reference move shares:**
- a build-up
- a quiet hold
- a very fast hit
- an aftermath held on the target
- one strong colour: magenta and purple, with black

## Shared groundwork (inside slice 1; later slices reuse it)

There are two small engine gaps. Slice 1 adds both. If slice 2 or 3 runs first, it adds them first; each is about 5 turns of work.

1. **Meshes in SceneFx.**
   - SceneFx (`game/battle/scene_fx.gd`, Welt's hit effects) has a `MESH` shape, but it reads `mesh_scene`, which must be a PackedScene. The `.obj` files import as a plain Mesh.
   - Fix: add `@export var mesh: Mesh` to `game/content_types/scene_fx_layer.gd`. In `scene_fx.gd`, use it before `mesh_scene`.
   - Fx schedules need nothing new: they take a `.tscn` scene, so a tiny scene holding a SceneFx node is enough.
2. **Textures that pack several masks into the red, green and blue channels.**
   - Many of Welt's textures are packed this way, for example `Lightning_03/05/07`, `Trail_100` and `Noise_43`.
   - `QUAD` and `SPARKS` draw through a StandardMaterial3D, so these show as raw red, green and blue.
   - Fix: add `@export var texture_channel: int` to the SceneFx layer data. Its values are -1 for the full colour image (today's behaviour), or 0, 1, 2 or 3 to use red, green, blue or alpha as a white mask.
   - When it is 0 or more, draw that layer with a new small shader, `game/battle/scene_fx_mask.gdshader`. It takes the chosen channel as alpha, multiplies by the layer colour, and is additive or blended.
   - Add an `erode` setting to that shader (the mask cuts away over the layer's life, using `Noise_17`) so hits break up instead of just fading.
   - Add both new fields to `tools/validate_content.gd`.

---

## Slice 1: basic and light become ranged casts (biggest visible gain)

**Why first:** the basic is the move the player sees most often. Taking out the walks makes both moves about half as long, which fixes the pacing of the whole battle.

**Reference targets:**

| Move | Cane charge visible | Projectile or beam | Hits land | Total time |
|---|---|---|---|---|
| Basic | 0.45 to 0.55 s | Orb leaves the cane at about 0.85 s and flies for about 0.2 s | 1.067 s (Welt's `Skill01` hit mark, unchanged) | 1.3 to 1.5 s |
| Light | 0.15 to 0.35 s | Beam from the cane at each hit | 0.417, 0.967 and 1.1 s (`Skill02` hit marks, unchanged) | 1.6 to 1.8 s |

### Files

- **New `content/presentation/timelines/welt_basic.tres`** (fps 30, contact frame 32, which is 1.067 s). Its cues:
  - no `travel` or `return`
  - `fx_schedule` cue for `welt_basic`, scope MOVE, at the start
  - `camera_move` to the new `welt_cast` at frame -32
  - at frame 0: `vfx`, `sfx`, `flash`, light `hitstop` and light `shake`
  - `number` at frame +2, so the number lands just after the effect, not before it
  - camera `idle` at frame +10
- **`content/skins/welt_default.tres`:** add `basic` to the `timelines` dictionary so it points to the new timeline.
- **`content/presentation/timelines/welt_light.tres`:**
  - remove the `travel` and `return` cues
  - add an `fx_schedule` cue for `welt_light` (scope MOVE)
  - put the `number` cue 2 frames after each hit
  - move the camera `idle` to about 0.4 s after the last hit, which cuts the 1.3 s idle tail
  - keep the hits as they are
- **New `content/presentation/camera/moves/welt_cast.tres`:**
  - Key 1: an over-the-shoulder shot behind Welt (back about 3.2, side about 1.2, height about 1.6), looking at the target.
  - Key 2: at the hit, the shot eases about 15% toward the target.
  - The light move uses this same camera move instead of `light_shot`.
- **New schedules** `content/presentation/fx_schedules/welt_basic.tres` and `welt_light.tres`.
- **New small SceneFx scenes** in `assets/effects/welt/` for each effect, plus their looks as `content/presentation/welt_*_look.tres`. Rework the current `welt_basic_hit_look.tres` and `welt_light_hit_look.tres` instead of adding a second set.

### What to build

**Basic**

| Effect | When and where | What it's made of (existing files) |
|---|---|---|
| Cane charge | 0.45 s, attached to WEAPON, stays 0.5 s | A purple glow (`Spark_06`). A small starburst (`Star_01`) that spins. Sparks being pulled in (`Spark_05`). |
| Orb | 0.85 s, flies to the target in 0.2 s | A dark core (`Spark_09`) with a purple rim (`Spark_07`), and a short tail made from the `Eff_Model_Trail_03` mesh |
| Hit | At the hit, on the target | A dark ring with a red edge (`Glow_05`) that grows from 0.3 to 1.6 m in 0.25 s. A flat ripple on the ground (`Eff_Model_Ripple_Circle_06` mesh). A cracked burst (`Object_005`, mask mode) that erodes away. A short purple flash (`Flash_01`). |

**Light**

| Effect | When and where | What it's made of (existing files) |
|---|---|---|
| Cane charge | 0.15 s, attached to WEAPON | Lightning (`Lightning_05`, red channel) and a purple glow (`Spark_06`) |
| Beam for each hit | At each hit, 0.12 s long, from WEAPON to TARGET | A stretched lightning bolt (`Eff_Model_Lighting_03_01` to `_04` mesh, a different one each hit) with a glow along it (`Line_18`) |
| Last hit | On the last hit | Two large crossed slashes across the target (`Trail_67`, mask mode, about 3 m), with an inward pull ring (`Eff_Model_Ring_17` mesh). Keep the existing `welt_light_collapse` effect, but recolour it from blue to purple and magenta in its look `.tres`. |

**Both moves:**
- Use a palette of magenta and purple with a black core. Gold appears only on crit numbers.
- Sound: keep today's sound keys. If `content/presentation/audio.tres` can hold several variants per key, add the unused existing hit sounds as variants (`atk_cast_hit_02/03` for the basic, `skill_cast_hit_02/03` for the light). If it can't, leave the sounds alone and say so in the report.

**Done when:**
- `tools/move_strip.sh /tmp/welt_basic.png welt basic 50` shows Welt casting from his spot, a purple charge on the cane by cell 5, the orb in flight, and the hit ring. Welt is back to idle before the strip ends.
- `tools/move_strip.sh /tmp/welt_light.png welt light 60` shows no walking, a beam on each of the 3 hits, and the crossed slash on the last hit.
- `tools/verify.sh` passes.

---

## Slice 2: the ultimate is re-staged around the black hole

**Why second:** the ultimate is the climax of the golden battle. The effect layers already exist, so most of the gain comes from camera, colour and timing data, not new building.

**Reference targets** (seconds from the start of the ultimate; the hit stays at 5.15 s):

| Beat | Seconds | What should be on screen |
|---|---|---|
| Card and banner | 0 to 1.6 | Unchanged |
| Cane charge | 1.6 to 2.6 | Tight, tilted shot (roll about 8°) on Welt and the cane, with lightning on the cane |
| Black hole forms | 2.6 to 4.4 | Camera on the enemies. The black hole fills at least half the frame height, and the camera creeps in about 10% over these seconds |
| Pull | 4.4 to 5.0 | Rings rush inward, debris falls in, the screen bends around the black hole (the lens layer) |
| Collapse and hit | 5.0 to 5.4 | Whiteout of 0.15 s or less, then the existing black-and-white impact frame |
| Aftermath | 5.4 to 6.8 | Held on the enemies: scorch, falling stones, smoke. At most 0.6 s on Welt, and only after this |
| Back to battle | by about 7.5 | Today's face and body shot from 7.5 to 9.3 s is cut |

### Files

**Camera**
- `content/presentation/camera/tracks/welt_ultimate.tres`: re-key it to the beats above.
- `content/presentation/camera/moves/ult_sweep.tres` and `ult_impact.tres` are shared by every character (through `content/presentation/camera/camera_rig.tres`). Copy them to `welt_ult_sweep.tres` and `welt_ult_impact.tres`, register the copies in `camera_rig.tres` the same way, and point Welt's timeline at the copies.

**Timeline**
- `content/presentation/timelines/welt_ultimate.tres`: move the camera `idle` and `return` cues earlier so the move ends by about 7.5 s. The hit frames and `hits_in_turn` stay as they are.
- `content/skins/welt_default.tres`: shorten the `Skill03_Full` entry in `clip_ends` (today 7.5) to match the new end.

**Effect schedule**
- `content/presentation/fx_schedules/welt_ultimate.tres`:
  - Move the `singularity` offset (today -4.8, 3.4, -0.6) so the black hole sits in front of the enemies, inside the new shot.
  - Shorten `aftermath` to fit 5.4 to 6.8 s.
  - Add the cane charge entry from the table below.

**Colours** in `content/presentation/welt_ultimate_fx/*.tres`:
- Push every layer toward black, purple and magenta: `caster` (back_light, floor_glow, sigil_outer, sigil_inner), `singularity` (halo, accretion, photon_ring), `release` (flash, starburst, rays) and `aftermath` (after_glow, embers).
- Gold stays only on the impact frame and on the numbers.

### What to build

| Effect | When and where | What it's made of (existing files) |
|---|---|---|
| Cane charge | 1.6 s, attached to WEAPON, stays 1.0 s | Three lightning meshes (`Eff_Model_Lighting_03_01` to `_03`) that flicker on and off, a purple glow at the tip (`Spark_07`), and sparks being pulled in (`Spark_05`) |
| Starfield behind the black hole | 2.6 s, attached to ENEMY_CENTRE, the same offset as the black hole, stays 2.6 s | A starfield card (`Aura_82`, about 9 m) that slowly spins and dims, so the black hole sits against space |
| Accretion disc | Same as the starfield | The `Eff_Avatar_Welt_00_Welt_Skill03_BkackBall_01` and `_02` meshes, scaled to about 4 m, tilted about 15°, spinning in opposite directions, purple and magenta |

- The starfield and the disc are SceneFx scenes from the shared groundwork. They run alongside the existing GravityFx `singularity` scene, which is not edited.
- The existing `lens` layer (the screen-bending shader) gets a stronger bend during the pull. This is data in `singularity.tres`.

**Done when:**
- `tools/move_strip.sh /tmp/welt_ult.png welt ultimate 330 --from=96` shows cane lightning, a black hole that fills at least half the frame height over the enemies, purple as the main colour, and the aftermath framed on the enemies.
- A second strip from the hit to the end shows the camera back in the battle by about 7.5 s.
- `tools/verify.sh` passes.

---

## Slice 3: the heavy gets a wind-up, a crush and weight

**Why third:** players use it less often than the basic, and it has no reference footage, so its targets are borrowed rather than measured.

**Targets** (borrowed from the skill and the ultimate):
- a ground field opens from 0 to 0.35 s
- the crush lands on the hit, at the `MazeSkill01` mark of 0.35 s (unchanged)
- the number appears 0.07 s after the crush
- aftermath until about 1.2 s
- total time 1.4 to 1.6 s, with no dead idle

**Files:**
- `content/presentation/timelines/welt_heavy.tres`:
  - remove `travel` and `return`
  - replace the `welt_gravity_well` vfx cue with an `fx_schedule` cue for `welt_heavy`
  - move `number` to 2 frames after each hit
  - pull the camera `idle` in to about 0.3 s after the last hit
  - keep the hits and the existing heavy `hitstop` and `shake`
- New `content/presentation/fx_schedules/welt_heavy.tres`, its SceneFx scenes in `assets/effects/welt/`, and looks `content/presentation/welt_heavy_*_look.tres`.
- Rework the current `welt_heavy_well_look`, `welt_heavy_hit_look` and `welt_heavy_burst_look`, replacing the flat camera-facing rings with the layers below.
- `content/presentation/camera/moves/heavy_shot.tres` is shared by every character (through `camera_rig.tres`), so make a Welt copy, `welt_heavy_shot.tres`, registered the same way. The shot starts low and wide at Welt, then pushes toward the target at the hit (fov narrows about 8°), with a roll of about 5° during the crush.

**What to build:**

| Effect | When and where | What it's made of (existing files) |
|---|---|---|
| Cane charge | 0 s, attached to WEAPON, stays 0.35 s | A purple glow (`Spark_06`) and a spinning lightning mesh (`Eff_Model_Lighting_03_04`) |
| Ground field | 0.05 s, attached to TARGET at ground level, stays 1.1 s | A flat ripple on the ground (`Eff_Model_Ripple_Circle_08` mesh) and a flat ring (`Eff_Model_Ring_20` mesh) that shrink inward, with a slow-moving dark caustic pattern on the ground (`Nosie_86`, purple) |
| Crush | At the hit, on the target | A black disc that tilts down onto the target (`Eff_Avatar_Welt_00_Welt_Skill03_BkackBall_03` mesh), a pull ring (`Eff_Model_Cylinde_01` mesh), cracks spreading on the ground (`ElectricNet_Noise_02`, mask mode with erode), and a small screen bend made from a copy of the ultimate's `lens` layer data |
| Debris | At the hit, stays 0.8 s | Rocks from `Object_003` and `Object_004` (cards or shards) that are pulled down, then rest |

- Hit reaction: the target already plays `Hit_H` (from the skin's moments). Check that it starts on the hit frame and not on the number.

**Optional, needs the owner's OK:** let the timeline's `clip` cue chain animation clips outside ultimates (it works only in ultimates today), so the heavy can play `Skill01toSkill02` into `MazeSkill01` for a real wind-up. This changes battle code, so it is not part of this slice.

**Done when:**
- `tools/move_strip.sh /tmp/welt_heavy.png welt heavy 50` shows the cane charge and ground field before the hit, the tilted black disc and cracks on the hit, the number just after it, and Welt back to idle before the strip ends.
- `tools/verify.sh` passes.

## Open questions and risks

- **Heavy has no reference footage.** Its targets are borrowed from the skill and the ultimate.
- **Basic and light without travel.** Welt's `Skill01` and `Skill02` animations were made for casting in place, so this should look right. If a camera move or a sim event expects the attacker to be next to the target, report it rather than changing the sim.
- **Sound variants.** Adding the unused existing variants depends on whether `audio.tres` keys can hold a list of variants.
- **Shared camera moves.** `ult_sweep`, `ult_impact`, `heavy_shot` and `light_shot` are used by every character through `camera_rig.tres`. Never edit them; make Welt copies. New camera moves (`welt_cast`) must be registered in `camera_rig.tres` too.
- **Reference files** are in `reports/hsr_ref/welt/`, which git ignores. They are the video `dL2CLnr3RxY.mp4`, plus `kit_basic_skill.png` and `kit_overview_0-40s.png`.

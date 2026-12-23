# Why our effects look cheap, and what we can build on

Audit of our own code, data and pictures, 2026-12-23. Nothing was changed and the game was not run.

**Short version:** the machinery is good. What is missing is a shelf of finished effects to pick from. Today every move is drawn from zero with hundreds of raw numbers, so each one comes out as clean rings and glow balls that all start at once and don't touch the weapon or the ground.

**Limits of this audit:** I judged still pictures, so I can speak about shapes, colours and staging, not smoothness. The newest pictures inside the repo are from 20 December (`docs/art/captures/`). The newest Welt ultimate picture (22 December) exists only in a temporary folder, `/tmp/claude-1000/s/340821902223/scratchpad/cap/final.png`, and may vanish on a reboot. `docs/research/captures/` holds older ones, from about 17 December.

## Words used here

- **Effect (VFX):** anything drawn that is not a body or the stage: slashes, sparks, glows, smoke.
- **Layer:** one drawing inside an effect. A hit is usually 2 to 11 layers.
- **Texture:** a painted picture put on a shape. **Mesh:** a 3D shape.
- **Shader:** a small program that draws a surface. **Procedural:** drawn by maths, with no painted picture.
- **Additive:** a layer that only adds light. Several stacked additive layers turn white.
- **Particles:** many tiny pieces, such as sparks or dust.
- **Clip:** one recorded body movement. **Contact frame:** the picture in which the blow lands.
- **Hit-stop:** freezing the fighters for a few frames at contact so the blow feels heavy.
- **Trail:** the ribbon of light a moving blade leaves behind.
- **Cue:** one event on a move's timetable ("at frame 0, shake").
- **Palette:** a character's small set of named colours.
- **Erosion:** a shape breaks into ragged holes as it dies, instead of only fading.

## 1. What exists

"Data only" means a new move can use it by filling in files, with no code.

| Piece | What it does | Code (`game/battle/`) | Data (`content/presentation/`) | Data only? |
|---|---|---|---|---|
| Move timeline | Fires cues around the contact frame | `cue_player.gd` | `timelines/` (37) | Yes |
| Layered effect | Draws 8 kinds of layer: flat picture, ball, mesh, sparks, ring, slash, column, shards | `scene_fx.gd` | `*_look.tres` (60 looks) | Yes |
| Effect schedule | Plays effects at set seconds on a fighter, bone, weapon, camera or floor. Also projectiles and beams | `fx_schedule_player.gd` | `fx_schedules/` (23) | Yes |
| Big-scene effects | Swarms of swords, rocks, streaks, crystals, floor spikes | `gravity_fx.gd` | `*_ultimate_fx/`, `archer_heavy_fx/` | Yes, but hard to fill in |
| Older hit effects | Star burst, rings, speed lines, weakness break | `effects_player.gd` | `styles/` (33), `vfx.tres` | Partly: 6 fixed kinds |
| Weapon trail | Ribbon that follows the real blade | `weapon_trail.gd` | `weapon_trails/` (**1 file**) | Yes, barely used |
| Element hits | Extra layers per element | `effects_player.gd` | `element_fx.tres` | Yes |
| Aura | Fire on bones, plus a real light | `aura_fx.gd` | `auras/` (1) | Yes |
| Hit-stop, shake, white flash, knock-back | Five strengths: light, heavy, crit, kill, ultimate | `combatant_view.gd`, `camera_director.gd` | `feedback.tres` | Yes |
| Impact frame | Black figures on white for two frames | `impact_frame.gd` | `feedback.tres` | Yes |
| Flash gate | Limits big flashes, for players with epilepsy | `flash_limiter.gd` | `feedback.tres` | Automatic. Never loosen it |
| Colour split, white-out | Full-screen effects | `screen_fx.gd` | e.g. `welt_ult_dive_screen.tres` | Yes |
| Camera | Fixed shots, moves with key positions, recorded Star Rail cameras | `camera_director.gd` | `camera/` | Yes |
| Ultimate takeover | Dark stage, spotlight, wipe, face panel | `takeover_stage.gd` | `ultimate_takeover.tres` | Yes |
| Splash art card | Character picture filling the screen | `splash_card.gd` | `welt_ult_splash_look.tres` | Yes |
| Stage lighting blend | Changes the mood and comes back | `lighting_director.gd` | lighting presets | Through the takeover |
| **Ground cracks, craters, dust that stays** | | none shared | hand-made in Welt's heavy | **Missing** |
| **Light from an effect onto bodies and floor** | | none in layered effects or schedules | | **Missing** |
| **Sound tied to an effect** | | none, placed by hand on the timeline | | **Missing** |

No character name appears in the battle code outside comments. The one-off work is all in data, which makes it cheap to turn into shared parts.

## 2. What one finished move costs today

Counted by script. "Values" are the fields somebody had to fill in.

**One basic attack (Welt's): 10 new files, 4 edited files, 482 values.**

| New file | Values |
|---|---|
| Charge effect, 11 layers | 143 |
| Orb effect, 6 layers | 81 |
| Hit effect, 9 layers | 132 |
| Timeline, 5 phases and 9 cues | 58 |
| Effect schedule, 2 entries | 13 |
| Hit style | 12 |
| Camera move, 3 positions | 43 |
| 3 small scene files that wrap the effects | - |

The edited files are the character's skin (which clip, effects and sounds go with the move), the camera list, the contact-frame marks and the sound list.

**One ultimate (Welt's): 44 data files, 28 scene files, 9,177 values.**

| Group | Files | Values |
|---|---|---|
| Effects, screen effects, splash card | 28 | 8,587 |
| Takeover | 1 | 23 |
| Timeline, 11 phases and 29 cues | 1 | 160 |
| Effect schedules | 7 | 117 |
| Camera moves | 7 | 290 |

This leaves out the recorded camera, the hit style and the shared skin file. A few files may be leftovers: the timeline never names two of the seven camera moves (`welt_ult_impact`, `welt_ult_sweep`).

A small model cannot choose 482 good numbers without seeing the result, let alone 9,177. **The target is about 15 choices for a basic and 40 to 50 for an ultimate.**

## 3. Why the effects look cheap, worst first

### 1. The shapes are clean geometry, not painted shapes

- Pictures: Saber's weakness break (`docs/art/captures/g61-saber-hit-break.png`) is a white blob, flat green hexagon outlines and round dots. Welt's basic hit (`g54-welt-basic.png`) is a neat neon ring. In `docs/research/captures/saber/battle_heavy.png` the hit is a plain grey arch the size of a house.
- Data: all 9 layered hit looks for Archer, Saber and Mydei use **no texture at all**. Rings are drawn as polygons with 3 to 5 sides. Only 24 of 715 layers in the game use erosion.
- Star Rail: ragged, lopsided, torn shapes (`reports/hsr_ref/saber/sheet2.png`, `reports/hsr_ref/welt/kit_basic_skill.png`).
- We already own the ingredients: 111 textures and 46 meshes in `assets/effects/welt/`, more in `assets/effects/hsr_common/`.

### 2. Everything adds light, so there is no dark and light

- Data: 84% of all layers (598 of 715) are additive. The target's flash is set to 3.5 times white.
- Pictures: enemies turn into flat white cut-outs (`g47-mydei.png`). Archer's hit is a blown-out white diamond (`g47-archer-bow.png`). Welt's charge is pale fog.
- Star Rail: a dark body with a thin bright rim. The dark part is what makes the rim look bright.

### 3. All the layers start together and fade together

- Data: Welt's basic hit has 9 layers and **none is delayed**. Saber's light hit has 3, none delayed. On the timeline, effect, sound, flash, freeze and shake all fire on frame 0.
- A good hit happens in steps: tiny flash, main shape, debris, then something that lingers. Ours is one pop.
- Endings are weak too. The schedule player removes an effect the instant its time is up, so a slightly short time makes it blink off.
- Best example we have: `ashbrand_basic_hit_look.tres`. Its core lasts 0.12 s and its embers 0.85 s.

### 4. Effects are not joined to the weapon or the body

- Only **one** character (Ashbrand) has a weapon trail, and only **one** of 37 timelines (`basic_melee`) switches trails on. Saber, a sword fighter, has none.
- Saber's slash is a flat card that always faces the camera at a fixed angle, whatever the sword does.
- Welt's charge ball slides around near his hand and hides it. His light beam stops short of the target.
- Ashbrand's trail stays on during the run-up, so it draws a long straight orange beam across the floor instead of an arc (`docs/research/captures/b23/ashbrand_basic_trail_v2.png`).

### 5. The world does not react

- No crack, dust or debris stays after a normal hit. Effects cast no light on bodies or floor.
- Hits are small and far away: by eye, the enemy often fills under a fifth of the picture's height.
- The stage is nearly black with bright neon floor lines, and those lines compete with the effects.

### 6. Colours drift

- Welt's basic goes from purple charge to pink orb to red ring. Saber's palette is green and silver, while the Star Rail version is gold.
- Only 51 of 715 layers take their colour from a palette. The rest are typed by hand, so changing a character's colour means editing every layer.

### 7. Plain defects nobody caught

- Welt's ultimate (`final.png`): a black square in the dive shot, blocky pixel edges on the pink band, dashed lines, and damage numbers in the middle of the cinematic.
- Welt's light: the final slashes sit inside a visible dark rectangle (`g54-welt-light.png`).
- Nearly identical neighbouring frames in the ultimate, meaning held shots where nothing moves.

## 4. One-off work that should become shared

| Made for | What it is | Shared preset to make |
|---|---|---|
| Ashbrand | Blade trail, well-staged hit | Trail in 3 widths, medium slash hit |
| Welt basic | Charge, orb, hit | "Gather at weapon", "orb projectile" |
| Welt light | Beam (3 near-identical files), eroding slashes, residue | "Beam", "crossing slashes", "residue" |
| Welt heavy | Ground field, crush, flying rocks | "Ground slam", "debris", "crater" |
| Welt ultimate | Void sky, star field, splash card, scar line, white-out, embers | Backgrounds, "screen cut", "white-out", "embers" |
| Archer | Sword swarm, sky change, volley | "Rain of objects", "sky change" |
| Saber | Rising light, crescents, large beam | "Pillar", "giant beam", in gold |
| Mydei | Crystal clusters, floor spikes | "Spikes from the floor" |
| All four | Ultimate camera moves | Named shots, see below |

Turning one into a preset means three things: replace typed colours with palette names, set its size from the target's height, and fix the faults above **before** copying it. Copying today's looks as they are would mass-produce the jank.

## 5. Proposal: a shelf of presets and one move card

A **move card** is one data file per move. It holds choices from short lists, not raw numbers. When the game loads, a small builder turns the card into the timeline, schedule and camera files we already have, in memory. The battle code then plays them as it does now, and hand-made moves keep working.

### The short lists

| Slot | Choices to start with |
|---|---|
| Wind-up | none, glint, gather at weapon, ground swirl |
| Trail | none, thin, wide, heavy smear |
| Delivery | slash, thrust, slam, projectile, beam, area |
| Impact | slash, pierce, blunt, burst, each in light, heavy and ultimate |
| Ground | none, dust, crack, crater, spikes |
| Debris | none, chips, rocks, shards |
| Aftermath | none, embers, smoke, residue |
| Camera (normal move) | still, small push-in, follow the dash |
| Camera (ultimate) | face close-up, low hero, over the shoulder, wide, top-down, impact close, aftermath wide |
| Speed | even, hold then snap, slow then snap |
| Background (ultimate) | arena, dark arena, void, sky |

Timing inside a preset is already set and tested. The card says when the blow lands, and each preset knows its own delays from there.

### Example: a basic attack

This is a proposed format. It does not exist yet.

```
id            = saber_basic
clip          = imported/Ani_Skill01     # contact frame is read from the clip marks
palette       = saber_gold
weight        = light                    # sets freeze, shake, knock-back
speed         = hold_then_snap
windup        = glint
trail         = thin                     # on only during the swing, never the run-up
delivery      = slash
impact        = slash_light
ground        = dust
debris        = none
aftermath     = embers
camera        = small_push_in
sound_swing   = saber_basic_swing
sound_hit     = saber_basic_hit
voice         = saber_vo_attack
```

That is 16 lines, against 482 values in 14 files.

### Example: an ultimate

```
id         = saber_ultimate
palette    = saber_gold
weight     = ultimate
splash     = saber_splash
voice      = saber_vo_ult
sound_hit  = saber_ult_hit
numbers    = after_last_shot             # never during the cinematic

shots:  camera              seconds  clip   background   effect             speed
  1     face_close          0.8      ready  dark_arena   gather_weapon      even
  2     low_hero            1.0      ready  void         pillar             slow_then_snap
  3     over_shoulder       0.7      full   void         ground_swirl       even
  4     wide                0.5      full   void         giant_beam         hold_then_snap
  5     impact_close        0.4      full   void         burst_ultimate     freeze
  6     aftermath_wide      1.2      full   arena        crater + embers    even

impact_steps = freeze, impact_frame, shockwave, crack, debris, dust
```

That is 6 settings, 6 shots with 6 choices each, and one ordered list: about 45 choices, against 9,177 values. The shot lengths are placeholders, and the research digests should set the real ones.

### What exists and what needs building

| Part | State | Size |
|---|---|---|
| Timeline, schedule, camera, freeze, shake, takeover | Exists | - |
| Move card type, builder and validator checks | New | Medium |
| About 25 finished effect presets, textured, staged, palette colours only | New, from existing parts | **Large** |
| Trail for every weapon, on only during the swing | Player exists, needs data and timing | Small |
| Slash that follows the blade's real path | New | Medium |
| Ground crack, dust and debris that stay, then erode | New | Medium |
| Short light on bodies and floor from an effect | New | Small |
| Fade or erode on removal instead of blinking off | Change in the schedule player | Small |
| Presets carry their own sound | New | Small |
| Named ultimate shots, scaled to fighter height | Camera exists, needs data | Medium |
| Softer target flash that keeps the body's shape | Data, maybe a small shader change | Small |
| Quieter stage floor lines during moves | Data | Small |

**Suggested order:** build one slash family first (trail, slash, impact, dust, embers) and put it on Saber's basic. The owner judges it by playing. Only then build the other presets and the card. If one family can't reach the bar, a card system would only spread the problem faster.

**Who does what:** a strong model builds the presets once. Haiku only fills in cards. If no preset fits, Haiku should stop and ask for one, never invent numbers.

## 6. What can be checked automatically

### Tools that exist

| Tool (`tools/`) | What it gives |
|---|---|
| `move_strip.sh` | 12 pictures of one move on one sheet |
| `move_frames.sh`, `move_video.sh`, `capture_clip.sh` | Single frames or a video |
| `check_pose_cover.sh` | How much of the fighter is washed out. Limit 30% |
| `measure_flash.gd` | Colour and white share of a hit flash |
| `measure_shake.gd`, `measure_camera_move.gd` | How far the camera shakes or moves |
| `measure_ultimate.gd`, `compare_ultimate.py` | Event times of an ultimate, before and after |
| `measure_mix.sh` | Sound levels |
| `motion_check.sh` | Asks Gemini what is wrong with a clip. About 20 free calls a day |
| `validate_content.gd`, `verify.sh` | Broken data, then everything |

### Checks worth adding

**From the card and presets, without running the game:**
- Every name is on its list, and every colour comes from the palette.
- Each impact has at least three different start times, and something outlives the main flash.
- At least one layer is dark and not additive, and every main shape has a texture.
- No effect is removed before its own fade ends.
- The trail is on only during the swing.
- No damage number appears before the last shot ends.

**From captured frames:**
- Share of pure white pixels, per frame.
- Number of strong hues in one move. One main hue plus white and dark is the aim.
- Neighbouring frames that are almost the same, outside a planned freeze.
- Size of the hit compared with the target's body.
- Floor before and after the hit: did anything change?

Capture without the debug strip and move-name banner, because they cover the picture today. Keep good captures in the repo, not in `/tmp`.

A script can catch broken and flat. It cannot tell beautiful, so the owner's play test stays the final check.

**Bottom line:** keep the engine, spend the expensive effort once on about 25 excellent presets, and let the small model only choose between them.

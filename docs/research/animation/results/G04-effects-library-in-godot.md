# G04: a shelf of about 25 finished anime effects in Godot 4.8

## Read this first

1. **We do not lack material.** The Star Rail install holds 13,452 effect pictures and 3,568 effect shapes by name (painted cracks, toon smoke, torn impacts). Free packs are a weak second; a small script makes what is still missing.
2. **What we lack is one good drawing program (shader), a way to recolour and resize a finished effect, and about 25 finished effects.** A small model then only picks names from short lists.
3. **Build the "gold bolt" family for Alice first** (5 effects), then a sword-slash family, and only then the other 15.

Written 2026-12-23. Nothing in the game was changed. Godot and Blender were not started, so **no shader below has been compiled**. I did run the Python generator, and AnimeStudio (the tool that reads the game files) to pull 15 sample pictures into a temporary folder.

**Marks:** **seen** (I opened the file and looked, or read our code), **stated** (by the maker or official docs), **mine** (my inference or a starting number to tune).

### Words

| Word | Meaning |
|---|---|
| Effect | Anything drawn that is not a body or the stage: slashes, sparks, smoke. |
| Preset | One finished, ready-made effect that a move only names. |
| Layer | One visible piece of an effect (flash, ring, sparks). |
| Texture, mesh | A painted picture; a 3D shape it is put on. |
| Shader | A small program that tells the graphics card how to colour a surface. |
| Channel | One of the four numbers in a pixel (red, green, blue, see-through). A "packed" picture hides a different grey picture in each. |
| Flipbook | One picture holding many frames of an animation in a grid. |
| Additive / mix | Additive adds light (stacks to white). Mix paints over what is behind it. |
| Erosion | The shape is eaten away in holes instead of only fading. |
| Spread map | A grey picture saying when each pixel appears, so a crack grows from the middle. |
| Palette | A named set of colours: `core` (near white), `body`, `deep` (dark). |
| F | 1/60 of a second. F0 is the hit ("contact"). |
| AgX, bloom | Our screen colour squeezer; the soft halo around very bright pixels. |

## Top 10 findings, most useful first

1. **The game files are the best source and are one command away.** By name: 1,194 trail, 459 smoke, 400 splash, 260 ring or shockwave, 215 lightning pictures, 67 ground-crack files, 172 ring and 77 rock shapes. **seen** (our asset map)
2. **Their cracks come with a spread map built in.** `Eff_GroundCreck_CreckMask_404_01` and `_404_04` hold the crack lines in red and a round gradient in green. `Eff_Smoke_01` is a 16-frame toon smoke flipbook; `Eff_ShockWave_05` is a torn white impact. **seen**
3. **One shader can draw slashes, stars, cracks, smoke and lightning** if every picture uses the same rule: one channel for the shape, one for the tone, one for the order of appearing. My script's pictures follow it; a channel switch covers the game's. **mine**
4. **Draw main shapes with mix blend, not additive.** Mix with a very bright core still blooms, but overlapping layers no longer add up to white. 598 of our 715 layers are additive today. **mine**, from the audit and G03
5. **Recolouring a shared effect is broken today.** `scene_fx.gd` builds one material per layer and reuses it for every spawn, so a second palette would show the first one's colours. Key that cache by palette. **seen** (`_layer_material`, `_shader_material`, `_mask_material`)
6. **No ready Godot project reaches our bar.** The free slash effects I looked at are thin arcs or white blobs. Take techniques, not effects. **seen** (their preview GIFs)
7. **Script-made pictures are good enough to ship as shapes:** tapered torn slash, uneven impact star, growing crack, two- and three-tone toon smoke, forked bolts. 45 seconds, no installs. **seen** (flat previews)
8. **Screen ripple must be a full-screen 2D pass**, like our colour split. A 3D distortion quad cannot bend other effects. **stated** [G4]
9. **Effect light on bodies is nearly free.** Our toon shader already gives non-sun lights a soft band (`toon_body.gdshader`, `light()`). Add a short lamp; keep its floor shine low. **seen**
10. **The test bench mostly exists.** The "effects cover the pose" check already saves picture, picture without effects, and body mask: exactly what `fx_score.py` reads. **seen**

---

## 1. Free material (question 1)

### 1.1 Source order

1. **Already in the repo** (`assets/effects/welt/`, `hsr_common/`): 121 pictures, 46 shapes. Includes a toon smoke puff (`Eff_Smoke_04`), painted rock chunks (`Eff_Object_003`-`008`), slash crescent (`Eff_Mask_56`), flash stars (`Eff_Flash_01`, `Eff_Star_01`, `Eff_Streak_04`), lightning (`Eff_Lightning_03/05/07`), many noises. Many are packed, so they look like odd red-green pictures. **seen**
2. **The game install** (owner rule: use Star Rail assets when possible).
3. **Made by our script** (1.4).
4. **Free packs** (1.3), for gaps.

### 1.2 Pulling from the game

`tools/hsr/export_effects.py` exports per hero and move. For shared material, add a small `--names <regex>` mode: it already has `by_name()`, `cli()` and `id_index()` (cached at `~/.cache/hsr-export/_effect_ids.pkl`, giving name, path and data block for every asset). Login: none. Licence: game assets, private project.

| Want | Name starts with | Seen |
|---|---|---|
| Ground cracks with spread map | `Eff_GroundCreck_CreckMask_` (block `0a5cca77...`) | 7 pictures, 1024-2048 px |
| Toon smoke flipbook | `Eff_Smoke_01` (4x4, 256 px cells) | yes |
| Torn impact, painted burst | `Eff_ShockWave_05`, `Eff_Splash_02/03` (256 px) | yes |
| Slash with holes (built-in erosion), wisp | `Eff_Trail_01`, `Eff_Trail_03` (512 px wide) | yes |
| Crack shapes, rock shapes | `Eff_CrackLight_Dr_00x`, meshes matching `stone|rock` | names only |

Trap: 3 of 6 data blocks I tried are not in the local `StreamingAssets` folder, so some names fail to export. Pick another name. Run one AnimeStudio at a time.

### 1.3 Free packs (opened and looked at)

| Pack | Licence | Contents and size | Without login? | Verdict (**seen**) |
|---|---|---|---|---|
| [Brackeys VFX Bundle](https://brackeysgames.itch.io/brackeys-vfx-bundle) | CC0 (stated on page) | 28 MB. ~93 particle pictures at 512 px; 14 hand-drawn-style sheets; 14 smoke and fire flipbooks 8x8 at 1024 px | Yes (recipe below) | `impact_white` (24 frames, 291x376) and `big_hit` (30 frames, 557 px) are crisp and usable. Forked sparks and dirt chips good. Slashes are plain soft crescents. `fire_point`, `blood_impact` are pixel art: skip. |
| [Kenney Particle Pack](https://opengameart.org/content/particle-pack-80-sprites) | CC0 | 80 pictures, 512 px, 9 MB, [zip](https://opengameart.org/sites/default/files/kenney_particlePack.zip) | Yes, from OpenGameArt. kenney.nl refused a scripted download | Mostly soft glows. Already inside Brackeys. |
| [Kenney Smoke Particles](https://opengameart.org/content/smoke-particle-assets) | CC0 | ~77 pictures ~500 px, 13 MB, [zip](https://opengameart.org/sites/default/files/smokeParticleAssets.zip) | Yes | Soft cloudy blobs, not toon. |
| [Unity VFX flipbooks](https://unity.com/blog/engine-platform/free-vfx-image-sequences-flipbooks) | CC0 (stated) | 28 sets of smoke, fire, explosion, e.g. `https://unity3d.com/files/labs/downloads/vfx/assets01/Cloud01/Cloud01-flipbooks.zip` (3 MB) | Yes | Realistic, not anime. Only usable posterised (cut into 2-3 flat tones). |
| [Effekseer sample effects](https://effekseer.github.io/en/contribute.html) | Almost all CC0; some older sets differ | Finished 3D effects | Page is open; not downloaded | Needs a second effect engine ([plugin](https://github.com/effekseer/EffekseerForGodot4/releases), newest 1.80.7 marked pre-release) that ignores our palettes and timeline. **Do not use** (mine). |

Itch download without an account: `GET .../purchase` (keep cookies, read `csrf_token`), `POST .../download_url`, open the returned page, read `data-upload_id`, `POST .../file/<id>?source=game_download` with the token.

### 1.4 Make the missing ones

`python3 -I docs/research/animation/results/G04-scripts/fx_make.py OUTDIR [slash star crack smoke bolt meshes] [--seed N]`. Standard library only; all of it takes about 45 s. **seen**

Channel rule of every file it writes: **R = shape, G = tone (0 deep, 0.5 body, 1 core), B = order.** Import as data (not sRGB colour).

| File | Recipe in one line |
|---|---|
| `slash_strip.png` 512x128 | Thickness `sin(pi * u^1.6)^0.8` (pointed ends, fat near the head), noise-torn inner edge, speed-line gaps, tone by distance from the outer edge, order = position along the swing |
| `impact_star.png` 512 | 9 uneven spikes, one twice as long, jittered edge, tone by distance, order = radius |
| `crack_spread.png` 512 | 7 random walks with hard corners, side branches, broken ring; **order = distance travelled along the crack** |
| `toon_smoke_4x4.png` 1024 | 12 overlapping circles that grow; a pixel is shaded if a step away from the light leaves the puff; holes open after 35% |
| `bolt_4x1.png` 1024x512 | Midpoint-displacement line (split in half, shove the middle, repeat) with 4 forks; swap panel every 2 F |
| `arc150.obj`, `ring.obj`, `cone.obj`, `tube.obj` | Flat arc, floor ring, dust skirt, pillar. Picture coordinates match the strips (v = 0 outer) |
| `rock_0..2.obj` | Squashed, jittered 20-sided solid, flat faces |

No Blender is needed for any of these. Use Blender only if a shape must be modelled by eye.

---

## 2. Godot projects worth reusing (question 2)

| Project | Licence, Godot | Take | Skip |
|---|---|---|---|
| [gdquest-demos/godot-visual-effects](https://github.com/gdquest-demos/godot-visual-effects) | Code MIT, art CC BY-NC-SA 4.0; 4.3 | `ground_destruction_3d` (crack that fakes depth, dust whose holes follow a timing picture, floor-proximity fade, rock chunks); `stylized_explosion_3d`; `slash_3d` | The 2D effects |
| [gdquest-demos/godot-shaders](https://github.com/gdquest-demos/godot-shaders) | Same split; 4.7 | `stylized_fire` (mask plus two noises), `shockwave_3d` | Most of the rest |
| [celyk/GPUTrail](https://github.com/celyk/GPUTrail) | MIT; 4.x | Its alpha-erosion trail example | The plugin: we have `WeaponTrail` |
| [kai777123/godot-4-free-sword-vfx](https://github.com/kai777123/godot-4-free-sword-vfx) | MIT; 4.4+ | Read `edgeflux_slash`, `edgeflux_debris` for ideas | The look is thin and faint |
| [REEBO0/reeboo-stylized-vfx-free](https://github.com/REEBO0/reeboo-stylized-vfx-free) | MIT; 4.4+ | Nothing | White blobs |

Licences and Godot versions **seen** in the cloned files. Our own `game/battle/hsr_fx/` (8 copied Star Rail shaders, unused today) is worth more than all of these.

**Godot 4.8's new `Trail3D` node** ([release](https://godotengine.org/releases/4.8/), [class](https://docs.godotengine.org/en/stable/classes/class_trail3d.html)): one point with a width, lifetime or length limit, custom shader. It does not take a blade's two ends, so keep `WeaponTrail`. **mine** from the property list.

---

## 3. Best way to build each thing (question 3 and Godot how-to)

### 3.1 The one shader

`fx_ramp.gdshaderinc` plus two files that differ only in `render_mode` (`blend_mix` and `blend_add`). Untested sketch:

```glsl
// render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;   // data: no source_color
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 core; uniform vec3 body; uniform vec3 deep;        // linear, from G03 table 3.3
uniform float core_energy = 1.0;
uniform vec4 cover_pick = vec4(1,0,0,0);                        // which channel is the shape
uniform vec4 order_pick = vec4(0,0,1,0);                        // which channel is the order
uniform bool order_flip = false;                                // game spread maps: middle is bright
uniform float tone_from_shape = 0.0;                            // 1 for pictures with no tone channel
instance uniform float reveal = 1.0;   // 0..1: pixels with order <= reveal are drawn (sweep, growth)
instance uniform float erode = 0.0;    // 0..1: holes eat the shape
instance uniform float strength = 1.0; // flash-off setting, as today

void fragment() {
    vec4 t = texture(tex, UV);
    float shape = dot(t, cover_pick);
    float order = dot(t, order_pick);
    if (order_flip) order = 1.0 - order;
    float tone = mix(t.g, shape, tone_from_shape);
    float a = smoothstep(0.35, 0.65, shape) * step(order, reveal);
    float left = texture(noise, UV * 2.0).r * 0.7 + order * 0.3 - erode * 1.05;
    a *= step(0.0, left);                                       // ragged hole, not a fade
    vec3 col = mix(deep, body, smoothstep(0.22, 0.28, tone));
    col = mix(col, core * core_energy, smoothstep(0.72, 0.78, tone));
    float hot = step(left, 0.06) * step(0.001, erode);          // glowing hard edge on the holes
    ALBEDO = mix(col, core * core_energy, hot);
    ALPHA = a * strength;
}
```

That gives two- and three-tone colour from a palette, erosion with a hard glowing edge, sweeping and growing. Soft glows keep the existing additive mask shader.

### 3.2 Technique by technique

| Need | Nodes | How | Why |
|---|---|---|---|
| Slash on the blade's real path | `WeaponTrail`, new "stamp" mode | Record slices only in the fast part. Make picture x = position along the swing (1 = newest, today's x is age and runs the other way) and y = 0 at the blade tip. At trail-off **freeze the ribbon**, then `erode` 0 to 1 over 12 F. Second copy of the slices, 12% longer outward, `deep` colour, behind | Real path, stays where it was drawn (D05), no baking step, hit-stop already works. Punches and kicks: same ribbon on a hand or foot bone |
| Slash arc not tied to a weapon | `MeshInstance3D` with `arc150.obj` | Ramp shader, `reveal` 0 to 1 in 4 F, then `erode`; rolled by the direction pick | For spells and thrown cuts |
| Erosion, tones | ramp shader | `erode`; palette uniforms | One look everywhere |
| Dark layer behind bright | second mesh or layer | `deep` only, mix blend, 1.1x size, `material.render_priority = -2` (body 0, core +1) | Contrast is what makes the bright read (G03). Priority fixes draw order |
| Crack that grows then heals | flat quad at floor height + 0.01 m, **not** a `Decal` | Ramp shader: `reveal` 0 to 1 in 6 F (grows out), glow colour cools `body` to near black over 40 F, then `reveal` 1 to 0 over 40 F (closes toward the middle) | A [Decal](https://docs.godotengine.org/en/stable/classes/class_decal.html) takes no custom shader, so it cannot follow a spread map (4.8 can repaint decal pictures with `DrawableTexture`, more work). Our floor is flat (**mine**) |
| Debris that lands | `MultiMeshInstance3D` + 30 lines of script | Own physics: speed, gravity 12, at floor height bounce once at 30% then rest, shrink away after 1.2 s; seeded random | Lands reliably, stays, follows hit-stop and slow motion, same every run. `GPUParticles3D` with a collision box also works but is harder to make repeatable |
| Sparks | `CPUParticles3D` (as now) | `particle_flag_align_y`, stretched quad, `use_fixed_seed` ([docs](https://docs.godotengine.org/en/stable/classes/class_cpuparticles3d.html)) | Already built |
| Light on body and floor | `OmniLight3D`, no shadow | Colour = `body`, range 3 m x size, energy: full at F0, hold 2 F, ease to 0 by F12; low `light_specular` (floor roughness is 0.2, so a hotspot shows) | Toon bodies already react |
| Screen ripple ring | `CanvasLayer` + `ColorRect` in `screen_fx.gd` | 2D shader on the screen picture: `d = SCREEN_UV - centre` (x scaled by aspect), `band = 1 - smoothstep(0, width, abs(length(d) - radius))`, sample at `SCREEN_UV - normalize(d) * band * push` | Bends everything already drawn, effects included. A 3D shader's screen copy has no see-through things ([docs](https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html)) |
| Toon smoke | `CPUParticles3D` billboards + flipbook | Frame = `floor(INSTANCE_CUSTOM.y * 16)` (particle age, as `hsr_common` reads it), random roll, mix blend, three smoke tones, fade where it meets the floor (depth texture) | Painted frames beat noise smoke. 12 puffs, not 200 |
| Surviving bloom and AgX | palette data | G03 table: plain `vec3` colours; only `core` above 1; shapes in mix blend; additive only for flash, glow, sparks | Keeps colour instead of white mush |

---

## 4. Presets a small model can copy (question 4)

### 4.1 The format

One preset is data: `content/presentation/fx_presets/<name>.tres`, holding a `SceneFxLook` (layers, delays measured from the preset's start, **colours only by role**: `core`, `body`, `deep`, `smoke`, `rock`) plus:

| Preset field | Meaning | Default |
|---|---|---|
| `lead_f` | Frames before contact that it starts | 0 |
| `attach` | Today's list: actor, target, each enemy, weapon, bone, stage, camera | target |
| `aim` | none, from_blade, to_target, floor, up | none |
| `fly_f` | Travel time for projectiles | 0 |
| `sound` | Sound name, started with it | none |
| `light` | energy 0 = no lamp | 0 |

A move card names a preset with at most **five picks**, all optional:

| Pick | Short list | Default | Turns into |
|---|---|---|---|
| palette | fire, ice, lightning, wind, physical, quantum, light | card's | colour set (G03 table 3.3) |
| size | S, M, L, XL | M | x0.6, x1.0, x1.6, x2.4, then x (target height / 1.7 m) |
| direction | auto, across_lr, across_rl, down_right, down_left, up_right, up, down, from_blade | auto | roll around the attacker-to-target line: 0, 180, -45, -135, 45, 90, -90 degrees |
| at | contact, contact-N, contact+N | contact | entry start = at - lead_f |
| weight | light, heavy, finisher | card's | size, life, count: (1,1,1), (1.4,1.3,1.5), (2.2,1.5,2.0) |

Size numbers are **mine**; weight numbers are G03's.

### 4.2 A whole attack in 16 lines (Alice's basic, "Spark Hex")

Proposed format; it does not exist yet.

```
id       = alice_basic
clip     = <clip name>          # contact frame comes from the clip marks
palette  = light
weight   = light                # also sets freeze, shake, knock-back
speed    = hold_then_snap
windup   = glint        size=S at=contact-24
trail    = none
delivery = bolt_small   at=contact-14
impact   = hit_burst
ground   = dust_puff    size=S
debris   = none
aftermath= embers
camera   = small_push_in
sound_swing = alice_basic_swing
sound_hit   = alice_basic_hit
voice    = none
```

### 4.3 What the builder does (small code change)

1. Turn each preset line into one `FxScheduleEntry` in memory: `start = at - lead_f`, `seconds = look.total_time() x life + 0.1` (never typed, so nothing blinks off).
2. `FxSchedulePlayer._spawn` today calls `holder.add_child(e.scene.instantiate())`. Instantiate first, set `palette`, `weight`, size, roll on the `SceneFx`, then add (it builds its layers on add). Do not reuse the name `strength`: it already means the flash-off setting.
3. **Key the material cache by palette** (finding 5).
4. Warm up each preset x palette used in the battle (first draw is slow).
5. Validator: names on the lists; preset colours are roles; at least 3 different layer start times and 3 end times; no move names a preset that is not there. **If nothing fits, the small model stops and asks. It never invents numbers.**

### 4.4 The 25 presets, in build order (question 5)

**Size of job:** S = data only, layer kinds we have. M = data plus one new small piece. L = new code with tests.

**Engine pieces, built when first needed:** E1 ramp shader and palette-keyed cache (L); E2 preset picks in the schedule (M); E3 lamp (S); E4 floor quad (M); E5 flipbook particles (M); E6 debris (M); E7 ribbon stamp mode (L); E8 screen ripple (M).

**Material:** own = in repo; get = pull from the game; make = `fx_make.py`.

**Family A, the first proof (Alice's basic): presets 1-5 with E1, E2, E3, E5.**

| # | Preset | When to pick | Layers: start F / life F / size m | Material | Job | Moves |
|---|---|---|---|---|---|---|
| 1 | `glint` | Warning before any strike | four-point star 0/10/0.5 to 0; thin ring 2/12/0.9 to 0.1. `lead_f` 24 | own `Flash_01`, `Star_01` | S | all |
| 2 | `bolt_small` | Small magic shot | G03 P4; flight 14 F | own glow, trail, noise | S | basic, light |
| 3 | `hit_burst` | Magic or blast hit | G03 P3 layers without chips; lamp | make star, or get `ShockWave_05` | M | all |
| 4 | `embers` | Leftover after any hit | 24 motes 2/45-70/0.03, drift up 0.4 m/s, shrink | own `Spark_*` | S | all |
| 5 | `dust_puff` | Push-off, landing, hit near floor | 8 puffs 1/36/0.35-0.6, outward 0.6 to 1.2 m, mix | get `Smoke_01` or make smoke | M | all melee |

**Family B, the blade (a sword character): 6-8 with E7.**

| # | Preset | When to pick | Layers | Material | Job | Moves |
|---|---|---|---|---|---|---|
| 6 | `blade_trail` (thin, wide, smear = width 0.5, 1, 1.8 of the blade) | Any weapon or limb swing | ribbon + dark copy; live in fast part, freeze, erode 12 F | make `slash_strip` | L | all melee |
| 7 | `slash_arc` | Cut from a spell or a still pose | G03 P1 | make strip, arc; own `Mask_56`; get `Trail_01` | M | basic, light, heavy |
| 8 | `hit_slash` | Blade lands | 2 thin streaks crossing 25 degrees 0/8/2.0 x 0.06 core; `deep` star 0/12/1.2; 14 sparks along cut 0/18-30; lamp | make star; own streak | S | blade |

**Family C, other hits: 9-12.**

| # | Preset | When to pick | Layers | Material | Job | Moves |
|---|---|---|---|---|---|---|
| 9 | `hit_blunt` | Fist, kick, hammer | G03 P3 | make star; get `Splash_03` | S | melee |
| 10 | `thrust_line` | Stab, lance, shot path | G03 P2 | own `Line_18`, trails | S | basic, light |
| 11 | `hit_pierce` | Point goes through | ring facing the line 0/14/0.2 to 0.9; back cone 10 sparks 1/18/15 degrees; 4-point star 0/6/0.8 | own | S | thrust, arrow |
| 12 | `dash_lines` | Fast step or teleport | 10 streaks 0/12/0.6-1.4 x 0.02 along travel; 3 puffs at start 0/30/0.4 | own, smoke | S | dashes |

**Family D, heavy and ground: 13-19 with E4, E6.**

| # | Preset | When to pick | Layers | Material | Job | Moves |
|---|---|---|---|---|---|---|
| 13 | `ground_crack` | Something heavy meets floor | dark quad + glow quad 0/180/2.6; grow 6 F, cool 40 F, close 40 F | get `CreckMask_404_01`, or make crack | M | heavy, ult |
| 14 | `debris_rocks` | With 13 or 16 | 12 rocks 0/90/0.05-0.22, up 3-6 m/s | make rocks, or get meshes | M | heavy, ult |
| 15 | `shock_floor` | Ring on the floor | G03 P7 rings: 1/20/0.5 to 4.0; 5/24/0.5 to 3.0 | `ring.obj` | S | heavy, ult |
| 16 | `ground_slam` | The heavy landing (5 + 13 + 14 + 15 + 3 F flash) | G03 P7 | as above | S | heavy, ult |
| 17 | `charge_gather` | Wind-up of heavy or ult | G03 P5; `lead_f` 36 | own glow, streaks | S | heavy, ult |
| 18 | `magic_circle` | Spell under the target | 2 circles 0/60/2.4, turn 90 and -60 degrees/s, `reveal` in 10 F; rim light | own `Symbol_*`; get more | M | heavy, ult (Alice "Crimson Sigil") |
| 19 | `pillar` | Column of flame or light | tube 0/36/radius 0.1 to 0.6 in 6 F, scroll up, then thin to 0; dark tube 1.25x behind; 3 F base flash | `tube.obj`, noise | S | heavy, ult |

**Family E, ultimate: 20-25 with E8.**

| # | Preset | When to pick | Layers | Material | Job | Moves |
|---|---|---|---|---|---|---|
| 20 | `blast` | Final hit | G03 P8 | make star, smoke; own | M | ult |
| 21 | `beam` | Held ray | core 0/40/0.5 wide, width to 0 from 60%; sheath 1.8x; dark 2.4x; impact `hit_burst` every 6 F | own trails | M | ult, heavy |
| 22 | `star_fall` | Things rain from the sky | 6 projectiles, one every 8 F, from 6 m up, fly 18 F; each ends in small `hit_burst` + `dust_puff` | own | S | ult (Alice "Grimoire of Falling Stars") |
| 23 | `screen_ripple` | Biggest moments only | radius 0.02 to 0.6 of screen height in 15 F, width 0.06, push 0.025 to 0 | none | M | ult |
| 24 | `aura` | Held power state | G03 P6 | own `Aura_*` | S | ult, buffs |
| 25 | `aftermath_smoke` | After a blast | 10 puffs 6/90/0.6-1.4, rise 0.3 m/s, erode from 40% | get or make smoke | S | ult, heavy |

White-out, impact frame, colour split, stage darkening and camera shake already exist: the card names them, no new preset.

---

## 5. What makes it look cheap (adds to G03 section 5)

| Failure | Fix | Script check |
|---|---|---|
| Shapes stacking to white | mix blend for shapes, additive for accents | share of additive layers per preset ≤ 50% (**mine**) |
| Every character the same colour as the first | cache keyed by palette | bench with 2 palettes, hues must differ |
| Trail draws a long beam over the run-up | record only in the fast part | cue times against clip speed |
| Effect vanishes mid-fade | `seconds` computed from layers | validator |
| Soft round blob as main shape | painted or made shape | `fx_score.py` crisp outline |
| Crack or ring drawn over the legs, or flickering on the floor | floor quad at +0.01 m, normal depth test | still picture from a low camera |
| Smoke cut by a straight line at the floor | proximity fade | `fx_score.py` straight edge |
| Ball of white floor glare from the lamp | low `light_specular` | blown-white share |
| Rocks float or sink | own floor physics | lowest rock y at end = floor |
| Same puff repeated | 2 seeds, random roll, 3 sizes, mirrored half | by eye |

## 6. Test bench (question 6)

New: `tools/fx_bench.sh <preset> [palette] [weight] [--no-light]`, a scene `game/dev/fx_bench.tscn`, modelled on `tools/check_pose_cover.sh` (same invisible capture, `lib_capture.sh`, nothing on the owner's desktop; see `docs/testing.md`).

1. The scene: the battle's floor and lighting file (`content/lighting/obsidian_duel.tres`), one dummy fighter, the battle camera's distance. It loads no heroes, so it should start much faster than a battle (**mine**).
2. Run at `--fixed-fps 60`, 960x540. Save `plate.png` (no effect) and `mask.png` (dummy white on black, as `PoseCoverProbe._mask_on` does) once, then the effect every 2 frames until it is gone.
3. `python3 -I docs/research/animation/results/G03-scripts/fx_score.py out/frames --bg out/plate.png --mask out/mask.png --down 2`
4. Score with `--no-light` (a lit floor would count as effect pixels). Make one more run with the lamp for the contact sheet.
5. Save one sheet of 12 frames per preset in `docs/art/fx/<preset>.png`: the small model picks by looking at names and these sheets.
6. A preset is **done** when: the script passes, G03's 10-point look list scores 8, two palettes differ, two runs are byte-identical, and it was seen once inside a real move. The owner judges feel by playing.

Software rendering is slow; expect about half a minute or more per preset (**not measured**). Run one at a time.

## 7. Not proven / open

- No shader, preset or bench was built or run. The generated pictures were only viewed as flat colour previews I rendered in Python, not under AgX or bloom.
- All layer numbers are starting guesses (from G03 or mine). `fx_score.py` limits are uncalibrated.
- How many of the game's pictures export is unknown (3 of 6 blocks tried were missing locally). Most packed pictures need trying to learn which channel means what.
- Not found: a free, CC0, hand-painted anime slash or crack pack; a Godot 4.8 project with Star-Rail-quality effects; a studio source on building preset libraries.
- **Decision for the owner:** Alice, the chosen proving character, has no weapon; her moves are spells. **(a)** Build Family A on her, then Family B on a sword character before the rest (my pick: both hard things get proven before 25 are built). **(b)** Alice only, and leave blade trails untested until a sword character's turn.

## Sources

- [G1] Godot 4.8 release page: https://godotengine.org/releases/4.8/
- [G2] Trail3D: https://docs.godotengine.org/en/stable/classes/class_trail3d.html ; Decal: https://docs.godotengine.org/en/stable/classes/class_decal.html
- [G3] CPUParticles3D: https://docs.godotengine.org/en/stable/classes/class_cpuparticles3d.html
- [G4] Screen-reading shaders: https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html
- Packs and repos: linked in sections 1 and 2.
- Earlier work used: G03 (craft, colour table, presets P1-P8, scoring), D05 (start frames), the effects audit and the effects digest.

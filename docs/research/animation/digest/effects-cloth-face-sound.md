# Digest: effects, cloth, faces, sound, entrance and victory

Reports: D05, D01, D02, D06, C05, plus older 02 and 05. Nothing below was watched in the running game; "tried" = no unless said.

**Words.** Frame (f) = 1/60 s. Contact = the frame the hit lands (0; minus = before). TL = timeline frame, 30 a second (1 TL = 2 f). Cue = an instruction on a move's timeline ("frame -3: trail on"). Hit-stop = fighters freeze on contact (light 6 f, heavy 12, crit 16, kill 20); effects and sound keep running. Trail = ribbon behind a weapon. Layer = one piece of an effect (flash, ring, sparks). Additive = colour added to the picture, so it only brightens. Fast part = frames where the weapon hand is above 1/4 of top speed. Spring bone = hair or cloth moved by simulation.

## Top 10

1. Trail starts too early. `basic_melee` turns it on at TL -6 (-12 f); early means a 34-64 cm ribbon over the wind-up. Turn it on 1 f before the fast part, usually -6 to -8 f (D05).
2. Whooshes play at move start and peak 18-20 f before contact (light slash). The peak belongs on the hand's top speed, 1-5 f before contact (D06).
3. Impact effects start at contact, never before, each layer with its own life: flash 3-9 f, lines 9-24, ring 12-36, sparks 40-60, smoke 60+. Our sparks live 21 f (D05).
4. Two scripts already print trail, dust and sound frames from a real clip: `fx_timing.py`, `sound_cues.py`. A small model need not judge timing.
5. The hurt face appears 11-25 f late because faces freeze during hit-stop. Set it instantly (about 1 h of code, D02).
6. Cloth stiffness can be computed: K x average bone length in metres. With lower gravity and a speed cap, Saber's sag goes 20° to 5° and her idle hair swing 13° to 2° (D01).
7. A speed cap after the springs cuts hair and skirt flips: Saber 79 to 3.2 per 1000 bone-frames, Mydei 63 to 6.5 (D01).
8. Effects may wash out at most 30% of a fighter's pixels, except a flash up to 0.1 s. The check exists (`tools/check_pose_cover.sh`) (05, D05).
9. Victory sags back to idle after its clip because `play_moment(&"victory")` queues idle. Needs a code change (C05).
10. Alice has a blend-shape face (the mesh itself morphs; no face bones). `FacePlayer` cannot drive it, so the proving character has no expressions today (D02).

## Rules for MOVES

| Do this | Numbers | Moves | Check | Source | Tried |
|---|---|---|---|---|---|
| Trail on just before the fast part | 1 f before (-5 to -8 f); fallback TL -3 | weapon | `fx_timing.py` | D05 | no |
| Trail off after contact | TL +1 (+0 to +2 look the same) | weapon | cue lint | D05 | no |
| Trail lives at least fast part + 2 f | 0.15-0.40 s; a 14 f swing needs 0.25 s | weapon | `fx_timing.py` | D05 | no |
| Each strike gets its own trail and hit effect | - | multi-hit | count cues | D05 | no |
| Contact mark sits at top speed | top speed at mark or up to 5 f before | all attacks | script | D05 | no |
| Dust only on a real push-off or landing | on that frame ±3 f; no dust on a plain hero basic | dashes, jumps | `fx_timing.py` | D05 (guess) | no |
| Slash arc (separate from trail) | starts -2 to -4 f, attached to fighter or target, not weapon | blade | cue lint | D05 | no |
| One shout, near the start | f0-3, never after contact | attacks | cue lint | D06 | no |
| One whoosh per visible swing | peak on top speed; start = that frame minus the file's peak (light 5-7 f, heavy 14-16) | weapon | `sound_cues.py` | D06 | no |
| Change the attacker's face before or on the hit, never mid-swing | start 6+ f before fast part, or snap on contact; hold 30+ f; fade 5 f | heavy, ult | cue lint | D02 | no |
| Recipes never key hair or cloth bones | - | all | lint | D01 | no |
| Entrance ends on the idle pose | within 5°, at most 77 f (one hero 99); arms under 12°/f | entrance | recipe lint, `measure.py` | C05 | no |
| Victory: one pose by f40, then a moving hold | total 120 f; hold 30+ f drifting 1-3° per 2 s, fastest bone 0.3°/f at most | victory | `measure.py` | C05 | no |
| Turn chest and head to camera on victory | back + neck 35-40°; head arrives 4-8 f after hips | victory | eyes only | C05 | no |
| Defeated body keeps breathing | chest 0.8-2.9° per 2 s; our shared Defeat is 0.0° | defeat | `moments.py` | C05 | no |

## Rules for ULTIMATE

| Do this | Numbers | Applies | Check | Source | Tried |
|---|---|---|---|---|---|
| Warning glint before the strike | 25-55 f before contact (TL -12 to -28) | ult, heavy, enemy (ours TL -16) | cue lint | D05 | no |
| Turn random blinking off | during own attack, ult, ready; keep on when hit | ult | code | D02 | no |
| Close-up: eyes lead the head | 2 f; eye turn at most 10° | cut-ins | eyes only | D02 | no |
| Reset springs on every teleport | springs and speed cap | dashes, jumps | code | D01 | no |
| Keyed hair and cloth only where simulation fails (death, ult, victory, cloth hiding weapon or face) | fade spring influence 1 to 0 over 4-12 f | per-clip list | code | D01 | no |
| Baked whole-move sound only on an untouched clip | start f0, normal speed; stretched clips drift 4-17 f | ult | script | D06 | no |
| Set pieces go in the effect schedule | `fx_schedule` cue, entries with start, seconds, attach point | ult | content validator | code | yes, in use |
| Screen-bending distortion on big hits only | one ring; cannot bend other effects or glows | heavy, ult | lint | 05 | no |

## Rules for EFFECTS

| Do this | Numbers | Check | Source | Tried |
|---|---|---|---|---|
| Spark, flash, ring start on contact | 0 to +3 f, never earlier | cue lint | D05 | no |
| Brightest layer is shortest | white flash 3 f (Welt's HSR file: 0.05 s) | look lint | 02, 05 | no |
| Big shapes fade fast, then linger thin | full brightness in the first quarter of life | `fx_score.py` (G03) | D05 (reported) | no |
| Body wash limit | 30% of fighter pixels; flash exempt up to 0.1 s | `check_pose_cover.sh` | 05, D05 | scratch only |
| Aim the slash along the blade path | random roll at most ±20° (today ±34°) | lint | D05 (guess) | no |
| One accent colour plus white per move; dark backing is never additive | - | palette lint | 05 | no |
| Brightness from an intensity number, not the colour | trail vertex colours clamp at 1 | lint | 05 | no |
| Share one material per shader | a fresh shader copy recompiles (30 ms on a software GPU) | code | 05 | scratch |
| Warm up each mesh + material pair before battle | first draw 180-254 ms on a software GPU | pipeline counter | 05 | scratch |
| New particle node per puff; give it a big visibility box | restarting clears the old one | code | D05, 05 | no |
| Keep our `WeaponTrail`, not Godot's `Trail3D` | `Trail3D` ignores hit-stop, one width | - | D05 | code read |

## Presets and formulas

**Hit, light** (heavy: size x1.4, life x1.3, from G03's own guesses):

| Layer | Start | Life | Size (m) | Source |
|---|---|---|---|---|
| White core flash | 0 f | 3-5 f | 1.6 to 2.4 | 05, D05 |
| Accent glow | 0 | 18 f | about 2.3 | Welt `glow` |
| Star / lines | 0 | 12 f (9-24) | thin, up to 6 | Welt `shine2` |
| Ring | 0 | 12-36 f | 0.3 to 2.6, fast then slow | 05 |
| Sparks, 24-30, speed 4-11 (Star Rail spans 1-20), gravity | 0 | 40-60 f | dots 0.02-0.2 | D05, 05 |
| Smoke (heavy only) | 0 | 60+ f | - | D05 |

**Slash arc** (05, guess): about 150°, two layers: white 0.22 s width 0.3; accent 0.26 s width 0.5, +0.02 s. Head sweeps with power curve 0.45 (fast then slow).

**Ground shockwave** (05): white ring 0.45 s, scale 0.3 to 2.6; accent ring 0.5 s, +0.05 s; low flash 0.12 s.

**Light pillar** (05, untested): open cylinder, noise scrolling up, radius 0.2 to full in 0.1 s, thins to nothing in 0.3-0.5 s, white inner core.

**Cloth** (D01): stiffness = K x average segment length. K: short hair 60 (50-75), skirts 14 (12-17), ribbons 8-12; guesses: long hair 25-40, coat tails 6-10. Gravity / stiffness: hair 0.05-0.1, skirts 0.2 max, ribbons 0.3 max, 0.15 max past 4 joints. Drag: hair .25-.35, skirt .3-.4, ribbons .2-.3. Speed cap 720°/s (1080 whippy). Radius: hair .01-.015, skirt .025 (.04-.05 on long segments), cape .03, ribbon .01. Skirt stiffness tapers root 1 to tip 0.25. No joint inside a collider at rest. Saber first try: hair 2.3 / gravity 0.1, skirt 1.6 / 0.16.

**Face** (D02): in battle a face is 15-70 px; only closed or squeezed eyes, open mouth (12 mm+) and smile read. Blink close 3 / shut 1 / open 4 f, every 2-5 s, never over hurt or shout. Head look ±35° side, 12° up-down, in 15 f, hold 0.7 s, out 0.45 s. Genshin mouths: `Mouth_A01`, `Mouth_Smile02`, `Mouth_Fury01` (not `Mouth_Open01`, 1.6 mm); winks use `_L` + `_R`.

**Recipes** (lint clean, never built): `docs/research/animation/results/C05-scripts/C05EntranceBold.json` (75 f), `C05VictoryCalm.json`, `C05VictoryCheerful.json` (120 f). Personality table: C05 §3.1 (guess).

**Worked trail example** (D05, `C01BasicSword`): contact clip f37, fast f32-37; trail_on TL -3; vfx, hitstop, flash, shake TL 0; trail_off TL +1.

## One hit, all senses

Frames relative to contact; seconds = f / 60.

| Sense | Light hit | Heavy hit |
|---|---|---|
| Shout | move's f0-3 (heard peak 6-36 f before contact) | same |
| Glint | none | -55 to -25 f (-0.92 to -0.42 s) |
| Attacker face | by about -14 f, or snap at 0 | same; hold 30+ f |
| Whoosh start | about -12 to -6 f (-0.2 to -0.1 s) | about -20 to -15 f (-0.33 to -0.25 s) |
| Trail on | -8 to -5 f | same, longer life |
| Body fast part | about -8/-4 to 0 | same or longer |
| Slash arc | -4 to -2 f | -4 to -2 f |
| Contact: flash, star, ring, sparks, impact sound | 0 (sound up to 2 f early is unnoticed) | 0, plus smoke, x1.4 size |
| Hit-stop | 0 to +6 f (0.1 s) | 0 to +12 f (0.2 s) |
| Victim face | hurt at 0, instant, eyes relax over 32 f | same |
| Victim grunt | +6 f (0.1 s) | 0 |
| Trail off | +2 f | +2 f |
| Follow-through pose | +10 f after the freeze | +16 f after the freeze |
| Flash gone | +3 to +9 f | +4 to +12 f |
| Sparks gone | +40 to +60 f | +52 to +78 f |
| Hair calm / skirt calm | about +15 / +15 to +30 f | same or later |
| Steps | on landing frame; skip within 3 f of contact | same |

## What we already own (counted 2026-12-23)

- **Textures:** 111 PNG in `assets/effects/welt/textures/` (noise 21, mask 17, glow 15, trail 9, aura 7, object 6, symbol 5, 10 with "spark" in the name, others); 10 in `assets/effects/hsr_common/textures/`.
- **Meshes:** 46 `.obj` in `assets/effects/welt/meshes/`.
- **Shaders:** 41 `.gdshader` in `game/battle/` (17 `gravity_fx_*`, 5 `scene_fx_*`, trail, bubble, overlay, impact, splash, toon and others) plus **8 Star Rail copies in `game/battle/hsr_fx/`** (glow, scroll, dissolve, mesh dissolve, distortion, decal, three-channel, splash) with a README mapping materials to them. I found no effect scene or resource using those 8.
- **Effect code:** `scene_fx.gd` (8 layer shapes: quad, sphere, mesh, sparks, ring, slash, column, shards), `gravity_fx.gd`, `fx_schedule_player.gd`, `effects_player.gd`, `weapon_trail.gd`, `aura_fx.gd`, `shader_warmup.gd`, `pose_cover.gd`, `flash_limiter.gd`.
- **Effect data in `content/presentation/`:** 59 `SceneFxLook`, 69 `GravityFxLook`, 36 `EffectStyle`, 25 `FxSchedule`, 4 palettes, 1 trail look (`blade_ember`). 36 move timelines.
- **Sound:** 9 swoosh files (3 slash, 3 light, 3 heavy), 81 Kenney files, hero folders (Saber, Archer, Mydei 18 each, Welt 50). No footstep sound per D06.
- **Extraction:** `tools/hsr/export_effects.py`, `decode_particles.py` (exact particle timings; results in `docs/research/results/02-vfx-decode/`).

**Older reports, now out of date:** the decoder, the HSR shaders, shader warm-up and the pose-cover check that 02/05 proposed exist. 05's `VfxDef` library was not built under that name; `SceneFxLook` and `FxSchedule` fill that role. A named `vfx` cue still plays only an `EffectStyle`, always as a heavy hit (`effects_player.gd` `play_named_effect`). Scene effects need an `fx_schedule` cue.

## Scripts worth adopting

Paths are under `docs/research/animation/results/` unless they start with `tools/`.

| Script | Does | Runs as is | Plug in |
|---|---|---|---|
| `D05-scripts/fx_timing.py <char> <clip>` | trail, hit, dust TL frames, shortest trail life | yes (README); needs a built clip and hit mark | after `move.sh keep`; write cues |
| `D06-scripts/sound_cues.py <char> <clip> [--heavy]` | shout, whoosh, impact, grunt, step frames | yes (README) | same step |
| `D06-scripts/sound_shape.py` | where a sound file peaks | yes (README) | sound lint |
| `C05-scripts/measure.py`, `moments.py` | hold length, drift, arm speed | yes (README) | recipe lint, victory/entrance |
| `D01-scripts/chainlen.gd`, `restcheck.gd`, `real.gd` | stiffness per chain, joints in colliders, flips | no: need a scratch Godot project | character import |
| `D02-scripts/screen_size.py`, `face_inventory.py`, `morphs.py` | face pixel size, which faces exist | not stated (no README) | character import |
| `tools/anim/face_sheet.sh`, `face_live.sh` | picture of expressions | existing tools | face check |
| `tools/check_pose_cover.sh` | body wash | existing | every effect |

## What to change or delete in `animate-moves`

- "Vanishing, dashing, moving home, hit effects, sound and hit timing are battle code... list them in the report." Change: the body stays in place, but the model must run `fx_timing.py` and `sound_cues.py` and report (or write) the cue frames. Trail, effect and sound are timeline data per move.
- Add a short effects step: pick a hit preset (light, heavy), a trail window, sound frames.
- Add victory and entrance patterns (120 f and at most 77 f; moving hold, never frozen). `references/timing.md` says entrance 1.5 s (90 f): use 75 f (C05 measurements). Its victory 2.0 s agrees. `rules.md` lets victory stand still (0 to 0.2 m/s): make it "drifts, never frozen".
- Add: never key hair or cloth bones; faces are set by the battle, not the recipe (there is no `face` cue yet).

## Conflicts and doubts

- **Spark life:** D05 measured Star Rail at 40-60 f; G03 presets say 18-36; ours 21. Prefer D05 (game files). The Welt dump (15-60 f) agrees.
- **Recipes and effects:** the skill says effects and sound are not the model's job; D05 and D06 show each move needs its own frames, computed by script.
- **Arc start:** D05 -2 to -4 f, G03 P1/P2 -3/-2 f: agree. D05 "all hit layers start in 0-3 f" and G03's staggered F0-F5 presets mostly agree; keep stagger within 3 f except smoke and debris.
- **Cloth swing:** A06 damping 0.4-0.5 with 26-41 f periods vs D01 median damping ratio 1.0 (no bounce). Neither was watched.
- **Effects during hit-stop:** ours keep running; a Sega source has the burst after a short slow. Unsettled.
- **Opinion only:** all G03 numbers, the 05 slash and pillar recipes, dust thresholds, the ±20° roll, blink-on-head-turn 20°, the personality table.

## Not used

- 02: Unity-to-Godot module table, converters, AnimeStudio block flag, licence notes: extraction plumbing, now scripted or not a skill rule.
- 05: third-party pack survey and `VfxDef` schema code: superseded by our system and G03 (CC0 Binbun Hit FX is the one pack noted as committable).
- D05: Star Rail per-name timing tables: kept only the medians. `body_vs_fx.py`, `trail_window.py`: not examined.
- D01: stiffness search method and rig scripts. D02: per-character face inventory (no face rig: Kiana, Raiden Mei, Time Eater, Flame Reaver, both minions, Mannequin, Kenshiro). Only Welt has a face library; other bone faces need their own.
- D06: audio hub layers and mix, latency (2x speed is fine, no compensation). Note: `welt_basic_swing` picks randomly and one part peaks 7 f after contact.
- C05: lead-in study sources and per-hero survey beyond the limits above. Star Rail heroes' victory and entrance are borrowed clips (`hsr_guess_limits.tres`).

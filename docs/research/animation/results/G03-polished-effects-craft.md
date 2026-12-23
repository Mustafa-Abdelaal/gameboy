# G03: what makes a real-time anime effect look polished, and why ours look janky

## 1. Read this first

1. **An effect looks polished when it is a designed shape, not a glow:** a crisp outline, a small white core, a coloured body and a dark edge, that bursts to full size in a few frames, holds, then breaks apart, with layers starting at different times.
2. **Our game has two measured causes of "jank":** the tone mapper turns bright effect colours pale (cyan at double brightness shows as near-white blue), and the built-in hit layers all start on the same frame and fade or scale in straight lines.
3. **Try first:** build the eight presets in section 4 with the colour table in 3.3, then score captured frames with `G03-scripts/fx_score.py`.

Written 2026-12-23. Nothing in the game was changed. Godot was not run.

**Marks:** **measured** (I computed it from real files or source), **maker** (stated by a studio or artist), **opinion** (blog, tutorial, forum), **mine** (my inference or a starting guess to tune).

### Words

| Word | Meaning |
|---|---|
| Frame (F) | 1/60 of a second. F0 is the contact. F-3 is 3 frames before. |
| Layer | One visible piece of an effect (flash, arc, ring, sparks). |
| Additive / mix blend | Additive adds light to the picture (glows). Mix paints over it (smoke, rocks, dark edges). |
| Core, body, deep | The near-white hot centre, the element colour, the darker outer edge. |
| Value | How light or dark a colour is, 0% black to 100% white. |
| Erosion (dissolve) | The effect is eaten away in patches by a noise picture, instead of the whole thing turning see-through. |
| Bloom (glow) | The soft halo the engine adds around very bright pixels. |
| Tone mapper | The step that squeezes the game's unlimited light values into screen colours. Ours is "AgX". |
| Curve | How a value changes over a layer's life. |

## 2. Top 10 findings, ranked by how much they would improve our game

1. **Our tone mapper bleaches bright colours.** Authored cyan `#3fe0ff` shows as `#7ec4d0` at brightness 1, `#abdde5` at 2, `#cdedf2` at 4. So "make it brighter so it glows" produces white mush. Keep the coloured body at brightness 1 or below; only the thin core goes high. **measured** (replica of Godot's code, 3.3)
2. **Start layers at different times and end them in order.** 92 of 112 Star Rail effect files with 3 or more layers use more than one start time (median 3). Our `hit()` fires flash, slash, trail and ring on the same frame. **measured**
3. **Grow fast, then creep.** In 1,353 Star Rail growing layers, the median has done 38% of its growth at 10% of its life, 70% at 20%, 86% at 50%. **measured**
4. **Appear instantly, stay solid, leave late.** Half of Star Rail's layers reach full opacity within the first 1% of life; of those that fade out, half are still 90% opaque at 45% of life. **measured**
5. **Break apart, do not just fade.** Erode the shape, shrink it or thin it. Opacity-only fades read as a ghost. **maker** (Riot, CyberConnect2), **opinion**
6. **Three tones in one hue family, four at most.** CyberConnect2: main effect 2 to 3 tones, max 4; an explosion is 60-70% yellow, 20-30% orange, a little black. **maker**
7. **One primary shape, with a clear outline.** Everything else is smaller, dimmer, blurrier, more see-through. **maker** (Riot)
8. **Never a plain soft circle as the main thing, never only uniform scaling.** Change the outline while it lives: sweep it, tear it, open holes, alternate big and small pieces. **maker** (CEDEC 2011)
9. **Big effects behind the fighter, small sparks in front.** **maker** (Arc System Works)
10. **A script can catch most failures** from captured stills: share of white, crisp outline share, frames to peak, "only fades", "only scales", square edges, body covered. **measured** on fake good and bad effects only (3.5)

## 3. The detail

### 3.1 What separates polished from cheap (question 1)

**Shape and silhouette**
- Primary element: high value range, strong contrast, clear silhouette, high opacity, strong shape, intense movement. Secondary: lower value, small, blurry outline, low opacity, simple shape, subtle movement. **maker** [S1 p7]
- Simple shapes with enough value range for a focal point beat detailed ones. Too many details and contrasts hide where the thing is and which way it moves. **maker** [S1 p29]
- Judge a drawing by its outline first. Change the silhouette strongly between frames (tilt shapes, open gaps). Alternate large and small pieces for scale and rhythm. **maker** [S2]
- Directional shapes and motion blur show where it goes. Fast dots without blur look like dropped frames. **maker** [S1 p30]
- One focal area. It has the highest and lowest values, most saturation, sharpest detail. "If everything is important, nothing is." **opinion** (artist's breakdown) [S3]

**Value and colour**
- Never use pure 0% or 100% value or saturation in an effect. **maker** [S1 p13, p19]
- From Riot's range diagrams (my reading, about ±5 points): effects use roughly 5-95% value, characters stop around 55-60%, scenery around 45%. So effects are the only thing allowed to be very bright. **maker** diagram, **mine** reading [S1 p13]
- Riot's spell palette pies (my reading): one main colour about half the area, a darker second about a quarter, the rest split between a neighbouring-hue accent, a dark tone and 5-8% near-white. **maker** diagram, **mine** reading [S1 p22-25]
- Prefer neighbouring hues. An opposite colour is allowed only as a weak secondary (low opacity, low saturation). **maker** [S1 p21]
- Keep one close hue family; 4 or more colours look disorganised. **maker** [S4]
- Put the brightest value at the centre of power, or the eye cannot find the hit. **maker** [S1 p15]
- A dark shape behind a bright one raises contrast. Use it sparingly. **maker** [S1 p17]
- Hue shift over life (**mine**, from the palettes): core warm or cool white, body element colour, deep tone shifted 15-30 degrees in hue and darker. Fire goes yellow, orange, red-brown; ice goes white, cyan, blue. As it dies the white goes first, the body next, the deep tone and smoke last.

**Timing of one effect**
- Every effect has anticipation (the build-up), burst and dissipation; linear timing is less interesting than uneven timing. **maker** [S1 p32, p35]
- Burst peaks within the first quarter of the life. **opinion** (summary of Riot's guide) [S5]
- A quick hit effect may skip anticipation and open at full strength. **opinion** [S6]
- Vary speed (Japanese: *kankyu*, slow against fast). It matters more than realism or detailed materials. **maker** [S4][S7]
- Anime compresses time: smoke that takes 3 s in life takes about 1.3 s. **maker** [S2]
- Measured Star Rail hit (Welt's basic, frames) **measured** [S8]:

| Layer | Start F | Life F | Curve |
|---|---|---|---|
| brightest flash `shine1` | 0 | 3 | linear grow |
| star `shine2` | 0 | 12 | 85% size by F3 |
| screen ripple | 0 | 12 | peak opacity at F4 |
| soft glow | 0 | 18 | 83% size by F4, solid to F13 |
| dark swirl, noise, cloud (5 layers) | 0 | 27 to 60 | most of full size by F3 to F7 |
| 30 sparks, 20 spark streaks | 1 to 2 | 15 to 60 | shrink to nothing |

So one "simple" hit is 11 layers. Lengths form a ladder: brightest shortest, debris longest. See also D05 (when to start effects against the body).

**Motion inside the effect**
- Something must move inside the shape: scrolling texture, a flow map (a texture that says which way pixels drift), or swapped drawings. **maker**/**opinion** [S9][S10]
- Distort the noise before it erodes, so the break-up reads as one flowing motion. **opinion** [S10]
- Sparks: alternate two shapes, add one-frame sparks that vanish, change debris density from frame to frame. Hand-drawn fire loops over 6-8 drawings. **maker** [S2]

**Texture quality**
- Hand-painted with concise detail, mixing soft and sharp edges. No photos, no fine noise. **maker** [S1 p28]
- Fine-detail masks turn into visual noise. **maker** [S4]

**Edges, and how effects end**
- Erosion: compare a noise texture with a threshold that moves over life. A hard `step` gives jagged aliasing; a narrow `smoothstep` gives a clean edge. **opinion** [S11]
- Do not remove all layers on one frame. Stagger them; the small sparkle goes last. **maker** [S4][S7]
- Outros are secondary: lower value, saturation and opacity. Do not let them linger. **maker** [S1 p32, p36]
- In Star Rail, shrinking layers shrink at a steady rate (25% gone at 25% of life, 50% at 50%). Growth is snappy; death by shrinking is even. **measured** [S8]

**Layering and following the body**
- Three groups: main (must see), sub (stops it feeling thin), sparkle and dust (polish, first to cut). **maker** [S4]
- Draw order, back to front (**mine**): ground crack and ring; big glow and smoke *behind* the fighter; the fighter; the slash or core shape; small sparks in front. Arc System Works puts big effects back and small ones front [S12]. Keep the eyes uncovered [S2].
- A slash stays where it was drawn; it does not ride the blade afterwards (D05). The effect's reach should match what the move really hits. **maker** [S1 p9][S13]
- Effects react on surroundings: dust on the floor, light on the body (Star Rail ultimates key character lights to effects, B01 research). Our presets add one short coloured light per hit.

### 3.2 The eight effects (question 2)
Full layer tables are the presets in section 4.

What the data says about counts, over 3,556 particle systems in 126 Star Rail effect files (mostly ultimates) **measured** [S8]: a layer that emits many particles emits a median of **6**; three quarters emit 30 or fewer, 90% 50 or fewer. Tiny dots are about 50 per burst, spark shapes about 18, rocks about 15. Half the layers are a *single* picture or mesh. Polish comes from many designed layers, not thousands of particles.

### 3.3 Bloom, tone mapping and outlines (question 4)

**Our setup** (**measured**, `content/lighting/obsidian_duel.tres`): AgX, white 16.29, contrast 1.35, glow intensity 0.8, strength 0.9, bloom 0.06, glow threshold 1.0, saturation 0.95. Since Godot 4.6 glow is mixed in *before* tone mapping, in "screen" mode by default [S14][S15].

**What AgX does to a flat effect colour** (I rebuilt Godot 4.8's `tonemap_agx` in Python [S16]; no glow, no 0.95 saturation; not checked in the engine) **measured**:

| Authored | brightness 0.5 | 1 | 2 | 4 | 8 |
|---|---|---|---|---|---|
| cyan `#3fe0ff` | `#47a2b1` | `#7ec4d0` | `#abdde5` | `#cdedf2` | `#e3f7fa` |
| gold `#ffc24a` | `#b28b31` | `#d2b167` | `#e7cf97` | `#f4e4be` | `#fbf1d9` |
| crimson `#ff2a4a` | `#b81928` | `#e04e50` | `#fa8280` | `#ffadaa` | `#ffcecb` |
| white `#ffffff` | `#afafaf` | `#cdcdcd` | `#e3e3e3` | `#f0f0f0` | `#f9f9f9` |

Three consequences:
- A "white" core needs brightness **4 to 8 or more** to look white. At 1 it is light grey (`#cdcdcd`).
- A coloured body must stay at **1 or below**.
- Very bright *and* very saturated is impossible. Highest saturation reachable at 95% screen brightness: blue 72%, red 65%, orange 65%, gold 41%, violet 40%, cyan 24%, green 11%. At 80%: blue and orange 100%, red 86%, gold 81%, cyan 64%, violet 60%, green 38%. So colour lives in the body at 60-85% brightness, and white is left to the core.

**Colour table to copy.** "Write" is the linear colour to give an additive unshaded shader (a `vec3` uniform without `source_color`, at brightness 1). "Shows" is what AgX should put on screen. **measured** (computed); hues chosen by me.

| Element | Core: write → shows | Body: write → shows | Deep: write → shows |
|---|---|---|---|
| Fire | (9.1, 4.2, 0) → `#fef1d1` | (1.16, 0.05, 0) → `#e76122` | (0.26, 0.02, 0.02) → `#8a1c08` |
| Ice | (0, 6.0, 12.7) → `#e4f8ff` | (0, 0.46, 1.89) → `#6eb9ea` | (0.03, 0.07, 0.26) → `#1c4c8c` |
| Lightning | (3.4, 0.5, 12.7) → `#f0e2ff` | (0.38, 0, 1.30) → `#a36ae2` | (0.07, 0, 0.19) → `#3c1878` |
| Wind | (0, 8.0, 3.6) → `#e4faf0` | (0, 0.65, 0.36) → `#60bba0` | (0.01, 0.13, 0.08) → `#10604c` |
| Physical | (5.1, 5.3, 3.8) → `#f4f4f0` | (0.55, 0.64, 0.86) → `#b4bcc8` | (0.07, 0.08, 0.12) → `#464c5c` |
| Quantum/dark | (1.1, 0.34, 8.2) → `#d8d4ff` | (0.14, 0.01, 0.97) → `#6a5cd8` | (0.02, 0, 0.09) → `#1c1050` |
| Light/imaginary | (6.2, 3.2, 0) → `#faedc4` | (1.21, 0.47, 0) → `#dcab4c` | (0.25, 0.12, 0.02) → `#8a5a08` |

Additive layers add up *before* tone mapping, so three overlapping bodies behave like brightness 3 and go pale. Draw the **deep** tone with mix blend (it can then darken the background), and let only one additive body layer cover any pixel. **mine**

**Bloom.** Only values above 1.0 bloom here (plus a little from `glow_bloom` 0.06). With the table above, cores bloom and most bodies do not. That is what you want: a halo around a sharp core. If the body blooms, the outline melts.

**Outlines.** Our characters have dark outlines (`toon_outline.gdshader`). An additive glow in front of a fighter paints over the lines, and the figure turns into a pale cut-out. So: big soft layers go behind (normal depth test does this if the layer sits behind the body), only small sharp pieces go in front, and body cover must end within 3 samples (6 frames) of the peak. Effects themselves read better with a darker rim than a soft fringe: CEDEC's smoke is dark outline, light core [S2]. **maker** for the smoke; **mine** for the rest.

### 3.4 Elements (question 3)
Colours are in the table above. Shape and timing rows are **mine** unless marked.

| Element | Shape | Motion | Timing | Small pieces | How it ends |
|---|---|---|---|---|---|
| Fire | tongues, C-curves and hooks, pointed tips upward [S17] | rises and licks, noise scrolls up | loop of 6-8 drawings [S2]; burst fast, smoke slow | embers that drift up and flicker | holes open from the bottom, dark smoke remains |
| Ice | straight facets, triangles, hexagonal shards | grows in jumps, then stands dead still | cracks just before the shatter, flash on the shatter [S4] | 8-20 shards that fall, fine "diamond dust" [S18] | shatters; never fades |
| Lightning | jagged lines, hard angles, forks, one thick trunk | redraws to a new path every 2 frames | bolt life 6-12 F (measured in one Star Rail file [S8]); 2-3 re-strikes | single-frame sparks [S2] | vanishes in pieces, no dissolve |
| Wind | long thin crescents, spiral arcs, lots of empty space | fast rotation; rotate the texture, not the mesh [S4] | longest smear, no hard flash | leaves, dust streaks | arcs thin to a line and stretch away |
| Physical | star with uneven spikes, straight speed lines, grey dust | straight outward | shortest: core 3 F, done by F18 | metal sparks with gravity | dust drifts, sparks fall |
| Quantum/dark | circles, cubes, thin rings, black centre with bright rim | pulls *inward* first, then pops | longest anticipation | square or dot particles orbiting | collapses inward |
| Light | four-point stars, pillars, perfect rings, rays | rises straight and evenly | instant on, slow graceful off | rising motes | thins to vertical lines |

### 3.5 Scoring stills (question 5)

Capture every 2nd frame at 60 fps from F-6 until the effect is gone, plus the same view with the effect hidden.

**Script:** `python3 -I docs/research/animation/results/G03-scripts/fx_score.py FRAMES --bg PLATE [--mask body.png]`. Standard library only. `--selftest OUTDIR` builds a good crescent and a bad blob; the good one passes, the bad one fails six checks (**measured**, run once). The limits are **mine** and uncalibrated on real frames.

| Measurement | How the script does it | Starting limit |
|---|---|---|
| Effect pixels | differ from the plate by more than 5% | |
| Blown white | effect pixels with all channels ≥ 240 | ≤ 25% at peak |
| Washed out | bright and colourless | ≤ 55% at peak |
| Brightness bands | peaks in the brightness histogram | ≥ 2 |
| Crisp outline | outline pixels with a strong step within 2 pixels | ≥ 35% |
| Time to peak | where summed difference is largest | first 35% of life |
| Change per sample | share of effect pixels that switched on or off | reported only |
| Only fading | energy below 40% of peak while area above 80% | must not happen |
| Only scaling | outline, resized to its box, matches the previous one above 92% in 70% of growth steps | must not happen |
| Square quad | longest dead-straight hard edge / effect width | ≤ 50% |
| Body cover | body pixels changed strongly, from 3 samples after peak | ≤ 30% (05 research) |

**Checklist for an AI looking at the frames.** One point each. Pass at 8 of 10, and 1, 2, 5 and 6 are required.
1. Frame at peak, squinted: can you name the shape (crescent, star, ring, shard)? "A glow" scores 0.
2. Is there a white core smaller than a quarter of the effect?
3. Are there a coloured body and a darker edge you can point to?
4. One hue family, at most 4 tones?
5. Is it at full size and brightness by the 2nd or 3rd sample?
6. Is the outline clearly different between each pair of samples?
7. Are there pieces of at least two sizes?
8. In the last third, is it broken into pieces or holes rather than a faint copy of the peak?
9. Can you see the fighter's face and the target's outline at the peak plus 6 frames?
10. Is it brighter or darker than the background right around it (not the same value)?

## 4. Presets a small model can copy

**Rules for all presets.** Sizes are for a 1.7 m body. F = frames at 60 fps from contact. All numbers are **mine** starting values, shaped by the measured Star Rail lengths and curves and by D05; tune by eye.

**Curve names** (pick only from these): `SNAP` size: (0, 0) (0.1, 0.4) (0.2, 0.7) (0.33, 0.8) (0.5, 0.86) (1, 1), measured median. `SHRINK` size: straight line 1 → 0. `SOLID` opacity: 1 until 45% of life, then straight to 0. `QUICK` opacity: 1 until 20%, then to 0. `ERODE`: noise threshold 0 until 40% of life, 1 at the end, edge width 0.05. `GATHER`: ease in (slow start, fast end).

**Colour roles:** `CORE`, `BODY`, `DEEP` from the element table. `SMOKE` = `#5a5660`, `ROCK` = the floor's colour 20% darker. **Blend:** `add` or `mix`.

**Weight** (pick one): `LIGHT` size ×1, life ×1, counts ×1. `HEAVY` ×1.4, ×1.3, ×1.5. `FINISHER` (ultimate only) ×2.2, ×1.5, ×2.

### P1 `SLASH_ARC`: any bladed swing
| Layer | Start | Life F | Size | Colour, blend | Count | Curve |
|---|---|---|---|---|---|---|
| dark backing arc | F-3 | 14 | radius 1.25 m, width 0.45, 150° | DEEP mix | 1 | sweep head 0→100% in 4 F; ERODE |
| body arc | F-3 | 13 | radius 1.2, width 0.35, 150°, both tips pointed | BODY add | 1 | same sweep; ERODE |
| edge line | F-3 | 9 | radius 1.2, width 0.05 | CORE add | 1 | same sweep; QUICK |
| contact glint | F0 | 4 | four-point star 0.9 m | CORE add | 1 | SHRINK |
| sparks along the cut direction | F0 | 18-30 | 0.02 × 0.2 m streaks | BODY add | 14 | 6-14 m/s, SHRINK |

Plane of the arc = the blade's path. Outer edge brightest.

### P2 `THRUST_LINE`: stab, lance, gunshot path
| Layer | Start | Life F | Size | Colour, blend | Count | Curve |
|---|---|---|---|---|---|---|
| core spike | F-2 | 8 | 1.8 m long, 0.08 wide, both ends pointed | CORE add | 1 | length SNAP, width SHRINK |
| sheath | F-2 | 12 | 2.0 × 0.28 m | BODY add | 1 | ERODE from the tail |
| side streaks | F-1 | 10 | 0.6-1.2 × 0.02 m, parallel | BODY add | 6 | SHRINK |
| pierce ring at target, facing the line | F0 | 14 | 0.2 → 0.9 m, thin | CORE→BODY add | 1 | SNAP; QUICK |
| exit cone of sparks behind target | F1 | 18 | 0.02 × 0.15 | BODY add | 10 | 15° spread, SHRINK |

### P3 `BLUNT_HIT`: fist, hammer head, kick
| Layer | Start | Life F | Size | Colour, blend | Count | Curve |
|---|---|---|---|---|---|---|
| flash | F0 | 3 | 1.0 m disc | CORE add | 1 | full at once |
| uneven star, 7-9 spikes, one twice as long | F0 | 10 | 1.5 m | CORE centre, BODY tips, add | 1 | SNAP; SHRINK after F5 |
| dark burst behind the star | F0 | 14 | 1.6 m, spiky | DEEP mix, behind target | 1 | SNAP; ERODE |
| shock ring facing camera | F2 | 14 | 0.4 → 2.0 m, width 0.12 → 0.02 | BODY add | 1 | SNAP; QUICK |
| speed lines outward | F0 | 9 | 0.4-0.9 m | CORE add | 8 | SHRINK |
| chips and sparks | F1 | 20-36 | 0.03-0.08 m | BODY add | 14 | gravity 9, SHRINK |
| light on bodies | F0 | 8 | range 3 m | BODY | 1 | QUICK |

### P4 `PROJECTILE`: orb, bolt, thrown blade
| Layer | Start | Life F | Size | Colour, blend | Count | Curve |
|---|---|---|---|---|---|---|
| muzzle pop | launch | 7 | 0.7 m | CORE add | 1 | SNAP; QUICK |
| head | launch | flight (12-24) | core 0.18 m, stretched 2× along travel | CORE add | 1 | front edge sharpest |
| shell | launch | flight | 0.4 m teardrop, noise scrolls backward | BODY add | 1 | |
| trail | launch | 10 per point | 1.2 m long, tapering to 0 | BODY→DEEP | 1 ribbon | ERODE |
| dropped bits | every 3 F | 14 | 0.04 m | BODY add | 1 | SHRINK |
| hit | F0 | | run `BLUNT_HIT` (blunt element) or P1's glint + P2's ring (sharp) | | | |

### P5 `CHARGE_GATHER`: wind-up of a heavy or ultimate (ends at release, F0)
| Layer | Start | Life F | Size | Colour, blend | Count | Curve |
|---|---|---|---|---|---|---|
| inward streaks | F-36 | 14 each, a new batch every 6 F | from radius 1.5 m to the hand | BODY add | 6 per batch | GATHER |
| core orb | F-30 | 30 | 0.05 → 0.4 m | CORE add | 1 | GATHER; pulse every 8 F, then every 4 F |
| shell ring shrinking | F-24, F-12 | 12 | 1.4 → 0.2 m | BODY add | 1 each | GATHER |
| floor ring and lifting dust | F-30 | 30 | 1.8 m | DEEP mix | 1 + 12 | rise 0.5 m |
| **the pull-in** | F-4 | 4 | all shrink to 30% | | | then release |

The last 4 frames get *smaller and darker*. That contrast sells the burst. **mine**

### P6 `AURA`: a held power state (loops; keep quiet)
| Layer | Start | Life F | Size | Colour, blend | Count | Curve |
|---|---|---|---|---|---|---|
| rising wisps behind the body | loop, one every 5 F | 30 | 0.15 × 0.7 m | BODY add, opacity 0.5 | 6 alive | rise 1.2 m/s, ERODE |
| thin body rim | loop | | 0.03 m | BODY | 1 | pulse 0.6 s |
| floor glow | loop | | 1.4 m | DEEP mix, opacity 0.4 | 1 | |
| motes | loop | 45 | 0.025 m | CORE add | 8 alive | drift up |
| ignition once | F0 | 16 | ring 0.3 → 2.2 m + 12 wisps | BODY add | | SNAP; SOLID |

Nothing bright over the face or chest. Riot rates idle effects low opacity, blurry, subtle [S1 p11].

### P7 `GROUND_SLAM`: something heavy hits the floor
| Layer | Start | Life F | Size | Colour, blend | Count | Curve |
|---|---|---|---|---|---|---|
| flash at floor | F0 | 3 | 1.6 m | CORE add | 1 | full |
| crack decal (painted branches, jagged) | F0 | 120 | 2.6 m | dark mix + BODY in the cracks | 1 | SNAP by F6; cracks cool BODY→dark over 40 F; fade last 30 F |
| shock ring flat on floor | F1 | 20 | 0.5 → 4.0 m | CORE→BODY add | 1 | SNAP; QUICK |
| second ring | F5 | 24 | 0.5 → 3.0 m | DEEP mix | 1 | SNAP; ERODE |
| dust wall, puffs of 3 sizes | F1 | 54 | each 0.4-1.0 m, ring radius 0.6 → 2.0 | SMOKE mix, two-tone | 12 | SNAP; ERODE from F20 |
| rocks | F0 | 40-55 | 0.05-0.22 m, 3 sizes | ROCK mix, lit | 12 | up 3-6 m/s, gravity 12, spin |
| grit hop | F0 | 24 | 0.02 m | ROCK | 30 | |
| camera shake | F0 | | `HEAVY` from research 10 | | | |

### P8 `BLAST_BEAM`: finisher explosion or beam
| Layer | Start | Life F | Size | Colour, blend | Count | Curve |
|---|---|---|---|---|---|---|
| pre-flash implosion | F-6 | 6 | 0.8 → 0.1 m | DEEP mix | 1 | GATHER |
| flash | F0 | 4 | 3.5 m | CORE add | 1 | full |
| cross glint | F0 | 12 | 5 × 0.15 m, two bars | CORE add | 1 | SHRINK |
| core: ball, or beam 0.5 m wide | F1 | 24 (beam 40) | 0.5 → 2.6 m | CORE add | 1 | SNAP; width SHRINK from 60% |
| body shell, lumpy outline | F1 | 36 | 1.1× the core | BODY add | 1 | SNAP; ERODE |
| deep rim / smoke | F3 | 66 | 1.4× the core | DEEP then SMOKE, mix | 10 | SNAP; ERODE |
| ground ring + crack | F2 | 30 / 90 | 5 m / 3 m | as P7 | 1 each | |
| long streaks | F1 | 14 | 1-2.5 m | BODY add | 16 | SHRINK |
| embers, last to die | F4 | 60-90 | 0.03 m | BODY add | 40 | drift, SHRINK |

Screen flash, impact frame and blur: take them from research F04, with its flash-safety limit (never more than 3 big flashes a second).

## 5. What makes it look cheap

| Failure | Fix | Script check |
|---|---|---|
| Everything white | body brightness ≤ 1; core under a quarter of the area | blown white, washed out |
| Everything glowing | only CORE above 1.0 | crisp outline |
| Soft round blobs | painted or mesh shape with pointed ends; soft glow only as a minor layer | crisp outline, brightness bands |
| Visible square edges | texture must reach zero before its border (8 px empty margin) | square quad |
| Uniform scaling | sweep, tear, erode, rotate the texture | only scaling |
| Linear fade-out | `SOLID` + `ERODE` | only fading |
| All layers start on one frame | follow the Start column | layer start list in the effect's data has ≥ 3 different values |
| All layers end together | life ladder: core 3-4, shapes 9-14, rings 14-24, debris 36+ | same list, ≥ 3 different end frames |
| Linear growth | `SNAP` | time to peak |
| Rainbow colours | one element row only | count hues |
| Every particle the same | 3 sizes, speed ±50%, life ±40% | |
| Effect hides the pose | big layers behind, small in front, short | body cover |
| Grey "white" core | brightness 4 to 8 or more under AgX | at least some pixels ≥ 240 |
| Pale, flat colour | deep tone in mix blend; no stacked additive bodies | washed out |
| Still dots when moving fast | stretch along velocity | |
| Effect unrelated to the motion | arc on the blade's real path (D05) | |

**What our code does now** (**measured**, `game/battle/effects_player.gd`): `hit()` calls flash, slash, trail, impact and ring on the same frame; `_flash` scales and fades in straight lines; `_ring` eases its size but fades linearly; `_slash` fades linearly after 40%. `_mat()` is an unshaded additive picture with one colour, so no core-to-edge tones and no erosion.

## 6. How to do it in Godot 4.8

Research 05 has the library design, and another agent is covering it again. Only the craft-critical points:
- One shader with `render_mode unshaded, blend_add, depth_draw_never, cull_disabled`, inputs `core`, `body`, `deep` colours (plain `vec3`, no `source_color`, from the table), a grey mask texture and a noise texture.
- Tones from one mask `m` (0 at the edge, 1 at the middle): `deep` below 0.35, `body` to 0.8, `core` above. Use narrow `smoothstep` (±0.03) for crisp bands.
- Erosion: `ALPHA *= smoothstep(t - 0.05, t + 0.05, noise)`, with `t` driven over life as in `ERODE`. Remap `t` from -0.05 to 1.05 so both ends are complete [S11].
- Dark backing and smoke need a second `blend_mix` shader.
- Curves: Godot `Curve` resources with the points listed for `SNAP`.
- Random values for particles: speed, scale and lifetime ranges, never one number.

## 7. Not proven / open

- The AgX tables come from a Python copy of the shader without glow or colour adjustment. One in-game screenshot of the seven body colours would confirm them.
- All preset numbers and all script limits are starting guesses. None was built or viewed. The script was tested on fake pictures only.
- Star Rail statistics are mostly from ultimates (8 dump files, 5 to 6 characters). Curves are measured; material colours and textures are not in those summaries.
- Riot's guide is from 2017, for a top-down game. Its online copy now redirects; I read the web archive copy.
- **Not found:** any HoYoverse, Kuro (Wuthering Waves) or Zenless effects talk with numbers; Arc System Works' and CyberConnect2's videos (only written summaries); per-element rules from a studio; a primary source for impact-effect frame counts beyond the Star Rail data.
- **Decision for the owner:** AgX cannot show bright saturated anime colour. (a) Keep it and use the colour table (my recommendation: no other change). (b) Switch the battle to the "linear" tone mapper for truer colours, then retune all lighting. (c) Draw effects after tone mapping in a separate pass, more engineering. Test (a) first; compare one screenshot with (b) before deciding.

## Sources

- [S1] Riot Games, *League of Legends VFX Style Guide*, 37 pages, read in full from the archived copy: https://web.archive.org/web/2019id_/https://nexus.leagueoflegends.com/wp-content/uploads/2017/10/VFX_Styleguide_final_public_hidpjqwx7lqyx0pjj3ss.pdf
- [S2] CEDEC 2011, anime effects animation in games (Hashimoto Takashi, Iwade Takashi), report: http://gigazine.net/news/20111019_anime_effect_cedec2011/
- [S3] "Anatomy of a League of Legends missile, part 1": https://realtimevfx.com/t/anatomy-of-a-league-of-legends-missile-part-1-creating-areas-of-focus/11614
- [S4] CyberConnect2 effects training, CEDEC+KYUSHU 2023, report: https://gamemakers.jp/article/2023_12_19_57404/
- [S5] https://www.vfxapprentice.com/blog/10-league-of-legends-vfx-design-tips
- [S6] https://www.vfxapprentice.com/blog/the-soul-of-effects-what-is-timing-in-vfx
- [S7] Same talk, second report: https://www.4gamer.net/games/999/G999905/20231201050/
- [S8] This repo, `docs/research/results/02-vfx-decode/*summary.json` (decoded Star Rail particle files); statistics computed for this report.
- [S9] https://80.lv/articles/vfx-staples-shape-color-and-motion/
- [S10] https://80.lv/articles/creating-stylized-combat-vfx-in-the-zelda-style/
- [S11] https://vfxdoc.readthedocs.io/en/latest/shaders/alpha-erosion/
- [S12] Arc System Works effect lectures, summaries: https://gamemakers.jp/article/2025_10_10_120081/
- [S13] https://gamemakers.jp/article/2026_05_07_136647/
- [S14] https://github.com/godotengine/godot/pull/110671
- [S15] https://godotengine.org/releases/4.6/
- [S16] https://github.com/godotengine/godot/blob/4.8-stable/servers/rendering/renderer_rd/shaders/effects/tonemap.glsl and `servers/rendering/storage/environment_storage.cpp`
- [S17] https://www.vfxapprentice.com/blog/how-to-draw-stylized-fire-flames
- [S18] CyberConnect2's own note on the training tasks: https://note.com/cc2pr/n/n4fdb3cbafb6d

Earlier work used: D05 (start frames), 05 (library, body cover test), 10 (hit-stop, shake), F04 (screen effects), B01 (Star Rail ultimates).

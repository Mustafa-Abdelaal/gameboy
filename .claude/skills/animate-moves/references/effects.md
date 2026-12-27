# Effects, sound, camera and timing: one command

**You do not edit game files by hand.** One command reads the form and writes the
**timeline** (the file that says at which frame each effect, sound and camera move happens), the
**effect schedule** (the list of the move's effects) and this move's lines in the skin.

```
tools/anim/move.sh <id> wire pipeline/<id>/forms/<Name>.form.md
tools/godot.sh headless --script res://tools/validate_content.gd
```

`--dry-run` shows the same table and changes nothing. `unwire` in place of `wire` puts the old files back.

## 1. Read the table it prints

One line per form row. No row is left out.

| It says | What you do |
|---|---|
| `WRITTEN` | nothing |
| `NOT NEEDED` | nothing: the line says why |
| `NOT IN THE GAME YET` | put the row in the report under "needs game code" |

Copy these lines into the report too:

- `Missing effects:` and `Props the game cannot show yet:`: names nobody has made yet.
- `NOTE`: a sound that was only the nearest one, a colour that does not exist, old cues it removed.
- `WARN`: the form's number of hits differs from the move's (`content/moves/` holds the game's numbers;
  never change them).

## 2. When it stops

| It says | What you do |
|---|---|
| `FAIL` | the form or a file is wrong. Change nothing, report the line |
| `NOT WRITTEN: the skin still plays ...` (with `--dry-run`: a NOTE, nothing to do) | run `build` again (by hand: put the lines `keep` printed in the skin, then `wire`) |
| any other `NOT WRITTEN` | an ultimate, or a timeline built by hand for it. Another skill's work: report it |
| the content check shows an error | run `unwire`, report the error |

Never run `wire` and then fix its files by hand: the next run writes them again. A wrong result is a
wrong form or a wrong rule in `tools/anim/wire_move.py`: report it.

## 3. Effects: names for a `V` row

For whoever writes a form. A ready-made effect is a file in `content/presentation/fx_presets/`.

`V | frames | <name> <palette> <size> [direction] | colour role | place | metres and notes`

- `V | 0>16 | hit_burst light M up | CORE | target's waist | 1.2 m, clean round burst`
- **palette** (colours): `fire` (red, orange, gold), `crimson` (deep red, gold edge, near-black shadow),
  `light` (white-gold, holy) or `steel` (cold white-blue: blades, fists, plain speed).
- **size**: `S`, `M`, `L`, `XL`, and `XXL` for `mega_blast` and for anything meant to be seen in a wide shot of the whole stage. Left out, the metres in the last field decide.
- **direction**: `across_lr`, `across_rl`, `down_right`, `down_left`, `up_right`, `up_left`, `up`, `down`, or `auto`.
- **Colour role**: the part that should stand out: `CORE` (hot centre), `BODY` (main colour), `DEEP`
  (dark edge), `SMOKE`, `ROCK`. A note for the reader; the effect already has its colours.
- A name from this table with no file yet: end field two with `(missing)`. No name fits:
  `missing: <plain words>`. Never use another effect instead.

Files that exist now: `glint`, `bolt_small`, `hit_burst`, `embers`, `dust_puff`, `blast`, `shock_floor`,
`ground_slam`, `charge_gather`, `magic_circle`, `pillar`, `aftermath_smoke`, and for fighters `slash_arc`, `blade_trail`,
`hit_blunt`, `dash_lines`, `vanish_mark`, `appear_mark`, `aura`, `launch_streak`, and for a joke of a blast `mega_blast`, `soot_cloud`;
broken things and fine particles: the 17 names in section 3b. The other names still need `(missing)`.
Pictures of each: `docs/art/fx/<name>.png`; of the 14 in 3b: `docs/art/fx/debris_and_particles.png`.

| When | Name |
|---|---|
| warning gleam before a strike | `glint` |
| small magic shot | `bolt_small` |
| magic or blast lands | `hit_burst` |
| sparks left after a hit | `embers` |
| push-off, landing, floor hit | `dust_puff` |
| weapon or hand swings | `blade_trail`, from 2 frames before the fast part; it finds the weapon that shows, else the bare right hand. `on R_hand`, `on L_hand`, `on R_foot`, `on L_foot` puts it on that limb; a kick goes to the foot by itself. Check the place in `watch` |
| a cut that comes from magic or a still pose | `slash_arc` |
| blade lands | `hit_slash` |
| fist, kick or hammer lands | `hit_blunt` |
| stab, lance or straight shot | `thrust_line` |
| a point goes through | `hit_pierce` |
| run or dash | `dash_lines`, from the first frame of the run |
| hero disappears / comes back | `vanish_mark` on the first hidden frame / `appear_mark` one frame before he shows |
| body thrown up or far | `launch_streak`, from the frame it leaves the floor |
| ring along the floor | `shock_floor` |
| heavy landing | `ground_slam` |
| heavy wind-up gathers power | `charge_gather` |
| circle under a spell | `magic_circle` |
| column of light | `pillar` |
| big final blast (heavy, ultimate) | `blast` |
| a blast that is far too big: it swallows the arena, one move of a hero at most | `mega_blast` XXL, one frame after the freeze, with a `W` row `jolt` strong |
| its smoke rushes over the hero and drifts off the face | `soot_cloud`, about 40 frames after the hit, place "the hero" |
| glow of a buff | `aura`, about 50 frames, around the one the move is aimed at |
| smoke after a blast (heavy) | `aftermath_smoke` |
| ultimates only | `beam`, `star_fall`, `screen_ripple` |

Never type a size in metres, a colour number or a strength into a game file.

## 3b. Broken things and fine particles

They go **on top of** the main effect (`hit_burst`, `blast`), never instead of it. A big hit looks rich because of more
different KINDS of bits, not because of more of one kind.

| When | Name | Where it starts | Lasts (frames) |
|---|---|---|---|
| the ground is thrown up: earth, stones, dust | `debris_rocks` | floor | 146 |
| the floor breaks: a ring of tipped plates, burnt middle, cracks | `ground_crack` | floor | 120, then it lies there 3 more seconds without holding up the game |
| the floor is pressed in: cracks and plates that lie flat, the enemy in the middle stays visible | `ground_press` | floor | 60, then it lies there 4.5 more seconds without holding up the game |
| hot lumps fly out, bounce, trail smoke, never towards the hero (`crimson` wax, `fire` burning pieces) | `lump_burst` | chest | 120, then it lies there a little longer |
| something hard is crushed | `splinters` | floor | 120 |
| something huge stamps down: splinters, lumps and dust come out from under its rim (XXL = a rim of 10 m) | `stamp_rim` | floor | 93 |
| wax or ink lets go of something wide overhead (`on floor at 0,<height>,0`) | `drips` | chest | 125 |
| burning lumps fly past the camera; wide shots only | `lens_lumps` | camera | 75 |
| paper or card lands: set pieces, pages | `paper_dust` | floor | 92 |
| metal on something hard, a snap, a lock that catches | `spark_shower` | chest | 60 |
| ink, wax or water flies, falls and leaves spots | `drops` | chest | 120 |
| magic dust that twinkles after a spell | `glitter` | chest | 73 |
| power is pulled into the hand (it ENDS on its frame) | `mote_gather` | hand | 56 |
| something rushes down past us | `air_streaks` | floor | 64 |
| a body is thrown | `body_trail` | body, goes with it | 85 |
| after a fire: embers and ash in the air | `ember_drift` | floor | 116 |
| after a spell: coloured haze | `afterglow` | chest | 126 |
| the last picture: sparks close to the camera | `lens_cinders` | camera | 59 |

- **Another place**: write `on hand`, `on hero`, `on floor`, `on chest`, `on body` or `on lens` in the effect field, and
  `at 1.2,0,-0.5` for metres from there (to the side, up, further along the hit): `spark_shower light S on hand`.
- **The move waits for its last effect:** start + "Lasts" must not pass the move's end. A crater lies on by itself after
  that (`after_seconds` in its preset file) and then sinks; a row's end on a cut does not take it away.
- **Size:** what one should notice is at least 2% of the picture's height, the main lumps 6 to 15%. An ultimate's wide
  shot shows about 25 m of height: XXL there, not XL.
- **After an impact drawing the blast plays without its flash** (two flashes in a row are not allowed): lamps and heat at
  0.3. Look at it like that: `FX_BENCH_BATTLE=1 tools/fx_bench.sh mega_blast fire XXL`. Layers that must stay solid then
  carry `dims_heat_only = true`. Fire lives through `churn` and `cooling_curve` (group "Living fire" of a layer).
- `debris_rocks` and `ground_crack` take their colours from the ground (`content/presentation/fx_matters/`), not from
  the palette. Write a palette anyway; it colours the hot edges.
- Never in a face shot, and never during a silent moment before the hit.

**How much of what**

| | Basic | Light | Heavy | Ultimate |
|---|---|---|---|---|
| kinds of bits on the hit | 1 or 2 | 2 | 4 | 5 or 6 |
| sparks, glitter | S | S or M | L | L, and a small one in the build-up |
| ground | none | `dust_puff` S | `ground_crack` + `debris_rocks` L or XL | the same, XL |
| lumps, splinters | none | none | `lump_burst` | `lump_burst` + `splinters` |
| what stays in the air | none | `glitter` | `ember_drift` | `ember_drift`, then `lens_cinders` |
| can you see the enemy? | always | always | again after 60 frames | again after the burst |

## 4. Camera names for normal moves

`wire` picks one from the `M` rows (words: [form-lists](form-lists.md)) and stretches it to the form's release, hit and return.

| Camera move | What it shows |
|---|---|
| `cast_front_follow` | thrown: hand and face from the front quarter, then with the shot to the target |
| `lob_shoulder_snap` | thrown high: over the shoulder, up with the arc, quick zoom on the target |
| `heavy_low_blast` | heavy, thrown: low from the front, wide for the blast |
| `strike_side`, `strike_side_heavy` | the hero hits by hand or weapon: from the front, then beside both |
| `face_front`, `face_close` | reaction shot from the front: waist to hat, or the face alone ("close-up") |
| `face_beside` | the same, with what floats over her palm in the picture |
| `flight_follow` | cuts in behind the thing that flies and goes with it, until the whole enemy stands in the picture |
| `front_wide` | hero and something big beside the hero, from the front |
| `side_low` | the hero alone from the right side, crown to hands, also when he sinks low ("from his right side") |
| `blast_wide` | the whole arena, for a very big blast |

One camera move and the way back; no cuts. Two exceptions. A **reaction shot**: a `face` or `wide` row may `cut`, because the
face or the blast is the point. And `target follow` "cuts behind the orb, goes with it", after a `face` shot. A basic or light ends without a face shot. A cut on frame 0 is written one frame early, so the damage number lands on the enemy. A buff on an ally gets no camera move; its `aura` row must name the ally.

## 5. When things normally start (form frames, 60 a second)

The form decides. These are the usual numbers for whoever writes it.

| What | Light | Heavy |
|---|---|---|
| whoosh | -12 to -6 | -20 to -15 |
| trail on / off | -8 to -5 / +2 | the same |
| flash, ring, sparks, hit sound | 0 | 0 |
| gleam on the weapon | none | -55 to -25 |
| smoke | none | after 0 |

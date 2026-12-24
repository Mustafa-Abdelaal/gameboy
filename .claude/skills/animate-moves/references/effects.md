# Effects, sound, camera and timing: one command

Opened by step 8. **You do not edit game files by hand.** One command reads the form and writes the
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
| `NOT WRITTEN: the skin still plays ...` | put the lines `keep` printed in the skin (step 7), then `wire` again |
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
- **size**: `S`, `M`, `L`, `XL`, and `XXL` for `mega_blast` alone. Left out, the metres in the last field decide.
- **direction**: `across_lr`, `across_rl`, `down_right`, `down_left`, `up_right`, `up_left`, `up`, `down`, or `auto`.
- **Colour role**: the part that should stand out: `CORE` (hot centre), `BODY` (main colour), `DEEP`
  (dark edge), `SMOKE`, `ROCK`. A note for the reader; the effect already has its colours.
- A name from this table with no file yet: end field two with `(missing)`. No name fits:
  `missing: <plain words>`. Never use another effect instead.

Files that exist now: `glint`, `bolt_small`, `hit_burst`, `embers`, `dust_puff`, `blast`, `shock_floor`,
`ground_slam`, `charge_gather`, `magic_circle`, `pillar`, `aftermath_smoke`, and for fighters `slash_arc`, `blade_trail`,
`hit_blunt`, `dash_lines`, `vanish_mark`, `appear_mark`, `aura`, `launch_streak`, and for a joke of a blast `mega_blast`, `soot_cloud`. The other names still need `(missing)`.
Pictures of each: `docs/art/fx/<name>.png`.

| When | Name |
|---|---|
| warning gleam before a strike | `glint` |
| small magic shot | `bolt_small` |
| magic or blast lands | `hit_burst` |
| sparks left after a hit | `embers` |
| push-off, landing, floor hit | `dust_puff` |
| weapon or hand swings | `blade_trail`, from 2 frames before the fast part; it finds the weapon that shows, else the bare right hand |
| a cut that comes from magic or a still pose | `slash_arc` |
| blade lands | `hit_slash` |
| fist, kick or hammer lands | `hit_blunt` |
| stab, lance or straight shot | `thrust_line` |
| a point goes through | `hit_pierce` |
| run or dash | `dash_lines`, from the first frame of the run |
| hero disappears / comes back | `vanish_mark` on the first hidden frame / `appear_mark` one frame before he shows |
| body thrown up or far | `launch_streak`, from the frame it leaves the floor |
| heavy blow meets the floor | `ground_crack`, `debris_rocks` |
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

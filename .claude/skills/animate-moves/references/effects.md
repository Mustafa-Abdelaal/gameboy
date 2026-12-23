# From form rows to the timeline

Opened by step 8. The timeline is `content/presentation/timelines/<id>_<moment>.tres`. It holds
**cues**: "at this frame, do this". It counts **30 frames a second**, with frame 0 = the hit, so
**cue frame = form frame / 2**. Halves round toward 0 (-13 becomes -6). If `plan` printed timeline
frames already, use those and do not halve again.

## 1. Find or make the file

- It exists: change it.
- It does not: copy `content/presentation/timelines/alice_<moment>.tres`, set `id = &"<id>_<moment>"`, and
  add it to the skin the way `timelines = {` lists the others. The skin has no `timelines`: stop, report.

At the bottom, set `contact_frame` = (0 - first `A` frame) / 2. Example: first frame -42 gives 21.
The beats are only coloured bars in the editor; move their frames to match the form.
`content/clip_marks/<id>.tres` lists `<Name>`? Old hit times are saved there and win over
`contact_frame`. Do not edit it; report it.

## 2. Turn each row into a cue

A cue looks like this. Give it the next free number, and add `SubResource("cue_10")` to the `cues = ...` list.

```
[sub_resource type="Resource" id="cue_10"]
script = ExtResource("3")
frame = -6
kind = &"camera_move"
scope = 0
name = &"light_shot"
```

`scope`: 0 once per move, 1 for each hit, 2 at the last hit, 3 at the first hit.

| Form row | Cue |
|---|---|
| `C` with kind `hit` or `give` | keep the file's `number`, `sfx`, `flash`, `hitstop` and `shake` cues at frame 0. For `give`: delete `flash`, `hitstop` and `shake` |
| `C` level | on `hitstop` and `shake`: L1 `tier = &"light"`; L2 `heavy`; L3 or L4 `ultimate`. The game picks the freeze and shake sizes |
| `C` sound of a hit | skin line `move_hit_sounds`: a name from `content/audio/audio.tres` |
| sound of a swing or release | skin line `move_swing_sounds`: the same |
| `V` | section 3 |
| `M`, first `push` or `follow` row | `camera_move`, name from section 4, at that row's start |
| `M` `return` | `camera_shot`, `name = &"idle"`, scope 2, at that row's start |
| `A` with verb `home` | `return`, scope 2, at that row's start |
| everything else: other `M` rows, `F`, `H`, `P`, `W`, `T`, `D`, `miss`, `vanish`, and any row with a name from [two-bodies](two-bodies.md) | **needs game code** |

"Needs game code" means the game has no cue for it. Write the row in the report. Do not invent a kind.
A plain `jolt`, `skid` or `recover` needs nothing: the game plays the enemy's own hit reaction.

The sound the row wants is not in `audio.tres`: use the nearest and report the wish. Magic and small
pops: `welt_basic_hit`. Light blow: `hit_light`. Heavy blow: `hit_heavy`. Swing: `swing`, heavy: `swing_heavy`.

## 3. Effects: pick a name from the shelf

A ready-made effect is a file in `content/presentation/fx_presets/`. A `V` row has five fields:

`V | frames | <name> <palette> <size> [direction] | colour role | place | metres and notes`

- `V | 0>16 | hit_burst light M up | CORE | target's waist | 1.2 m, clean round burst`
- **Colour role**: the part of a palette that should stand out: `CORE` (hot centre), `BODY` (main colour),
  `DEEP` (dark edge), `SMOKE`, `ROCK`. A note for the reader; the preset already has its colours.
- `at` and `weight` are not written in the row: they come from its frames and from the `C` row's level.
- A name from the table with no file yet: end field two with `(missing)`. No name in the table fits:
  `missing: <plain words>`.

No `<name>.tres` in that folder: write "effect missing: <name>" in the report and go to the next row. Never
use another effect instead.

Put the ones that are there in **one** new file, `content/presentation/fx_schedules/<id>_<moment>.tres`.
Copy this and change only the words in quotes. One `sub_resource` per effect, `e0`, `e1`, and so on:

```
[gd_resource type="Resource" script_class="FxSchedule" format=3]

[ext_resource type="Script" path="res://game/content_types/fx_schedule.gd" id="schedule"]
[ext_resource type="Script" path="res://game/content_types/fx_schedule_entry.gd" id="entry"]

[sub_resource type="Resource" id="e0"]
script = ExtResource("entry")
preset = &"hit_burst"
palette = &"fire"
size = &"M"
direction = &"auto"
at = "contact"
weight = &"light"

[resource]
script = ExtResource("schedule")
entries = Array[ExtResource("entry")]([SubResource("e0")])
```

Then add one cue: `kind = &"fx_schedule"`, `scope = 0`, `name = &"<id>_<moment>"`, `frame` = the move's first
frame / 2 (so -21 for a form that starts at -42). A schedule file with that name already exists: stop, report.
If a `hit_...` effect is in your file, delete the old `vfx` and `tell` cues, or two effects play at once.
No effect of the form is on disk: make no file, keep the old cues.

| When | Shelf name |
|---|---|
| warning gleam before a strike | `glint` |
| small magic shot | `bolt_small` |
| magic or blast lands | `hit_burst` |
| sparks left after a hit | `embers` |
| push-off, landing, floor hit | `dust_puff` |
| weapon or limb swings | `blade_trail` |
| a cut that comes from magic or a still pose | `slash_arc` |
| blade lands | `hit_slash` |
| fist, kick or hammer lands | `hit_blunt` |
| stab, lance or straight shot | `thrust_line` |
| a point goes through | `hit_pierce` |
| fast step or vanish | `dash_lines` |
| heavy blow meets the floor | `ground_crack`, `debris_rocks` |
| ring along the floor | `shock_floor` |
| heavy landing | `ground_slam` |
| heavy wind-up gathers power | `charge_gather` |
| circle under a spell | `magic_circle` |
| column of light | `pillar` |
| big final blast (heavy, ultimate) | `blast` |
| glow of a buff | `aura` |
| smoke after a blast (heavy) | `aftermath_smoke` |
| ultimates only | `beam`, `star_fall`, `screen_ripple` |

Picks, words only (the lists are `content/presentation/fx_picks.tres`):

| Pick | Allowed words, and which to take |
|---|---|
| `palette` (colours) | `fire` for red, crimson, orange or gold; `light` for white, pale gold or holy. Any other colour: `light`, and report "palette missing: <colour>" |
| `size` | from the row's size: under 0.7 m `S`, to 1.3 m `M`, to 2 m `L`, more `XL`. No size given: `M` (untested) |
| `direction` | the way of the strike: `across_lr`, `across_rl`, `down_right`, `down_left`, `up_right`, `up`, `down`. Unsure: `auto` |
| `at` | `contact` for `bolt_small`, `glint` and anything at frame 0: these know their own head start. Else the row's first frame: `contact-24`, `contact+6` (form frames, **not** halved) |
| `weight` | L1 `light`, L2 `heavy`, L3 `finisher` |

Never type a size in metres, a colour number or a strength.

## 4. Camera names for normal moves

| KIND | The hero touches the enemy | Something is thrown or cast |
|---|---|---|
| basic | `basic_strike` | `light_shot` |
| light, followup | `light_strike` | `light_shot` |
| heavy | `heavy_strike` | `heavy_shot` |

No cuts. A buff on an ally: no camera cue, unless the file already has one.

## 5. When things normally start (form frames)

The form decides. If a row is far outside this, copy it anyway and mention it in the report.

| What | Light | Heavy |
|---|---|---|
| whoosh | -12 to -6 | -20 to -15 |
| trail on / off | -8 to -5 / +2 | the same |
| flash, ring, sparks, hit sound | 0 | 0 |
| gleam on the weapon | none | -55 to -25 |
| smoke | none | after 0 |

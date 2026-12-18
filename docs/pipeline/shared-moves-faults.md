# What breaks when one character's moves play on another body (P16)

Date: 2026-12-18. Nothing here was fixed. This is a list of faults seen today, worst first.

## What was tested

The borrowed-move route that exists today is: `tools/anim/export_clip.gd` writes one clip of a
character as a .glb file, then `tools/anim/import_clip.sh` copies that clip's bone rotations onto
another model. Only humanoid bone rotations and the hips position are copied. The hips position is
scaled by a "leg ratio" (how much longer or shorter the new body's legs are). By default the
importer also runs a "clearance" step that pushes arms out of the body.

I put the basic, heavy and ultimate clips of Welt and of Saber on four other bodies, and three
stock (Mixamo-style) clips on Welt. All of this used throwaway libraries under
`reports/p16/libs/`. No repo clip library, skin or imported .res file was touched.

| Body | Hips height | Why picked |
|---|---|---|
| Welt | 1.05 m | source of one set of clips, and target of Saber's clips and the stock clips |
| Saber | 0.95 m | shortest human, 1.62 m tall, also a source |
| Gintoki | 1.05 m | same height as Welt but a wider chest (shoulders 0.35 m against Welt's 0.32 m) |
| Kiana | 1.23 m | tall, high heels, the biggest leg ratio against Welt (1.20) |
| Sonic | 0.44 m | **the very short character I picked**: 0.99 m tall, arms 0.21 m long (Welt's are 0.49 m) |

Stock clips used on Welt: Hook Punch, Flying Kick, Twirl.

Measuring: the real motion meter (`tools/anim/motion_meter.gd`) only runs a hero's own kit in the
battle, so it cannot run borrowed clips. I wrote `tools/anim/p16_meter.gd`, which uses the same
five measures and the same limits from `content/clip_marks/motion_limits.tres`. It reproduces the
real meter's numbers (Saber basic: foot slide 20.11 against 20.25 m/s, bone turn 133 against 135
degrees; Welt basic slide 3.76 in both). The body-size measurements come from
`tools/anim/p16_measure.gd`.

## Faults, worst first

The ranking is by how bad it looks and how often it would happen.

### 1. Arms and hands go through the body or head (Kiana and Sonic worst)

- Seen: on Kiana the borrowed arms start 0.47 to 0.52 m inside her torso (raw, before clearance),
  on every frame of Welt's three moves and Saber's basic. Her chest and hips are narrow for the
  swing the clip makes. On Sonic the hands and forearms go into his large head: after the arm push-out
  they are still up to 0.33 m inside for Saber's heavy and 0.22 m for Saber's basic. Hands
  also look oversized against his short arms.
- Numbers (deepest hand inside body, in metres, after clearance): Saber to Sonic basic 0.225,
  heavy 0.333, ult 0.019; every other combination is 0.04 or less.
- Clearance only hides it by twisting the arms out of the clip's pose, up to 55 degrees (Welt clips
  on Kiana) and 84 degrees (Saber basic on Kiana). Strip `welt_on_kiana_heavy.png` shows the result:
  the arms are held wide like a T-pose and the move reads as an open-armed stand, not a strike.
- Fix, in plain words: a per-body "body profile" (a small file per character listing shoulder width,
  arm length and head clearance) so the importer can scale the arm swing per body instead of one
  push-out for everyone. For Sonic, add head and chest clearance volumes that are bigger than the
  default. IK (a solver that places the hand at a wanted spot and bends the arm to fit) for the
  hands would fix the worst of it.

### 2. Two-handed grips fall apart

- Seen: Saber holds her sword with both hands almost touching (gap 0.02 to 0.08 m on her own body).
  On other bodies the hands drift apart.
- Numbers (smallest gap between hands, m): Saber basic: own 0.02, Gintoki 0.15, Welt 0.11, Kiana 0.07,
  Sonic 0.06. Saber heavy: own 0.08, Gintoki 0.15, Welt 0.09, Kiana 0.12. Saber ult: own 0.03,
  Gintoki 0.11, Welt 0.07, Kiana 0.06. Gintoki's shoulders are 0.35 m wide against Saber's 0.20 m,
  so the hands cannot meet.
- The weapons are not in the model scenes, so I could not check it against a real sword. The gap
  is the evidence.
- Fix: IK that keeps the off hand on the weapon, or a per-body hand offset in the body profile.

### 3. Foot slide appears where the source clip had none

- Seen: Welt's heavy slides 0.29 m/s on his own body (limit 2.0). The same clip slides 7.91 m/s on
  Gintoki and 6.99 on Saber, 1.93 on Sonic. Basic and ult stay near their source values.
- Why (likely): the importer scales hips travel by the leg ratio, so a body with different legs
  plants a foot at a different height than the clip assumed. A foot that was grounded in the source
  swings, and a swinging foot counts as grounded to the meter when it is within 0.05 m of the
  floor. Not confirmed with a foot-lock test.
- Fix: foot lock (hold the planted foot still on the floor and let the leg bend to follow), or
  per-body leg length in the body profile.

### 4. Hips travel is scaled by a rough leg ratio, and not quite the right one

- Seen: Welt heavy moves the hips 0.65 m. On Gintoki that is 0.66, Kiana 0.86, Saber 0.51, Sonic 0.08.
  Saber heavy (0.73 m) becomes 0.92 on Gintoki, 1.20 on Kiana, 0.12 on Sonic.
- The importer prints one ratio: hips height over the lowest ankle. For Gintoki it says 1.01, but
  his real leg chain is 0.91 of Welt's (he has a longer waist-to-thigh gap). The numbers moved
  roughly like the ratio squared (Kiana 1.2 gives 1.44; Sonic 0.31 gives 0.10), but the importer
  code applies the ratio once, so I could not explain this. Uncertain.
- Effect: the move travels too far on tall bodies and too little on Sonic. It still ends at home
  (end drift near 0 in all cases).
- Fix: root scaling set per body in the body profile, using the real leg chain length.

### 5. Reach mismatch on very short bodies, and a floor offset on tall ones

- Seen: Sonic's arm is 0.21 m, so the furthest reach of any move is 0.21 m, and a strike meant to
  hit something at Welt's reach hits air. His lowest hand is 0.39 to 0.52 m. The feet also end
  together in the strips.
- Kiana: the meter reads her ankle 0.17 m above the rest-pose floor even for her own idle, so
  her "feet up for the whole move" reading (2.5 to 4.8 s) is a measurement artefact, not a fault.
  The real finding is relative: Saber heavy on Kiana is 0.10 m lower than her idle (feet sink) and
  Saber basic 0.15 m lower.
- Fix: root scaling plus a hit distance that comes from the body profile (for short bodies,
  move closer; this is a game-rule decision, not an animation one).

### 6. Saber's own clips are already faulty, and the fault comes along

- Seen: on her own body Saber basic turns a bone 133 degrees in one frame (limit 60), slides
  20.1 m/s and drops hips to 0.41 of standing height. Heavy: 103 degrees, slide 28.5, hips to 0.44.
  Her ultimate freezes the neck (dead bone) on every body it is put on.
- Borrowed onto others the same faults stay: bone turns 65 to 119, slide 6.7 to 24.8.
  A borrowed Saber move is only as good as the original. These are not caused by the transfer.
- Welt's heavy has a head turn of 69 to 72 degrees on every body, also from the source.
- Fix: repair the source clips first (this is the clip-cleaning work already planned).

### 7. Stock clips with root motion leave Welt far from home

- Seen: with default import options, Flying Kick ends the hips 2.34 m from where it started and
  Twirl 2.78 m. The battle's home limit is 0.1 m, so Welt would not walk back to his spot.
  Hook Punch is fine (jump 26 degrees, slide 0.21, end drift 0.02 m).
- Fix: always import stock clips with `--no-root-motion` (or in place). Clearance made no difference.

### 8. Props on the model poke through the new motion

- Seen on Gintoki strips: his katana and wooden sword ride on body bones and swing through his arms,
  legs and robe when a different character's clip plays (`saber_on_gintoki_basic.png`).
- Fix: props belong to a body profile too (which bone, and whether to hide while a borrowed clip plays).

Not measured: wrist roll, the battle's dash and turn (the model stays at the origin), and weapons.

## Motion-meter numbers

All rows are with the arm push-out on. "Own" rows are the same clip on its own body. Limits: bone
turn 60 degrees, foot slide 2.0 m/s, inside 0.02 m, home 0.1 m. "Hips travel" is max / at the end.

| Combination | Move | Bone turn (deg) | Slide (m/s) | Deepest inside (m) | Hips travel (m) | Dead bones | Gap, two hands (m) | Furthest reach / arm (m) |
|---|---|---|---|---|---|---|---|---|
| Welt own | basic | 48 | 3.76 | 0.000 | 0.48 / 0.02 | 0 | 0.46-0.80 | 0.49 / 0.49 |
| Welt own | heavy | 72 | 0.29 | 0.000 | 0.65 / 0.00 | 0 | 0.49-1.06 | 0.49 / 0.49 |
| Welt own | ult | 63 | 1.75 | 0.000 | 0.14 / 0.06 | 0 | 0.41-1.01 | 0.49 / 0.49 |
| Saber own | basic | 133 | 20.11 | 0.139 | 0.00 / 0.00 | 0 | 0.02-0.84 | 0.42 / 0.42 |
| Saber own | heavy | 103 | 28.54 | 0.026 | 0.73 / 0.00 | 0 | 0.08-0.18 | 0.42 / 0.42 |
| Saber own | ult | 106 | 10.18 | 0.012 | 0.08 / 0.00 | 1 | 0.03-0.14 | 0.42 / 0.42 |
| Welt on Gintoki | basic | 48 | 3.49 | 0.008 | 0.48 / 0.02 | 0 | 0.51-0.85 | 0.48 |
| Welt on Gintoki | heavy | 69 | 7.91 | 0.000 | 0.66 / 0.00 | 0 | 0.53-1.10 | 0.49 |
| Welt on Gintoki | ult | 30 | 1.98 | 0.008 | 0.14 / 0.06 | 0 | 0.46-1.02 | 0.49 |
| Welt on Kiana | basic | 48 | 0.00 | 0.002 | 0.63 / 0.02 | 0 | 0.72-0.94 | 0.48 |
| Welt on Kiana | heavy | 69 | 0.00 | 0.001 | 0.86 / 0.00 | 0 | 0.82-1.10 | 0.48 |
| Welt on Kiana | ult | 30 | 0.00 | 0.000 | 0.18 / 0.08 | 0 | 0.60-1.06 | 0.48 |
| Welt on Sonic | basic | 48 | 1.05 | 0.006 | 0.06 / 0.00 | 0 | 0.19-0.37 | 0.21 |
| Welt on Sonic | heavy | 69 | 1.93 | 0.008 | 0.08 / 0.00 | 0 | 0.25-0.48 | 0.21 |
| Welt on Sonic | ult | 30 | 0.53 | 0.009 | 0.02 / 0.01 | 0 | 0.16-0.45 | 0.21 |
| Welt on Saber | basic | 48 | 3.17 | 0.003 | 0.38 / 0.01 | 0 | 0.35-0.64 | 0.42 |
| Welt on Saber | heavy | 69 | 6.99 | 0.007 | 0.51 / 0.00 | 0 | 0.42-0.85 | 0.42 |
| Welt on Saber | ult | 30 | 1.62 | 0.000 | 0.11 / 0.05 | 0 | 0.31-0.83 | 0.42 |
| Saber on Gintoki | basic | 119 | 21.13 | 0.017 | 0.00 / 0.00 | 0 | 0.15-1.05 | 0.49 |
| Saber on Gintoki | heavy | 76 | 24.77 | 0.021 | 0.92 / 0.00 | 0 | 0.15-0.29 | 0.49 |
| Saber on Gintoki | ult | 72 | 6.72 | 0.000 | 0.11 / 0.00 | 1 | 0.11-0.29 | 0.49 |
| Saber on Kiana | basic | 119 | 6.16 | 0.038 | 0.00 / 0.00 | 0 | 0.07-1.05 | 0.48 |
| Saber on Kiana | heavy | 76 | 0.00 | 0.000 | 1.20 / 0.00 | 0 | 0.12-0.34 | 0.48 |
| Saber on Kiana | ult | 72 | 0.00 | 0.000 | 0.14 / 0.00 | 1 | 0.06-0.36 | 0.48 |
| Saber on Sonic | basic | 119 | 3.25 | 0.225 | 0.00 / 0.00 | 0 | 0.06-0.44 | 0.21 |
| Saber on Sonic | heavy | 76 | 7.26 | 0.333 | 0.12 / 0.00 | 0 | 0.01-0.19 | 0.21 |
| Saber on Sonic | ult | 65 | 2.48 | 0.019 | 0.01 / 0.00 | 0 | 0.01-0.30 | 0.21 |
| Saber on Welt | basic | 119 | 21.01 | 0.007 | 0.00 / 0.00 | 0 | 0.11-1.01 | 0.49 |
| Saber on Welt | heavy | 76 | 10.86 | 0.000 | 0.91 / 0.00 | 0 | 0.09-0.24 | 0.49 |
| Saber on Welt | ult | 72 | 7.00 | 0.000 | 0.10 / 0.00 | 1 | 0.07-0.25 | 0.49 |
| Stock Hook Punch on Welt | - | 26 | 0.21 | 0.002 | 0.18 / 0.02 | 0 | 0.22-0.84 | 0.45 |
| Stock Flying Kick on Welt | - | 58 | 0.55 | 0.002 | 2.34 / 2.34 | 0 | 0.31-1.06 | 0.48 |
| Stock Twirl on Welt | - | 33 | 0.92 | 0.000 | 2.78 / 2.78 | 0 | 0.48-1.24 | 0.49 |

Raw arm depth inside the body before the push-out (m), for the cases that were bad: Welt on Kiana
0.47 / 0.49 / 0.51 (basic / heavy / ult); Saber on Kiana basic 0.52; Saber on Sonic 0.17 / 0.31 / 0.44;
Welt on Sonic ult 0.20. Every other raw value is 0.12 or less.

Kiana and Gintoki floor readings are noisy by about 0.17 m and 0.08 m (their own idle clips read
those offsets), so ignore their "lowest ankle" and slide values on small differences.

## Strips (6 frames each, front view on top, side view below)

All under `/mnt/f/Projects/gameboy/reports/p16/strips/` (git-ignored scratch folder; Godot on
Windows cannot read /tmp, so the scratchpad is inside the repo's `reports/`):

- `BASE_welt_heavy.png`, `BASE_welt_ult.png`, `BASE_saber_heavy.png`, `BASE_saber_ult.png`
- `welt_on_{gintoki,kiana,sonic}_{basic,heavy,ult}.png`, `welt_on_saber_basic.png`
- `saber_on_{gintoki,kiana,sonic}_{basic,heavy,ult}.png`
- `saber_on_welt_*.png` and `stock_on_welt_Stock_*.png` were still rendering when this was
  written. If they are missing, the meter numbers above are the whole evidence for those rows.

Libraries: `reports/p16/libs/`. Metric rows: `reports/p16/rows.json`, `reports/p16/table.md`.
Tools: `tools/anim/p16_measure.gd`, `tools/anim/p16_meter.gd`.

## Limits of this test

- No battle dash or turn, and no weapons in the model scenes, so grips are judged by hand gap only.
- Wrist roll was not measured.
- The foot-slide reading depends on the 0.05 m floor margin; on Gintoki and Kiana the floor
  reference is noisy (see above).
- The ratio-squared pattern in fault 4 is unexplained.

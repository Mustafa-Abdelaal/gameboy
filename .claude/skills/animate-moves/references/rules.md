# Smooth or stiff: the rules

**Stiff** (or "jank") means it looks like a doll or a broken video. **Smooth** means the eye can
follow it and it has weight. 60 frames = 1 second.

Marks: **measured** = counted from 185 Star Rail clips
(`docs/research/animation/first-pass/our-clips-measured.md`; wins over everything else).
**verified** = checked in a source. **guess** = common animator advice, not checked.
"Script" = `tools/anim/lint_recipe.py`. "Strip" = the picture strip.

## Words

- **Wind-up** (anticipation): a small pull the opposite way before a strike.
- **Strike**: the fast part. **Hold**: staying still on a pose. **Settle** (recovery): the way back.
- **Follow-through**: parts that keep going a little after the main stop.
- **Overshoot**: going a bit past the target, then coming back. **Pop**: a sudden visible jump.

| Rule | Numbers | How to check | Mark |
|---|---|---|---|
| Strike is short | basic 8 frames (3-16), light 4, heavy 3; 19 of 30 attacks are 5 or less | script: "strike too slow" | measured |
| Strike is big per frame | upper arm about 32 degrees a frame in basic (10-80), forearm 35 | script | measured |
| But nothing pops | upper arm over 80 or forearm over 108 in one frame is beyond the real clips; hands up to 175 | script; QA fails at 100 (6000 a second) | measured |
| Wind up first | basic strike starts around frame 29 (8-64 of wind-up); light 9, heavy 6 | script: "no wind-up"; strip question 3 | measured |
| Wait, then go | ease `out` into the wind-up, then a sharp strike | strip | guess |
| Hold the pose | after a basic strike 19 frames (1-41); stun and hit holds 6-32 | script: "no held pose" | measured |
| Still means still | idle, stun loop and victory hardly move (top speed 0 to 0.2 m a second) | script: standing still | measured |
| Leave stillness often | an attack is 29 to 57 percent nearly still | strip: some pictures match | measured |
| Hits react at once | the jolt starts at frame 0, lasts 3-4, settles over 10-26 | script: "frames late" | measured |
| Stun recover, revive are slow | upper arm 3-4 degrees a frame | script | measured |
| Come back home | attacks end with hips within 0.1 m of the start | script: "do not return"; meter | measured |
| Loop has no seam | first and last pose equal (1 degree, 0.01 m), and similar speed | script, QA | verified |
| No straight-line movement | each gap needs an ease; all-linear looks like a machine | script | verified |
| Uneven rhythm | short gap for the strike, long ones around it | script: "evenly spaced" | verified |
| Parts need not start together | real clips show **no** fixed hips-then-hand order (only 4 of 26). Offset 2-4 frames only if it looks like a doll | strip | measured |
| Follow-through | loose parts go 5-15 degrees past, settle in 10-20 frames | strip | guess |
| Overshoot | 5-10 percent past; ease `over` does about 10 | strip | guess |
| Whole body helps | chest and hips turn with the arm | strip question 7 | verified |
| No twins | left and right arm not mirror images | strip question 6 | verified |
| Soft joints | never dead-straight knees or elbows | strip | guess |
| Turns between keys | 180 degrees or more may spin the wrong way; keep under 120 | script | verified |
| One-frame jump only as a choice | only the strike, with a wind-up before and a hold of 3+ frames after | strip with `--from --to` | guess |
| Smooth, not stepped | keep 60 frames a second; do not use `hold` ease for normal moves | script | guess |

**Hit stop** (both fighters freeze for a few frames on impact) is done by the game
(`content/presentation/feedback.tres`); do not build it into the clip.

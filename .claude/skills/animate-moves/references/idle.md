# Idle: the pose a character stands in between moves

Opened when the task is an idle or a victory pose. These have no form. First look for a real clip:
the best idle is a real one that breathes.

- Gintoki: `imported/Mix_Idle`, or the lazy idle in [gintoki-formulas](gintoki-formulas.md).
- Alice: she borrows `imported/Shared_welt_idle`. `Stock_Female_Idle` in her library is a candidate of her
  own (untested; the owner picks).
- Anyone else: the clip named by `anim_idle` in the skin.

Only a change to how it breathes needs a recipe. Start from `templates/idle.json`.

## Numbers (measured from Star Rail idles, 60 frames a second)

| Part | How much it moves |
|---|---|
| chest | 0.7 to 3 degrees |
| head | 0.5 to 3 degrees |
| arms | 0.5 to 3 degrees |
| hips | under 1 cm |
| hand | curl 0.25 |

- One breath is 100 to 144 frames; a calm character 216 to 270. Breathing in takes 40 to 45% of it.
- The loop is 100 to 288 frames long. First and last key hold the same numbers: within 1 degree and 0.01 m.
- The breath travels: chest 0 to 3 frames after the spine, shoulders 9, upper arms 15, forearms 18.
- Weight on one leg. Hips tilt one way, shoulders the other.
- Nothing big in the loop itself. Small acts (a yawn, fixing a sleeve) are separate clips, three or more,
  played every 10 to 25 seconds. The battle does not play those yet: report it.

## Victory

120 frames. The pose is reached by frame 40, then it drifts like an idle. The template is
`templates/victory.json`. An entrance is 75 frames at most.

## Build and check

There is no form, so skip steps 1, 4 and 8 of the skill. Write the recipe with `"loop": true`, then
`try <Name> --moment idle` (or `victory`), look, and `keep`. In the picture only small changes may show;
the first and last pose must match.
